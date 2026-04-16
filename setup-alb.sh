#!/bin/bash
# TechX Load Balancing Assignment - AWS Setup Guide
# This script automates the creation of 2 EC2 instances and an ALB

set -e

# ============================================================================
# CONFIGURATION
# ============================================================================
REGION="eu-central-1"  # Change to your preferred region
AMI_ID="ami-0a1ee2fb28fe05df3"  # Ubuntu 22.04 LTS in eu-central-1 (t2.micro eligible)
INSTANCE_TYPE="t2.micro"
KEY_NAME="techx-assignment"  # Change to your existing key pair name
SECURITY_GROUP_NAME="techx-alb-sg"
VPC_ID=""  # Will be auto-detected or set manually

echo "=========================================="
echo "TechX Load Balancing - AWS Setup"
echo "=========================================="
echo "Region: $REGION"
echo "AMI: $AMI_ID (Ubuntu 22.04 LTS)"
echo "Instance Type: $INSTANCE_TYPE"
echo ""

# ============================================================================
# STEP 1: Get or Create Security Group
# ============================================================================
echo "[STEP 1] Setting up Security Group..."

# Get default VPC
VPC_ID=$(aws ec2 describe-vpcs --region $REGION --filters "Name=isDefault,Values=true" --query 'Vpcs[0].VpcId' --output text)
echo "Using VPC: $VPC_ID"

# Check if security group exists
SG_ID=$(aws ec2 describe-security-groups \
  --region $REGION \
  --filters "Name=group-name,Values=$SECURITY_GROUP_NAME" \
  --query 'SecurityGroups[0].GroupId' \
  --output text 2>/dev/null || echo "")

if [ "$SG_ID" == "None" ] || [ -z "$SG_ID" ]; then
  echo "Creating security group: $SECURITY_GROUP_NAME"
  SG_ID=$(aws ec2 create-security-group \
    --group-name $SECURITY_GROUP_NAME \
    --description "Security group for TechX ALB assignment" \
    --vpc-id $VPC_ID \
    --region $REGION \
    --query 'GroupId' \
    --output text)
  echo "Security Group ID: $SG_ID"

  # Add ingress rules
  aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0 \
    --region $REGION
  echo "✓ Added HTTP rule (0.0.0.0/0)"

  aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 443 \
    --cidr 0.0.0.0/0 \
    --region $REGION
  echo "✓ Added HTTPS rule (0.0.0.0/0)"
else
  echo "Using existing security group: $SG_ID"
fi

# ============================================================================
# STEP 2: Launch EC2 Instances
# ============================================================================
echo ""
echo "[STEP 2] Launching EC2 Instances..."

# Read user data scripts
SERVER1_USERDATA=$(cat ec2-server-1-userdata.sh | base64 -w 0)
SERVER2_USERDATA=$(cat ec2-server-2-userdata.sh | base64 -w 0)

# Launch Instance 1
echo "Launching Instance 1..."
INSTANCE1_ID=$(aws ec2 run-instances \
  --image-id $AMI_ID \
  --instance-type $INSTANCE_TYPE \
  --key-name $KEY_NAME \
  --security-group-ids $SG_ID \
  --user-data $SERVER1_USERDATA \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=techx-server-1}]" \
  --region $REGION \
  --query 'Instances[0].InstanceId' \
  --output text)
echo "✓ Instance 1 ID: $INSTANCE1_ID"

# Launch Instance 2
echo "Launching Instance 2..."
INSTANCE2_ID=$(aws ec2 run-instances \
  --image-id $AMI_ID \
  --instance-type $INSTANCE_TYPE \
  --key-name $KEY_NAME \
  --security-group-ids $SG_ID \
  --user-data $SERVER2_USERDATA \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=techx-server-2}]" \
  --region $REGION \
  --query 'Instances[0].InstanceId' \
  --output text)
echo "✓ Instance 2 ID: $INSTANCE2_ID"

# Wait for instances to be running
echo ""
echo "Waiting for instances to reach 'running' state..."
aws ec2 wait instance-running --instance-ids $INSTANCE1_ID $INSTANCE2_ID --region $REGION
echo "✓ Both instances are running"

# Wait for status checks
echo "Waiting for status checks to pass (this may take 2-3 minutes)..."
aws ec2 wait instance-status-ok --instance-ids $INSTANCE1_ID $INSTANCE2_ID --region $REGION
echo "✓ Status checks passed"

# Get instance details
INSTANCE1_IP=$(aws ec2 describe-instances --instance-ids $INSTANCE1_ID --region $REGION --query 'Reservations[0].Instances[0].PrivateIpAddress' --output text)
INSTANCE2_IP=$(aws ec2 describe-instances --instance-ids $INSTANCE2_ID --region $REGION --query 'Reservations[0].Instances[0].PrivateIpAddress' --output text)

echo "Instance 1 Private IP: $INSTANCE1_IP"
echo "Instance 2 Private IP: $INSTANCE2_IP"

# ============================================================================
# STEP 3: Create Target Group
# ============================================================================
echo ""
echo "[STEP 3] Creating Target Group..."

