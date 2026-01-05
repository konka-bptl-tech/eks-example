#!/bin/bash

set -e

# ==============================
# VARIABLES
# ==============================
CLUSTER_NAME="demo"
REGION="ap-south-1"

# ==============================
# PREREQUISITES CHECK
# ==============================
command -v eksctl >/dev/null || { echo "❌ eksctl not installed"; exit 1; }
command -v aws >/dev/null || { echo "❌ aws cli not installed"; exit 1; }

echo "⚠️ You are about to DELETE the EKS cluster:"
echo "Cluster: $CLUSTER_NAME"
echo "Region : $REGION"
echo ""

read -p "Are you sure? (yes/no): " CONFIRM

if [[ "$CONFIRM" != "yes" ]]; then
  echo "❌ Aborted"
  exit 0
fi

# ==============================
# DELETE CLUSTER
# ==============================
echo "🚀 Deleting EKS cluster..."

eksctl delete cluster \
  --name "$CLUSTER_NAME" \
  --region "$REGION"

echo "✅ EKS cluster deleted successfully"
