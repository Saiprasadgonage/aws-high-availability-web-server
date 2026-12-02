# Testing and Validation – Highly Available Web Server on AWS

## 1. Overview

This document explains how to test and validate the Highly Available Web Server deployed on AWS.

The objective is to verify that:

- The Application Load Balancer (ALB) is accessible from the internet.
- ALB distributes incoming traffic across two EC2 instances.
- Both EC2 instances are running in private subnets across different Availability Zones.
- Target group health checks report healthy instances.
- Private EC2 instances are not directly accessible from the internet.
- EC2 instances can access the internet for outbound updates through the NAT Gateway.
- CloudWatch monitoring and alarms work as expected.

## 2. Architecture Under Testing

```text
                    Internet Users
                          |
                          v
                 Internet Gateway
                          |
                          v
              Application Load Balancer
                    (Public Subnets)
                          |
               +----------+----------+
               |                     |
               v                     v
          Target Group          Target Group
               |                     |
               v                     v
          EC2 Instance 1        EC2 Instance 2
          Private Subnet 1      Private Subnet 2
          ap-south-1a           ap-south-1b
               |                     |
               +----------+----------+
                          |
                    Outbound Traffic
                          |
                          v
                     NAT Gateway
                          |
                          v
                       Internet

                 CloudWatch Monitoring
                          |
                          v
                    SNS Notifications
```

## 3. AWS Resources to Validate

| Resource | Name |
|---|---|
| Region | ap-south-1 (Mumbai) |
| VPC | ha-webserver-vpc |
| VPC CIDR | 10.0.0.0/16 |
| Public Subnet 1 | ha-public-subnet-1a |
| Public Subnet 2 | ha-public-subnet-1b |
| Private Subnet 1 | ha-private-subnet-1a |
| Private Subnet 2 | ha-private-subnet-1b |
| Internet Gateway | ha-webserver-igw |
| NAT Gateway | ha-webserver-nat |
| ALB | ha-webserver-alb |
| Target Group | ha-web-tg |
| ALB Security Group | ha-alb-sg |
| EC2 Security Group | ha-ec2-sg |
| EC2 Instance 1 | ha-web-ec2-1a |
| EC2 Instance 2 | ha-web-ec2-1b |
| IAM Role | ha-ec2-ssm-role |
| SNS Topic | ha-webserver-alerts |

## 4. Test 1 – Verify EC2 Instances

### Objective

Confirm that both EC2 instances are running and placed in separate Availability Zones.

### Steps

1. Open AWS Management Console.
2. Search for **EC2**.
3. Select **Instances** from the left navigation.
4. Locate `ha-web-ec2-1a`.
5. Verify its state is `Running`.
6. Verify its Availability Zone is `ap-south-1a`.
7. Verify it has a private IPv4 address.
8. Confirm that it does not have a public IPv4 address.
9. Repeat the same checks for `ha-web-ec2-1b`.
10. Verify its Availability Zone is `ap-south-1b`.

### Expected Result

| Validation | EC2 1a | EC2 1b |
|---|---|---|
| Instance state | Running | Running |
| Availability Zone | ap-south-1a | ap-south-1b |
| Private IP | Available | Available |
| Public IP | Not assigned | Not assigned |
| Subnet | Private 1a | Private 1b |

**Why is this important?**

Running instances in different Availability Zones helps reduce the impact of an individual AZ failure.

## 5. Test 2 – Connect to EC2 Using Session Manager

### Objective

Verify that you can securely access private EC2 instances without opening SSH port 22 to the internet.

### Steps

1. Open **EC2 → Instances**.
2. Select `ha-web-ec2-1a`.
3. Click **Connect**.
4. Select the **Session Manager** tab.
5. Click **Connect**.
6. A terminal session should open.
7. Repeat the process for `ha-web-ec2-1b`.

### Commands

Check the hostname:

```bash
hostname
```

Check the private IP:

```bash
hostname -I
```

Check the operating system:

```bash
cat /etc/os-release
```

Check Apache service status:

```bash
sudo systemctl status httpd
```

### Expected Result

- Session Manager connects successfully.
- The hostname identifies the selected instance.
- A private IP address is displayed.
- Apache is active and running.

**Why use Session Manager?**

Session Manager provides managed access without requiring a public IP address or inbound SSH access. The instance needs the appropriate IAM permissions, SSM Agent, and network connectivity to the Systems Manager service.

## 6. Test 3 – Verify Apache Web Server