TARGET_GROUP_ARN=$(aws elbv2 create-target-group \
  --name techx-tg \
  --protocol HTTP \
  --port 80 \
  --vpc-id $VPC_ID \
  --health-check-enabled \
  --health-check-protocol HTTP \
  --health-check-path /health \
  --health-check-interval-seconds 30 \
  --health-check-timeout-seconds 5 \
  --healthy-threshold-count 2 \
  --unhealthy-threshold-count 2 \
  --region $REGION \
  --query 'TargetGroups[0].TargetGroupArn' \
  --output text)

echo "✓ Target Group ARN: $TARGET_GROUP_ARN"

# ============================================================================
# STEP 4: Register Instances with Target Group
# ============================================================================
echo ""
echo "[STEP 4] Registering Instances with Target Group..."

aws elbv2 register-targets \
  --target-group-arn $TARGET_GROUP_ARN \
  --targets Id=$INSTANCE1_ID Id=$INSTANCE2_ID \
  --region $REGION

echo "✓ Instances registered"

# ============================================================================
# STEP 5: Create Application Load Balancer
# ============================================================================
echo ""
echo "[STEP 5] Creating Application Load Balancer..."

# Get subnets
SUBNETS=$(aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --region $REGION \
  --query 'Subnets[*].SubnetId' \
  --output text)

ALB_ARN=$(aws elbv2 create-load-balancer \
  --name techx-alb \
  --subnets $SUBNETS \
  --security-groups $SG_ID \
  --scheme internet-facing \
  --type application \
  --ip-address-type ipv4 \
  --tags Key=Name,Value=techx-alb \
  --region $REGION \
  --query 'LoadBalancers[0].LoadBalancerArn' \
  --output text)

echo "✓ ALB ARN: $ALB_ARN"

# Get ALB DNS name
ALB_DNS=$(aws elbv2 describe-load-balancers \
  --load-balancer-arns $ALB_ARN \
  --region $REGION \
  --query 'LoadBalancers[0].DNSName' \
  --output text)

echo "✓ ALB DNS Name: $ALB_DNS"

# ============================================================================
# STEP 6: Create Listener
# ============================================================================
echo ""
echo "[STEP 6] Creating ALB Listener..."

aws elbv2 create-listener \
  --load-balancer-arn $ALB_ARN \
  --protocol HTTP \
  --port 80 \
  --default-actions Type=forward,TargetGroupArn=$TARGET_GROUP_ARN \
  --region $REGION

echo "✓ Listener created"

# ============================================================================
# STEP 7: Wait for targets to become healthy
# ============================================================================
echo ""
echo "[STEP 7] Waiting for targets to become healthy..."
echo "This may take 1-2 minutes..."

HEALTHY=false
ATTEMPTS=0
while [ "$HEALTHY" = false ] && [ $ATTEMPTS -lt 30 ]; do
  HEALTHY_COUNT=$(aws elbv2 describe-target-health \
    --target-group-arn $TARGET_GROUP_ARN \
    --region $REGION \
    --query 'length(TargetHealthDescriptions[?TargetHealth.State==`healthy`])' \
    --output text)

  if [ "$HEALTHY_COUNT" = "2" ]; then
    HEALTHY=true
    echo "✓ Both targets are healthy!"
  else
    ATTEMPTS=$((ATTEMPTS+1))
    echo "Healthy targets: $HEALTHY_COUNT/2 (attempt $ATTEMPTS/30)"
    sleep 5
  fi
done

if [ "$HEALTHY" = false ]; then
  echo "⚠ Warning: Targets did not become healthy within 2.5 minutes"
  echo "Check ALB target health in AWS console or run:"
  echo "  aws elbv2 describe-target-health --target-group-arn $TARGET_GROUP_ARN --region $REGION"
fi

# ============================================================================
# SUMMARY & NEXT STEPS
# ============================================================================
echo ""
echo "=========================================="
echo "✓ SETUP COMPLETE"
echo "=========================================="
echo ""
echo "ALB DNS URL (use this for testing):"
echo "  http://$ALB_DNS"
echo ""
echo "Test the load balancer:"
echo "  curl http://$ALB_DNS"
echo ""
echo "Instance IDs (for stopping in failover test):"
echo "  Instance 1: $INSTANCE1_ID"
echo "  Instance 2: $INSTANCE2_ID"
echo ""
echo "To stop Instance 1 for failover test:"
echo "  aws ec2 stop-instances --instance-ids $INSTANCE1_ID --region $REGION"
echo ""
echo "To restart Instance 1:"
echo "  aws ec2 start-instances --instance-ids $INSTANCE1_ID --region $REGION"
echo ""
echo "To clean up (delete all resources):"
echo "  bash cleanup.sh"
echo ""

# ============================================================================
# SAVE CONFIGURATION TO FILE
# ============================================================================
cat > techx-config.txt <<EOF
TechX Load Balancing Assignment - Configuration
================================================

ALB DNS URL: $ALB_DNS
ALB ARN: $ALB_ARN
Target Group ARN: $TARGET_GROUP_ARN

Instance 1 ID: $INSTANCE1_ID
Instance 2 ID: $INSTANCE2_ID

Security Group ID: $SG_ID
VPC ID: $VPC_ID
Region: $REGION

Instance 1 Private IP: $INSTANCE1_IP
Instance 2 Private IP: $INSTANCE2_IP
EOF

echo "Configuration saved to techx-config.txt"
