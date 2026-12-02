# Security Groups – AWS Highly Available Web Server

## 1. Overview

Security Groups act as virtual firewalls that control inbound and outbound traffic for AWS resources.

In this project, two separate Security Groups are configured:

1. `ha-alb-sg` – attached to the Application Load Balancer.
2. `ha-ec2-sg` – attached to both private EC2 web servers.

The main security objective is to allow public users to access the application through the ALB while preventing direct public access to the private EC2 instances.

## 2. Security Architecture

```text
                  Internet Users
                        |
                        | HTTP : 80
                        | HTTPS : 443 (optional)
                        v
              Application Load Balancer
                   ha-webserver-alb
                        |
                   ha-alb-sg
                        |
                        | HTTP : 80
                        | Source: ha-alb-sg
                        v
                  Target Group
                    ha-web-tg
                        |
              +---------+---------+
              |                   |
              v                   v
         Private EC2 1       Private EC2 2
         ha-web-ec2-1a       ha-web-ec2-1b
              |                   |
              +---------+---------+
                        |
                    ha-ec2-sg
```

**Traffic flow:** Internet users communicate with the ALB. The ALB forwards requests to private EC2 instances over HTTP port 80.

## 3. Security Group 1 – ALB Security Group

### Basic Configuration

| Setting | Value |
|---|---|
| Security Group Name | `ha-alb-sg` |
| Description | Allow HTTP/HTTPS traffic to ALB |
| VPC | `ha-webserver-vpc` |
| Attached Resource | `ha-webserver-alb` |

### Inbound Rules

| Type | Protocol | Port | Source | Purpose |
|---|---|---|---|---|
| HTTP | TCP | 80 | `0.0.0.0/0` | Allow public HTTP requests |
| HTTPS | TCP | 443 | `0.0.0.0/0` | Allow secure HTTPS requests (when enabled) |

**Why allow `0.0.0.0/0`?**

The ALB is internet-facing. Users from different public networks must be able to access the website.

For the initial learning configuration, HTTP port 80 is used. HTTPS port 443 is added when an ACM certificate and HTTPS listener are configured.

### Outbound Rules

| Type | Protocol | Port | Destination | Purpose |
|---|---|---|---|---|
| HTTP | TCP | 80 | `ha-ec2-sg` | Forward requests to private EC2 instances |

**Why restrict outbound traffic?**

The ALB only needs to communicate with the backend web servers over HTTP port 80 for this application.

Using the EC2 Security Group as the destination limits the permitted backend traffic.

## 4. Security Group 2 – EC2 Security Group

### Basic Configuration

| Setting | Value |
|---|---|
| Security Group Name | `ha-ec2-sg` |
| Description | Allow HTTP only from ALB |
| VPC | `ha-webserver-vpc` |
| Attached Resources | `ha-web-ec2-1a`, `ha-web-ec2-1b` |

### Inbound Rules

| Type | Protocol | Port | Source | Purpose |
|---|---|---|---|---|
| HTTP | TCP | 80 | `ha-alb-sg` | Allow requests from ALB only |

**Important security rule:**

Do not configure HTTP port 80 from `0.0.0.0/0` on the private EC2 instances.

The EC2 instances should accept application traffic only from the ALB Security Group.

### Outbound Rules

| Type | Protocol | Port | Destination | Purpose |
|---|---|---|---|---|
| All Traffic | All | All | `0.0.0.0/0` | Allow outbound connections |

Outbound traffic is required for activities such as:

- Downloading operating-system packages.
- Installing Apache.
- Accessing external services.
- Connecting to required AWS services through appropriate network paths.

Private EC2 internet-bound traffic uses the configured NAT Gateway route.

## 5. How to Create the ALB Security Group

### Console Instructions

1. Sign in to the AWS Management Console.
2. Search for **EC2**.
3. Open the EC2 service.
4. Under **Network & Security**, select **Security Groups**.
5. Click **Create security group**.
6. Enter the following configuration:

| Setting | Value |
|---|---|
| Security Group Name | `ha-alb-sg` |
| Description | Allow HTTP traffic to Application Load Balancer |
| VPC | `ha-webserver-vpc` |

7. Under Inbound rules, click **Add rule**.
8. Select HTTP.
9. Verify port 80.
10. Set Source to `0.0.0.0/0`.
11. Keep the default outbound rule temporarily if required during initial setup.
12. Click **Create security group**.

### Add HTTPS Rule (Optional)

When configuring HTTPS:

1. Open `ha-alb-sg`.
2. Select **Inbound rules**.
3. Click **Edit inbound rules**.
4. Add a new rule.
5. Type: HTTPS.
6. Port: 443.
7. Source: `0.0.0.0/0`.
8. Save the rules.

## 6. How to Create the EC2 Security Group

### Console Instructions

1. Open **EC2 → Security Groups**.
2. Click **Create security group**.
3. Enter:

| Setting | Value |
|---|---|
| Security Group Name | `ha-ec2-sg` |
| Description | Allow HTTP only from ALB |
| VPC | `ha-webserver-vpc` |

