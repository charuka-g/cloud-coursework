#!/bin/bash
# ============================================================
# deploy-azure.sh
# Full Azure deployment script for TechSalary platform
# Run this from your local terminal where you are logged into Azure
# ============================================================

set -e

# ── CONFIGURATION ────────────────────────────────────────────
RESOURCE_GROUP="cloud-coursework"
LOCATION="uksouth"
ACR_NAME="techsalaryacr"           # must be globally unique — change if taken
AKS_CLUSTER="techsalary-aks"
NODE_COUNT=1
NODE_SIZE="Standard_B2s"           # 2 vCPU, 4GB RAM — cheapest that fits
# ─────────────────────────────────────────────────────────────

echo "========================================"
echo "  TechSalary Platform - Azure Deploy"
echo "========================================"

# Step 1: Login (skip if already logged in)
echo ""
echo "Step 1: Checking Azure login..."
az account show > /dev/null 2>&1 || az login

# Step 2: Create ACR
echo ""
echo "Step 2: Creating Azure Container Registry: $ACR_NAME"
az acr create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$ACR_NAME" \
  --sku Basic \
  --admin-enabled true

ACR_LOGIN_SERVER=$(az acr show --name "$ACR_NAME" --query loginServer -o tsv)
echo "  ACR login server: $ACR_LOGIN_SERVER"

# Step 3: Build and push all Docker images
echo ""
echo "Step 3: Building and pushing Docker images to ACR..."
az acr login --name "$ACR_NAME"

SERVICES=(
  "frontend-service"
  "bff-service"
  "identity-service"
  "salary-submission-service"
  "vote-service"
  "search-service"
  "stats-service"
)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for SERVICE in "${SERVICES[@]}"; do
  echo "  Building $SERVICE..."
  docker build -t "$ACR_LOGIN_SERVER/$SERVICE:latest" "$SCRIPT_DIR/services/$SERVICE/"
  echo "  Pushing $SERVICE..."
  docker push "$ACR_LOGIN_SERVER/$SERVICE:latest"
done
echo "  All images pushed."

# Step 4: Update k8s manifests with real ACR name
echo ""
echo "Step 4: Patching Kubernetes manifests with ACR name..."
sed -i "s|REPLACE_WITH_ACR_NAME.azurecr.io|$ACR_LOGIN_SERVER|g" "$SCRIPT_DIR/k8s/04-app-deployments.yaml"
echo "  Manifests patched."

# Step 5: Create AKS cluster
echo ""
echo "Step 5: Creating AKS single-node cluster: $AKS_CLUSTER"
echo "  This takes ~5 minutes..."
az aks create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$AKS_CLUSTER" \
  --node-count "$NODE_COUNT" \
  --node-vm-size "$NODE_SIZE" \
  --attach-acr "$ACR_NAME" \
  --generate-ssh-keys \
  --enable-cluster-autoscaler=false

# Step 6: Get credentials
echo ""
echo "Step 6: Fetching AKS credentials..."
az aks get-credentials \
  --resource-group "$RESOURCE_GROUP" \
  --name "$AKS_CLUSTER" \
  --overwrite-existing

echo "  kubectl context set to: $AKS_CLUSTER"

# Step 7: Install nginx ingress controller
echo ""
echo "Step 7: Installing nginx ingress controller..."
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.10.1/deploy/static/provider/cloud/deploy.yaml
echo "  Waiting 60s for ingress controller to be ready..."
sleep 60
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=120s

# Step 8: Apply manifests in order
echo ""
echo "Step 8: Applying Kubernetes manifests..."
kubectl apply -f "$SCRIPT_DIR/k8s/00-namespaces.yaml"
kubectl apply -f "$SCRIPT_DIR/k8s/01-secrets.yaml"
kubectl apply -f "$SCRIPT_DIR/k8s/02-configmap.yaml"
kubectl apply -f "$SCRIPT_DIR/k8s/03-postgres.yaml"

echo "  Waiting 30s for PostgreSQL to start..."
sleep 30
kubectl wait --namespace data \
  --for=condition=ready pod \
  --selector=app=postgres \
  --timeout=120s

# Step 9: Initialize database schema
echo ""
echo "Step 9: Initializing PostgreSQL schema..."
POSTGRES_POD=$(kubectl get pod -n data -l app=postgres -o jsonpath='{.items[0].metadata.name}')
kubectl cp "$SCRIPT_DIR/db/init.sql" "data/$POSTGRES_POD:/tmp/init.sql"
kubectl exec -n data "$POSTGRES_POD" -- \
  psql -U techsalary -d techsalary -f /tmp/init.sql
echo "  Schema initialized."

# Step 10: Deploy app services
echo ""
echo "Step 10: Deploying application services..."
kubectl apply -f "$SCRIPT_DIR/k8s/04-app-deployments.yaml"
kubectl apply -f "$SCRIPT_DIR/k8s/05-ingress.yaml"

echo "  Waiting 60s for pods to start..."
sleep 60
kubectl get pods -n app
kubectl get pods -n data

# Step 11: Get external IP
echo ""
echo "Step 11: Getting external IP address..."
echo "  (May take 2-3 minutes for LoadBalancer IP to be assigned)"
for i in {1..18}; do
  EXTERNAL_IP=$(kubectl get svc -n ingress-nginx ingress-nginx-controller \
    -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
  if [ -n "$EXTERNAL_IP" ]; then
    break
  fi
  echo "  Waiting for IP... ($i/18)"
  sleep 10
done

echo ""
echo "========================================"
echo "  DEPLOYMENT COMPLETE!"
echo "========================================"
echo ""
echo "  Frontend:  http://$EXTERNAL_IP"
echo "  API:       http://$EXTERNAL_IP/api"
echo ""
echo "  ACR:       $ACR_LOGIN_SERVER"
echo "  AKS:       $AKS_CLUSTER"
echo ""
echo "  Run ./test-workflow.sh to verify end-to-end workflow"
echo "========================================"
