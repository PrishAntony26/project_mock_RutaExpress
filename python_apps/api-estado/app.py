"""
API Estado - Query API para consultar estado de pedidos
Lee de la vista materializada en Cosmos DB (CQRS Read Model)
"""

import os
import logging
from flask import Flask, request, jsonify
from opentelemetry import trace
from azure.cosmos import CosmosClient
from common.telemetry import setup_telemetry

# Setup
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
app = Flask(__name__)
tracer = setup_telemetry(app, "api-estado")

# Cosmos DB client
cosmos_client = CosmosClient(
    url=os.environ.get('COSMOSDB_ENDPOINT'),
    credential=os.environ.get('COSMOSDB_KEY')
)
database = cosmos_client.get_database_client(os.environ.get('COSMOSDB_DATABASE_NAME'))
container = database.get_container_client('order-view')

@app.route('/health', methods=['GET'])
def health():
    return jsonify({"status": "healthy", "service": "api-estado"}), 200

@app.route('/api/v1/orders/<order_id>/status', methods=['GET'])
def get_order_status(order_id):
    """Consulta estado del pedido"""
    with tracer.start_as_current_span("get_order_status") as span:
        try:
            span.set_attribute("order.id", order_id)
            
            logger.info(f"Querying status for order: {order_id}")
            
            # Query Cosmos DB (requiere customerId como partition key)
            customer_id = request.args.get('customerId')
            
            if not customer_id:
                return jsonify({
                    "error": "customerId query parameter required"
                }), 400
            
            # Leer de Cosmos DB
            order_view = container.read_item(item=order_id, partition_key=customer_id)
            
            logger.info(f"Order {order_id} found with status {order_view['status']}")
            
            return jsonify(order_view), 200
            
        except Exception as e:
            if 'Resource Not Found' in str(e):
                logger.warning(f"Order {order_id} not found")
                return jsonify({
                    "type": "https://api.rutaexpress.com/errors/order-not-found",
                    "title": "Order Not Found",
                    "status": 404,
                    "detail": f"Order with ID '{order_id}' does not exist"
                }), 404
            
            logger.error(f"Error querying order: {e}", exc_info=True)
            return jsonify({"error": str(e)}), 500

@app.route('/api/v1/orders', methods=['GET'])
def list_orders():
    """Lista pedidos con paginación por cursor"""
    with tracer.start_as_current_span("list_orders") as span:
        try:
            customer_id = request.args.get('customerId')
            limit = int(request.args.get('limit', 50))
            
            if not customer_id:
                return jsonify({"error": "customerId required"}), 400
            
            logger.info(f"Listing orders for customer: {customer_id}")
            
            # Query por partition key
            query = f"SELECT * FROM c WHERE c.customerId = '{customer_id}' ORDER BY c._ts DESC"
            items = list(container.query_items(query=query, max_item_count=limit))
            
            return jsonify({
                "data": items,
                "pagination": {
                    "nextCursor": None,  # Implementar cursor-based en producción
                    "hasMore": False
                }
            }), 200
            
        except Exception as e:
            logger.error(f"Error listing orders: {e}", exc_info=True)
            return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
