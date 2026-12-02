# AWS Configuration – Highly Available Web Server

## 1. Project Information

| Configuration | Value |
|---|---|
| Project Name | Highly Available Web Server on AWS |
| Cloud Provider | Amazon Web Services (AWS) |
| AWS Region | Asia Pacific (Mumbai) |
| Region Code | `ap-south-1` |
| Architecture | Multi-AZ |
| VPC | `ha-webserver-vpc` |
| VPC CIDR | `10.0.0.0/16` |
| Web Server | Apache HTTP Server |
| Operating System | Amazon Linux 2023 |
| Load Balancer | Application Load Balancer |
| Instance Access | AWS Systems Manager Session Manager |

## 2. VPC Configuration

### VPC Details

| Setting | Configuration |
|---|---|
| VPC Name | `ha-webserver-vpc` |
| IPv4 CIDR | `10.0.0.0/16` |
| IPv6 CIDR | No IPv6 |
| Tenancy | Default |
| DNS Resolution | Enabled |
| DNS Hostnames | Enabled |

### Subnet Configuration

Four subnets are created across two Availability Zones.

| Subnet Name | Availability Zone | CIDR | Type |
|---|---|---|---|
| `ha-public-subnet-1a` | `ap-south-1a` | `10.0.1.0/24` | Public |
| `ha-private-subnet-1a` | `ap-south-1a` | `10.0.2.0/24` | Private |
| `ha-public-subnet-1b` | `ap-south-1b` | `10.0.3.0/24` | Public |
| `ha-private-subnet-1b` | `ap-south-1b` | `10.0.4.0/24` | Private |

**Important:** Each `/24` subnet contains 256 IPv4 addresses. AWS reserves 5 addresses in every subnet, leaving 251 usable addresses.

## 3. Internet Gateway Configuration

| Setting | Value |
|---|---|
| Name | `ha-webserver-igw` |
| Attached VPC | `ha-webserver-vpc` |
| Purpose | Internet connectivity for public subnet routes |
| Status | Attached |

The Internet Gateway allows internet communication for resources in public subnets when their routing and security configurations permit it.

## 4. Route Table Configuration

### Public Route Table

| Setting | Value |
|---|---|
| Name | `ha-public-rt` |
| VPC | `ha-webserver-vpc` |
| Associated Subnets | `ha-public-subnet-1a`, `ha-public-subnet-1b` |

**Routes**

| Destination | Target |
|---|---|
| `10.0.0.0/16` | local |
| `0.0.0.0/0` | Internet Gateway (`ha-webserver-igw`) |

### Private Route Table

| Setting | Value |
|---|---|
| Name | `ha-private-rt` |
| VPC | `ha-webserver-vpc` |
| Associated Subnets | `ha-private-subnet-1a`, `ha-private-subnet-1b` |

**Routes**

| Destination | Target |
|---|---|
| `10.0.0.0/16` | local |
| `0.0.0.0/0` | Regional NAT Gateway (`ha-webserver-nat`) |

**Important:** The private route table sends outbound internet-bound traffic through the Regional NAT Gateway. Private EC2 instances do not need public IP addresses.

## 5. NAT Gateway Configuration

| Setting | Value |
|---|---|
| Name | `ha-webserver-nat` |
| Availability Mode | Regional |
| VPC | `ha-webserver-vpc` |
| Connectivity Type | Public |
| Elastic IP Allocation | Automatic |
| Status | Available |

### NAT Gateway Purpose

- Provides outbound internet access to private EC2 instances.
- Allows package installation and software updates.
- Keeps private EC2 instances without public IP addresses.
- Supports the project's multi-AZ outbound connectivity design.

**Cost warning:** NAT Gateway usage can incur hourly and data-processing charges. Delete it when you finish practicing if you no longer need it.

## 6. Security Group Configuration

Two separate Security Groups are used.

### 6.1 ALB Security Group