### Objective

Confirm that the Apache web server is installed and serving the expected webpage on both EC2 instances.

### Step 1: Connect to the first EC2 instance

Use Session Manager.

### Step 2: Check Apache

```bash
sudo systemctl status httpd
```

If Apache is not running:

```bash
sudo systemctl start httpd
```

Enable Apache at boot:

```bash
sudo systemctl enable httpd
```

### Step 3: Check the webpage

```bash
curl http://localhost
```

Expected result: the HTML content of the webpage should appear.

### Step 4: Identify each instance on the webpage

For easier load-balancing validation, use a different page on each instance.

On EC2 1a:

```bash
echo "<h1>Welcome to AWS Web Server - EC2 AZ 1a</h1>" | sudo tee /var/www/html/index.html
```

On EC2 1b:

```bash
echo "<h1>Welcome to AWS Web Server - EC2 AZ 1b</h1>" | sudo tee /var/www/html/index.html
```

Check each instance locally:

```bash
curl http://localhost
```

### Expected Result

EC2 1a:

```html
Welcome to AWS Web Server - EC2 AZ 1a
```

EC2 1b:

```html
Welcome to AWS Web Server - EC2 AZ 1b
```

**Why do we use different webpages?**

It makes it easier to identify which EC2 instance is responding to an incoming request through the ALB.

## 7. Test 4 – Verify Target Group Health

### Objective

Confirm that both EC2 instances are registered and passing ALB health checks.

### Steps

1. Open **EC2 Console**.
2. Select **Target Groups** under Load Balancing.
3. Open `ha-web-tg`.
4. Select the **Targets** tab.
5. Check the registered instances.

### Expected Result

| Target | Port | Availability Zone | Health |
|---|---:|---|---|
| ha-web-ec2-1a | 80 | ap-south-1a | Healthy |
| ha-web-ec2-1b | 80 | ap-south-1b | Healthy |

The target health should show:

```text
Healthy
```

### Health Check Configuration

| Setting | Value |
|---|---|
| Protocol | HTTP |
| Path | / |
| Port | Traffic port |
| Success code | 200 |
| Interval | 30 seconds |
| Timeout | 5 seconds |
| Healthy threshold | 2 |
| Unhealthy threshold | 2 |

**Why is this important?**

The ALB uses target health checks to determine whether an EC2 instance can receive requests. An unhealthy target is not normally selected for new requests when healthy targets are available.

## 8. Test 5 – Verify ALB Access from the Internet

### Objective

Verify that users can access the web application through the internet-facing Application Load Balancer.

### Steps

1. Open **EC2 → Load Balancers**.
2. Select `ha-webserver-alb`.
3. Open its **Details** section.
4. Copy the **DNS name**.
5. Open a browser.
6. Paste the DNS name with `http://`.

Example:

```text
http://<ALB-DNS-NAME>
```

You can also test using a terminal:

```bash
curl http://<ALB-DNS-NAME>
```

Replace `<ALB-DNS-NAME>` with your actual ALB DNS name.

### Expected Result

The browser should display the webpage served by one of the EC2 instances.

Example:

```html
Welcome to AWS Web Server - EC2 AZ 1a
```

or

```html
Welcome to AWS Web Server - EC2 AZ 1b
```

**Important:** Access the application through the ALB DNS name, not through the private EC2 IP addresses.

## 9. Test 6 – Verify Load Balancing

### Objective

Verify that the ALB distributes incoming requests across registered healthy EC2 instances.

### Method 1: Browser Testing

1. Open the ALB DNS name.
2. Refresh the page multiple times.
3. Observe the instance identifier shown on the page.
4. Check whether responses from both instances appear.

### Method 2: Using curl

Run:

```bash
for i in {1..20}; do
  curl -s http://<ALB-DNS-NAME>
  echo
done
```

Replace `<ALB-DNS-NAME>` with your actual DNS name.

### Expected Result

You should see responses from the registered instances, for example:

```text
Welcome to AWS Web Server - EC2 AZ 1a
Welcome to AWS Web Server - EC2 AZ 1b
Welcome to AWS Web Server - EC2 AZ 1a
Welcome to AWS Web Server - EC2 AZ 1b
```

**Note:** Do not expect strict alternation. ALB uses its configured routing behavior, and connection reuse, request distribution, stickiness, and target health can affect which instance responds. If responses appear from only one instance, investigate before concluding that load balancing is broken.

## 10. Test 7 – Verify Private EC2 Security

