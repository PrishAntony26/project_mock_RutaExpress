"""
API Ingesta - Validación de Pedidos
Microservicio para validar y recibir pedidos de clientes
"""

import os
import logging
import uuid
from flask import Flask, request, jsonify
from opentelemetry import trace
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from azure.monitor.opentelemetry.exporter import AzureMonitorTraceExporter
from opentelemetry.instrumentation.flask import FlaskInstrumentor

# Configuración de logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Configurar OpenTelemetry
trace.set_tracer_provider(TracerProvider())
tracer = trace.get_tracer(__name__)

# Exportar a Application Insights
exporter = AzureMonitorTraceExporter(
    connection_string=os.environ.get("APPLICATIONINSIGHTS_CONNECTION_STRING")
)
trace.get_tracer_provider().add_span_processor(
    BatchSpanProcessor(exporter)
)

# Flask app
app = Flask(__name__)
FlaskInstrumentor().instrument_app(app)

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "service": "api-ingesta"}), 200

@app.route('/api/v1/orders', methods=['POST'])
def create_order():
    """
    Crear un nuevo pedido
    
    Request body:
    {
        "orderId": "ORD-2026-00001",
        "customerId": "CLIENTE-001",
        "items": [{"sku": "PROD-001", "quantity": 2}],
        "sla": "high|normal"
    }
    """
    with tracer.start_as_current_span("create_order") as span:
        try:
            order_data = request.json
            
            # Validar campos requeridos
            required_fields = ['orderId', 'customerId', 'items']
            for field in required_fields:
                if field not in order_data:
                    logger.warning(f"Missing required field: {field}")
                    return jsonify({
                        "type": "https://api.rutaexpress.com/errors/validation-failed",
                        "title": "Validation Failed",
                        "status": 400,
                        "detail": f"Missing required field: {field}",
                        "instance": "/api/v1/orders"
                    }), 400
            
            # Generar tracking ID
            tracking_id = f"TRK-{uuid.uuid4().hex[:12].upper()}"
            
            # Agregar atributos al span
            span.set_attribute("order.id", order_data['orderId'])
            span.set_attribute("order.customerId", order_data['customerId'])
            span.set_attribute("order.sla", order_data.get('sla', 'normal'))
            span.set_attribute("order.trackingId", tracking_id)
            
            # Log estructurado
            logger.info(
                "Order received",
                extra={
                    "orderId": order_data['orderId'],
                    "customerId": order_data['customerId'],
                    "trackingId": tracking_id,
                    "sla": order_data.get('sla', 'normal'),
                    "itemCount": len(order_data['items'])
                }
            )
            
            # MOCK: En producción aquí iría:
            # 1. Validación de SKU con catálogo
            # 2. Validación de dirección
            # 3. Verificación de disponibilidad
            # 4. Envío a siguiente microservicio (deduplicador)
            
            logger.info(f"Order validated successfully: {order_data['orderId']}")
            
            # Respuesta exitosa
            response = {
                "trackingId": tracking_id,
                "orderId": order_data['orderId'],
                "status": "RECEIVED",
                "message": "Order received and queued for processing",
                "estimatedDelivery": "2026-11-22T14:00:00Z"
            }
            
            return jsonify(response), 201
            
        except Exception as e:
            logger.error(f"Error processing order: {str(e)}", exc_info=True)
            span.set_status(trace.Status(trace.StatusCode.ERROR, str(e)))
            
            return jsonify({
                "type": "https://api.rutaexpress.com/errors/internal-error",
                "title": "Internal Server Error",
                "status": 500,
                "detail": "An unexpected error occurred while processing your order",
                "instance": "/api/v1/orders"
            }), 500

@app.route('/api/v1/orders/<order_id>', methods=['GET'])
def get_order_status(order_id):
    """
    Consultar estado de un pedido
    """
    with tracer.start_as_current_span("get_order_status") as span:
        span.set_attribute("order.id", order_id)
        
        logger.info(f"Querying order status: {order_id}")
        
        # MOCK: En producción consultaría Cosmos DB
        return jsonify({
            "orderId": order_id,
            "status": "IN_TRANSIT",
            "lastUpdate": "2026-11-21T14:30:00Z"
        }), 200

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    app.run(host='0.0.0.0', port=port, debug=False)
