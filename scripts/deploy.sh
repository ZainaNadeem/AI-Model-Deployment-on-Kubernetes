#!/usr/bin/env bash

# deploy.sh — builds, loads, deploys, and verifies the ml-inference service
# Usage: ./scripts/deploy.sh

set -euo pipefail
# set -e  -> exit immediately if any command fails
# set -u  -> exit if any variable is undefined
# set -o pipefail -> catch failures inside pipes (e.g. cmd1 | cmd2)

IMAGE_NAME="ml-inference"
IMAGE_TAG="latest"
FULL_IMAGE="${IMAGE_NAME}:${IMAGE_TAG}"
DEPLOYMENT_NAME="ml-inference"
NAMESPACE="default"
TIMEOUT="300s"

# Terminal colors for readable output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log()    { echo -e "${GREEN}==>${NC} $1"; }
warn()   { echo -e "${YELLOW}WARN:${NC} $1"; }
error()  { echo -e "${RED}ERROR:${NC} $1"; }


# Step 1 — Build Docker image
log "Step 1/5 — Building Docker image: ${FULL_IMAGE}"
docker build -t "${FULL_IMAGE}" .

if [ $? -ne 0 ]; then
  error "Docker build failed. Aborting."
  exit 1
fi
log "Image built successfully."


# Step 2 — Load image into minikube
# (In production this would be: docker push your-registry/ml-inference:tag)
log "Step 2/5 — Loading image into minikube..."
minikube image load "${FULL_IMAGE}"
log "Image loaded into minikube."


# Step 3 — Trigger rolling deployment
log "Step 3/5 — Triggering rolling deployment..."

# Force Kubernetes to pull the updated image by patching the deployment
# with a timestamp annotation — even if the tag hasn't changed
kubectl patch deployment "${DEPLOYMENT_NAME}" \
  --namespace="${NAMESPACE}" \
  --patch "{\"spec\":{\"template\":{\"metadata\":{\"annotations\":{\"kubectl.kubernetes.io/restartedAt\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"}}}}}"

log "Rolling deployment triggered."


# Step 4 — Wait for rollout to complete
log "Step 4/5 — Waiting for rollout to complete (timeout: ${TIMEOUT})..."
kubectl rollout status deployment/"${DEPLOYMENT_NAME}" \
  --namespace="${NAMESPACE}" \
  --timeout="${TIMEOUT}"

if [ $? -ne 0 ]; then
  error "Rollout timed out. Rolling back..."
  kubectl rollout undo deployment/"${DEPLOYMENT_NAME}" --namespace="${NAMESPACE}"
  error "Rolled back to previous version."
  exit 1
fi


# Step 5 — Verify all pods are healthy
log "Step 5/5 — Verifying deployment health..."

READY=$(kubectl get deployment "${DEPLOYMENT_NAME}" \
  --namespace="${NAMESPACE}" \
  -o jsonpath='{.status.readyReplicas}')

DESIRED=$(kubectl get deployment "${DEPLOYMENT_NAME}" \
  --namespace="${NAMESPACE}" \
  -o jsonpath='{.spec.replicas}')

if [ "${READY}" -eq "${DESIRED}" ]; then
  log "Deployment successful! ${READY}/${DESIRED} pods ready."
  echo ""
  kubectl get pods --namespace="${NAMESPACE}" -l app=ml-inference
  echo ""
  log "Service is live. Run 'minikube service ml-inference-svc --url' to get the endpoint."
else
  error "Only ${READY}/${DESIRED} pods ready. Rolling back..."
  kubectl rollout undo deployment/"${DEPLOYMENT_NAME}" --namespace="${NAMESPACE}"
  exit 1
fi