### Objective

Confirm that private EC2 instances cannot be accessed directly from the public internet.

### Steps

1. Open **EC2 → Instances**.
2. Select `ha-web-ec2-1a`.
3. Check its networking details.
4. Confirm that no public IPv4 address is assigned.
5. Check the attached security group `ha-ec2-sg`.
6. Verify that inbound HTTP port 80 allows traffic only from `ha-alb-sg`.
7. Verify that there is no public SSH inbound rule.

Repeat for the second instance.

### Expected Security Group Configuration

**ALB Security Group – ha-alb-sg**

| Type | Port | Source |
|---|---:|---|
| HTTP | 80 | 0.0.0.0/0 |
| HTTPS (optional) | 443 | 0.0.0.0/0 |

**EC2 Security Group – ha-ec2-sg**

| Type | Port | Source |
|---|---:|---|
| HTTP | 80 | ha-alb-sg |

### Expected Result

- Public users can access the ALB.
- EC2 instances do not have public IP addresses.
- EC2 HTTP access is restricted to traffic from the ALB security group.
- SSH port 22 is not publicly exposed.

## 11. Test 8 – Verify NAT Gateway Connectivity

### Objective

Confirm that private EC2 instances can initiate outbound internet connections through the NAT Gateway.

### Steps

1. Connect to a private EC2 instance using Session Manager.
2. Run:

```bash
curl -I https://aws.amazon.com
```

3. Check whether the command returns an HTTP response.

You can also test DNS resolution:

```bash
getent hosts aws.amazon.com
```

### Expected Result

- DNS resolution works.
- The HTTPS request receives an HTTP response.
- The private EC2 instance does not need a public IP address for this outbound connection.

### Verify Private Route Table

Open **VPC → Route Tables**.

Select `ha-private-rt`.

Check the routes:

| Destination | Target |
|---|---|
| 10.0.0.0/16 | local |
| 0.0.0.0/0 | NAT Gateway |

### Important

A successful outbound request does not prove that inbound internet access to the private EC2 instance is enabled. NAT Gateway allows connections initiated from the private subnet; it does not provide unsolicited inbound connectivity.

## 12. Test 9 – Verify High Availability by Simulating an Unhealthy Target

### Objective

Understand how the ALB behaves when one EC2 target becomes unhealthy.

**Warning:** Perform this test only in your lab environment. It temporarily makes one web server unavailable.

### Steps

1. Confirm that both targets are healthy.
2. Connect to `ha-web-ec2-1a` through Session Manager.
3. Stop Apache:

```bash
sudo systemctl stop httpd
```

4. Open **EC2 → Target Groups**.
5. Select `ha-web-tg`.
6. Open the **Targets** tab.
7. Wait for health checks to detect the failure.

### Expected Result

The first EC2 target should eventually show:

```text
Unhealthy
```

The second target should remain:

```text
Healthy
```

Now open the ALB DNS name in your browser.

The application should continue responding through the remaining healthy target.

### Restore the First Instance

Reconnect to EC2 1a and run:

```bash
sudo systemctl start httpd
```

Check Apache:

```bash
sudo systemctl status httpd
```

Wait until the target group reports the instance as:

```text
Healthy
```

### Important Understanding

This test demonstrates application-level target failover. It does not simulate a complete Availability Zone failure or prove that every AWS component is highly available.

## 13. Test 10 – Verify CloudWatch Monitoring

### Objective

Confirm that CloudWatch receives metrics for the ALB and EC2 instances.

### Steps

1. Open **CloudWatch**.
2. Select **Metrics**.
3. Open **All metrics**.
4. Check the EC2 metrics.
5. Locate `CPUUtilization`.
6. Select the metrics for both EC2 instances.
7. Open the Load Balancer metrics.
8. Locate the metrics for your ALB and target group.

### Important Metrics

| Metric | Purpose |
|---|---|
| CPUUtilization | Monitors EC2 CPU usage |
| HealthyHostCount | Counts healthy targets |
| UnHealthyHostCount | Counts unhealthy targets |
| HTTPCode_ELB_5XX_Count | Counts ALB-generated 5XX responses |
| RequestCount | Tracks requests received by the ALB |
| TargetResponseTime | Measures target response time |

### Expected Result

- EC2 metrics are available.
- ALB metrics are available.
- Target health metrics reflect the target group status.
- Metrics can be used to create CloudWatch alarms.

