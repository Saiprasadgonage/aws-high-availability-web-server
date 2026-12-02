# Cleanup – Delete AWS Highly Available Web Server Resources

## 1. Overview

This document explains how to safely delete all AWS resources created for the **Highly Available Web Server on AWS EC2** project.

The purpose of cleanup is to:

- Avoid unnecessary AWS charges.
- Delete unused AWS infrastructure.
- Remove networking resources in the correct order.
- Delete compute and load-balancing resources.
- Remove monitoring and notification resources.
- Verify that no unwanted project resources remain.

**Important:** AWS resources such as Application Load Balancers and NAT Gateways can incur charges while they exist, even when they are not actively handling traffic.

Before starting, make sure you no longer need the running application or its configuration.

## 2. AWS Resources to Delete

| Resource | Name |
|---|---|
| Region | ap-south-1 (Mumbai) |
| Application Load Balancer | ha-webserver-alb |
| Target Group | ha-web-tg |
| EC2 Instance 1 | ha-web-ec2-1a |
| EC2 Instance 2 | ha-web-ec2-1b |
| NAT Gateway | ha-webserver-nat |
| Elastic IP | Associated with NAT Gateway, if applicable |
| ALB Security Group | ha-alb-sg |
| EC2 Security Group | ha-ec2-sg |
| Public Route Table | ha-public-rt |
| Private Route Table | ha-private-rt |
| Public Subnets | ha-public-subnet-1a, ha-public-subnet-1b |
| Private Subnets | ha-private-subnet-1a, ha-private-subnet-1b |
| Internet Gateway | ha-webserver-igw |
| VPC | ha-webserver-vpc |
| IAM Role | ha-ec2-ssm-role |
| CloudWatch Alarms | Project-related alarms |
| SNS Topic | ha-webserver-alerts |

Also review any optional resources created during Step 10, such as Route 53 records, hosted zones, ACM certificates, CloudWatch dashboards, CloudWatch Agent configurations, and S3 access-log buckets.

## 3. Recommended Cleanup Order

Follow this order to avoid dependency errors.

```text
        START CLEANUP
              |
              v
   1. Stop Application Testing
              |
              v
   2. Delete CloudWatch Alarms
              |
              v
   3. Delete SNS Subscriptions and Topic
              |
              v
   4. Delete CloudWatch Dashboard
              |
              v
   5. Delete ALB
              |
              v
   6. Delete Target Group
              |
              v
   7. Terminate EC2 Instances
              |
              v
   8. Delete NAT Gateway
              |
              v
   9. Release NAT Gateway EIP
              |
              v
  10. Delete Security Groups
              |
              v
  11. Delete Custom Route Tables
              |
              v
  12. Detach and Delete IGW
              |
              v
  13. Delete Subnets
              |
              v
  14. Delete VPC
              |
              v
  15. Delete IAM Role (if unused)
              |
              v
  16. Clean Optional Resources
              |
              v
       VERIFY BILLING
              |
              v
         CLEANUP DONE
```

## 4. Step 1 – Stop Application Testing

Before deleting resources:

1. Stop sending test traffic to the ALB.
2. Finish any required screenshots or project documentation.
3. Save important configuration details.
4. Record the ALB DNS name if you need it for your GitHub documentation.
5. Make sure no one else is using the application.

Do not delete resources until you have saved any project evidence you want to keep.

## 5. Step 2 – Delete CloudWatch Alarms

### Objective

Remove the CloudWatch alarms created for the project.

### Steps

1. Open AWS Management Console.
2. Search for **CloudWatch**.
3. Select **Alarms → All alarms**.
4. Locate the following alarms:

```text
ha-ec2-1a-high-cpu
ha-ec2-1b-high-cpu
ha-webserver-unhealthy-targets
ha-alb-5xx-errors
```

5. Select the project-related alarms.
6. Choose **Actions → Delete**.
7. Confirm deletion.

### Expected Result

The project-specific CloudWatch alarms should no longer appear in the alarm list.

**Note:** Delete only the alarms created for this project. Do not delete alarms used by other applications.

## 6. Step 3 – Delete SNS Subscription and Topic

### Objective

Remove the email notification configuration created for the project.

### Steps

1. Open **Amazon SNS**.
2. Select **Topics**.
3. Open `ha-webserver-alerts`.
4. Review its subscriptions.
5. Delete the project-specific email subscription if required.
6. Return to the Topics page.
7. Select `ha-webserver-alerts`.
8. Choose **Delete**.
9. Confirm deletion.

### Expected Result

The project-specific SNS topic and subscription should be removed.

## 7. Step 4 – Delete CloudWatch Dashboard

If you created a dashboard for this project:

1. Open **CloudWatch**.
2. Select **Dashboards**.
3. Open your project dashboard.
4. Choose **Actions → Delete dashboard**.
5. Confirm deletion.

