# Troubleshooting – Highly Available Web Server on AWS EC2

## 1. Overview

This document explains how to identify, troubleshoot, and resolve common issues in the Highly Available Web Server deployed on AWS.

The project uses:

- Amazon VPC
- Public and Private Subnets
- Internet Gateway (IGW)
- NAT Gateway
- Application Load Balancer (ALB)
- Amazon EC2
- Security Groups
- IAM Roles
- AWS Systems Manager Session Manager
- Amazon CloudWatch
- Amazon SNS

The objective is to understand how to troubleshoot issues at different layers, including networking, compute, load balancing, security, connectivity, and monitoring.

## 2. Project Architecture

```text
                    Internet Users
                          |
                          v
                 Internet Gateway
                          |
                          v
              Application Load Balancer
                    Public Subnets
                          |
                 +--------+--------+
                 |                 |
                 v                 v
             EC2 - 1a          EC2 - 1b
             Private           Private
             Subnet             Subnet
                 |                 |
                 +--------+--------+
                          |
                     NAT Gateway
                          |
                          v
                       Internet

                 CloudWatch Monitoring
                          |
                          v
                    SNS Notifications
```

## 3. Troubleshooting Methodology

Always troubleshoot from the outside toward the application.

```text
             User Cannot Access Website
                         |
                         v
               Check ALB DNS Resolution
                         |
                         v
                 Check ALB State
                         |
                         v
                Check ALB Listener
                         |
                         v
              Check Target Group Health
                         |
                         v
               Check EC2 Instance State
                         |
                         v
                Check Security Groups
                         |
                         v
               Check Apache Service
                         |
                         v
                Check Route Tables
                         |
                         v
                 Check NAT / IGW
                         |
                         v
                 Identify Root Cause
                         |
                         v
                   Apply Fix
                         |
                         v
                  Test Again
```

**Important:** Do not randomly change security groups, route tables, or network ACLs. First identify the failing layer and then make the smallest required change.

## 4. Issue 1 – ALB DNS Name Is Not Opening

### Problem

When opening the ALB DNS name in a browser, the website does not load.

Example:

```text
http://<ALB-DNS-NAME>
```

### Possible Causes

- ALB is not in the Active state.
- ALB listener is missing or incorrectly configured.
- ALB security group does not allow HTTP traffic.
- ALB is not deployed in the correct public subnets.
- DNS resolution is failing.
- Target group has no healthy targets.

### Troubleshooting Steps

**Step 1: Check ALB state**

1. Open AWS Console.
2. Search for EC2.
3. Select **Load Balancers**.
4. Open `ha-webserver-alb`.
5. Check its state.

Expected:

```text
Active
```

**Step 2: Check ALB listener**

1. Open the ALB.
2. Select the **Listeners and rules** tab.
3. Confirm an HTTP listener exists on port 80.
4. Verify that its default action forwards traffic to `ha-web-tg`.

**Step 3: Check ALB security group**

Open `ha-alb-sg`.

Verify inbound:

| Type | Port | Source |
|---|---:|---|
| HTTP | 80 | 0.0.0.0/0 |

**Step 4: Check target group**

Open `ha-web-tg`.

Verify that registered targets are healthy.

### Expected Result

The ALB DNS name should open the application webpage.

## 5. Issue 2 – Target Group Shows Unhealthy

### Problem

One or both EC2 instances show the following status:

```text
Unhealthy
```

### Possible Causes

- Apache is stopped.
- Apache is not installed.
- Health check path is incorrect.
- EC2 security group does not allow traffic from the ALB.
- Apache is listening on a different port.
- Application is returning an unsuccessful HTTP status code.

### Troubleshooting Steps

**Step 1: Check target group health**

1. Open EC2 Console.
2. Select **Target Groups**.
3. Open `ha-web-tg`.
4. Select **Targets**.
5. Check the health status and reason for failure.

**Step 2: Connect to EC2**

Use Session Manager.

**Step 3: Check Apache**

```bash
sudo systemctl status httpd
```

If stopped:

