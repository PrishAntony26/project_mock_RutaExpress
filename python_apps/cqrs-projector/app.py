"""
CQRS Projector - Proyección de eventos a Cosmos DB
Consume eventos de Service Bus y actualiza la vista materializada
"""

import os
import logging
import json
import asyncio
from opentelemetry import trace
from azure.servicebus.aio import ServiceBusClient
from azure.cosmos.aio import CosmosClient
from common.telemetry import setup_telemetry_async

# Setup
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
tracer = trace.get_tracer(__name__)

class CQRSProjector:
    def __init__(self):
        self.sb_client = ServiceBusClient.from_connection_string(
            os.environ.get('SERVICEBUS_CONNECTION_STRING')
        )
        self.cosmos_client = CosmosClient(
            url=os.environ.get('COSMOSDB_ENDPOINT'),
            credential=os.environ.get('COSMOSDB_KEY')
        )
        self.running = True
    
    async def process_events(self):
        """Consume eventos del topic domain-events"""
        logger.info("Starting CQRS Projector")
        
        async with self.cosmos_client:
            database = self.cosmos_client.get_database_client(os.environ.get('COSMOSDB_DATABASE_NAME'))
            container = database.get_container_client('order-view')
            
            async with self.sb_client:
                receiver = self.sb_client.get_subscription_receiver(
                    topic_name='domain-events',
                    subscription_name='cqrs-projector-sub'
                )
                
                async with receiver:
                    while self.running:
                        with tracer.start_as_current_span("project_event") as span:
                            try:
                                messages = await receiver.receive_messages(max_message_count=10, max_wait_time=5)
                                
                                for message in messages:
                                    event_data = json.loads(str(message))
                                    
                                    order_id = event_data.get('orderId')
                                    event_type = event_data.get('eventType')
                                    
                                    span.set_attribute("order.id", order_id)
                                    span.set_attribute("event.type", event_type)
                                    
                                    logger.info(f"Projecting event '{event_type}' for order {order_id}")
                                    
                                    # Proyectar a Cosmos DB
                                    await self._project_to_cosmosdb(container, event_data)
                                    
                                    # Complete el mensaje
                                    await receiver.complete_message(message)
                            
                            except Exception as e:
                                logger.error(f"Error projecting events: {e}")
                                await asyncio.sleep(5)
    
    async def _project_to_cosmosdb(self, container, event_data):
        """Proyecta evento a la vista materializada"""
        order_id = event_data.get('orderId')
        customer_id = event_data.get('customerId', 'UNKNOWN')
        
        try:
            # Obtener documento existente
            order_view = await container.read_item(item=order_id, partition_key=customer_id)
        except:
            # Crear nuevo documento
            order_view = {
                'id': order_id,
                'orderId': order_id,
                'customerId': customer_id,
                'status': 'RECEIVED',
                'timeline': []
            }
        
        # Agregar evento al timeline
        timeline_entry = {
            'timestamp': event_data.get('timestamp'),
            'event': event_data.get('eventType'),
            'source': event_data.get('source', 'unknown'),
            'metadata': event_data.get('metadata', {})
        }
        
        order_view['timeline'].append(timeline_entry)
        order_view['status'] = event_data.get('newStatus', order_view['status'])
        
        # Upsert a Cosmos DB
        await container.upsert_item(order_view)
        
        logger.info(f"Projected event to Cosmos DB for order {order_id}")

async def main():
    projector = CQRSProjector()
    await projector.process_events()

if __name__ == '__main__':
    asyncio.run(main())
