#!/usr/bin/env bash
# Genera tráfico real contra Bookinfo para poblar el grafo de Kiali y las métricas de Istio.
set -euo pipefail

HOST="${1:-$(kubectl -n istio-system get svc istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')}"
URL="http://${HOST}/productpage"

echo "Generando tráfico contra $URL"
for i in $(seq 1 "${2:-200}"); do
  curl -s -o /dev/null -w "%{http_code} " "$URL" || true
  sleep 0.2
done
echo
echo "Tráfico finalizado. Revisa Kiali > Graph y CloudWatch > Container Insights."