```bash
sudo systemctl start httpd
```

Enable at boot:

```bash
sudo systemctl enable httpd
```

**Step 4: Test local HTTP response**

```bash
curl -I http://localhost
```

Expected:

```text
HTTP/1.1 200 OK
```

**Step 5: Check EC2 security group**

Open `ha-ec2-sg`.

Verify:

| Type | Port | Source |
|---|---:|---|
| HTTP | 80 | ha-alb-sg |

**Step 6: Check health check configuration**

Open `ha-web-tg` and review:

| Setting | Expected Value |
|---|---|
| Protocol | HTTP |
| Path | / |
| Port | Traffic port |
| Success codes | 200 |
| Interval | 30 seconds |
| Timeout | 5 seconds |

### Expected Result

Both EC2 targets should eventually become:

```text
Healthy
```

## 6. Issue 3 – 502 Bad Gateway

### Problem

The browser displays:

```text
502 Bad Gateway
```

### Meaning

The ALB received a request but encountered a problem communicating with a target or receiving a valid response.

### Possible Causes

- Apache service is stopped.
- Application is not responding correctly.
- EC2 security group blocks ALB traffic.
- Target application is listening on the wrong port.
- Target connection is being reset or closed.

### Troubleshooting Steps

**Step 1: Check target health**

Open `ha-web-tg` and review the target health reason.

**Step 2: Connect to the affected EC2 instance**

Use Session Manager.

**Step 3: Check Apache**

```bash
sudo systemctl status httpd
```

**Step 4: Restart Apache if required**

```bash
sudo systemctl restart httpd
```

**Step 5: Test the local application**

```bash
curl -I http://localhost
```

**Step 6: Review Apache error logs**

```bash
sudo tail -n 50 /var/log/httpd/error_log
```

**Step 7: Check the EC2 security group**

Ensure inbound HTTP port 80 allows the ALB security group as its source.

### Expected Result

The application should return a valid HTTP response and the ALB should be able to communicate with the target.

## 7. Issue 4 – 503 Service Unavailable

### Problem

The ALB returns:

```text
503 Service Unavailable
```

### Meaning

The ALB may have no usable registered targets to handle the request.

### Possible Causes

- Both EC2 targets are unhealthy.
- Targets are not registered.
- Target group is empty.
- No healthy targets are available in the enabled Availability Zones.

### Troubleshooting Steps

1. Open EC2 Console.
2. Select **Target Groups**.
3. Open `ha-web-tg`.
4. Select **Targets**.
5. Verify that both EC2 instances are registered.
6. Check whether they are healthy.
7. Connect to each affected instance using Session Manager.
8. Check Apache status.

```bash
sudo systemctl status httpd
```

If required:

```bash
sudo systemctl restart httpd
```

Test:

```bash
curl -I http://localhost
```

### Expected Result

At least one healthy target should be available to serve traffic. For the intended normal project configuration, both targets should be healthy.

## 8. Issue 5 – Cannot Connect to EC2 Using Session Manager

### Problem

When selecting **EC2 → Connect → Session Manager**, the connection fails.

### Possible Causes

- IAM role is not attached to the instance.
- Required Systems Manager permissions are missing.
- SSM Agent is not running.
- Instance cannot reach Systems Manager endpoints.
- DNS resolution is not working.
- The instance is not registered as a managed node.

### Troubleshooting Steps

**Step 1: Verify IAM role**

1. Open EC2.
2. Select the instance.
3. Open the **Security** tab.
4. Check the attached IAM role.
5. Verify that it is `ha-ec2-ssm-role`.

The role should have the required Systems Manager permissions, such as:

```text
AmazonSSMManagedInstanceCore
```

**Step 2: Verify SSM Agent**

If you have another supported access method, check:

```bash
sudo systemctl status amazon-ssm-agent
```

If stopped:

```bash
sudo systemctl start amazon-ssm-agent
```

**Step 3: Verify Systems Manager managed node**

1. Open AWS Systems Manager.
2. Select **Fleet Manager** or **Managed nodes**.
3. Find the EC2 instance.
4. Check whether it is online.

