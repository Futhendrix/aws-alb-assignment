# TechX Load Balancing Assignment

Automated deployment of two EC2 instances with load balancing and failover testing on AWS.

## Assignment Overview

**Company:** TechX  
**Role:** Internship  
**Task:** Distributed Systems Basics - Load Balancing on AWS  
**Objective:** Demonstrate practical understanding of EC2 instances, ALB routing, and basic service reliability  
**Deadline:** 48 hours from assignment receipt

## What This Project Does

This repository contains automated scripts to:

1. ✅ **Launch 2 EC2 instances** (Ubuntu 22.04 LTS, t2.micro - free tier eligible)
2. ✅ **Install nginx** on both instances
3. ✅ **Configure different content** on each server ("Server 1" and "Server 2")
4. ✅ **Set up an Application Load Balancer (ALB)** with health checks
5. ✅ **Demonstrate failover** by stopping one instance and verifying traffic routes to the other
6. ✅ **Clean up all resources** to avoid AWS charges

**Total setup time:** \~15 minutes (fully automated)

## Files in This Repository

|File|Purpose|
|-|-|
|`setup-alb.sh`|Main automation script - runs entire AWS setup|
|`cleanup.sh`|Deletes all AWS resources when done|
|`ec2-server-1-userdata.sh`|Installs nginx on Instance 1, serves "Server 1" page|
|`ec2-server-2-userdata.sh`|Installs nginx on Instance 2, serves "Server 2" page|
|`TechX\_ALB\_Setup\_Guide\_Option\_A.pdf`|Detailed professional guide with screenshots|
|`MANUAL\_SETUP\_GUIDE.md`|Step-by-step AWS console walkthrough (if CLI fails)|
|`QUICKSTART.md`|Quick reference guide|
|`AWS\_CREDENTIALS\_TEMPLATE.txt`|Credentials reference (update with your keys)|
|`README.md`|This file|

## Prerequisites

Before starting, ensure you have:

* ✅ **AWS Account** (free tier eligible)
* ✅ **AWS CLI** installed (`aws --version`)
* ✅ **AWS Credentials** (Access Key ID \& Secret Access Key from IAM)
* ✅ **EC2 Key Pair** created in your region (or create during setup)
* ✅ **Terminal/Command Prompt** access

### Install AWS CLI (if needed)

```bash
# macOS (Homebrew)
brew install awscli

# Linux/Ubuntu
sudo apt-get install awscli

# Windows (or any OS with pip)
pip install awscli --break-system-packages
```

Verify installation:

```bash
aws --version
```

## Quick Start (5 minutes)

### 1\. Clone or Download This Repository

```bash
git clone https://github.com/yourusername/techx-load-balancing-assignment.git
cd techx-load-balancing-assignment
```

### 2\. Configure AWS CLI

```bash
aws configure
```

Enter your credentials when prompted:

```
AWS Access Key ID: YOUR\_AWS\_ACCESS\_KEY\_ID
AWS Secret Access Key: YOUR\_AWS\_SECRET\_ACCESS\_KEY
Default region name: eu-central-1
Default output format: json
```

### 3\. Create EC2 Key Pair

```bash
aws ec2 create-key-pair --key-name techx-assignment --region eu-central-1 \\
  --query 'KeyMaterial' --output text > techx-assignment.pem
chmod 400 techx-assignment.pem
```

### 4\. Run the Setup Script

```bash
chmod +x setup-alb.sh cleanup.sh
./setup-alb.sh
```

The script will automatically:

* Create security group
* Launch 2 EC2 instances
* Install nginx on both
* Create target group with health checks
* Set up Application Load Balancer
* Wait for all targets to become healthy (\~5-10 minutes)

### 5\. Save Your ALB DNS URL

At the end of setup, you'll see:

```
==========================================
✓ SETUP COMPLETE
==========================================

ALB DNS URL (use this for testing):
  http://techx-alb-1234567890.eu-central-1.elb.amazonaws.com
```

**Copy and save this URL** — you'll need it for testing and submission.

## Testing the Load Balancer

### Test 1: Verify ALB is responding

```bash
curl http://<ALB\_DNS\_URL>
```

You should see an HTML page displaying "Server 1" or "Server 2".

### Test 2: Test in browser

Open `http://<ALB\_DNS\_URL>` in your browser.

Refresh the page **10+ times**. You should see:

* Beautiful styled page with server name
* Colors change between Server 1 (purple) and Server 2 (pink)
* Load balancer distributing traffic between instances

### Test 3: Check health endpoint

```bash
curl http://<ALB\_DNS\_URL>/health
```

Should return: `OK`

## Recording the Failover Test (60-90 seconds)

### Part 1: Normal Operation (30 seconds)

1. Open ALB DNS URL in browser
2. Refresh multiple times (\~10 times)
3. Show both "Server 1" and "Server 2" appearing in rotation
4. Optional: Show `/health` endpoint

### Part 2: Failover Test (30 seconds)

1. Open AWS Console in another tab
2. Go to **EC2 → Instances**
3. Select **Instance 1** (or Instance 2)
4. Click **Instance State → Stop Instance** → Confirm
5. Return to browser with ALB URL
6. Refresh multiple times (\~10 times)
7. Verify that **ONLY the running server appears** now
8. Wait a few seconds to show consistency

### Part 3: Recovery (Optional, 20-30 seconds)

1. Return to AWS Console
2. Select the stopped instance
3. Click **Instance State → Start Instance**
4. Wait 30-60 seconds for it to boot
5. Return to browser and refresh
6. Verify the server reappears in rotation

### Recording Tools

**Option 1: OBS Studio (Recommended)**

* Download: https://obsproject.com
* Free, professional quality
* Good for technical demos