If you did not create a dashboard, skip this step.

## 8. Step 5 – Delete Application Load Balancer

### Objective

Delete the internet-facing Application Load Balancer.

### Steps

1. Open **EC2 Console**.
2. Select **Load Balancers** under Load Balancing.
3. Select `ha-webserver-alb`.
4. Choose **Actions → Delete load balancer**.
5. Confirm deletion.

### Expected Result

The ALB should disappear from the Load Balancers list after deletion completes.

### Important

Wait until the ALB is fully deleted before attempting to delete its associated target group or security group.

## 9. Step 6 – Delete Target Group

### Objective

Remove the target group associated with the ALB.

### Steps

1. Open **EC2 Console**.
2. Select **Target Groups**.
3. Locate `ha-web-tg`.
4. Select the target group.
5. Choose **Actions → Delete**.
6. Confirm deletion.

### Expected Result

`ha-web-tg` should no longer appear in the target group list.

If deletion is blocked, verify that the target group is not still associated with a load balancer.

## 10. Step 7 – Terminate EC2 Instances

### Objective

Terminate both private EC2 web server instances.

### Steps

1. Open **EC2 → Instances**.
2. Select `ha-web-ec2-1a`.
3. Select `ha-web-ec2-1b`.
4. Choose **Instance state → Terminate instance**.
5. Confirm termination.

### Expected Result

Both instances should eventually show:

```text
Terminated
```

### Important

Terminating an EC2 instance does not necessarily delete every associated resource.

Check the following separately:

- EBS volumes that were configured to be retained.
- Snapshots.
- Additional network interfaces.
- Any separately allocated Elastic IP addresses.

Review each resource before deleting it, especially if it contains data you want to preserve.

## 11. Step 8 – Delete NAT Gateway

### Objective

Delete the NAT Gateway used by the private subnets for outbound internet connectivity.

### Steps

1. Open **VPC Console**.
2. Select **NAT Gateways**.
3. Locate `ha-webserver-nat`.
4. Select the NAT Gateway.
5. Choose **Actions → Delete NAT gateway**.
6. Confirm deletion.

### Expected Result

The NAT Gateway should eventually show:

```text
Deleted
```

### Important

NAT Gateway deletion may take some time.

Do not attempt to release its associated Elastic IP until the NAT Gateway deletion has completed and the address is no longer associated.

## 12. Step 9 – Release Elastic IP

### Objective

Release the Elastic IP associated with the NAT Gateway, if one was allocated for this project.

### Steps

1. Open **EC2 Console**.
2. Select **Network & Security → Elastic IPs**.
3. Locate the address previously associated with the NAT Gateway.
4. Confirm it is no longer associated with a resource.
5. Select the Elastic IP.
6. Choose **Actions → Release Elastic IP addresses**.
7. Confirm release.

### Expected Result

The Elastic IP should disappear from your allocated Elastic IP list.

### Important

Release only the Elastic IP allocated for this project. Do not release an address used by another application.

## 13. Step 10 – Delete Security Groups

### Objective

Remove the two custom security groups created for the project.

### Security Groups

```text
ha-alb-sg
ha-ec2-sg
```

### Steps

1. Open **EC2 Console**.
2. Select **Security Groups**.
3. Locate `ha-alb-sg`.
4. Select it and choose **Actions → Delete security group**.
5. Confirm deletion.
6. Repeat for `ha-ec2-sg`.

### Expected Result

Both project-specific security groups should be deleted.

### Troubleshooting

If AWS does not allow deletion:

- Check whether an ALB still uses the security group.
- Check whether an EC2 instance is still using it.
- Check whether a network interface still references it.
- Check whether another security group has a dependency on it.

Delete or detach the dependent resource first, where appropriate.

Do not delete the VPC's default security group.

## 14. Step 11 – Delete Custom Route Tables

### Objective

Remove the custom public and private route tables.

### Route Tables

```text
ha-public-rt
ha-private-rt
```

### Steps

1. Open **VPC Console**.
2. Select **Route Tables**.
3. Locate `ha-public-rt`.
4. Open **Subnet associations**.
5. Disassociate the public subnets if they are explicitly associated.
6. Return to the route table list.
7. Select `ha-public-rt`.
8. Choose **Actions → Delete route table**.
9. Confirm deletion.
10. Repeat the process for `ha-private-rt`.

### Expected Result

Both custom route tables should be deleted.

### Important

The main route table cannot be deleted while the VPC exists. Do not attempt to delete the VPC's main route table separately.

## 15. Step 12 – Detach and Delete Internet Gateway

### Objective

Remove the Internet Gateway attached to the project VPC.

### Steps

