# 💰 Cloud Cost & Lifecycle Control Strategy

This document describes the cost-control strategy for the Cloud Security Monitoring Lab. Because this is a live AWS project that uses usage-based services such as CloudTrail, CloudWatch, GuardDuty, Kinesis Data Firehose, and Splunk integration, cost management is treated as part of the design rather than an afterthought.

The lab is intentionally built as a small, reproducible, Terraform-managed environment that can be deployed briefly for testing and demonstrations, then destroyed immediately after validation is complete.

---

## 1. Cost Management Goals

The primary cost-management goals for this project are:

- Keep total spend as low as reasonably possible
- Avoid persistent charges from forgotten resources
- Demonstrate security monitoring capability without production-scale volume
- Limit ingestion into both AWS logging services and Splunk
- Use Terraform to enable repeatable deployment and teardown
- Support portfolio-quality outcomes without running a permanent environment

This lab is not intended to operate continuously like a production SOC platform. It is designed to prove architecture, validation, and documentation in a controlled and temporary environment.

---

## 2. Cost Management Principles

The cost strategy for this project is based on the following principles:

### 2.1 Ephemeral Deployment

The lab should only be deployed when actively being built, tested, validated, or demonstrated.

> [!IMPORTANT]
> **Standard Operational Lifecycle:**
> 1. Deploy the lab with Terraform
> 2. Validate detections and Splunk ingestion
> 3. Capture screenshots and evidence
> 4. Export or redact sample events if needed
> 5. Destroy the lab with Terraform
> 
> The most effective cost-control measure in AWS is simply not leaving resources running longer than necessary.

### 2.2 Minimum Viable Scope

The project uses a deliberately small monitoring footprint. Only the services needed to demonstrate the workflow are enabled. High-volume telemetry and advanced optional services are excluded unless specifically required.

### 2.3 Selective Telemetry

The lab does not attempt to collect every possible AWS log source. Instead, it focuses on high-value telemetry that best supports the project objectives:

- CloudTrail management events
- GuardDuty findings
- Selected CloudWatch detections
- Limited event forwarding to Splunk

### 2.4 Short Retention Periods

CloudWatch log retention and any optional storage lifecycle settings should be kept low to avoid unnecessary ongoing storage charges.

### 2.5 Controlled Validation

Where possible, validation should rely on:

- GuardDuty sample findings
- Small administrative test events
- Controlled failed login attempts
- Limited IAM or security group changes

This is preferred over sustained or noisy event generation.

---

## 3. Primary Cost Drivers

The following AWS components are the main sources of potential cost in this project.

### 3.1 GuardDuty

GuardDuty charges based on the volume and type of analyzed data sources. While it is a core part of the detection architecture, it should not be left running indefinitely in an active environment unless required.

Cost-control approach:

- enable only for the lab period
- use sample findings for validation
- disable or destroy when testing is complete

### 3.2 CloudWatch Logs

CloudWatch Logs can incur cost through ingestion, storage, and metric filter usage. Log retention should be explicitly configured rather than left at indefinite defaults.

Cost-control approach:

- collect only required logs
- keep retention low, such as 3 to 7 days
- avoid forwarding unnecessary data

### 3.3 CloudTrail

CloudTrail management events are usually appropriate for a lab, but broad data events can increase cost if enabled unnecessarily.

Cost-control approach:

- enable management events for core visibility
- avoid broad data event logging unless specifically needed
- validate using a limited number of test actions

### 3.4 Kinesis Data Firehose

Firehose is required for Splunk integration in this project, but it should only be used to deliver a narrow set of security-relevant events.

Cost-control approach:

- send only GuardDuty findings and selected CloudTrail events
- avoid forwarding noisy or low-value telemetry
- validate ingestion, then tear down the stream

### 3.5 SNS

SNS cost in a small lab is typically low, but it is still part of the environment and should be managed through Terraform and destroyed when no longer needed.

### 3.6 Optional EC2

If an EC2 instance is used for event generation or testing, it should be a small instance type and should exist only as long as needed.

Cost-control approach:

- default to no EC2 unless required
- use a small instance type such as `t3.micro`
- ensure attached storage is also destroyed

### 3.7 Splunk

Splunk may introduce separate infrastructure or licensing cost depending on how it is deployed. Even if Splunk is not billed through AWS, ingestion volume should still be controlled.

Cost-control approach:

- use a lab or trial deployment if possible
- ingest only a small, meaningful set of events
- avoid using Splunk as a catch-all log sink

---

## 4. MVP Cost-Control Design

The project is intentionally scoped as an MVP. The architecture includes only the minimum required components to demonstrate an end-to-end cloud security monitoring workflow.

### Included in the MVP

- Terraform deployment
- CloudTrail
- CloudWatch Logs
- CloudWatch metric filters and alarms
- GuardDuty
- EventBridge
- SNS
- Firehose to Splunk
- Splunk ingestion validation
- Documentation and screenshots

### Excluded or Deferred

The following items are intentionally excluded from the core MVP unless required later:

- full VPC Flow Logs analysis
- broad S3 data event logging
- long-term retention
- multiple EC2 instances
- high-volume attack simulation
- Lambda auto-remediation
- AWS Security Hub
- multi-account architecture
- large Splunk dashboards with high event volume

This design keeps the project realistic while limiting both spend and operational complexity.

---

## 5. Resource-Level Cost Controls

This section documents the specific project choices used to keep cost low.

### 5.1 Terraform as a Cost-Control Tool

Terraform helps control cost by making the environment:

- repeatable
- easy to destroy
- consistent across deployments
- less dependent on manual resource creation

The project should rely on:

- `terraform apply` to deploy
- `terraform destroy` to remove resources after use

Terraform also reduces the chance of forgotten infrastructure such as:

- SNS topics
- IAM roles
- Firehose streams
- CloudWatch alarms
- CloudWatch log groups
- optional EC2 instances
- supporting service integrations

### 5.2 Feature Toggles

Terraform variables should allow selected features to be enabled or disabled, such as:

- `enable_guardduty`
- `enable_firehose`
- `enable_ec2`

This allows the environment to be scaled down when only parts of the workflow need to be demonstrated.

### 5.3 Log Retention

CloudWatch Logs should use explicitly configured retention values. Recommended values for a lab:

- 3 days for short demonstrations
- 7 days for short project build cycles
- avoid indefinite retention

If S3 is used for any retained artifacts, lifecycle expiration should also be configured where appropriate.

### 5.4 Selective Splunk Forwarding

Only high-value data should be forwarded to Splunk. Recommended scope:

- GuardDuty findings
- selected CloudTrail events
- optionally small summaries of CloudWatch-derived detections

Avoid sending:

- all AWS logs
- raw noisy telemetry without purpose
- broad-volume flow data unless specifically needed

### 5.5 Controlled Event Simulation

Testing should be limited to a handful of targeted validation scenarios. This supports the detection and documentation goals without creating unnecessary logging volume.

Recommended validation scenarios:

- failed console login
- IAM policy change
- security group change
- GuardDuty sample finding

---

## 6. Budgeting and Billing Safeguards

If billing access is available, the following controls are strongly recommended before deployment.

### 6.1 AWS Budget

Create a small monthly budget for the lab. A reasonable example for a short-lived portfolio project might be:

- monthly budget: 10 to 25 USD

### 6.2 Budget Notifications

Configure notifications at useful thresholds, such as:

- 50 percent
- 80 percent
- 100 percent

Send billing alerts to an email address you monitor.

### 6.3 Billing Alarm

If supported in your account configuration, create an additional billing alarm to notify when charges exceed a defined threshold.

> [!TIP]
> Setting up an AWS Budget or Billing Alarm takes under 3 minutes in the Billing Console and is a highly respected operational security practice for any cloud engineering professional.

### 6.4 Tagging

Tag all resources consistently. Recommended tags include:

- `Project = cloud-security-monitoring-lab`
- `Environment = lab`
- `Owner = your-name`
- `CostCenter = personal-lab`

Tagging improves cleanup, review, and accountability.

---

## 7. Practical Deployment Recommendations

