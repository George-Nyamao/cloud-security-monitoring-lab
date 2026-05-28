# Cloud Security Monitoring Lab

![AWS](https://img.shields.io/badge/AWS-Cloud%20Security-orange?logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-623CE4?logo=terraform&logoColor=white)
![Splunk](https://img.shields.io/badge/Splunk-SIEM-000000?logo=splunk&logoColor=white)
![Status](https://img.shields.io/badge/Status-MVP-blue)
![License](https://img.shields.io/badge/License-MIT-green)

This project demonstrates a cost-conscious, enterprise-style cloud security monitoring pipeline in AWS using Terraform. The lab integrates AWS-native telemetry and detection services with Splunk SIEM to support threat detection, alerting, validation, framework mapping, and incident response documentation. The implementation is intentionally scoped as a reproducible, low-cost MVP that can be deployed, tested, and torn down quickly.

---

## Overview

The purpose of this lab is to build a practical cloud security monitoring environment that mirrors core Security Operations Center, or SOC, workflows in AWS. The project combines managed threat detection, centralized logging, alerting, SIEM ingestion, and structured incident documentation into a single end-to-end workflow.

The environment uses AWS services such as CloudTrail, GuardDuty, CloudWatch Logs, CloudWatch Alarms, EventBridge, SNS, and Kinesis Data Firehose. Security-relevant events and findings are forwarded into Splunk through the HTTP Event Collector, or HEC, where they can be searched, correlated, and visualized.

This lab is designed to demonstrate both technical implementation and operational security maturity. In addition to infrastructure deployment and alert validation, the project includes NIST CSF mapping, MITRE ATT&CK mapping, incident response playbooks, and cost-control considerations.

---

## Objectives

By completing this project, the following objectives are demonstrated:

- Configure AWS-native security monitoring services
- Collect and centralize security telemetry in AWS
- Build custom detection logic using CloudWatch metric filters and alarms
- Route GuardDuty findings through EventBridge and SNS
- Integrate AWS security events with Splunk SIEM
- Validate detections through controlled event simulation and sample findings
- Map detections to NIST Cybersecurity Framework, or CSF, functions and MITRE ATT&CK techniques
- Produce operational documentation and incident response playbooks
- Manage cloud cost through Terraform-based deployment and teardown

---

## Architecture

The lab follows a lightweight but realistic cloud monitoring architecture.

### Core Data Flow

1. AWS activity is recorded through CloudTrail
2. Logs are centralized in CloudWatch Logs
3. CloudWatch Metric Filters identify selected patterns such as login failures or administrative changes
4. CloudWatch Alarms send notifications through SNS
5. GuardDuty generates managed threat findings
6. EventBridge routes GuardDuty findings to SNS and downstream integrations
7. Selected security events and findings are delivered through Kinesis Data Firehose
8. Splunk HEC ingests the events into Splunk Enterprise
9. Findings and detections are documented, mapped to frameworks, and supported by incident response playbooks

### Services Used

- Terraform for Infrastructure as Code
- AWS CloudTrail for API activity logging
- AWS GuardDuty for managed threat detection
- Amazon CloudWatch Logs for log centralization
- CloudWatch Metric Filters and Alarms for custom detection and notification
- Amazon EventBridge for GuardDuty finding routing
- Amazon SNS for email-based alerting
- Amazon Kinesis Data Firehose for log delivery to Splunk
- Splunk Enterprise and Splunk HEC for SIEM ingestion and analysis

For detailed architectural decisions, see [ARCHITECTURE.md](ARCHITECTURE.md).

---

## Key Use Cases

This project focuses on a small number of meaningful detection use cases rather than high-volume ingestion.

### Implemented or Validated Use Cases

- GuardDuty sample finding ingestion and alerting
- Console login failure monitoring
- IAM policy change detection
- Security group change detection

These use cases were selected because they are:

- Security-relevant
- Fast to validate
- Appropriate for cloud-specific monitoring
- Realistic for an MVP SOC pipeline

---

## Splunk Integration

Splunk is included as a required SIEM component in the project. To keep the lab cost-conscious and manageable, the integration is intentionally scoped to a limited set of high-value security events.

### Data Forwarded to Splunk

- GuardDuty findings
- Selected CloudTrail events
- Optional CloudWatch-derived alerts or summarized security events

### Why the Scope Is Limited

This project is designed to demonstrate integration and correlation, not to replicate full enterprise-scale log volume. Restricting the ingestion scope reduces:

- AWS logging and delivery costs
- Splunk ingestion overhead
- Unnecessary complexity during setup and validation

Splunk configuration artifacts, searches, and dashboards are stored in the `splunk/` directory.

---

## Repository Structure

```
cloud-security-monitoring-lab/
├── 📄 README.md                          # Project overview and quick start (this file)
├── 📄 ARCHITECTURE.md                    # Detailed architecture decisions & design
├── 📄 SETUP.md                           # Step-by-step setup and validation guide
├── 📄 COST.md                            # Cost-control and lifecycle strategy
├── ⚙️ .gitignore                         # Standard Git exclusions
├── 📁 terraform/                        # Infrastructure as Code (AWS resource creation)
├── 📁 scripts/                          # Setup, simulation, and teardown automations
├── 📁 splunk/                           # Splunk dashboard XML, queries, and extractions
├── 📁 documentation/                    # NIST CSF workbooks and MITRE mappings
├── 📁 logs/                             # Sample redacted event logs
└── 📁 screenshots/                      # Visual proof of validation
```

### Directory Summary

- `terraform/`  
  Primary Infrastructure as Code used to deploy AWS resources such as CloudTrail, GuardDuty, CloudWatch, SNS, EventBridge, and Firehose.

- `scripts/`  
  Helper scripts for setup, validation, event simulation, and cleanup.

- `splunk/`  
  Splunk dashboard content, saved searches, field parsing configuration, and HEC setup notes.

- `documentation/`  
  Detection documentation, NIST CSF and MITRE ATT&CK mappings, playbooks, validation records, and deployment notes.

- `logs/`  
  Sample redacted events, findings, and alert examples used for analysis and presentation.

- `screenshots/`  
  Visual proof of the deployed environment, alarms, findings, notifications, and Splunk ingestion.

---

## Project Phases

The project is organized into five implementation phases:

### Phase 1: Terraform Foundation and Cost Controls

- Build the Terraform scaffold
- Define variables, outputs, providers, and tagging
- Configure short retention periods where appropriate
- Prepare the environment for repeatable deployment and teardown

### Phase 2: AWS Monitoring Setup

- Enable CloudTrail
- Configure CloudWatch log ingestion
- Enable GuardDuty
- Route GuardDuty findings through EventBridge
- Configure SNS notifications

### Phase 3: Custom Detection Logic

- Create CloudWatch metric filters
- Configure CloudWatch alarms
- Detect security-relevant activities such as failed logins and administrative changes

### Phase 4: Splunk Integration

- Configure Kinesis Data Firehose
- Integrate with Splunk HEC
- Validate ingestion of GuardDuty and selected AWS security events

### Phase 5: Validation, Documentation, and Framework Mapping

- Run controlled event simulations
- Validate alerts and SIEM visibility
- Document detections and test results
- Map detections to NIST CSF and MITRE ATT&CK
- Create incident response playbooks

---

## Detection and Alerting Approach

The detection pipeline uses both managed AWS security findings and custom monitoring logic.

### Managed Detection

GuardDuty is used for intelligent threat detection and sample finding validation.

### Custom Detection

CloudWatch Logs, Metric Filters, and CloudWatch Alarms are used to detect patterns in CloudTrail logs, such as:

- Login failures
- IAM policy changes
- Security group modifications

### Notification Routing

- SNS is used for email alerting
- EventBridge is used to route GuardDuty findings
- Firehose is used for SIEM delivery into Splunk

This separation shows the difference between:

- Telemetry collection
- Pattern-based detection
- Managed findings
- Event routing
- Alerting
- SIEM ingestion

---

## Validation and Testing

The project includes controlled validation of the monitoring pipeline.

### Validation Methods

- Generate GuardDuty sample findings
- Trigger selected CloudTrail events
- Confirm CloudWatch alarms
- Confirm SNS notifications
- Verify event ingestion in Splunk

### Sample Validation Scenarios

- Failed console login attempt
- IAM policy change
- Security group rule change
- GuardDuty sample threat finding

Validation evidence is documented in the `documentation/validation/` directory and supported by screenshots stored in `screenshots/`.

---

## Framework Mapping

This project includes structured mapping to major security frameworks.

### NIST Cybersecurity Framework

Detections and response activities are mapped to NIST CSF functions such as:

- Identify
- Protect
- Detect
- Respond

### MITRE ATT&CK

Relevant cloud-focused detections are mapped to ATT&CK techniques where applicable, particularly in areas related to:

- Credential access
- Persistence
- Defense evasion
- Discovery
- Privilege abuse
- Cloud administration misuse

Framework artifacts are stored under:

- `documentation/nist-csf/`
- `documentation/mitre-attack/`

---

## Incident Response Playbooks

The project includes sample incident response documentation for common cloud security scenarios.

### Example Playbooks

- Unauthorized login activity
- IAM compromise or suspicious policy change
- GuardDuty finding triage
- Security group modification review

Each playbook is designed to include:

- Alert or finding name
- Severity
- Triage steps
- Validation steps
- Containment options
- Escalation criteria
- Evidence preservation guidance

Playbooks are stored in `documentation/playbooks/`.

---

## Cost Optimization Strategy

Because this is a live AWS project, cost control is part of the design.

### Cost-Control Principles

- Use Terraform for rapid deployment and teardown
- Keep the environment small and modular
- Limit Splunk ingestion to high-value events
- Use short retention periods for logs
- Avoid unnecessary always-on services
- Use sample findings and controlled simulations instead of sustained high-volume testing

### Practical Cost Controls

- Deploy only the resources needed for validation
- Tear down the lab after use
- Keep logging scope intentionally narrow
- Avoid broad or noisy telemetry sources unless required

Additional cost guidance is documented in [COST.md](COST.md).

---

## Quick Start

### Prerequisites

Before deployment, ensure the following are available:

- An AWS account
- Terraform installed
- AWS CLI configured with appropriate permissions
- A valid email address for SNS subscription confirmation
- A Splunk instance with HTTP Event Collector enabled
- Splunk HEC endpoint URL and token

### Deployment

Change into the Terraform directory:

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

After deployment:

- Confirm the SNS subscription email
- Verify CloudTrail, GuardDuty, and CloudWatch resources
- Configure or verify Splunk HEC integration
- Proceed with event validation

### Validation

Use the scripts and documentation provided to trigger sample events and validate the pipeline.

Examples:

- Run GuardDuty sample finding generation
- Trigger a login failure or administrative change
- Confirm SNS email alerts
- Verify that Splunk ingests the expected events

### Cleanup

To destroy the environment after testing:

```bash
cd terraform
terraform destroy
```

Cleanup is important to avoid unnecessary AWS charges.

---

## Screenshots and Evidence

The `screenshots/` directory contains visual validation artifacts such as:

- CloudWatch alarms
- GuardDuty findings
- SNS alert emails
- Splunk dashboards or search results

The `logs/` directory contains sample redacted event data and findings used for validation and documentation.

---

## Future Improvements

Potential next steps for expanding this lab include:

- AWS Security Hub integration
- Lambda-based automated remediation
- Multi-account AWS logging architecture
- Additional Splunk dashboards and detections
- VPC Flow Logs use cases
- Centralized security account design
- Automated event simulation and regression testing

---

## Author

**Author:** George Nyamao  
**Role:** Cybersecurity Analyst  
**LinkedIn:** [George Nyamao](https://www.linkedin.com/in/george-nyamao/)  
**GitHub:** [George-Nyamao](https://github.com/George-Nyamao) 