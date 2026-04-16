# TechX Assignment - Quick Start (AWS CLI Ready)

You have your AWS credentials! Here's how to proceed:

## Step 1: Open Terminal/Command Prompt

Navigate to the folder where you have the scripts:

```bash
cd /path/to/techx-load-balancing-assignment
```

## Step 2: Configure AWS CLI

Run this command:

```bash
aws configure
```

When prompted, enter:

* **AWS Access Key ID:** YOUR\_AWS\_ACCESS\_KEY\_ID
* **AWS Secret Access Key:** YOUR\_AWS\_SECRET\_ACCESS\_KEY
* **Default region name:** `eu-central-1` (or eu-north-1)
* **Default output format:** `json`

Example:

```
AWS Access Key ID \[None]: YOUR\_AWS\_ACCESS\_KEY\_ID
AWS Secret Access Key \[None]: OUR\_AWS\_SECRET\_ACCESS\_KEY
Default region name \[None]: eu-central-1
Default output format \[None]: json
```

## Step 3: Create EC2 Key Pair

This allows you to connect to instances if needed:

```bash
aws ec2 create-key-pair --key-name techx-assignment --region eu-central-1 --query 'KeyMaterial' --output text > techx-assignment.pem
chmod 400 techx-assignment.pem
```

You should see a file `techx-assignment.pem` created.

## Step 4: Update setup-alb.sh Region (if needed)

Edit `setup-alb.sh` and change this line if you used a different region:

```bash
REGION="eu-central-1"  # Change if you used different region above
```

## Step 5: Make Scripts Executable

```bash
chmod +x setup-alb.sh cleanup.sh
```

## Step 6: Run the Setup

```bash
./setup-alb.sh
```

The script will:

1. Create a security group
2. Launch 2 EC2 instances
3. Configure target group and health checks
4. Create an Application Load Balancer
5. Wait for all targets to become healthy
6. Output your **ALB DNS URL** (save this!)

**Total time:** \~10-15 minutes

## What You'll Get

At the end, you'll see:

```
==========================================
✓ SETUP COMPLETE
==========================================

ALB DNS URL (use this for testing):
  http://techx-alb-1234567890.eu-central-1.elb.amazonaws.com

Instance IDs (for stopping in failover test):
  Instance 1: i-0abc123def456ghi
  Instance 2: i-0xyz789uvw012rst
```

**Save this output!** You'll need the URL for testing and the instance IDs for the failover test.

## Next Steps

1. **Test the ALB** (wait 2-3 minutes for nginx to start):

```bash
   curl http://<ALB\_DNS\_URL>
   ```

   Should show "Server 1" or "Server 2"

2. **Open in browser** and refresh multiple times to see both servers
3. **Record the failover test video** (see PDF guide)
4. **Clean up when done:**

   ```bash
   ./cleanup.sh
   ```

   ## Troubleshooting

   **"aws: command not found"**

* Install AWS CLI: `pip install awscli --break-system-packages`

  **"Permission denied"**

* Run: `chmod +x setup-alb.sh cleanup.sh`

  **Targets not becoming healthy**

* Wait 3-5 minutes, nginx takes time to start
* Check AWS console EC2 → Instances to see status

  **ALB not responding**

* Ensure instances are running (2/2 checks passed)
* Check target group health in AWS console
* Wait a few more minutes if just created

  Good luck! 🚀