To keep the environment cost-conscious in practice, follow these recommendations every time the lab is used.

### 7.1 Deploy Only When Needed

Do not leave the environment running between work sessions unless there is a specific reason to do so.

### 7.2 Validate Quickly

Run only the tests necessary to prove the pipeline works end to end:

- one or two CloudTrail-based detections
- one GuardDuty sample finding
- one Splunk ingestion validation

### 7.3 Capture Evidence During the First Working Run

Once alerts and Splunk ingestion work, immediately collect:

- screenshots
- test results
- sample logs
- architecture evidence

This reduces the need to redeploy repeatedly.

### 7.4 Tear Down Immediately After Validation

Once the required evidence is collected, destroy the lab. Ongoing idle retention in AWS is rarely worth the cost for a portfolio environment.

---

## 8. Suggested Low-Cost Operating Model

A recommended low-cost workflow for this project is:

### Build Session

- deploy the environment
- verify service health
- tune Terraform variables if needed

### Validation Session

- generate sample findings
- trigger one or two custom detections
- confirm SNS alerts
- confirm Splunk ingestion

### Documentation Session

- save screenshots
- export redacted examples
- update README, validation notes, and playbooks

### Cleanup Session

- run `terraform destroy`
- verify removal of all major resources
- archive local artifacts only

This model keeps AWS usage time short and predictable.

---

## 9. Example Cost-Aware Service Decisions

This section summarizes the intentional design choices made to keep cost low.

| Service | Decision | Cost-Control Reason |
|---|---|---|
| CloudTrail | Use management events | Lower volume than broad data events |
| GuardDuty | Use sample findings and short deployment window | Avoid continuous monitoring cost over time |
| CloudWatch Logs | Short retention | Reduce storage cost |
| CloudWatch Alarms | Use only a few high-value detections | Avoid unnecessary complexity and signal noise |
| Firehose | Forward only selected events | Reduce delivery and ingestion volume |
| Splunk | Limit ingestion scope | Reduce overhead and simplify validation |
| EC2 | Optional only | Avoid compute cost unless truly needed |

---

## 10. Cleanup Checklist

Use the following checklist after each lab session.

### Technical Cleanup

From the `terraform/` directory:

```bash
terraform destroy
```

### Confirm Resource Removal

Verify that the following no longer exist, unless intentionally preserved:

- CloudTrail trail
- CloudWatch log groups
- CloudWatch alarms
- metric filters
- GuardDuty detector
- EventBridge rules
- SNS topics and subscriptions
- Firehose delivery stream
- IAM roles created specifically for the lab
- optional EC2 instances
- attached EBS volumes
- Elastic IP addresses if any were created

### Splunk Cleanup

If desired:

- disable the lab HEC token
- remove temporary test dashboards
- archive only redacted validation artifacts

### Local Cleanup

Ensure the following are not committed or left exposed:

- `terraform.tfvars`
- HEC tokens
- AWS credentials
- private screenshots
- unredacted event samples

---

## 11. Risks of Poor Cost Management

If the project is left unmanaged, the most likely cost issues include:

- GuardDuty remaining enabled for longer than intended
- CloudWatch Logs retaining data indefinitely
- Firehose continuing to deliver events
- EC2 instances or storage being left behind
- manually created resources not removed by Terraform
- Splunk ingesting more data than necessary

These risks are why teardown, tagging, retention, and selective scope are explicitly part of the design.

---

## 12. Summary

Cost management in this lab is achieved through architecture choices, Terraform-based lifecycle control, selective telemetry, short retention periods, and immediate teardown after validation.

The project is intentionally designed to answer a practical question:

How can a realistic AWS cloud security monitoring workflow be demonstrated without running a costly always-on environment?

The answer is to treat cost control as part of the security engineering process. By scoping the lab carefully, validating only what is needed, and destroying resources when finished, the project remains both technically credible and financially responsible.

For setup steps, see [SETUP.md](SETUP.md).  
For architecture decisions, see [ARCHITECTURE.md](ARCHITECTURE.md).  
For the overall project summary, see [README.md](README.md).