**Note:** Memory and disk usage are not standard EC2 metrics by default. They generally require the CloudWatch Agent.

## 14. Test 11 – Verify CloudWatch Alarms and SNS Notifications

### Objective

Confirm that monitoring alarms are configured and notifications can reach the subscribed email address.

### Alarm Configuration

| Alarm | Metric | Condition |
|---|---|---|
| ha-ec2-1a-high-cpu | CPUUtilization | Greater than 80% |
| ha-ec2-1b-high-cpu | CPUUtilization | Greater than 80% |
| ha-webserver-unhealthy-targets | UnHealthyHostCount | Greater than or equal to 1 |
| ha-alb-5xx-errors | HTTPCode_ELB_5XX_Count | Greater than 0 |

### Steps

1. Open **CloudWatch → Alarms → All alarms**.
2. Locate the alarms listed above.
3. Verify their metric, threshold, and evaluation periods.
4. Confirm that the alarm action points to the SNS topic `ha-webserver-alerts`.
5. Open **SNS → Topics**.
6. Select `ha-webserver-alerts`.
7. Open its subscriptions.
8. Confirm the email subscription is in the `Confirmed` state.

### Expected Result

- Alarms are configured.
- SNS topic is associated with the alarm actions.
- Email subscription is confirmed.

### Important

An alarm being in the `OK` state does not prove that an email notification was delivered. For an end-to-end notification test, use the alarm's supported test capability if available, or deliberately trigger a safe test condition and verify the notification. Restore the original configuration afterward.

## 15. Complete Validation Checklist

Use this checklist before marking the project complete.

### Network Validation

- [ ] VPC is available.
- [ ] Two public subnets exist in separate AZs.
- [ ] Two private subnets exist in separate AZs.
- [ ] Internet Gateway is attached to the VPC.
- [ ] Public route table points to the Internet Gateway.
- [ ] Private route table points to the NAT Gateway.
- [ ] Both public subnets are associated with the public route table.
- [ ] Both private subnets are associated with the private route table.

### EC2 Validation

- [ ] Both EC2 instances are running.
- [ ] Instances are deployed in separate AZs.
- [ ] Instances do not have public IP addresses.
- [ ] Apache is installed and running.
- [ ] Session Manager access works.

### ALB Validation

- [ ] ALB is internet-facing.
- [ ] ALB is associated with both public subnets.
- [ ] Target group is configured.
- [ ] Both EC2 instances are registered.
- [ ] Both targets are healthy.
- [ ] ALB DNS name is accessible.
- [ ] Requests reach the web servers.

### Security Validation

- [ ] ALB security group permits required inbound traffic.
- [ ] EC2 security group allows HTTP only from the ALB security group.
- [ ] No public SSH rule exists.
- [ ] EC2 instances are private.

### Monitoring Validation

- [ ] CloudWatch EC2 metrics are available.
- [ ] ALB metrics are available.
- [ ] CloudWatch alarms are configured.
- [ ] SNS topic exists.
- [ ] Email subscription is confirmed.

## 16. Troubleshooting Guide

| Problem | Possible Cause | What to Check |
|---|---|---|
| ALB DNS does not open | ALB or listener configuration issue | ALB state, listener, security group |
| Target is unhealthy | Apache stopped or health check failing | Apache service, target port, health check path |
| 502 Bad Gateway | Target connection or application issue | Apache, target health, EC2 security group |
| 503 Service Unavailable | No usable registered targets | Target registration and health |
| Session Manager fails | IAM, SSM Agent, or network issue | IAM role, agent, SSM connectivity |
| EC2 cannot access internet | NAT or route configuration issue | NAT state, private route table, DNS |
| Only one instance responds | Other target may be unhealthy | Target group health and registration |
| SNS email not received | Subscription not confirmed or alarm action issue | SNS subscription and alarm actions |
| CloudWatch metric missing | Wrong dimensions or insufficient data | Metric namespace, instance ID, period |

### Useful Commands

Check Apache status:

```bash
sudo systemctl status httpd
```

Restart Apache:

```bash
sudo systemctl restart httpd
```

Check local web server response:

```bash
curl -I http://localhost
```

Check Apache logs:

```bash
sudo tail -n 50 /var/log/httpd/access_log
sudo tail -n 50 /var/log/httpd/error_log
```

Check DNS:

```bash
getent hosts aws.amazon.com
```

Check outbound HTTPS:

```bash
curl -I https://aws.amazon.com
```

## 17. Interview Explanation

