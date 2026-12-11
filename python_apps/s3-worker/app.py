"""
S3 Worker - Procesamiento de archivos masivos
Procesa archivos CSV/JSON del blob storage en lotes
"""

import os
import logging
import json
import csv
import io
from flask import Flask, request, jsonify
from opentelemetry import trace
from azure.storage.blob import BlobServiceClient
from azure.servicebus import ServiceBusClient, ServiceBusMessage
from common.telemetry import setup_telemetry

# Setup
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
app = Flask(__name__)
tracer = setup_telemetry(app, "s3-worker")

# Azure clients
blob_service = BlobServiceClient.from_connection_string(
    os.environ.get('STORAGE_CONNECTION_STRING')
)
sb_client = ServiceBusClient.from_connection_string(
    os.environ.get('SERVICEBUS_CONNECTION_STRING')
)

BATCH_SIZE = 100  # Procesar 100 registros por lote

@app.route('/health', methods=['GET'])
def health():
    return jsonify({"status": "healthy", "service": "s3-worker"}), 200

@app.route('/api/v1/process-file', methods=['POST'])
def process_file():
    """Procesa archivo de pedidos masivos"""
    with tracer.start_as_current_span("process_bulk_file") as span:
        try:
            event_data = request.json
            blob_url = event_data.get('blobUrl')
            container_name = event_data.get('containerName', 'orders-bulk')
            blob_name = event_data.get('blobName')
            
            span.set_attribute("blob.name", blob_name)
            
            logger.info(f"Processing file: {blob_name}")
            
            # Descargar blob
            blob_client = blob_service.get_blob_client(container=container_name, blob=blob_name)
            blob_data = blob_client.download_blob().readall()
            
            # Parse CSV
            if blob_name.endswith('.csv'):
                orders = _parse_csv(blob_data)
            elif blob_name.endswith('.json'):
                orders = json.loads(blob_data)
            else:
                return jsonify({"error": "Unsupported file format"}), 400
            
            # Procesar en lotes
            batches_processed = _process_in_batches(orders)
            
            logger.info(f"File processed: {len(orders)} orders in {batches_processed} batches")
            
            return jsonify({
                "blobName": blob_name,
                "totalOrders": len(orders),
                "batchesProcessed": batches_processed,
                "batchSize": BATCH_SIZE
            }), 200
            
        except Exception as e:
            logger.error(f"Error processing file: {e}", exc_info=True)
            return jsonify({"error": str(e)}), 500

def _parse_csv(blob_data):
    """Parse CSV file"""
    orders = []
    csv_file = io.StringIO(blob_data.decode('utf-8'))
    reader = csv.DictReader(csv_file)
    
    for row in reader:
        orders.append({
            'orderId': row['orderId'],
            'customerId': row['customerId'],
            'sla': row.get('sla', 'low')  # Archivos masivos son baja prioridad por defecto
        })
    
    return orders

def _process_in_batches(orders):
    """Procesa órdenes en lotes de BATCH_SIZE"""
    batches = [orders[i:i + BATCH_SIZE] for i in range(0, len(orders), BATCH_SIZE)]
    
    with sb_client:
        sender = sb_client.get_queue_sender(queue_name='orders-low')
        
        with sender:
            for batch_num, batch in enumerate(batches, 1):
                logger.info(f"Processing batch {batch_num}/{len(batches)} ({len(batch)} orders)")
                
                # Enviar lote a cola LOW
                messages = [
                    ServiceBusMessage(json.dumps(order)) 
                    for order in batch
                ]
                sender.send_messages(messages)
                
                logger.info(f"Batch {batch_num} enqueued successfully")
    
    return len(batches)

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