4. Under Inbound rules, click **Add rule**.
5. Select HTTP.
6. Verify port 80.
7. Under Source, select Custom.
8. Search for `ha-alb-sg`.
9. Select the ALB Security Group.
10. Keep the default outbound rule for the project.
11. Click **Create security group**.

**Important:** Select the Security Group itself as the source, not the ALB's public IP address or the entire VPC CIDR.

## 7. Restrict ALB Outbound Rules

After creating the EC2 Security Group:

1. Open **EC2 → Security Groups**.
2. Select `ha-alb-sg`.
3. Open the **Outbound rules** tab.
4. Click **Edit outbound rules**.
5. Remove the default unrestricted outbound rule.
6. Add the following:

| Setting | Value |
|---|---|
| Type | HTTP |
| Protocol | TCP |
| Port | 80 |
| Destination | `ha-ec2-sg` |

7. Save the rules.

This allows the ALB to communicate with the EC2 instances on the required application port.

## 8. Final Security Group Configuration

### ALB Security Group – `ha-alb-sg`

| Direction | Protocol | Port | Source / Destination |
|---|---|---|---|
| Inbound | TCP | 80 | `0.0.0.0/0` |
| Inbound (optional) | TCP | 443 | `0.0.0.0/0` |
| Outbound | TCP | 80 | `ha-ec2-sg` |

### EC2 Security Group – `ha-ec2-sg`

| Direction | Protocol | Port | Source / Destination |
|---|---|---|---|
| Inbound | TCP | 80 | `ha-alb-sg` |
| Outbound | All | All | `0.0.0.0/0` |

## 9. Why Are We Not Opening SSH Port 22?

For this project, AWS Systems Manager Session Manager is recommended for private EC2 administration.

Advantages:

- No public IP address required.
- No inbound SSH port 22 rule required.
- No need to expose SSH to the internet.
- Browser-based and CLI-based instance access.
- Supports secure management of private EC2 instances.

The EC2 instances need the appropriate IAM instance role, Systems Manager Agent, and network connectivity to Systems Manager endpoints.

## 10. Security Groups vs Network ACLs

| Feature | Security Group | Network ACL |
|---|---|---|
| Works at | Network interface / instance level | Subnet level |
| Stateful | Yes | No |
| Allow rules | Yes | Yes |
| Deny rules | No | Yes |
| Rule evaluation | All applicable rules are considered | Rules evaluated by rule number |
| Return traffic | Automatically allowed | Must be explicitly allowed |
| Default behavior | Inbound denied, outbound allowed | Default NACL allows all traffic |

**Interview highlight:** Security Groups are stateful, whereas Network ACLs are stateless.

## 11. Validation and Testing

After configuring both Security Groups, perform the following checks.

### Test 1 – Verify ALB Security Group

1. Open EC2 → Security Groups.
2. Select `ha-alb-sg`.
3. Check Inbound rules.
4. Confirm HTTP port 80 is allowed.
5. Confirm HTTPS port 443 is present if HTTPS is enabled.
6. Check Outbound rules.
7. Confirm HTTP port 80 to `ha-ec2-sg`.

### Test 2 – Verify EC2 Security Group

1. Select `ha-ec2-sg`.
2. Open Inbound rules.
3. Confirm HTTP port 80 uses `ha-alb-sg` as its source.
4. Confirm there is no public HTTP rule.
5. Verify the outbound configuration.

### Test 3 – Verify Website Access

Open the ALB DNS name in a browser:

```text
http://<ALB-DNS-NAME>
```

Expected result:

The Apache website should load through the ALB.

### Test 4 – Verify Backend Isolation

The private EC2 instances should not be directly accessible from the public internet.

Check that:

- Both instances have no public IP addresses.
- Their inbound rules allow HTTP only from the ALB Security Group.
- No unrestricted inbound SSH rule exists.

## 12. Troubleshooting

| Problem | Possible Reason | Solution |
|---|---|---|
| Website not opening | ALB inbound rule missing | Allow HTTP 80 from required clients |
| ALB target unhealthy | EC2 inbound rule missing | Allow HTTP 80 from `ha-alb-sg` |
| ALB cannot reach EC2 | Incorrect ALB outbound rule | Allow HTTP 80 to `ha-ec2-sg` |
| Apache not responding | Apache service stopped | Check and start `httpd` |
| Direct EC2 access fails | Private instance has no public IP | This is expected; use ALB or SSM |
| SSM connection fails | IAM role or endpoint connectivity issue | Check SSM role, agent and network access |
| HTTPS not working | Missing 443 rule or certificate/listener issue | Verify ALB SG, ACM certificate and listener |
| Target health check fails | Incorrect path, port or response code | Verify Apache and target group health check settings |

### Useful EC2 Commands

Check Apache status:

```bash
sudo systemctl status httpd
```

Start Apache:

```bash
sudo systemctl start httpd
```

