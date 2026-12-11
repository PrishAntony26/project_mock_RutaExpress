"""
Saga Orchestrator - Orquestación de pedidos con estado
Espera eventos de picking y coordina liberación al TMS
"""

import os
import logging
import json
from flask import Flask, request, jsonify
from opentelemetry import trace
from azure.cosmos import CosmosClient
from common.telemetry import setup_telemetry

# Setup
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
app = Flask(__name__)
tracer = setup_telemetry(app, "saga-orchestrator")

# Cosmos DB client
cosmos_client = CosmosClient(
    url=os.environ.get('COSMOSDB_ENDPOINT'),
    credential=os.environ.get('COSMOSDB_KEY')
)
database = cosmos_client.get_database_client(os.environ.get('COSMOSDB_DATABASE_NAME'))
container = database.get_container_client('order-saga-state')

# Estados de saga
SAGA_STATES = {
    'EN_PICKING_PARCIAL': 'Picking parcial en progreso',
    'LISTO_DESPACHO': 'Picking completado 100%, listo para TMS',
    'CANCELADA_POR_QUIEBRE': 'Cancelado por quiebre de stock'
}

@app.route('/health', methods=['GET'])
def health():
    return jsonify({"status": "healthy", "service": "saga-orchestrator"}), 200

@app.route('/api/v1/saga/event', methods=['POST'])
def handle_event():
    """Maneja eventos del WMS"""
    with tracer.start_as_current_span("handle_saga_event") as span:
        try:
            event_data = request.json
            order_id = event_data.get('orderId')
            event_type = event_data.get('eventType')  # PickingCompletado, PickingParcial, StockQuiebre
            
            span.set_attribute("order.id", order_id)
            span.set_attribute("saga.event", event_type)
            
            logger.info(f"Received event '{event_type}' for order {order_id}")
            
            # Obtener estado actual
            try:
                saga_state = container.read_item(item=order_id, partition_key=order_id)
            except:
                # Crear nuevo estado
                saga_state = {
                    'id': order_id,
                    'orderId': order_id,
                    'estado': 'EN_PICKING_PARCIAL',
                    'compensated': False,
                    'events': []
                }
            
            # Procesar evento
            saga_state['events'].append(event_data)
            
            if event_type == 'PickingCompletado':
                saga_state['estado'] = 'LISTO_DESPACHO'
                logger.info(f"Order {order_id} ready for dispatch - releasing to TMS")
                
                # Liberar al TMS
                _release_to_tms(order_id)
                
            elif event_type == 'StockQuiebre':
                saga_state['estado'] = 'CANCELADA_POR_QUIEBRE'
                logger.warning(f"Order {order_id} cancelled due to stock breakage")
                
                # Compensación: liberar stock
                _compensate_order(order_id)
                saga_state['compensated'] = True
            
            # Guardar estado
            container.upsert_item(saga_state)
            
            return jsonify({
                "orderId": order_id,
                "sagaState": saga_state['estado'],
                "compensated": saga_state['compensated']
            }), 200
            
        except Exception as e:
            logger.error(f"Error handling saga event: {e}", exc_info=True)
            return jsonify({"error": str(e)}), 500

def _release_to_tms(order_id):
    """Libera pedido al TMS"""
    logger.info(f"Releasing order {order_id} to TMS")
    # En producción: HTTP call a TMS API
    # requests.post('http://tms-api/orders/assign', json={'orderId': order_id})

def _compensate_order(order_id):
    """Compensación: liberar stock en WMS"""
    logger.info(f"Compensating order {order_id} - releasing stock")
    # En producción: HTTP call a WMS para liberar stock
    # requests.post('http://wms-api/orders/release-stock', json={'orderId': order_id})

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
