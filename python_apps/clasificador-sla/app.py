"""
Clasificador SLA - Enrutamiento a colas por prioridad
Clasifica pedidos según SLA y los envía a las colas correspondientes
"""

import os
import logging
import json
from flask import Flask, request, jsonify
from opentelemetry import trace
from azure.servicebus import ServiceBusClient, ServiceBusMessage
from common.telemetry import setup_telemetry

# Setup
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
app = Flask(__name__)
tracer = setup_telemetry(app, "clasificador-sla")

# Service Bus client
sb_client = ServiceBusClient.from_connection_string(
    os.environ.get('SERVICEBUS_CONNECTION_STRING')
)

# Mapeo de SLA a colas
SLA_QUEUE_MAP = {
    'high': 'orders-high',
    'normal': 'orders-normal',
    'low': 'orders-low'
}

@app.route('/health', methods=['GET'])
def health():
    return jsonify({"status": "healthy", "service": "clasificador-sla"}), 200

@app.route('/api/v1/classify', methods=['POST'])
def classify_order():
    with tracer.start_as_current_span("classify_order") as span:
        try:
            order_data = request.json
            order_id = order_data.get('orderId')
            sla_level = order_data.get('sla', 'normal')
            
            span.set_attribute("order.id", order_id)
            span.set_attribute("order.sla", sla_level)
            
            # Determinar cola destino
            queue_name = SLA_QUEUE_MAP.get(sla_level, 'orders-normal')
            span.set_attribute("servicebus.queue", queue_name)
            
            logger.info(f"Classifying order {order_id} with SLA '{sla_level}' to queue '{queue_name}'")
            
            # Enviar a Service Bus
            with sb_client:
                sender = sb_client.get_queue_sender(queue_name=queue_name)
                with sender:
                    message = ServiceBusMessage(
                        json.dumps(order_data),
                        content_type="application/json",
                        application_properties={
                            "orderId": order_id,
                            "slaLevel": sla_level
                        }
                    )
                    sender.send_messages(message)
            
            logger.info(f"Order {order_id} enqueued successfully to {queue_name}")
            
            return jsonify({
                "orderId": order_id,
                "slaLevel": sla_level,
                "queueName": queue_name,
                "status": "ENQUEUED"
            }), 200
            
        except Exception as e:
            logger.error(f"Error classifying order: {e}", exc_info=True)
            return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