1. Open **VPC Console**.
2. Select **Internet Gateways**.
3. Locate `ha-webserver-igw`.
4. Select it.
5. Choose **Actions → Detach from VPC**.
6. Confirm detachment.
7. Once detached, choose **Actions → Delete internet gateway**.
8. Confirm deletion.

### Expected Result

The Internet Gateway should no longer appear in the Internet Gateways list.

## 16. Step 13 – Delete Subnets

### Objective

Delete all four project subnets.

### Subnets

```text
ha-public-subnet-1a
ha-private-subnet-1a
ha-public-subnet-1b
ha-private-subnet-1b
```

### Steps

1. Open **VPC Console**.
2. Select **Subnets**.
3. Filter by VPC `ha-webserver-vpc`.
4. Select the four project subnets.
5. Choose **Actions → Delete subnet**.
6. Confirm deletion.

### Expected Result

All four project subnets should be removed.

### Important

If deletion fails, check for remaining resources using the subnet, such as:

- Network interfaces.
- NAT Gateways.
- Load balancers.
- EC2 instances.

Delete dependent resources first.

## 17. Step 14 – Delete VPC

### Objective

Delete the project VPC after its dependent resources have been removed.

### Steps

1. Open **VPC Console**.
2. Select **Your VPCs**.
3. Locate `ha-webserver-vpc`.
4. Select the VPC.
5. Choose **Actions → Delete VPC**.
6. Review the resources AWS identifies as dependencies.
7. Resolve any remaining dependencies.
8. Confirm deletion.

### Expected Result

The VPC should no longer appear in the VPC list.

### Important

Do not delete a VPC that contains resources belonging to another project or application.

## 18. Step 15 – Delete IAM Role (If Unused)

### Objective

Remove the EC2 IAM role created for Systems Manager access.

### IAM Role

```text
ha-ec2-ssm-role
```

### Steps

1. Open **IAM Console**.
2. Select **Roles**.
3. Search for `ha-ec2-ssm-role`.
4. Open the role.
5. Confirm that no other EC2 instances or services use it.
6. Remove any project-specific inline policies, if applicable.
7. Detach the managed policy `AmazonSSMManagedInstanceCore` if required.
8. Delete the role.

### Expected Result

The project-specific IAM role should be removed.

### Important

IAM roles can be shared by multiple resources. Delete the role only if it is no longer required by any other application.

## 19. Step 16 – Clean Up Optional Resources

Depending on whether you completed the optional Step 10 configuration, review the following resources.

### Route 53

If you created a public hosted zone specifically for this project:

1. Open **Route 53**.
2. Select **Hosted zones**.
3. Open the project hosted zone.
4. Delete custom records that are no longer required.
5. Delete the hosted zone if you no longer need it.

**Important:** Hosted-zone deletion does not automatically cancel a registered domain. Domain registration and renewal are separate services and must be reviewed separately.

### ACM Certificate

If you requested a certificate for this project:

1. Open **AWS Certificate Manager (ACM)** in `ap-south-1`.
2. Locate the project certificate.
3. Confirm it is not used by another listener or service.
4. Delete the certificate if it is no longer needed.

If the ALB HTTPS listener still uses the certificate, remove that dependency before deletion.

### S3 Access Logs

If you enabled ALB access logging:

1. Open **S3**.
2. Locate the project log bucket.
3. Review the bucket contents.
4. Download or preserve logs if required.
5. Delete the objects and versions if the bucket is no longer needed.
6. Delete the bucket.

**Important:** S3 versioning and object retention settings may require you to delete object versions and delete markers before the bucket can be removed.

### CloudWatch Agent

If you installed the CloudWatch Agent on EC2, the agent is removed when the associated instance and its storage are deleted. Review any separately created CloudWatch configuration or log groups that you no longer need.

### EBS Volumes and Snapshots

Open **EC2 → Elastic Block Store → Volumes** and **Snapshots**.

Review any project-related resources that remain after instance termination. Delete only resources that are no longer required.

## 20. Final Cleanup Verification

After completing the deletion steps, verify the following.

| AWS Service | Verification |
|---|---|
| EC2 Instances | Both instances terminated |
| Load Balancers | ALB deleted |
| Target Groups | Project target group deleted |
| NAT Gateways | NAT Gateway deleted |
| Elastic IPs | Project EIP released |
| Security Groups | Project security groups deleted |
| Route Tables | Custom route tables deleted |
| Internet Gateways | Project IGW deleted |
| Subnets | All four project subnets deleted |
| VPC | Project VPC deleted |
| IAM | Unused project role deleted |
| CloudWatch | Project alarms and dashboard deleted |
| SNS | Project topic and subscription deleted |
| Route 53 | Optional hosted zone and records reviewed |
| ACM | Optional certificate reviewed |
| S3 | Optional access-log bucket reviewed |
| EBS | Unneeded volumes and snapshots reviewed |

## 21. Billing Verification

### Objective

Confirm that no unwanted project resources remain and review any remaining charges.