**Step 4: Verify network connectivity**

Private instances need a network path to the Systems Manager service.

Depending on the architecture, this can be provided by:

- NAT Gateway with appropriate routes and DNS.
- Systems Manager interface VPC endpoints with appropriate security groups and DNS configuration.

### Expected Result

The instance should appear as an online managed node and Session Manager should connect.

## 9. Issue 6 – Private EC2 Cannot Access the Internet

### Problem

From the private EC2 instance, this command fails:

```bash
curl -I https://aws.amazon.com
```

### Possible Causes

- NAT Gateway is not available.
- Private route table does not point to NAT Gateway.
- NAT Gateway is not placed in a public subnet.
- Public subnet route table does not point to the Internet Gateway.
- NAT security or network configuration is incorrect.
- DNS resolution is failing.

### Troubleshooting Steps

**Step 1: Check NAT Gateway**

1. Open VPC Console.
2. Select **NAT Gateways**.
3. Locate `ha-webserver-nat`.
4. Verify its state is:

```text
Available
```

**Step 2: Check private route table**

Open `ha-private-rt`.

Verify:

| Destination | Target |
|---|---|
| 10.0.0.0/16 | local |
| 0.0.0.0/0 | NAT Gateway |

**Step 3: Check public route table**

Open `ha-public-rt`.

Verify:

| Destination | Target |
|---|---|
| 10.0.0.0/16 | local |
| 0.0.0.0/0 | Internet Gateway |

**Step 4: Check DNS**

```bash
getent hosts aws.amazon.com
```

**Step 5: Test HTTPS**

```bash
curl -I https://aws.amazon.com
```

### Expected Result

The private EC2 instance should resolve the hostname and establish an outbound HTTPS connection.

**Important:** The NAT Gateway provides outbound connectivity for private subnet instances. It does not make private EC2 instances directly reachable from the internet.

## 10. Issue 7 – ALB Can Access Only One EC2 Instance

### Problem

The ALB webpage consistently shows the response from only one EC2 instance.

### Possible Causes

- The second target is unhealthy.
- The second instance is not registered.
- The second instance's Apache service is stopped.
- Security group configuration is incorrect.
- Session persistence or connection reuse affects the observed results.

### Troubleshooting Steps

1. Open `ha-web-tg`.
2. Select **Targets**.
3. Verify that both EC2 instances are registered.
4. Check the health status of both.
5. Connect to each instance using Session Manager.
6. Confirm Apache is running.
7. Check that each instance has different webpage content.

Run:

```bash
curl -I http://localhost
```

from both instances.

Then test the ALB again:

```bash
for i in {1..20}; do
  curl -s http://<ALB-DNS-NAME>
  echo
done
```

### Expected Result

Requests should be served by healthy targets according to the ALB routing behavior.

**Note:** ALB does not guarantee strict alternating responses. Do not use a perfectly equal response count as the only proof of load balancing.

## 11. Issue 8 – EC2 Apache Service Is Not Starting

### Problem

The Apache web server does not start.

### Possible Causes

- Apache is not installed.
- Configuration file contains an error.
- Another process is using port 80.
- Incorrect file permissions.
- Apache service configuration is damaged.

### Troubleshooting Steps

**Step 1: Check service**

```bash
sudo systemctl status httpd
```

**Step 2: Check Apache installation**

```bash
httpd -v
```

**Step 3: Install Apache if missing**

For Amazon Linux 2023:

```bash
sudo dnf install httpd -y
```

**Step 4: Validate configuration**

```bash
sudo apachectl configtest
```

Expected:

```text
Syntax OK
```

**Step 5: Start Apache**

```bash
sudo systemctl start httpd
```

**Step 6: Enable Apache**

```bash
sudo systemctl enable httpd
```

**Step 7: Check service again**

```bash
sudo systemctl status httpd
```

### Expected Result

Apache should show:

```text
Active: active (running)
```

## 12. Issue 9 – ALB Health Check Returns 404

