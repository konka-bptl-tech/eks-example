#!/bin/bash

set -e

# ==============================
# VARIABLES
# ==============================
CLUSTER_NAME="demo"
REGION="ap-south-1"

NAMESPACE="kube-system"
SA_NAME="ebs-csi-controller-sa"
ROLE_NAME="EBS_CSI_Role"

POLICY_ARN="arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"

# ==============================
# PREREQUISITES CHECK
# ==============================
command -v aws >/dev/null || { echo "❌ aws cli not installed"; exit 1; }
command -v eksctl >/dev/null || { echo "❌ eksctl not installed"; exit 1; }
command -v kubectl >/dev/null || { echo "❌ kubectl not installed"; exit 1; }

echo "✅ All prerequisites found"

# ==============================
# VERIFY CLUSTER ACCESS
# ==============================
kubectl get ns >/dev/null
echo "✅ Kubernetes cluster reachable"

# ==============================
# ASSOCIATE OIDC PROVIDER (IF MISSING)
# ==============================
echo "🔍 Checking OIDC provider..."

OIDC_ISSUER=$(aws eks describe-cluster \
  --name "$CLUSTER_NAME" \
  --region "$REGION" \
  --query "cluster.identity.oidc.issuer" \
  --output text)

if [ "$OIDC_ISSUER" == "None" ] || [ -z "$OIDC_ISSUER" ]; then
  echo "❌ OIDC provider not found (unexpected)"
  exit 1
fi

eksctl utils associate-iam-oidc-provider \
  --cluster "$CLUSTER_NAME" \
  --region "$REGION" \
  --approve

echo "✅ OIDC provider associated"

# ==============================
# CREATE IAM ROLE + SERVICE ACCOUNT (IRSA)
# ==============================
echo "🚀 Creating IAM role and ServiceAccount for EBS CSI Driver (IRSA)"

eksctl create iamserviceaccount \
  --cluster "$CLUSTER_NAME" \
  --region "$REGION" \
  --namespace "$NAMESPACE" \
  --name "$SA_NAME" \
  --role-name "$ROLE_NAME" \
  --attach-policy-arn "$POLICY_ARN" \
  --approve \
  --override-existing-serviceaccounts

echo "✅ IAM Role and ServiceAccount created"

# ==============================
# INSTALL EBS CSI DRIVER
# ==============================
echo "📦 Installing AWS EBS CSI Driver"

kubectl apply -k \
  "github.com/kubernetes-sigs/aws-ebs-csi-driver/deploy/kubernetes/overlays/stable/?ref=release-1.54"

echo "✅ EBS CSI Driver installed successfully"

# ==============================
# VERIFY
# ==============================
echo "🔍 Verifying installation..."

kubectl get pods -n kube-system | grep ebs-csi || true
kubectl get sa "$SA_NAME" -n "$NAMESPACE" -o yaml | grep eks.amazonaws.com/role-arn || true

echo "🎉 EBS CSI Driver with IRSA setup completed"
