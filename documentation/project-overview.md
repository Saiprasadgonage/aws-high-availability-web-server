# Project Overview: Highly Available Web Server on AWS EC2

## 1. Project Introduction

This project demonstrates how to deploy a highly available web application infrastructure on Amazon Web Services (AWS).

The architecture uses an internet-facing Application Load Balancer (ALB) to distribute incoming traffic across two EC2 web servers deployed in private subnets across two Availability Zones.

The EC2 instances do not have public IP addresses. They receive application traffic only through the ALB.

## 2. Project Objectives

- Build a custom AWS VPC.
- Create public and private subnets across two Availability Zones.
- Configure Internet Gateway and NAT Gateway.
- Deploy two EC2 web servers in private subnets.
- Configure Application Load Balancer.
- Implement security using Security Groups and Network ACLs.
- Monitor infrastructure using Amazon CloudWatch.
- Configure email notifications using Amazon SNS.
- Test application availability and troubleshoot connectivity.

## 3. AWS Architecture

### Architecture Diagram

```text
                     Internet Users
                           |
                           |
                    Internet Gateway
                           |
             Application Load Balancer
                  (Public Subnets)
                    /           \
                   /             \
          Availability Zone A   Availability Zone B
                 |                     |
           Private Subnet         Private Subnet
                 |                     |
             EC2 Web 1             EC2 Web 2
              Apache                Apache
                 \                     /
                  \                   /
                   Application Responses

          Private EC2 outbound internet traffic
                           |
                      NAT Gateway
                           |
                    Internet Gateway

       CloudWatch Monitoring → SNS Email Alerts
```

## 4. AWS Services Used

| AWS Service | Purpose |
|---|---|
| Amazon VPC | Isolated virtual network |
| Public Subnets | Host the Application Load Balancer and NAT Gateway |
| Private Subnets | Host EC2 web servers |
| Internet Gateway | Internet connectivity for public resources |
| NAT Gateway | Outbound internet access for private EC2 instances |
| Amazon EC2 | Hosts the Apache web servers |
| Security Groups | Controls instance and ALB traffic |
| Network ACLs | Subnet-level traffic filtering |
| Application Load Balancer | Distributes incoming application traffic |
| Target Group | Registers and performs health checks on EC2 instances |
| Amazon CloudWatch | Monitors infrastructure metrics |
| Amazon SNS | Sends email notifications |

## 5. Network Configuration

**AWS Region:** Asia Pacific (Mumbai) – `ap-south-1`

**VPC Configuration**

| Resource | Name | CIDR |
|---|---|---|
| VPC | ha-webserver-vpc | 10.0.0.0/16 |
| Public Subnet A | ha-public-subnet-1a | 10.0.1.0/24 |
| Private Subnet A | ha-private-subnet-1a | 10.0.2.0/24 |
| Public Subnet B | ha-public-subnet-1b | 10.0.3.0/24 |
| Private Subnet B | ha-private-subnet-1b | 10.0.4.0/24 |

**Availability Zones**

- AZ A: `ap-south-1a`
- AZ B: `ap-south-1b`

## 6. Application Traffic Flow

1. A user accesses the application through the ALB DNS name.
2. The Internet Gateway enables internet connectivity to the public ALB.
3. The ALB forwards the HTTP request to a healthy EC2 instance.
4. The EC2 instance processes the request using Apache.
5. The response returns through the ALB to the user.
6. If one registered EC2 instance becomes unhealthy, the ALB can route requests to another healthy target.

## 7. Security Implementation

- ALB Security Group allows inbound HTTP traffic on port 80.
- EC2 Security Group allows inbound HTTP traffic only from the ALB Security Group.
- EC2 instances are deployed without public IP addresses.
- NAT Gateway provides outbound internet connectivity for private instances.
- Network ACLs provide additional subnet-level traffic filtering.
- Systems Manager Session Manager can be used for instance administration without exposing SSH publicly.

## 8. High Availability Design

The application uses two EC2 instances deployed across separate Availability Zones.

The Application Load Balancer checks target health and distributes requests to healthy instances.

**Important architecture note:** This learning implementation uses one NAT Gateway to control costs. A single zonal NAT Gateway is an availability dependency and does not provide full multi-AZ NAT resilience. For stronger production availability, use a NAT Gateway in each Availability Zone or an appropriate regional NAT design.

## 9. Monitoring and Notifications

Amazon CloudWatch can monitor:

- EC2 CPU utilization.
- EC2 instance status checks.
- ALB request count.
- ALB target health.
- ALB response time.

Amazon SNS can send email notifications when configured CloudWatch alarms enter an alarm state.

## 10. Expected Outcome

After completing this project:

- Users can access the web application through the ALB DNS endpoint.
- Requests are distributed across two private EC2 web servers.
- EC2 instances are not directly exposed to the public internet.
- Private instances can access required external services through NAT.
- Unhealthy targets can be removed from ALB traffic routing.
- CloudWatch and SNS provide monitoring and alerting capabilities.

## 11. Skills Demonstrated

- AWS VPC networking
- Subnet design and CIDR planning
- Route Tables and Internet Gateway
- NAT Gateway configuration
- EC2 deployment and User Data
- Apache web server configuration
- Application Load Balancer
- Target Groups and Health Checks
- Security Groups and Network ACLs
- CloudWatch monitoring
- SNS notifications
- AWS troubleshooting and infrastructure validation

## 12. Project Conclusion

This project demonstrates practical AWS cloud infrastructure skills by building a web server architecture with public and private networking, traffic distribution, security controls, monitoring, and multi-AZ application deployment.

It provides hands-on experience relevant to AWS Cloud Engineer and Junior DevOps Engineer roles.