| Setting | Value |
|---|---|
| Security Group Name | `ha-alb-sg` |
| Attached To | Application Load Balancer |
| VPC | `ha-webserver-vpc` |

**Inbound Rules**

| Type | Protocol | Port | Source |
|---|---|---|---|
| HTTP | TCP | 80 | `0.0.0.0/0` |
| HTTPS | TCP | 443 | `0.0.0.0/0` (when HTTPS is enabled) |

**Outbound Rules**

| Type | Protocol | Port | Destination |
|---|---|---|---|
| HTTP | TCP | 80 | `ha-ec2-sg` |

### 6.2 EC2 Security Group

| Setting | Value |
|---|---|
| Security Group Name | `ha-ec2-sg` |
| Attached To | Private EC2 instances |
| VPC | `ha-webserver-vpc` |

**Inbound Rules**

| Type | Protocol | Port | Source |
|---|---|---|---|
| HTTP | TCP | 80 | `ha-alb-sg` |

**Outbound Rules**

| Type | Protocol | Port | Destination |
|---|---|---|---|
| All Traffic | All | All | `0.0.0.0/0` |

**Security considerations**

- EC2 instances accept HTTP traffic only from the ALB Security Group.
- No public SSH access is required.
- Security Groups are stateful.
- Use Session Manager for private instance administration.

## 7. IAM Configuration for EC2

| Setting | Value |
|---|---|
| IAM Role Name | `ha-ec2-ssm-role` |
| Trusted Entity | EC2 |
| Managed Policy | `AmazonSSMManagedInstanceCore` |
| Purpose | Secure instance management through SSM |

The IAM role allows the EC2 instances to communicate with Systems Manager.

## 8. EC2 Instance Configuration

Two EC2 instances are deployed in separate Availability Zones.

| Setting | EC2 Instance 1 | EC2 Instance 2 |
|---|---|---|
| Name | `ha-web-ec2-1a` | `ha-web-ec2-1b` |
| Availability Zone | `ap-south-1a` | `ap-south-1b` |
| Subnet | `ha-private-subnet-1a` | `ha-private-subnet-1b` |
| Instance Type | `t2.micro` or `t3.micro` | `t2.micro` or `t3.micro` |
| Operating System | Amazon Linux 2023 | Amazon Linux 2023 |
| Public IP | Disabled | Disabled |
| Security Group | `ha-ec2-sg` | `ha-ec2-sg` |
| IAM Role | `ha-ec2-ssm-role` | `ha-ec2-ssm-role` |
| Web Server | Apache HTTP Server | Apache HTTP Server |

Choose an instance type supported in your selected Availability Zone and check your account's current pricing and Free Tier eligibility.

### User Data Script

The following script installs and starts Apache on the EC2 instances.

```bash
#!/bin/bash

# Update packages
dnf update -y

# Install Apache
dnf install -y httpd

# Start Apache
systemctl start httpd

# Enable Apache after reboot
systemctl enable httpd

# Create website
cat > /var/www/html/index.html <<'EOF'
<html>
<head>
    <title>AWS HA Project</title>
</head>
<body>
    <h1>Welcome to AWS HA Web Server</h1>
    <h2>Server: Availability Zone 1a</h2>
    <h3>Instance: ha-web-ec2-1a</h3>
</body>
</html>
EOF
```

For EC2 instance 2, update the page's Availability Zone and instance name to `1b` and `ha-web-ec2-1b`.

## 9. Application Load Balancer Configuration

### ALB Details

| Setting | Value |
|---|---|
| Name | `ha-webserver-alb` |
| Type | Application Load Balancer |
| Scheme | Internet-facing |
| IP Address Type | IPv4 |
| VPC | `ha-webserver-vpc` |
| Security Group | `ha-alb-sg` |
| Availability Zone 1 | `ap-south-1a` |
| Subnet 1 | `ha-public-subnet-1a` |
| Availability Zone 2 | `ap-south-1b` |
| Subnet 2 | `ha-public-subnet-1b` |