### Problem

The target group shows an unhealthy target, and the health check response indicates:

```text
404 Not Found
```

### Possible Causes

- The configured health check path does not exist.
- The document root has no default page.
- The application route is incorrect.

### Troubleshooting Steps

**Step 1: Check the health check path**

Open `ha-web-tg`.

Verify that the health check path is:

```text
/
```

**Step 2: Check the webpage**

Connect to EC2 and run:

```bash
ls -l /var/www/html/
```

**Step 3: Create a test page if required**

```bash
echo "<h1>Welcome to AWS Web Server</h1>" | sudo tee /var/www/html/index.html
```

**Step 4: Test locally**

```bash
curl -I http://localhost/
```

Expected:

```text
HTTP/1.1 200 OK
```

### Expected Result

The health check path should return an HTTP status code accepted by the target group's success-code configuration.

## 13. Issue 10 – Security Group Blocks ALB Traffic

### Problem

The ALB is active, but it cannot communicate with EC2 targets.

### Possible Causes

- EC2 security group does not allow HTTP from the ALB security group.
- ALB security group outbound rule is too restrictive.
- Wrong security group is attached to an instance.
- Wrong security group is attached to the ALB.

### Correct Configuration

**ALB Security Group – ha-alb-sg**

Inbound:

| Type | Port | Source |
|---|---:|---|
| HTTP | 80 | 0.0.0.0/0 |
| HTTPS (optional) | 443 | 0.0.0.0/0 |

Outbound:

| Type | Port | Destination |
|---|---:|---|
| HTTP | 80 | ha-ec2-sg |

**EC2 Security Group – ha-ec2-sg**

Inbound:

| Type | Port | Source |
|---|---:|---|
| HTTP | 80 | ha-alb-sg |

Outbound:

| Type | Port | Destination |
|---|---|---|
| All traffic | All | 0.0.0.0/0 |

### Expected Result

The ALB can communicate with EC2 over HTTP port 80, while direct public HTTP access to the private EC2 instances remains blocked.

## 14. Issue 11 – CloudWatch Metrics Are Missing

### Problem

Expected EC2 or ALB metrics do not appear in CloudWatch.

### Possible Causes

- Wrong AWS Region selected.
- Wrong metric namespace.
- Wrong instance or load balancer dimensions.
- Resource was recently created and metrics are not yet available.
- CloudWatch Agent is not configured for custom guest metrics.

### Troubleshooting Steps

1. Open CloudWatch.
2. Confirm the selected Region is `ap-south-1`.
3. Open **Metrics → All metrics**.
4. Select the correct namespace.
5. Check the instance ID or ALB dimensions.
6. Confirm that the resource is running and generating activity.

### Important

Basic EC2 metrics such as CPU utilization are available through CloudWatch without installing the CloudWatch Agent.

Memory and disk usage generally require the CloudWatch Agent.

## 15. Issue 12 – SNS Email Notification Is Not Received

### Problem

CloudWatch alarm changes state, but the notification email does not arrive.

### Possible Causes

- SNS email subscription is pending confirmation.
- CloudWatch alarm action is not configured.
- Wrong SNS topic is selected.
- Email is filtered into spam.
- Alarm action is disabled.

### Troubleshooting Steps

**Step 1: Check SNS subscription**

1. Open SNS.
2. Select Topics.
3. Open `ha-webserver-alerts`.
4. Check the subscription status.

Expected:

```text
Confirmed
```

**Step 2: Check CloudWatch alarm**

1. Open CloudWatch.
2. Select Alarms.
3. Open the project alarm.
4. Review its alarm actions.
5. Verify that it publishes to `ha-webserver-alerts`.

**Step 3: Check email**

- Check Inbox.
- Check Spam/Junk.
- Verify the email address.

### Expected Result

The confirmed email subscription should receive notifications when the configured alarm action is triggered.

## 16. Issue 13 – EC2 Instance Does Not Have a Public IP

### Problem

A user expects to connect directly to a private EC2 instance from the internet but cannot.

