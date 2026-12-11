"""
Common telemetry setup for all microservices
Configures OpenTelemetry with Azure Monitor exporter
"""

import os
from opentelemetry import trace
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from azure.monitor.opentelemetry.exporter import AzureMonitorTraceExporter
from opentelemetry.instrumentation.flask import FlaskInstrumentor
from opentelemetry.instrumentation.requests import RequestsInstrumentor
from opentelemetry.instrumentation.redis import RedisInstrumentor

def setup_telemetry(app, service_name):
    """Setup OpenTelemetry for Flask app"""
    # Configure provider
    trace.set_tracer_provider(TracerProvider())
    tracer = trace.get_tracer(service_name)
    
    # Azure Monitor exporter
    connection_string = os.environ.get('APPLICATIONINSIGHTS_CONNECTION_STRING')
    if connection_string:
        exporter = AzureMonitorTraceExporter(connection_string=connection_string)
        trace.get_tracer_provider().add_span_processor(
            BatchSpanProcessor(exporter)
        )
    
    # Auto-instrument Flask
    FlaskInstrumentor().instrument_app(app)
    
    # Auto-instrument dependencies
    RequestsInstrumentor().instrument()
    RedisInstrumentor().instrument()
    
    return tracer

def setup_telemetry_async(service_name):
    """Setup OpenTelemetry for async services"""
    trace.set_tracer_provider(TracerProvider())
    tracer = trace.get_tracer(service_name)
    
    connection_string = os.environ.get('APPLICATIONINSIGHTS_CONNECTION_STRING')
    if connection_string:
        exporter = AzureMonitorTraceExporter(connection_string=connection_string)
        trace.get_tracer_provider().add_span_processor(
            BatchSpanProcessor(exporter)
        )
    
    return tracer
