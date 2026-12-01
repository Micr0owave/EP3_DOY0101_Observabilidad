#!/usr/bin/env bash
# Despliegue completo de la EP3 DOY0101: EKS + Istio + Kiali + Prometheus + CloudWatch.
# Requisitos: awscli v2, eksctl, kubectl, istioctl 1.32.x, curl.
set -euo pipefail

CLUSTER="ep3-observabilidad"
REGION="us-east-1"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> 1. Creando clúster EKS con eksctl (roles existentes del Learner Lab)"
eksctl create cluster -f "$REPO_DIR/k8s/cluster.yaml"
aws eks update-kubeconfig --name "$CLUSTER" --region "$REGION"

echo "==> 2. Verificando nodos"
kubectl get nodes -o wide

echo "==> 3. Instalando Istio (perfil demo: ingress gateway + telemetría)"
istioctl install --set profile=demo -y
kubectl -n istio-system get pods

echo "==> 4. Namespace bookinfo con inyección de sidecars"
kubectl create namespace bookinfo --dry-run=client -o yaml | kubectl apply -f -
kubectl label namespace bookinfo istio-injection=enabled --overwrite

echo "==> 5. Desplegando microservicios Bookinfo"
kubectl apply -f "$REPO_DIR/k8s/istio/bookinfo.yaml" -n bookinfo
kubectl apply -f "$REPO_DIR/k8s/istio/bookinfo-gateway.yaml" -n bookinfo
kubectl apply -f "$REPO_DIR/k8s/istio/destination-rule-all.yaml" -n bookinfo
kubectl -n bookinfo rollout status deployment/productpage-v1 --timeout=180s

echo "==> 6. Instalando Prometheus y Kiali"
kubectl apply -f "$REPO_DIR/k8s/istio/prometheus.yaml"
kubectl apply -f "$REPO_DIR/k8s/istio/kiali.yaml"
kubectl -n istio-system rollout status deployment/kiali --timeout=180s
kubectl -n istio-system rollout status deployment/prometheus --timeout=180s

echo "==> 7. Exponiendo Kiali y Prometheus con Service tipo LoadBalancer"
kubectl patch svc kiali -n istio-system -p '{"spec":{"type":"LoadBalancer"}}'
kubectl patch svc prometheus -n istio-system -p '{"spec":{"type":"LoadBalancer"}}'

echo "==> 8. Agente de CloudWatch (Container Insights)"
if [[ -z "${AWS_ACCESS_KEY_ID:-}" || -z "${AWS_SECRET_ACCESS_KEY:-}" || -z "${AWS_SESSION_TOKEN:-}" ]]; then
  echo "AVISO: exporta AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY y AWS_SESSION_TOKEN del Learner Lab."
  echo "       El agente de CloudWatch quedará sin desplegar."
else
  kubectl apply -f "$REPO_DIR/k8s/cloudwatch/namespace.yaml"
  kubectl apply -f "$REPO_DIR/k8s/cloudwatch/rbac.yaml"
  kubectl apply -f "$REPO_DIR/k8s/cloudwatch/rbac-leader.yaml"
  kubectl apply -f "$REPO_DIR/k8s/cloudwatch/configmap.yaml"
  kubectl -n amazon-cloudwatch create secret generic lab-aws-credentials \
    --from-literal=AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
    --from-literal=AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
    --from-literal=AWS_SESSION_TOKEN="$AWS_SESSION_TOKEN" \
    --dry-run=client -o yaml | kubectl apply -f -
  kubectl apply -f "$REPO_DIR/k8s/cloudwatch/daemonset.yaml"
  kubectl -n amazon-cloudwatch rollout status ds/cloudwatch-agent --timeout=180s
fi

echo "==> 9. Endpoints públicos"
kubectl -n istio-system get svc istio-ingressgateway kiali prometheus

echo "==> Listo. Genera tráfico con scripts/traffic.sh y abre Kiali en el puerto 20001."