Enable Apache after reboot:

```bash
sudo systemctl enable httpd
```

Check whether port 80 is listening:

```bash
sudo ss -tlnp | grep ':80'
```

Test the local website:

```bash
curl -I http://localhost
```

Expected response:

```text
HTTP/1.1 200 OK
```

## 13. Security Best Practices

1. Follow the principle of least privilege.
2. Never expose private EC2 instances directly to the internet.
3. Use Security Group references instead of broad CIDR rules for backend communication.
4. Avoid opening SSH port 22 to `0.0.0.0/0`.
5. Use Session Manager for private instance access.
6. Enable HTTPS for production-facing applications.
7. Review Security Group rules regularly.
8. Remove unused rules and resources.
9. Use IAM roles instead of storing AWS access keys on EC2.
10. Review Network ACL rules separately because they are stateless.

## 14. Interview Explanation

### How I Configured Security Groups in My Project

"In my AWS Highly Available Web Server project, I created two separate Security Groups: one for the Application Load Balancer and another for the private EC2 instances.

The ALB Security Group allows inbound HTTP traffic on port 80 from the internet. When HTTPS is configured, I also allow inbound traffic on port 443.

The ALB outbound rule allows HTTP traffic on port 80 to the EC2 Security Group.

For the private EC2 instances, I created a separate Security Group that allows inbound HTTP traffic only from the ALB Security Group. I did not allow HTTP traffic directly from the internet.

I also avoided opening SSH port 22 publicly and used AWS Systems Manager Session Manager for private instance administration.

This configuration follows the principle of least privilege and reduces the direct exposure of the backend web servers."

## 15. AWS Cloud Engineer Interview Questions and Answers

**Q1. What is a Security Group in AWS?**

A Security Group is a virtual firewall associated with an EC2 network interface or supported AWS resource. It controls inbound and outbound traffic.

**Q2. Why did you create two Security Groups?**

I created separate Security Groups to apply different traffic rules to the ALB and private EC2 instances. The ALB accepts public web traffic, while EC2 accepts application traffic only from the ALB.

**Q3. Why do you use a Security Group as the source of the EC2 inbound rule?**

It allows traffic from resources associated with the specified Security Group. This avoids maintaining changing ALB IP addresses in the EC2 rules.

**Q4. Why don't you allow HTTP port 80 from `0.0.0.0/0` on EC2?**

Because the EC2 instances are private backend servers. Only the ALB should communicate with them over HTTP.

**Q5. Are Security Groups stateful or stateless?**

Security Groups are stateful. Return traffic for an allowed connection is automatically permitted.

**Q6. What is the difference between Security Groups and NACLs?**

Security Groups operate at the instance or network-interface level and are stateful. NACLs operate at the subnet level and are stateless.

**Q7. Can a Security Group have deny rules?**

No. Security Groups support allow rules. Traffic not explicitly allowed is denied.

**Q8. Can multiple Security Groups be attached to an EC2 instance?**

Yes. Multiple Security Groups can be associated with an EC2 network interface. Their allow rules are aggregated.

**Q9. Why do we restrict ALB outbound traffic?**

To follow least privilege by allowing the ALB to communicate only with the required backend service and port.

**Q10. Why did you avoid opening SSH port 22?**

I used AWS Systems Manager Session Manager to access private EC2 instances without exposing SSH to the internet.

**Q11. What happens if the EC2 Security Group does not allow traffic from the ALB Security Group?**

The ALB cannot establish the backend connection. Target health checks may fail, and users may receive errors such as 503.

**Q12. Does a Security Group replace a Network ACL?**

No. They provide different layers of network protection and can be used together.

**Q13. What is the principle of least privilege?**

It means granting only the minimum permissions and network access required for a resource to perform its task.

**Q14. If you change a Security Group rule, do you need to restart EC2?**

No. Security Group rule changes are applied automatically; restarting the instance is not normally required.

**Q15. How would you troubleshoot an unhealthy ALB target caused by Security Groups?**

I would verify the ALB Security Group outbound rule, EC2 Security Group inbound rule, target port, health check path, and Apache service status.

## 16. Completion Checklist

- [ ] Created `ha-alb-sg`.
- [ ] Configured ALB inbound HTTP rule.
- [ ] Configured optional HTTPS inbound rule.
- [ ] Created `ha-ec2-sg`.
- [ ] Allowed HTTP only from `ha-alb-sg` to EC2.
- [ ] Restricted ALB outbound traffic to EC2 on port 80.
- [ ] Attached both Security Groups to the correct resources.
- [ ] Verified that EC2 has no public inbound HTTP or SSH access.
- [ ] Tested the application through the ALB DNS name.
- [ ] Verified both ALB targets are healthy.

## 17. Conclusion

This Security Group configuration provides controlled communication between internet users, the Application Load Balancer, and private EC2 web servers.

By separating the ALB and EC2 Security Groups, using Security Group references, and avoiding direct public access to backend instances, the project follows important AWS network security practices.
