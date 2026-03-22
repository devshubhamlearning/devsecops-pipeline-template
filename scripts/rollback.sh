#!/bin/bash
set -euo pipefail

ENVIRONMENT=$1

if [[ -z "$ENVIRONMENT" ]]; then
  echo "Usage: ./rollback.sh <environment>"
  exit 1
fi

NAMESPACE="$APP_NAME-$ENVIRONMENT"
RELEASE_NAME="$APP_NAME-$ENVIRONMENT"

echo "========================================="
echo " ROLLBACK TRIGGERED"
echo " Environment : $ENVIRONMENT"
echo " Release     : $RELEASE_NAME"
echo "========================================="

# Show current history
echo ""
echo "--- Release history ---"
helm history "$RELEASE_NAME" --namespace "$NAMESPACE" --max 5

# Roll back to previous release
echo ""
echo "--- Rolling back ---"
helm rollback "$RELEASE_NAME" 0 \
  --namespace "$NAMESPACE" \
  --wait \
  --timeout 5m

echo ""
echo "--- Verifying rollback ---"
kubectl rollout status deployment/"$RELEASE_NAME" \
  --namespace "$NAMESPACE" \
  --timeout=5m

CURRENT_IMAGE=$(kubectl get deployment "$RELEASE_NAME" \
  --namespace "$NAMESPACE" \
  -o jsonpath='{.spec.template.spec.containers[0].image}')

echo ""
echo "Rollback complete!"
echo "Now running image: $CURRENT_IMAGE"
