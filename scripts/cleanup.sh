#!/usr/bin/env bash
# Limpieza completa de la EP3 para evitar cobros en el AWS Academy Learner Lab.
# Uso: AWS_PROFILE=lab bash scripts/cleanup.sh
set -euo pipefail

CLUSTER="ep3-observabilidad"
REGION="us-east-1"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> 1. Eliminando cargas de trabajo y observabilidad de la malla"
kubectl delete namespace bookinfo --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/istio/kiali.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/istio/prometheus.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/daemonset.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/rbac-leader.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/rbac.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/configmap.yaml" --ignore-not-found
kubectl delete -f "$REPO_DIR/k8s/cloudwatch/namespace.yaml" --ignore-not-found
istioctl uninstall --purge -y || true

echo "==> 2. Eliminando el cluster EKS (nodos, VPC y balanceadores asociados)"
# eksctl tambien limpia los ELB creados por Services de tipo LoadBalancer.
eksctl delete cluster -f "$REPO_DIR/k8s/cluster.yaml" --force

echo "==> 3. Eliminando los grupos de logs de Container Insights"
aws logs delete-log-group \
  --log-group-name "/aws/containerinsights/${CLUSTER}/application" --region "$REGION" 2>/dev/null || true
aws logs delete-log-group \
  --log-group-name "/aws/containerinsights/${CLUSTER}/performance" --region "$REGION" 2>/dev/null || true

echo "==> 4. Verificacion final (todo debe quedar vacio)"
echo "--- Clusters EKS ---"
aws eks list-clusters --region "$REGION" --query 'clusters' --output text
echo "--- Balanceadores ---"
aws elbv2 describe-load-balancers --region "$REGION" --query 'LoadBalancers[].LoadBalancerName' --output text
echo "--- Stacks CloudFormation de eksctl ---"
aws cloudformation list-stacks --region "$REGION" \
  --query "StackSummaries[?starts_with(StackName,'eksctl-${CLUSTER}') && StackStatus!='DELETE_COMPLETE'].StackName" \
  --output text
echo "--- Grupos de logs del proyecto ---"
aws logs describe-log-groups --region "$REGION" \
  --log-group-name-prefix "/aws/containerinsights/${CLUSTER}" \
  --query 'logGroups[].logGroupName' --output text
