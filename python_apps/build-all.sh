#!/bin/bash
# Script para construir todas las imágenes Docker
# Uso: ./build-all.sh <ACR_NAME>

set -e

if [ -z "$1" ]; then
    echo "Error: ACR name required"
    echo "Usage: ./build-all.sh <ACR_NAME>"
    exit 1
fi

ACR_NAME=$1
ACR_LOGIN_SERVER="${ACR_NAME}.azurecr.io"

# Lista de microservicios
SERVICES=(
    "api-ingesta"
    "deduplicador"
    "clasificador-sla"
    "wms-adapter"
    "saga-orchestrator"
    "cqrs-projector"
    "api-estado"
    "s3-worker"
)

echo "=================================="
echo "Building all microservices"
echo "ACR: $ACR_LOGIN_SERVER"
echo "=================================="
echo ""

for SERVICE in "${SERVICES[@]}"; do
    echo ">>> Building $SERVICE..."
    
    # Crear Dockerfile si no existe (usando template)
    if [ ! -f "$SERVICE/Dockerfile" ]; then
        echo "    Creating Dockerfile from template..."
        sed "s/{SERVICE_NAME}/$SERVICE/g" Dockerfile.template > "$SERVICE/Dockerfile"
    fi
    
    # Build
    docker build \
        -t "${ACR_LOGIN_SERVER}/${SERVICE}:latest" \
        -t "${ACR_LOGIN_SERVER}/${SERVICE}:v1.0.0" \
        -f "$SERVICE/Dockerfile" \
        .
    
    echo "    ✓ Built: ${ACR_LOGIN_SERVER}/${SERVICE}:latest"
    echo ""
done

echo "=================================="
echo "All images built successfully!"
echo "=================================="
echo ""
echo "Next steps:"
echo "  1. Login to ACR: az acr login --name $ACR_NAME"
echo "  2. Push images: ./push-all.sh $ACR_NAME"
