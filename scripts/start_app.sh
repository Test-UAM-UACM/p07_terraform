#!/bin/bash
set -euo pipefail

# Obtener la version exacta de la imagen desde el bundle
APP_VERSION="$(cat /opt/mi-app/scripts/VERSION 2>/dev/null || echo latest)"
export APP_VERSION

echo "Version de la aplicacion: $APP_VERSION"

cd /opt/mi-app

echo "=== Obteniendo región de AWS ==="

if [ -z "${AWS_REGION:-}" ]; then

  IMDS_TOKEN=$(curl -fsS \
    --connect-timeout 3 \
    --max-time 5 \
    -X PUT \
    "http://169.254.169.254/latest/api/token" \
    -H "X-aws-ec2-metadata-token-ttl-seconds: 60")

  AWS_REGION=$(curl -fsS \
    --max-time 5 \
    -H "X-aws-ec2-metadata-token: $IMDS_TOKEN" \
    http://169.254.169.254/latest/dynamic/instance-identity/document |
    grep -oP '"region"\s*:\s*"\K[^"]+')

fi

export AWS_REGION

echo "Región: $AWS_REGION"

# Obtener el registro ECR

if [ -z "${ECR_REGISTRY:-}" ]; then

  AWS_ACCOUNT_ID=$(aws sts get-caller-identity \
    --query "Account" \
    --output text)

  ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

fi

export ECR_REGISTRY

echo "Registro ECR: $ECR_REGISTRY"

# Autenticación con ECR

echo "=== Autenticando con ECR ==="

aws ecr get-login-password --region "$AWS_REGION" | \
  docker login \
    --username AWS \
    --password-stdin \
    "$ECR_REGISTRY"

# Descargar imágenes

echo "=== Descargando imágenes ==="

docker compose -f docker-compose.yml pull

# Reiniciar aplicación

echo "=== Iniciando contenedores ==="

docker compose -f docker-compose.yml down --remove-orphans
docker compose -f docker-compose.yml up -d

# Verificar funcionamiento

echo "=== Verificando estado de la aplicación ==="

for i in $(seq 1 30); do

  if curl -fsS --max-time 3 \
    http://127.0.0.1/api/health > /dev/null; then

    echo "Aplicación funcionando correctamente."

    docker image prune -f

    exit 0

  fi

  echo "Esperando aplicación... intento $i de 30"

  sleep 5

done

echo "ERROR: La aplicación no respondió correctamente."

docker compose -f docker-compose.yml ps
docker compose -f docker-compose.yml logs --tail=50

exit 1