### Explanation

This is expected behavior in the project architecture.

The EC2 instances are deployed in private subnets and do not have public IPv4 addresses.

Users access the application through the public ALB.

Administrators connect through Systems Manager Session Manager.

### Correct Access Flow

```text
Public User
     |
     v
Internet
     |
     v
Public ALB
     |
     v
Private EC2
```

Administrative access:

```text
Administrator
     |
     v
AWS Systems Manager
     |
     v
Private EC2
```

### Expected Result

The private EC2 instances remain inaccessible directly from the public internet.

## 17. Useful Linux Troubleshooting Commands

| Purpose | Command |
|---|---|
| Check Apache status | `sudo systemctl status httpd` |
| Start Apache | `sudo systemctl start httpd` |
| Restart Apache | `sudo systemctl restart httpd` |
| Enable Apache at boot | `sudo systemctl enable httpd` |
| Check Apache version | `httpd -v` |
| Validate Apache config | `sudo apachectl configtest` |
| Check local website | `curl -I http://localhost` |
| Check webpage content | `curl http://localhost` |
| View access logs | `sudo tail -n 50 /var/log/httpd/access_log` |
| View error logs | `sudo tail -n 50 /var/log/httpd/error_log` |
| Check DNS resolution | `getent hosts aws.amazon.com` |
| Test HTTPS connectivity | `curl -I https://aws.amazon.com` |
| Check IP information | `ip addr` |
| Check routing table | `ip route` |
| Check listening ports | `sudo ss -tulpn` |

**AMI note:** These Apache commands apply to the Amazon Linux 2023 design using `httpd`. For Ubuntu-based instances, the package and service names are generally `apache2` rather than `httpd`.

## 18. Common AWS Errors and Their Solutions

| AWS Error / Symptom | Possible Cause | Solution |
|---|---|---|
| Failed to connect to instance | SSM or SSH access configuration | Check SSM role, agent, and endpoints |
| Target failed health checks | Application or health check problem | Check Apache and health check path |
| 502 Bad Gateway | Target connection or response problem | Check application, port, and security group |
| 503 Service Unavailable | No usable healthy targets | Restore at least one healthy target |
| NAT Gateway connectivity failure | Route or NAT configuration | Check NAT state and route tables |
| Cannot delete security group | Resource dependency | Remove dependencies first |
| Cannot delete subnet | Network interface or other dependency | Identify remaining resources |
| CloudWatch alarm has insufficient data | No recent datapoints or wrong dimensions | Verify metric and evaluation configuration |

## 19. Best Practices for Troubleshooting

1. Identify the exact error before making changes.
2. Check AWS resource status first.
3. Troubleshoot one layer at a time.
4. Use Session Manager instead of exposing SSH publicly.
5. Avoid opening security groups to `0.0.0.0/0` for temporary troubleshooting unless absolutely necessary.
6. Do not disable security controls without understanding the impact.
7. Review CloudWatch metrics and logs.
8. Keep the original configuration before changing routes or security rules.
9. Make one change at a time and retest.
10. Restore temporary test changes after troubleshooting.
11. Use AWS CloudTrail when you need to investigate who changed an AWS resource and when.
12. Document the root cause and final resolution.

## 20. Interview Explanation

### How do you troubleshoot an issue in your AWS Highly Available Web Server project?

I follow a layer-by-layer troubleshooting approach.

First, I check whether the ALB is active and whether its listener is configured correctly.

Next, I inspect the target group to confirm that both EC2 instances are registered and healthy.

If a target is unhealthy, I connect to the private EC2 instance through Session Manager and check Apache service status, local HTTP response, application logs, and security group rules.

If private instances cannot access the internet, I verify the NAT Gateway state, private route table, public route table, and DNS resolution.

For monitoring issues, I check CloudWatch metric dimensions, alarm configuration, and SNS subscription status.

I also use CloudWatch and CloudTrail to help investigate application behavior and AWS resource changes.

My approach is to identify the root cause first, make the smallest necessary configuration change, and then validate the application again through the ALB DNS name.

