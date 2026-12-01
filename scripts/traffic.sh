#!/usr/bin/env bash
# Genera trafico real contra Bookinfo para poblar el grafo de Kiali y las metricas de Istio.
# Uso: bash scripts/traffic.sh [HOST] [PETICIONES]
set -euo pipefail

HOST="${1:-$(kubectl -n istio-system get svc istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')}"
REQUESTS="${2:-350}"
URL="http://${HOST}/productpage"

echo "Generando ${REQUESTS} peticiones contra ${URL}"
for i in $(seq 1 "$REQUESTS"); do
  curl -s -o /dev/null "$URL" || true
  if (( i % 50 == 0 )); then
    echo "enviadas ${i}"
  fi
  sleep 0.1
done
echo
echo "Trafico finalizado. Revisa Kiali > Graph y CloudWatch > Container Insights."
