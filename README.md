# AWS High Availability Web Server Project

## Project Overview

This project demonstrates how to deploy a highly available web server architecture on AWS using multiple Availability Zones.

The application runs on two private EC2 instances in separate Availability Zones. An internet-facing Application Load Balancer (ALB) distributes incoming HTTP traffic between healthy application instances.

The architecture uses a VPC, public and private subnets, Internet Gateway, NAT Gateway, Security Groups, IAM Role, Systems Manager Session Manager, EC2, Target Groups and Application Load Balancer.

**Project type:** AWS Cloud Engineering / Networking / Infrastructure

**AWS Region:** Asia Pacific (Mumbai) — `ap-south-1`

**Application protocol:** HTTP

## Architecture

![AWS High Availability Web Server Architecture](architecture/architecture-diagram.png)

### Traffic Flow

1. A user sends an HTTP request to the Application Load Balancer.
2. The ALB receives the request through its public subnets.
3. The ALB forwards the request to the target group.
4. The target group distributes requests to healthy EC2 instances.
5. Apache serves the web page from the selected EC2 instance.
6. If one application target becomes unhealthy, the ALB stops routing new requests to that target.
7. Private EC2 instances use the NAT Gateway for outbound internet access when required.

## AWS Services Used

| AWS Service | Purpose |
|---|---|
| Amazon VPC | Isolated networking environment |
| Public Subnets | ALB and NAT Gateway placement |
| Private Subnets | Host application EC2 instances |
| Internet Gateway | Internet connectivity for public subnet resources |
| NAT Gateway | Outbound internet connectivity for private instances |
| Route Tables | Control network traffic routing |
| Security Groups | Control inbound and outbound traffic |
| Amazon EC2 | Hosts Apache web servers |
| IAM Role | Grants EC2 permissions for Systems Manager |
| AWS Systems Manager | Secure instance access without public SSH |
| Application Load Balancer | Distributes incoming HTTP traffic |
| Target Group | Registers EC2 instances and performs health checks |

## Network Configuration

**VPC**
- Name: `ha-webserver-vpc`
- CIDR: `10.0.0.0/16`

**Private Subnet 1**
- Name: `ha-private-subnet-1a`
- CIDR: `10.0.2.0/24`
- Availability Zone: `ap-south-1a`

**Private Subnet 2**
- Name: `ha-private-subnet-1b`
- CIDR: `10.0.4.0/24`
- Availability Zone: `ap-south-1b`

The architecture also includes public subnets in both Availability Zones for the internet-facing load balancer.

## EC2 Configuration

Two EC2 instances were deployed in separate Availability Zones.

| Configuration | Instance 1 | Instance 2 |
|---|---|---|
| Name | ha-web-ec2-1a | ha-web-ec2-1b |
| Availability Zone | ap-south-1a | ap-south-1b |
| Subnet | Private | Private |
| Operating System | Amazon Linux 2023 | Amazon Linux 2023 |
| Web Server | Apache HTTP Server | Apache HTTP Server |
| Public IP | Disabled | Disabled |

Both instances use an IAM role with `AmazonSSMManagedInstanceCore` to support Session Manager access.

## Security Configuration

### ALB Security Group
- Allows inbound HTTP traffic on TCP port 80.
- Allows traffic from internet users.
- Allows the load balancer to communicate with backend instances.

### EC2 Security Group
- Allows inbound HTTP TCP port 80 only from the ALB security group.
- Does not expose SSH port 22 to the public internet.
- EC2 instances do not have public IPv4 addresses.

### Secure Instance Access
AWS Systems Manager Session Manager was used to connect to the private EC2 instances without requiring a public IP address or inbound SSH access.

## NAT Gateway and Routing

The public route table sends internet-bound traffic to the Internet Gateway.

The private route table sends internet-bound traffic to the NAT Gateway.

This allows private EC2 instances to access external resources for operations such as package installation and updates without making the instances directly accessible from the internet.

## Application Load Balancer

**Load Balancer:** `ha-webserver-alb`

**Target Group:** `ha-web-tg`

**Listener:** HTTP : 80

**Target Protocol:** HTTP : 80

**Health Check Path:** `/`

Both EC2 instances are registered as targets. The ALB uses health checks to determine whether an instance can receive new requests.

## Testing and Validation

The following tests were performed:

- Verified VPC, subnet and route table configuration.
- Verified NAT Gateway availability and private-subnet outbound connectivity.
- Connected to private EC2 instances using Systems Manager Session Manager.
- Verified Apache installation and service status.
- Verified the application using `curl http://localhost`.
- Registered both EC2 instances in the target group.
- Verified that both targets became Healthy.
- Accessed the application using the ALB DNS name.
- Performed a failover test by stopping Apache on one EC2 instance.
- Verified that the ALB routed new requests to the remaining healthy instance.
- Restarted Apache and verified that the target became Healthy again.

## Failover Test

To simulate an application failure:

```bash
sudo systemctl stop httpd
```

After the target becomes unhealthy, send requests to the ALB DNS name. The ALB should route new requests to the healthy instance.

To restore the application:

```bash
sudo systemctl start httpd
```

Check the target group and wait for the instance to become Healthy again.

## Important Learnings

Through this project, I gained practical experience with:

- VPC and subnet design.
- Public and private networking.
- Internet Gateway and NAT Gateway configuration.
- Route table associations and routing.
- Security Group design and least-privilege access.
- IAM roles for EC2.
- Secure private-instance administration using Systems Manager.
- Apache installation and Linux service management.
- Application Load Balancer configuration.
- Target group health checks.
- Multi-AZ architecture and failover testing.
- AWS troubleshooting and validation.

## Current Project Scope

**Implemented:** VPC, public/private subnets, Internet Gateway, NAT Gateway, route tables, Security Groups, private EC2 instances, Apache, IAM role, Session Manager, Target Group, Application Load Balancer, HTTP access and failover testing.

**Not implemented in this version:** Custom domain with Route 53, HTTPS with ACM, CloudWatch dashboard and alarms.

These can be added as future improvements.

## Future Improvements

- Configure HTTPS using AWS Certificate Manager.
- Configure a custom domain using Route 53.
- Add CloudWatch dashboards, alarms and application logs.
- Implement an EC2 Auto Scaling Group across multiple Availability Zones.
- Automate infrastructure provisioning using Terraform or AWS CloudFormation.
- Add AWS WAF for web application protection.
- Implement a CI/CD pipeline for application deployment.

## Cleanup

AWS resources should be deleted after completing the lab to avoid unnecessary charges.

Refer to [documentation/cleanup.md](documentation/cleanup.md) for the cleanup procedure.

---

**Project focus:** Practical AWS Cloud Engineering, Networking, Security and High Availability.


