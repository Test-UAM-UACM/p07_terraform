#!/bin/bash
set -euo pipefail

# Espera opcional para la demostracion de rollback por alarma
SLEEP_SECONDS="$(cat /opt/mi-app/scripts/VALIDATE_SLEEP 2>/dev/null || echo 0)"

if [ "$SLEEP_SECONDS" -gt 0 ]; then
  echo "validate_service: esperando ${SLEEP_SECONDS}s para dar tiempo a las alarmas"
  sleep "$SLEEP_SECONDS"
fi

# Validar que la aplicacion responde correctamente a traves de nginx

for i in $(seq 1 12); do

  if curl -fsS --max-time 3 http://127.0.0.1:3000/api/health >/dev/null; then
    echo "validate_service: OK"
    exit 0
  fi

  echo "validate_service: intento $i de 12"

  sleep 5

done

echo "validate_service: la aplicacion no respondio 200 en /api/health"

exit 1
