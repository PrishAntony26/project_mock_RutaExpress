"""
Deduplicador - Verificación de idempotencia
Verifica si el pedido ya fue procesado usando Redis
"""

import os
import logging
import uuid
import json
import redis
from flask import Flask, request, jsonify
from opentelemetry import trace
from azure.servicebus import ServiceBusClient, ServiceBusMessage
from common.telemetry import setup_telemetry

# Setup
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
app = Flask(__name__)
tracer = setup_telemetry(app, "deduplicador")

# Redis client
redis_client = redis.StrictRedis(
    host=os.environ.get('REDIS_HOST'),
    port=6380,
    password=os.environ.get('REDIS_PASSWORD'),
    ssl=True,
    decode_responses=True
)

# Service Bus client
sb_client = ServiceBusClient.from_connection_string(
    os.environ.get('SERVICEBUS_CONNECTION_STRING')
)

@app.route('/health', methods=['GET'])
def health():
    return jsonify({"status": "healthy", "service": "deduplicador"}), 200

@app.route('/api/v1/deduplicate', methods=['POST'])
def deduplicate():
    with tracer.start_as_current_span("deduplicate_order") as span:
        try:
            order_data = request.json
            order_id = order_data.get('orderId')
            idempotency_key = order_data.get('idempotencyKey', str(uuid.uuid4()))
            
            span.set_attribute("order.id", order_id)
            span.set_attribute("order.idempotencyKey", idempotency_key)
            
            logger.info(f"Checking deduplication for order: {order_id}")
            
            # Verificar en Redis (SET NX = Set if Not eXists)
            is_new = redis_client.set(
                f"order:dedup:{idempotency_key}",
                order_id,
                nx=True,  # Solo set si no existe
                ex=86400  # TTL 24 horas
            )
            
            if not is_new:
                # Pedido duplicado
                existing_order = redis_client.get(f"order:dedup:{idempotency_key}")
                logger.warning(f"Duplicate order detected: {order_id} (existing: {existing_order})")
                
                return jsonify({
                    "type": "https://api.rutaexpress.com/errors/order-duplicate",
                    "title": "Pedido Duplicado",
                    "status": 409,
                    "detail": f"Order with idempotencyKey '{idempotency_key}' already processed",
                    "existingOrderId": existing_order
                }), 409
            
            # Pedido nuevo - enviar al clasificador SLA
            logger.info(f"Order is unique, forwarding to clasificador-sla: {order_id}")
            
            # Invocar siguiente microservicio (clasificador-sla)
            clasificador_url = os.environ.get('CLASIFICADOR_SLA_URL', 'http://clasificador-sla:8080')
            
            # En producción real haría HTTP call, en mock solo log
            logger.info(f"Would call: POST {clasificador_url}/api/v1/classify with order {order_id}")
            
            return jsonify({
                "orderId": order_id,
                "idempotencyKey": idempotency_key,
                "status": "VALIDATED",
                "nextStep": "clasificador-sla"
            }), 200
            
        except Exception as e:
            logger.error(f"Error in deduplication: {e}", exc_info=True)
            return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
