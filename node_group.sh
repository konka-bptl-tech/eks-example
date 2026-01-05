#!/bin/bash
set -e

# ==============================
# VARIABLES
# ==============================
CLUSTER_NAME="demo"
NODEGROUP_NAME="managed-ng-1"
REGION="ap-south-1"

INSTANCE_TYPE="t3a.medium"
DESIRED_NODES=2
MIN_NODES=1
MAX_NODES=6
VOLUME_SIZE=20

SSH_KEY_NAME="siva"

NODEPORT_FROM=30000
NODEPORT_TO=32767
PROTOCOL="tcp"
CIDR="0.0.0.0/0"

# ==============================
# PREREQUISITES
# ==============================
command -v eksctl >/dev/null || { echo "❌ eksctl not installed"; exit 1; }
command -v aws >/dev/null || { echo "❌ aws cli not installed"; exit 1; }

echo "🚀 Creating Managed Node Group"
echo "Cluster     : $CLUSTER_NAME"
echo "Node Group  : $NODEGROUP_NAME"

# ==============================
# CREATE NODE GROUP
# ==============================
eksctl create nodegroup \
  --cluster "$CLUSTER_NAME" \
  --region "$REGION" \
  --name "$NODEGROUP_NAME" \
  --node-type "$INSTANCE_TYPE" \
  --nodes "$DESIRED_NODES" \
  --nodes-min "$MIN_NODES" \
  --nodes-max "$MAX_NODES" \
  --node-volume-size "$VOLUME_SIZE" \
  --managed \
  --ssh-access \
  --ssh-public-key "$SSH_KEY_NAME"

echo "✅ Node Group created"

# ==============================
# GET NODE SECURITY GROUP
# ==============================
echo "🔍 Fetching Node Security Group..."

NODE_SG_ID=$(aws ec2 describe-security-groups \
  --region "$REGION" \
  --filters \
    "Name=tag:aws:eks:cluster-name,Values=$CLUSTER_NAME" \
    "Name=tag:eksctl.nodegroup-name,Values=$NODEGROUP_NAME" \
  --query "SecurityGroups[0].GroupId" \
  --output text)

if [[ "$NODE_SG_ID" == "None" ]]; then
  echo "❌ Failed to detect Node Security Group"
  exit 1
fi

echo "✅ Node Security Group: $NODE_SG_ID"

# ==============================
# ADD NODEPORT RULE
# ==============================
echo "🚀 Adding NodePort range $NODEPORT_FROM-$NODEPORT_TO"

aws ec2 authorize-security-group-ingress \
  --region "$REGION" \
  --group-id "$NODE_SG_ID" \
  --ip-permissions "[
    {
      \"IpProtocol\": \"$PROTOCOL\",
      \"FromPort\": $NODEPORT_FROM,
      \"ToPort\": $NODEPORT_TO,
      \"IpRanges\": [
        {
          \"CidrIp\": \"$CIDR\",
          \"Description\": \"Kubernetes NodePort range\"
        }
      ]
    }
  ]" || echo "⚠️ NodePort rule already exists, skipping"

echo "🎉 NodePort SG rule configured successfully"


# #!/bin/bash

# set -e

# # ==============================
# # VARIABLES
# # ==============================
# CLUSTER_NAME="demo"
# NODEGROUP_NAME="managed-ng-1"
# REGION="ap-south-1"

# INSTANCE_TYPE="t3a.medium"
# DESIRED_NODES=2
# MIN_NODES=1
# MAX_NODES=6
# VOLUME_SIZE=20  # in GB

# SSH_KEY_NAME="siva"   # optional (must exist in AWS)

# # ==============================
# # PREREQUISITES CHECK
# # ==============================
# command -v eksctl >/dev/null 2>&1 || { echo "❌ eksctl not installed"; exit 1; }

# echo "🚀 Creating Managed Node Group"
# echo "Cluster     : $CLUSTER_NAME"
# echo "Node Group  : $NODEGROUP_NAME"

# # ==============================
# # CREATE NODE GROUP
# # ==============================
# eksctl create nodegroup \
#   --cluster "$CLUSTER_NAME" \
#   --region "$REGION" \
#   --name "$NODEGROUP_NAME" \
#   --node-type "$INSTANCE_TYPE" \
#   --nodes "$DESIRED_NODES" \
#   --nodes-min "$MIN_NODES" \
#   --nodes-max "$MAX_NODES" \
#   --node-volume-size "$VOLUME_SIZE" \
#   --managed \
#   --ssh-access \
#   --ssh-public-key "$SSH_KEY_NAME"

# echo "✅ Managed Node Group created successfully"
