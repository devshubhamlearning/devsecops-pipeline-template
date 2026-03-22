#!/bin/bash
set -euo pipefail

ENVIRONMENT=$1
IMAGE_TAG=$2

if [[ -z "$ENVIRONMENT" || -z "$IMAGE_TAG" ]]; then
  echo "Usage: ./deploy.sh <environment> <image-tag>"
  exit 1
fi

NAMESPACE="$APP_NAME-$ENVIRONMENT"
RELEASE_NAME="$APP_NAME-$ENVIRONMENT"
CHART_PATH="./helm/app-chart"
VALUES_FILE="./helm/app-chart/values-$ENVIRONMENT.yaml"

echo "========================================="
echo " Deploying $APP_NAME to $ENVIRONMENT"
echo " Image tag : $IMAGE_TAG"
echo " Namespace : $NAMESPACE"
echo "========================================="

# Ensure namespace exists
kubectl get namespace "$NAMESPACE" 2>/dev/null || \
  kubectl create namespace "$NAMESPACE"

# Run Helm diff to preview changes (requires helm-diff plugin)
echo ""
echo "--- Previewing changes ---"
helm diff upgrade "$RELEASE_NAME" "$CHART_PATH" \
  --namespace "$NAMESPACE" \
  --values "$VALUES_FILE" \
  --set image.tag="$IMAGE_TAG" \
  --set image.repository="$ECR_REGISTRY/$APP_NAME" || true

# Deploy with Helm
echo ""
echo "--- Deploying ---"
helm upgrade --install "$RELEASE_NAME" "$CHART_PATH" \
  --namespace "$NAMESPACE" \
  --values "$VALUES_FILE" \
  --set image.tag="$IMAGE_TAG" \
  --set image.repository="$ECR_REGISTRY/$APP_NAME" \
  --set deploymentTimestamp="$(date -u +%s)" \
  --atomic \
  --timeout 5m \
  --cleanup-on-fail \
  --history-max 5

echo ""
echo "--- Verifying rollout ---"
kubectl rollout status deployment/"$RELEASE_NAME" \
  --namespace "$NAMESPACE" \
  --timeout=5m

echo ""
echo "Deployment to $ENVIRONMENT complete!"
echo "Image: $ECR_REGISTRY/$APP_NAME:$IMAGE_TAG"