## 21. Interview Questions and Answers

### Q1. What will you check if the ALB DNS name is not opening?

I check ALB state, listener configuration, ALB security group, public subnet configuration, DNS resolution, and target group health.

### Q2. What will you do if the target group shows unhealthy?

I check the health check path, Apache service, EC2 security group, application port, and HTTP response code.

### Q3. What is the difference between HTTP 502 and HTTP 503?

502 generally indicates a problem communicating with a target or receiving a valid response. 503 can occur when no usable targets are available.

### Q4. How do you troubleshoot a NAT Gateway issue?

I verify that the NAT Gateway is available, is in a public subnet, has the required public connectivity, and that the private route table points to it.

### Q5. Why is Session Manager failing?

Possible reasons include missing IAM permissions, SSM Agent problems, an offline managed node, or missing network connectivity to Systems Manager.

### Q6. How do you check whether Apache is running?

I use:

```bash
sudo systemctl status httpd
```

### Q7. How do you check Apache error logs?

I use:

```bash
sudo tail -n 50 /var/log/httpd/error_log
```

### Q8. Why is the target unhealthy even though EC2 is running?

EC2 running status does not guarantee that the application is healthy. Apache could be stopped, the health check path could be wrong, or security group rules could block traffic.

### Q9. How do you identify which EC2 instance is responding?

I configure a different test webpage on each instance and send repeated requests through the ALB DNS name.

### Q10. What is the role of CloudWatch in troubleshooting?

CloudWatch provides metrics, alarms, and logs that help identify resource issues, application problems, and unhealthy targets.

### Q11. What is AWS CloudTrail used for?

CloudTrail records AWS account activity and API events. It helps investigate actions such as changes to security groups, route tables, and other AWS resources.

### Q12. How do you troubleshoot missing memory metrics?

I verify that the CloudWatch Agent is installed, configured, running, and able to publish metrics.

### Q13. Why should you avoid allowing SSH from 0.0.0.0/0?

It exposes SSH to the public internet and increases the attack surface. Session Manager provides a more controlled administrative access method.

### Q14. How do you troubleshoot a website that works on one EC2 but not the other?

I compare Apache status, webpage content, application configuration, security group attachment, target health, and logs on both instances.

### Q15. What is your first step when troubleshooting a production issue?

I identify the affected component and the exact error, check monitoring and resource health, and then isolate the failing layer before changing the configuration.

## 22. Final Troubleshooting Checklist

- [ ] ALB is active.
- [ ] ALB DNS name resolves.
- [ ] ALB listener is configured.
- [ ] ALB security group allows required traffic.
- [ ] Both EC2 instances are running.
- [ ] Both EC2 instances are registered in the target group.
- [ ] Both targets are healthy.
- [ ] Apache is active on both instances.
- [ ] Local HTTP requests return the expected response.
- [ ] Private EC2 instances have no public IP addresses.
- [ ] EC2 security group allows HTTP only from the ALB security group.
- [ ] NAT Gateway is available.
- [ ] Private route table points to NAT Gateway.
- [ ] Session Manager access works.
- [ ] CloudWatch metrics are available.
- [ ] CloudWatch alarms are configured.
- [ ] SNS email subscription is confirmed.

## 23. Conclusion

Troubleshooting is an important skill for an AWS Cloud Engineer.

This project provides practical experience in identifying and resolving issues related to:

- VPC networking.
- Public and private subnet connectivity.
- Internet Gateway and NAT Gateway.
- EC2 and Apache web servers.
- Application Load Balancer.
- Target group health checks.
- Security groups.
- IAM roles and Session Manager.
- CloudWatch monitoring.
- SNS notifications.

Understanding these troubleshooting scenarios helps demonstrate practical AWS knowledge during technical interviews.

---

**Project:** Highly Available Web Server on AWS EC2  
**Region:** ap-south-1 (Mumbai)  
**Documentation:** Troubleshooting Guide  
**Level:** AWS Cloud Engineer – Beginner to 1–2 Years Experience
