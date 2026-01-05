#!/bin/bash

set -e

# ==============================
# VARIABLES
# ==============================
CLUSTER_NAME="demo"
REGION="ap-south-1"
K8S_VERSION="1.34"

# ==============================
# PREREQUISITES CHECK
# ==============================
command -v aws >/dev/null 2>&1 || { echo "❌ aws cli not installed"; exit 1; }
command -v eksctl >/dev/null 2>&1 || { echo "❌ eksctl not installed"; exit 1; }

echo "🚀 Creating EKS cluster WITHOUT node group"
echo "Cluster Name : $CLUSTER_NAME"
echo "Region       : $REGION"

# ==============================
# CREATE EKS CLUSTER (NO NODES)
# ==============================
eksctl create cluster \
  --name "$CLUSTER_NAME" \
  --region "$REGION" \
  --version "$K8S_VERSION" \
  --without-nodegroup

# ==============================
# ASSOCIATE OIDC PROVIDER
# ==============================
echo "🔗 Associating IAM OIDC provider (IRSA support)"

eksctl utils associate-iam-oidc-provider \
  --cluster "$CLUSTER_NAME" \
  --region "$REGION" \
  --approve

# ==============================
# UPDATE KUBECONFIG
# ==============================
aws eks update-kubeconfig \
  --name "$CLUSTER_NAME" \
  --region "$REGION"

# ==============================
# VERIFY
# ==============================
echo "✅ EKS cluster created successfully"
echo "✅ OIDC provider associated"
echo "ℹ️ No node groups attached"

kubectl get nodes || true
