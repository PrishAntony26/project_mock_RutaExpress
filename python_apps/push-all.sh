#!/bin/bash
# Script para pushear todas las imágenes al ACR
# Uso: ./push-all.sh <ACR_NAME>

set -e

if [ -z "$1" ]; then
    echo "Error: ACR name required"
    echo "Usage: ./push-all.sh <ACR_NAME>"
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
echo "Pushing all images to ACR"
echo "ACR: $ACR_LOGIN_SERVER"
echo "=================================="
echo ""

# Verificar login
echo "Verifying ACR login..."
az acr login --name $ACR_NAME

for SERVICE in "${SERVICES[@]}"; do
    echo ">>> Pushing $SERVICE..."
    
    docker push "${ACR_LOGIN_SERVER}/${SERVICE}:latest"
    docker push "${ACR_LOGIN_SERVER}/${SERVICE}:v1.0.0"
    
    echo "    ✓ Pushed: ${ACR_LOGIN_SERVER}/${SERVICE}"
    echo ""
done

echo "=================================="
echo "All images pushed successfully!"
echo "=================================="
echo ""
echo "Verify images in ACR:"
echo "  az acr repository list --name $ACR_NAME --output table"