### Steps

1. Open **AWS Management Console**.
2. Search for **Billing and Cost Management**.
3. Open **Bills**.
4. Select the current billing period.
5. Review charges related to:
   - Amazon EC2
   - Elastic Load Balancing
   - Amazon VPC / NAT Gateway
   - Amazon EBS
   - Amazon CloudWatch
   - Amazon Route 53
   - Amazon S3
   - Amazon SNS
6. Review **Cost Explorer** if available.
7. Check for resources that may still be running in other AWS Regions.

### Important

Deleting a resource does not necessarily remove charges already incurred. Billing data may also take time to update.

Check the AWS Billing console for actual charges rather than assuming that deletion means the bill is zero.

## 22. Common Cleanup Errors and Solutions

| Error | Possible Reason | Solution |
|---|---|---|
| Cannot delete security group | Resource still uses it | Remove resource dependency first |
| Cannot delete route table | Subnet association remains | Disassociate explicitly associated subnets |
| Cannot delete VPC | Dependent resources remain | Review AWS dependency message |
| Cannot delete Internet Gateway | Still attached to VPC | Detach it first |
| Cannot delete target group | Still associated with ALB | Delete ALB first |
| Cannot release Elastic IP | NAT Gateway still uses it | Wait for NAT deletion and disassociation |
| Cannot delete subnet | Network interface still exists | Identify and remove dependent resource |
| Cannot delete IAM role | Role still has dependencies | Remove attachments and confirm it is unused |
| S3 bucket deletion fails | Objects or versions remain | Empty the bucket, including versions and delete markers |

## 23. Interview Explanation

### How did you clean up your AWS project?

After completing testing and validation, I followed a dependency-based cleanup process to avoid AWS deletion errors and unnecessary charges.

First, I deleted CloudWatch alarms, SNS notifications, and the monitoring dashboard.

Next, I deleted the Application Load Balancer and its target group, followed by the EC2 instances.

Then I deleted the NAT Gateway and released its associated Elastic IP after the NAT Gateway was fully deleted.

After removing dependent resources, I deleted the custom security groups, route tables, Internet Gateway, subnets, and finally the VPC.

I also reviewed the IAM role, CloudWatch resources, optional Route 53 and ACM configuration, S3 logs, EBS volumes, and snapshots.

Finally, I checked AWS Billing and Cost Management to identify any remaining project-related charges.

## 24. Interview Questions and Answers

### Q1. Why should you delete a NAT Gateway when it is not in use?

A NAT Gateway can incur hourly and data-processing charges while it exists. Deleting an unused NAT Gateway helps prevent unnecessary costs.

### Q2. Why must you wait before releasing an Elastic IP?

The Elastic IP may still be associated with the NAT Gateway. It should be released only after the NAT Gateway has been deleted and the address is no longer associated.

### Q3. Why delete the ALB before the target group?

The target group may still be associated with the ALB. Removing the ALB first avoids that dependency.

### Q4. Why can't you delete a security group?

A security group may still be attached to an EC2 instance, ALB, network interface, or another dependent resource.

### Q5. Can you delete a VPC directly?

Not if dependent resources remain. You must remove resources such as subnets, NAT Gateways, Internet Gateways, and other dependencies first.

### Q6. Does terminating an EC2 instance delete all EBS volumes?

Not necessarily. The result depends on each volume's delete-on-termination setting. Volumes configured to be retained may remain and continue to incur charges.

### Q7. What is the difference between deleting a NAT Gateway and releasing an Elastic IP?

Deleting the NAT Gateway removes the managed NAT resource. Releasing the Elastic IP returns the allocated public IPv4 address to AWS so it is no longer reserved for your account.

### Q8. Does deleting a VPC delete an IAM role?

No. IAM roles are account-level resources and must be reviewed and deleted separately if they are no longer needed.

### Q9. Does deleting an S3 bucket remove all its versions?

A versioned bucket may contain object versions and delete markers. These must be removed before the bucket can be deleted.

### Q10. How do you confirm that cleanup is complete?

I check the relevant AWS service consoles, verify that project resources are removed, review other Regions for remaining resources, and inspect the Billing console for charges.

## 25. Final Result

After completing the cleanup process:

- Project EC2 instances are terminated.
- ALB and target group are deleted.
- NAT Gateway is deleted.
- Associated Elastic IP is released.
- Project-specific security groups and networking resources are removed.
- Project VPC is deleted.
- Unused IAM and monitoring resources are removed.
- Optional resources are reviewed.
- AWS billing is checked for remaining charges.

**Project:** Highly Available Web Server on AWS EC2  
**Region:** ap-south-1 (Mumbai)  
**Documentation:** Cleanup and Resource Deletion  
**Purpose:** Safely remove AWS resources and reduce unnecessary infrastructure costs.
