#!/usr/bin/env bash
# Limpieza de recursos para evitar cobros en el AWS Academy Learner Lab.
set -euo pipefail

CLUSTER="ep3-observabilidad"
REGION="us-east-1"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> Eliminando cargas de trabajo"
kubectl delete namespace bookinfo --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/istio/kiali.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/istio/prometheus.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/daemonset.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/rbac.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/configmap.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/namespace.yaml" --ignore-not-found
istioctl uninstall --purge -y || true

echo "==> Eliminando clúster EKS (nodos, VPC y balanceadores asociados)"
eksctl delete cluster -f "$REPO_DIR/k8s/cluster.yaml" --disable-eviction --force

echo "==> Recursos restantes (debe quedar vacío)"
aws eks list-clusters --region "$REGION"
aws elbv2 describe-load-balancers --region "$REGION" --query 'LoadBalancers[].LoadBalancerName' --output text