### Target Group Configuration

| Setting | Value |
|---|---|
| Target Group Name | `ha-web-tg` |
| Target Type | Instances |
| Protocol | HTTP |
| Port | 80 |
| IP Address Type | IPv4 |
| Protocol Version | HTTP1 |
| VPC | `ha-webserver-vpc` |

### Registered Targets

| Target | Port | Availability Zone |
|---|---|---|
| `ha-web-ec2-1a` | 80 | `ap-south-1a` |
| `ha-web-ec2-1b` | 80 | `ap-south-1b` |

### Health Check Configuration

| Setting | Value |
|---|---|
| Protocol | HTTP |
| Path | `/` |
| Port | Traffic port |
| Healthy Threshold | 2 |
| Unhealthy Threshold | 2 |
| Timeout | 5 seconds |
| Interval | 30 seconds |
| Success Codes | 200 |

### Listener Configuration

**Initial HTTP configuration**

| Setting | Value |
|---|---|
| Protocol | HTTP |
| Port | 80 |
| Default Action | Forward |
| Target Group | `ha-web-tg` |

**Optional HTTPS configuration in Step 10**

| Setting | Value |
|---|---|
| Protocol | HTTPS |
| Port | 443 |
| Certificate | ACM public certificate |
| Default Action | Forward |
| Target Group | `ha-web-tg` |

After HTTPS is configured, the HTTP listener can redirect requests from port 80 to HTTPS port 443.

## 10. Route 53 and ACM Configuration (Optional)

A custom domain is optional. Complete this section only if you own or control a domain.

### Route 53

| Setting | Value |
|---|---|
| Service | Amazon Route 53 |
| Hosted Zone Type | Public |
| Domain | Your registered domain |
| DNS Record | A – Alias |
| Alias Target | `ha-webserver-alb` |

Example domain: `www.example.com` (replace with your own domain).

### AWS Certificate Manager

| Setting | Value |
|---|---|
| Service | AWS Certificate Manager |
| Region | `ap-south-1` |
| Certificate Type | Public certificate |
| Domain Name | Your registered domain |
| Validation | DNS validation |
| Required Status | Issued |

The certificate must be available in the same Region as the ALB.

## 11. CloudWatch Monitoring Configuration

### EC2 CPU Alarm

| Setting | Value |
|---|---|
| Metric | CPUUtilization |
| Statistic | Average |
| Period | 5 minutes |
| Condition | Greater than 80% |
| Datapoints to Alarm | 2 out of 2 |
| Alarm 1 | `ha-ec2-1a-high-cpu` |
| Alarm 2 | `ha-ec2-1b-high-cpu` |

### Unhealthy Target Alarm

| Setting | Value |
|---|---|
| Metric | UnHealthyHostCount |
| Statistic | Maximum |
| Period | 1 minute |
| Condition | Greater than or equal to 1 |
| Evaluation Periods | 2 |
| Alarm Name | `ha-webserver-unhealthy-targets` |

### ALB 5XX Error Alarm

| Setting | Value |
|---|---|
| Metric | HTTPCode_ELB_5XX_Count |
| Statistic | Sum |
| Period | 5 minutes |
| Condition | Greater than 0 |
| Evaluation Periods | 1 |
| Alarm Name | `ha-alb-5xx-errors` |

### CloudWatch Agent (Optional)

Install the CloudWatch Agent on both EC2 instances if you want operating-system-level metrics and log collection.

```bash
sudo dnf install amazon-cloudwatch-agent -y
```

Attach the `CloudWatchAgentServerPolicy` managed policy to the EC2 IAM role if required for publishing metrics and logs.

## 12. SNS Email Notification Configuration

| Setting | Value |
|---|---|
| Service | Amazon SNS |
| Topic Type | Standard |
| Topic Name | `ha-webserver-alerts` |
| Protocol | Email |
| Endpoint | Your email address |

