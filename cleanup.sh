#!/bin/bash
# TechX Load Balancing Assignment - Cleanup Script
# This script removes all AWS resources created during setup

set -e

REGION="eu-central-1"  # Change if you used a different region

echo "=========================================="
echo "TechX Assignment - Cleanup"
echo "=========================================="
echo ""
echo "WARNING: This will delete all resources created for the assignment."
echo "Press Ctrl+C to cancel, or Enter to continue..."
read -r

# Load configuration from techx-config.txt if it exists
if [ -f "techx-config.txt" ]; then
  echo "Loading configuration from techx-config.txt..."
  source <(grep -E "^[A-Z_]+=.*" techx-config.txt | sed 's/ //g')
fi

# If variables not set, prompt user
if [ -z "$ALB_ARN" ]; then
  echo "ALB ARN not found. Please enter it:"
  read -r ALB_ARN
fi

if [ -z "$TARGET_GROUP_ARN" ]; then
  echo "Target Group ARN not found. Please enter it:"
  read -r TARGET_GROUP_ARN
fi

if [ -z "$INSTANCE1_ID" ] || [ -z "$INSTANCE2_ID" ]; then
  echo "Instance IDs not found. Please enter them (space-separated):"
  read -r INSTANCE1_ID INSTANCE2_ID
fi

if [ -z "$SG_ID" ]; then
  echo "Security Group ID not found. Please enter it:"
  read -r SG_ID
fi

echo ""
echo "Starting cleanup..."
echo ""

# ============================================================================
# STEP 1: Delete Load Balancer
# ============================================================================
echo "[STEP 1] Deleting Application Load Balancer..."
if aws elbv2 delete-load-balancer \
  --load-balancer-arn "$ALB_ARN" \
  --region $REGION 2>/dev/null; then
  echo "✓ Load Balancer deleted"
  # Wait for ALB to finish deleting before deleting target group
  sleep 10
else
  echo "⚠ Could not delete ALB (may already be deleted)"
fi

# ============================================================================
# STEP 2: Delete Target Group
# ============================================================================
echo "[STEP 2] Deleting Target Group..."
if aws elbv2 delete-target-group \
  --target-group-arn "$TARGET_GROUP_ARN" \
  --region $REGION 2>/dev/null; then
  echo "✓ Target Group deleted"
else
  echo "⚠ Could not delete Target Group (may already be deleted)"
fi

# ============================================================================
# STEP 3: Terminate EC2 Instances
# ============================================================================
echo "[STEP 3] Terminating EC2 Instances..."
if aws ec2 terminate-instances \
  --instance-ids $INSTANCE1_ID $INSTANCE2_ID \
  --region $REGION 2>/dev/null; then
  echo "✓ Instances terminated"
  echo "  Waiting for termination to complete..."
  aws ec2 wait instance-terminated \
    --instance-ids $INSTANCE1_ID $INSTANCE2_ID \
    --region $REGION
  echo "✓ Instances fully terminated"
else
  echo "⚠ Could not terminate instances (may already be terminated)"
fi

# ============================================================================
# STEP 4: Delete Security Group
# ============================================================================
echo "[STEP 4] Deleting Security Group..."
# Wait a bit to ensure instances are fully terminated
sleep 5

if aws ec2 delete-security-group \
  --group-id "$SG_ID" \
  --region $REGION 2>/dev/null; then
  echo "✓ Security Group deleted"
else
  echo "⚠ Could not delete Security Group (may be in use or already deleted)"
fi

echo ""
echo "=========================================="
echo "✓ CLEANUP COMPLETE"
echo "=========================================="
echo ""
echo "All resources have been removed."
echo "Check your AWS console to verify."