**Option 2: Built-in Screen Recorder**

* macOS: `Cmd+Shift+5`
* Windows: `Win+G` (Xbox Game Bar)
* Linux: GNOME Screenshot or similar

**Option 3: Loom (Simple)**

* https://www.loom.com
* Quick setup, automatic upload

## Architecture

```
┌─────────────────────────────────────────┐
│   Application Load Balancer (ALB)       │
│   DNS: techx-alb-xxx.region.elb.aws...  │
└─────────────┬──────────────────────────┘
              │
       ┌──────┴──────┐
       │             │
┌──────▼──────┐  ┌───▼────────┐
│  EC2 Instance 1  │  │  EC2 Instance 2  │
│  (Server 1)      │  │  (Server 2)      │
│  ✓ nginx         │  │  ✓ nginx         │
│  ✓ Health check  │  │  ✓ Health check  │
└────────────┘  └────────────┘
```

**Health Check:**

* **Endpoint:** `/health`
* **Protocol:** HTTP
* **Port:** 80
* **Interval:** 30 seconds
* **Timeout:** 5 seconds
* **Healthy threshold:** 2 consecutive checks
* **Unhealthy threshold:** 2 consecutive checks

## Submission Requirements

You need to submit **3 items** to TechX by email:

### 1\. ALB DNS URL

The full URL from setup output:

```
http://techx-alb-1234567890.eu-central-1.elb.amazonaws.com
```

### 2\. GitHub Repository Link

This repository (must be public):

```
https://github.com/yourusername/techx-load-balancing-assignment
```

### 3\. Screen Recording (60-90 seconds)

Video showing:

* Normal load balancing (both servers responding)
* Failover test (one server down, traffic routes to the other)

## Email Submission Template

```
To: recruiter@techx.dev
Subject: TechX Internship Assignment Submission

Hi TechX Team,

I've completed the load balancing assignment. Here are my submission files:

1. ALB DNS URL:
   http://techx-alb-1234567890.eu-central-1.elb.amazonaws.com

2. GitHub Repository:
   https://github.com/yourusername/techx-load-balancing-assignment

3. Failover Test Video:
   \[Link to video or attached file]

The setup includes two EC2 instances running nginx with different 
content, an ALB routing traffic between them, and demonstrates 
successful failover when one instance is stopped.

Best regards,
\[Your Name]
```

## Cleanup (Important!)

After you've recorded and submitted your assignment, **delete all AWS resources** to avoid charges:

```bash
./cleanup.sh
```

This will delete:

* ✅ Application Load Balancer (\~$16/month cost)
* ✅ Target Group
* ✅ Both EC2 instances
* ✅ Security Group

**⚠️ Do this immediately after submission!** ALBs incur charges even when idle.

## Troubleshooting

### Issue: `aws: command not found`

**Solution:**

```bash
pip install awscli --break-system-packages
aws --version
```

### Issue: `Permission denied` on scripts

**Solution:**

```bash
chmod +x setup-alb.sh cleanup.sh
```

### Issue: Targets show "unhealthy" in AWS console

**Solution:**

* Wait 2-3 minutes for nginx to fully boot
* Check instance logs in AWS console
* Verify security group allows port 80 from 0.0.0.0/0

### Issue: ALB DNS returns connection error

**Solution:**

1. Verify ALB is in "Active" state
2. Check that both instances are "Running" with "2/2 checks passed"
3. Verify targets in target group show "Healthy" status
4. Wait another 2-3 minutes if just created

### Issue: Script times out waiting for instances

**Solution:**

* This is normal for free tier accounts
* Wait 5-10 minutes and check AWS console
* Instances take time to boot and pass status checks

## AWS Cost Breakdown

|Service|Monthly Cost|Free Tier|
|-|-|-|
|EC2 t2.micro (2 instances)|Variable|750 hours/month eligible|
|ALB|\~$16|NOT free tier eligible|
|Data transfer|Minimal|Free up to 1GB/month|

**Total for this assignment:** \~$0-5 if you delete resources within hours

## Security Notes

⚠️ **Never commit your AWS credentials to GitHub!**

* Keep `AWS\_CREDENTIALS\_TEMPLATE.txt` private
* Add credentials file to `.gitignore`
* Delete credentials after assignment completion
* Rotate your access keys regularly

## Timeline

|Phase|Time|Task|
|-|-|-|
|AWS Setup|5-10 min|Run setup-alb.sh|
|Verification|5 min|Test ALB in browser|
|Recording|15-20 min|Record failover video|
|GitHub|10 min|Create repo, upload scripts|
|Submission|5 min|Email TechX with 3 items|
|Cleanup|5 min|Run cleanup.sh|
|**Total**|**45-60 min**|**Complete workflow**|

## Resources

* [AWS EC2 Documentation](https://docs.aws.amazon.com/ec2/)
* [AWS ALB Documentation](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)
* [AWS CLI Reference](https://docs.aws.amazon.com/cli/latest/userguide/)
* [TechX Email Assignment](./Next_steps_in_your_application.pdf)

## Tech Stack

* **Cloud:** AWS (EC2, ALB, VPC, Security Groups)
* **Operating System:** Ubuntu 22.04 LTS
* **Web Server:** nginx
* **Infrastructure as Code:** Bash scripts
* **Monitoring:** AWS Health Checks
* **Scripting:** Bash

## Author

Nii Ofei Dodoo  
Email: niiofeidodoo12@gmail.com  
LinkedIn: linkedin.com/in/nii-ofei-dodoo-b74b50320  
GitHub: github.com/Futhendrix

## License

This project is for educational purposes (TechX internship assignment).

\---

**Last Updated:** April 15, 2026  
**Assignment Deadline:** 48 hours from receipt

Good luck! 🚀