**Important:** Confirm the subscription from your email inbox. Then configure the CloudWatch alarms to send notifications to this SNS topic.

## 13. Network ACL Configuration

Network ACLs provide subnet-level traffic filtering.

For the initial project validation, retain the default Network ACL rules unless you have a specific reason to introduce custom restrictions.

If you create custom NACL rules, remember:

- NACLs are stateless.
- Inbound and outbound rules must both allow the required traffic.
- Rule numbers determine evaluation order.
- Allow the required HTTP/HTTPS and return ephemeral-port traffic.
- Test ALB health checks and website access after every change.

Do not apply restrictive rules without accounting for return traffic.

## 14. Architecture Traffic Flow

```text
Internet User
     |
     v
Internet Gateway
     |
     v
Application Load Balancer
Public Subnets: AZ 1a and AZ 1b
     |
     v
Target Group: ha-web-tg
     |
     +----------------------+
     |                      |
     v                      v
Private EC2 1a          Private EC2 1b
Apache                  Apache
     |                      |
     +----------+-----------+
                |
                v
          Application Response

Private EC2 outbound traffic:
Private Route Table
        |
        v
Regional NAT Gateway
        |
        v
Internet Gateway
        |
        v
Internet
```

## 15. Configuration Verification Checklist

### Networking

- [ ] VPC created with correct CIDR.
- [ ] DNS resolution and DNS hostnames enabled.
- [ ] Four subnets created in two Availability Zones.
- [ ] Internet Gateway attached.
- [ ] Public route table points to the Internet Gateway.
- [ ] Regional NAT Gateway status is Available.
- [ ] Private route table points to the Regional NAT Gateway.
- [ ] Both private subnets are associated with the private route table.

### Security

- [ ] ALB Security Group allows HTTP traffic.
- [ ] HTTPS inbound rule added if HTTPS is enabled.
- [ ] EC2 Security Group allows HTTP only from ALB Security Group.
- [ ] EC2 instances have no public IP addresses.
- [ ] SSM IAM role attached to both EC2 instances.

### Compute and Load Balancing

- [ ] Both EC2 instances are running.
- [ ] Apache is installed and running on both instances.
- [ ] Both EC2 instances are registered in `ha-web-tg`.
- [ ] Both target health checks show Healthy.
- [ ] ALB status is Active.
- [ ] Website is accessible through the ALB DNS name.

### Monitoring

- [ ] EC2 CPU metrics visible in CloudWatch.
- [ ] ALB metrics visible in CloudWatch.
- [ ] CloudWatch alarms created.
- [ ] SNS email subscription confirmed.
- [ ] Alarm notification tested.

### DNS and HTTPS (Optional)

- [ ] Public hosted zone created.
- [ ] DNS Alias record points to the ALB.
- [ ] ACM certificate status is Issued.
- [ ] HTTPS listener configured on port 443.
- [ ] HTTP-to-HTTPS redirect configured.
- [ ] Website opens using the custom domain over HTTPS.

## 16. Important Cost Considerations

| Resource | Cost Consideration |
|---|---|
| EC2 | Instance running time and storage |
| NAT Gateway | Hourly and data-processing charges |
| ALB | Running time and capacity usage |
| Elastic IP / Public IPv4 | Applicable public IPv4 charges |
| Route 53 | Hosted zone, DNS queries and domain registration |
| CloudWatch | Alarms, logs, dashboards and data ingestion |
| SNS | Usage-dependent notification charges |
| S3 | Storage and requests for optional ALB access logs |

**Before finishing your lab:** Delete resources you no longer need and verify that NAT Gateway and ALB resources are removed. Check current Mumbai Region pricing and your account's Free Tier eligibility.

---

**Configuration document note:** Replace example values such as the domain name with your actual values. Resource IDs, ALB DNS names, certificate ARNs, EIP addresses and EC2 private IP addresses should be recorded from your own AWS Console rather than copied from examples.