### How did you test your Highly Available Web Server project?

I validated the project layer by layer.

First, I checked the VPC, subnet placement, route tables, Internet Gateway, and NAT Gateway.

Then I verified that both EC2 instances were running in separate Availability Zones and did not have public IP addresses. I connected to the instances using AWS Systems Manager Session Manager and checked that Apache was running.

After that, I verified the ALB listener and target group health checks. I accessed the application through the ALB DNS name and used different webpage content on each EC2 instance to identify which target was responding.

I also stopped Apache on one instance as a controlled failure test. The target group detected the unhealthy instance, and the ALB continued serving requests through the remaining healthy instance.

Finally, I checked CloudWatch metrics, alarms, and SNS notification configuration.

## 18. Interview Questions and Answers

### Q1. How do you verify whether an ALB is working?

I check the ALB state, listener configuration, security group, target group registration, target health, and ALB DNS name.

### Q2. What does a healthy target mean?

It means the target has passed the configured health checks and is eligible to receive traffic.

### Q3. What happens if one EC2 instance becomes unhealthy?

The ALB stops routing new requests to that unhealthy target when healthy targets are available.

### Q4. How did you test load balancing?

I used different webpage content on the two EC2 instances and repeatedly sent requests to the ALB DNS name to identify the responding instance.

### Q5. Does an ALB always distribute requests equally?

No. Request distribution is not guaranteed to be perfectly equal. Routing behavior depends on target health, configured algorithms, connection reuse, and other settings.

### Q6. Why are EC2 instances deployed in private subnets?

To prevent direct public internet access and reduce the attack surface. Users access the application through the public ALB.

### Q7. How can you connect to a private EC2 instance?

I use AWS Systems Manager Session Manager, provided the instance has the required IAM permissions, SSM Agent, and network connectivity.

### Q8. Why is NAT Gateway required?

It allows instances in private subnets to initiate outbound connections to the internet, such as downloading software updates.

### Q9. Does NAT Gateway allow inbound internet connections to private EC2 instances?

No. NAT Gateway supports outbound-initiated connections and their responses, not unsolicited inbound connections.

### Q10. What is the difference between a 502 and 503 error from an ALB?

A 502 commonly indicates a problem communicating with a target or receiving a valid target response. A 503 can occur when the load balancer has no usable registered targets.

### Q11. How do you monitor EC2 instances?

I use CloudWatch metrics such as CPUUtilization and configure alarms for unusual resource usage.

### Q12. How do you monitor unhealthy targets?

I use the `UnHealthyHostCount` CloudWatch metric for the relevant load balancer and target group.

### Q13. How do you receive CloudWatch alarm notifications?

I configure an SNS topic as an alarm action and confirm the email subscription.

### Q14. Does CloudWatch monitor EC2 memory by default?

No. Memory metrics generally require installing and configuring the CloudWatch Agent.

### Q15. Does testing one unhealthy EC2 instance prove complete high availability?

No. It validates target-level failover. Complete HA validation should also consider Availability Zone failures, load balancer configuration, networking, application dependencies, and data-layer availability.

## 19. Final Result

After completing these tests, the project should demonstrate:

- Internet access through an Application Load Balancer.
- Two private EC2 web servers across separate Availability Zones.
- ALB health checks and traffic distribution.
- Restricted access to private EC2 instances.
- Outbound connectivity through a NAT Gateway.
- Monitoring through CloudWatch.
- Notification configuration through SNS.
- Application continuity when one web server becomes unhealthy.

This project demonstrates practical AWS Cloud Engineer skills in VPC networking, EC2, ALB, NAT Gateway, IAM, Systems Manager, security groups, CloudWatch, and SNS.

## 20. Important Cost and Cleanup Reminder

Testing can generate AWS charges. In particular, ALB and NAT Gateway resources can incur costs while running, even when there is little or no traffic.

After completing validation:

1. Remove any temporary test configurations.
2. Restore Apache on both instances.
3. Confirm that both targets are healthy.
4. Review CloudWatch alarms and SNS subscriptions.
5. If you are finished with the project, follow `cleanup.md` to delete resources in the correct order.
6. Check the AWS Billing and Cost Management console for remaining resources and charges.

---

**Project:** Highly Available Web Server on AWS EC2  
**Region:** ap-south-1 (Mumbai)  
**Documentation:** Testing and Validation  
**Purpose:** Demonstrate end-to-end testing, troubleshooting, and high-availability validation for an AWS web application.
