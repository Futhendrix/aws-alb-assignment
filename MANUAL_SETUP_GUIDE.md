# TechX Load Balancing Assignment - Manual AWS Console Setup

If you prefer using the AWS Console instead of CLI scripts, follow these steps:

## Prerequisites
- AWS Account with free tier access
- Existing EC2 Key Pair (create one if needed)
- Two user data scripts: `ec2-server-1-userdata.sh` and `ec2-server-2-userdata.sh`

---

## STEP 1: Launch First EC2 Instance

1. Go to **EC2 Dashboard** → **Instances** → **Launch Instances**
2. **Name:** Type "techx-server-1"
3. **AMI:** Search for "Ubuntu 22.04 LTS" (t2.micro eligible, 1GB free tier)
4. **Instance type:** t2.micro
5. **Key pair:** Select your existing key pair (or create new one)
6. **Network settings:**
   - VPC: Default VPC
   - Auto-assign public IP: Enable
   - Firewall (security group): Create new
     - Name: `techx-alb-sg`
     - Inbound rules:
       - HTTP (port 80) from 0.0.0.0/0
       - HTTPS (port 443) from 0.0.0.0/0
7. **Advanced details** → **User data:** Paste the contents of `ec2-server-1-userdata.sh`
8. Click **Launch Instance**
9. Note the **Instance ID** (starts with i-)

---

## STEP 2: Launch Second EC2 Instance

1. Repeat STEP 1 with these changes:
   - **Name:** "techx-server-2"
   - **Security group:** Select the existing `techx-alb-sg` (don't create new)
   - **User data:** Paste the contents of `ec2-server-2-userdata.sh`
2. Note the **Instance ID**
3. Wait for both instances to show "Running" and "2/2 checks passed"

---

## STEP 3: Create Target Group

1. Go to **EC2 Dashboard** → **Load Balancing** → **Target Groups**
2. Click **Create target group**
3. **Basic configuration:**
   - Target type: Instances
   - Name: `techx-tg`
   - Protocol: HTTP
   - Port: 80
   - VPC: Default VPC
4. Click **Next**
5. **Register targets:**
   - Check both instances (Server 1 and Server 2)
   - Click **Include as pending below**
6. Click **Create target group**
7. **Health check settings** (auto-configured):
   - Protocol: HTTP
   - Path: /health
   - Port: 80
   - Interval: 30 seconds
   - Timeout: 5 seconds
   - Healthy threshold: 2
   - Unhealthy threshold: 2

Wait 1-2 minutes for targets to show "healthy" status.

---

## STEP 4: Create Application Load Balancer

1. Go to **EC2 Dashboard** → **Load Balancing** → **Load Balancers**
2. Click **Create load balancer** → **Application Load Balancer**
3. **Basic configuration:**
   - Name: `techx-alb`
   - Scheme: Internet-facing
   - IP address type: IPv4
4. **Network mapping:**
   - VPC: Default VPC
   - Availability Zones: Select all available subnets (at least 2)
5. **Security groups:**
   - Select `techx-alb-sg` (created earlier)
6. Click **Next**
7. **Listener and routing:**
   - Protocol: HTTP
   - Port: 80
   - Default action: Forward to → Select `techx-tg` (the target group you created)
8. Click **Create load balancer**
9. Wait for ALB status to be "Active"

---

## STEP 5: Test the Load Balancer

1. Go to **EC2 Dashboard** → **Load Balancing** → **Load Balancers**
2. Click on `techx-alb` and copy the **DNS name** (example: `techx-alb-1234567890.eu-central-1.elb.amazonaws.com`)
3. Open in browser: `http://<ALB_DNS_NAME>`
   - You should see "Server 1" or "Server 2" (load balancer distributing traffic)
4. Refresh several times and verify you see both servers
5. Check `/health` endpoint: `http://<ALB_DNS_NAME>/health`
   - Should return "OK"

---

## STEP 6: Prepare for Failover Test

Save these values for the video recording:

- **ALB DNS:** Copy from load balancer details
- **Instance 1 ID:** From instances list
- **Instance 2 ID:** From instances list

---

## STEP 7: Failover Test (For Video Recording)

### Part 1: Normal Operation (30 seconds)
1. Open ALB DNS in browser
2. Refresh multiple times, showing alternating Server 1/Server 2
3. Open health check endpoint, show "OK"

### Part 2: Failover (30 seconds)
1. Go to **EC2 Dashboard** → **Instances**
2. Select Instance 1
3. Click **Instance State** → **Stop Instance** → Confirm
4. Return to browser with ALB DNS
5. Keep refreshing - traffic should now ONLY show Server 2
6. Wait a few seconds for health check to detect the downed instance
7. Verify that Server 1 no longer appears

### Part 3: Recovery (optional, 30 seconds)
1. Return to Instances dashboard
2. Select Instance 1
3. Click **Instance State** → **Start Instance**
4. Wait for it to return to "Running" and pass status checks
5. Return to browser and refresh - Server 1 should reappear

---

## Recording Tips

- Use OBS Studio (free) or built-in screen recorder
- Keep video to 60-90 seconds
- Show:
  1. ALB DNS in browser (normal traffic)
  2. Multiple refreshes showing both servers
  3. Stop instance action in AWS console
  4. Browser refresh showing only remaining server
  5. Verify failover is working

---

## Cleanup (When Done)

1. **Delete Load Balancer:**
   - EC2 → Load Balancers → Select `techx-alb` → Actions → Delete → Confirm
   - Wait for deletion to complete

2. **Delete Target Group:**
   - EC2 → Target Groups → Select `techx-tg` → Actions → Delete → Confirm

3. **Terminate Instances:**
   - EC2 → Instances → Select both instances → Instance State → Terminate → Confirm

4. **Delete Security Group:**
   - EC2 → Security Groups → Select `techx-alb-sg` → Actions → Delete → Confirm

---

## Troubleshooting

**Targets show "unhealthy":**
- Wait 2-3 minutes for nginx to fully start
- Check instance logs: Instance → Connect → EC2 Instance Connect → view logs
- Verify security group allows port 80 ingress

**Cannot connect to ALB:**
- Verify ALB is in "Active" state
- Verify targets are "Healthy"
- Check security group rules allow 0.0.0.0/0 on port 80

**Instances not launching:**
- Check if you have free tier eligibility
- Verify key pair exists in correct region
- Check account limits in Service Quotas

---

## AWS Cost Considerations

- **EC2 t2.micro:** Free tier eligible (750 hours/month)
- **ALB:** ~$16/month (may incur charges after free tier)
- **Data transfer:** Minimal for this test
- Total: Should be within free tier or very minimal cost (~$5-10)

To minimize costs:
1. Delete resources immediately after video recording
2. Use the cleanup script: `bash cleanup.sh`
3. Monitor AWS console for ongoing charges
