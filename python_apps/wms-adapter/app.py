"""
WMS Adapter - Pull controlado con WRR (Weighted Round Robin)
Consume mensajes de las colas con pesos 5-2-1 y envía al WMS
"""

import os
import logging
import json
import asyncio
from collections import deque
from opentelemetry import trace
from azure.servicebus.aio import ServiceBusClient
from azure.eventhub import EventData
from azure.eventhub.aio import EventHubProducerClient
from common.telemetry import setup_telemetry_async

# Setup
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
tracer = trace.get_tracer(__name__)

# Configuración WRR
QUEUE_WEIGHTS = {
    'orders-high': 5,
    'orders-normal': 2,
    'orders-low': 1
}

class WMSAdapter:
    def __init__(self):
        self.sb_client = ServiceBusClient.from_connection_string(
            os.environ.get('SERVICEBUS_CONNECTION_STRING')
        )
        self.schedule = self._build_wrr_schedule()
        self.running = True
    
    def _build_wrr_schedule(self):
        """Construye schedule WRR: [high, high, high, high, high, normal, normal, low]"""
        schedule = deque()
        for queue_name, weight in QUEUE_WEIGHTS.items():
            schedule.extend([queue_name] * weight)
        return schedule
    
    async def process_messages(self):
        """Pull messages con WRR"""
        logger.info("Starting WMS Adapter with WRR (5-2-1)")
        
        while self.running:
            # Rotar schedule
            queue_name = self.schedule[0]
            self.schedule.rotate(-1)
            
            with tracer.start_as_current_span(f"pull_from_{queue_name}") as span:
                span.set_attribute("servicebus.queue", queue_name)
                
                try:
                    async with self.sb_client:
                        receiver = self.sb_client.get_queue_receiver(queue_name)
                        async with receiver:
                            messages = await receiver.receive_messages(max_message_count=1, max_wait_time=5)
                            
                            for message in messages:
                                order_data = json.loads(str(message))
                                order_id = order_data.get('orderId')
                                
                                logger.info(f"Processing order {order_id} from {queue_name}")
                                
                                # MOCK: Llamada al WMS (en producción haría HTTP call)
                                await self._send_to_wms(order_data)
                                
                                # Complete el mensaje
                                await receiver.complete_message(message)
                                
                                logger.info(f"Order {order_id} processed successfully")
                
                except Exception as e:
                    logger.error(f"Error processing from {queue_name}: {e}")
                
                # Rate limiting: max 50 req/s
                await asyncio.sleep(1 / 50)
    
    async def _send_to_wms(self, order_data):
        """Simula envío al WMS"""
        with tracer.start_as_current_span("send_to_wms") as span:
            order_id = order_data.get('orderId')
            span.set_attribute("order.id", order_id)
            
            # MOCK: En producción haría:
            # response = await http_client.post('http://wms-api/orders', json=order_data)
            
            logger.info(f"Would send to WMS: {order_id}")
            
            # Simular respuesta exitosa y publicar evento
            await self._publish_picking_completed(order_id)
    
    async def _publish_picking_completed(self, order_id):
        """Publica evento PickingCompletado"""
        logger.info(f"Publishing PickingCompletado event for order {order_id}")
        
        # En producción publicaría a Service Bus Topic
        # event = {"eventType": "PickingCompletado", "orderId": order_id}
        # await topic_sender.send_messages(ServiceBusMessage(json.dumps(event)))

async def main():
    adapter = WMSAdapter()
    await adapter.process_messages()

if __name__ == '__main__':
    asyncio.run(main())
