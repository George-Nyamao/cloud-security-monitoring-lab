# 🚀 Cloud Security Monitoring Lab Setup Guide

This document provides step-by-step instructions for deploying, validating, and tearing down the Cloud Security Monitoring Lab. The lab is designed as a Terraform-managed, cost-conscious AWS environment that integrates AWS-native security telemetry with Splunk SIEM.

---

## 1. Purpose

The purpose of this setup guide is to help deploy a minimal but functional cloud security monitoring pipeline that includes:

- AWS CloudTrail
- AWS GuardDuty
- Amazon CloudWatch Logs
- CloudWatch Metric Filters and Alarms
- Amazon EventBridge
- Amazon SNS
- Amazon Kinesis Data Firehose
- Splunk HTTP Event Collector, or HEC
- Terraform for Infrastructure as Code

This guide assumes the project is being deployed as a lab or portfolio environment rather than a full production deployment.

---

## 2. Deployment Overview

The setup process follows this sequence:

1. Prepare local tooling and AWS access
2. Prepare the Splunk HEC endpoint
3. Configure Terraform variables
4. Deploy AWS infrastructure with Terraform
5. Confirm SNS notifications
6. Validate CloudTrail, GuardDuty, and CloudWatch resources
7. Validate Splunk ingestion
8. Run controlled test events
9. Tear down the environment when finished

---

## 3. Prerequisites

Before beginning, ensure the following requirements are met.

### 3.1 AWS Requirements

- An AWS account dedicated to lab or personal project usage
- Sufficient IAM permissions to create and manage:
  - CloudTrail
  - GuardDuty
  - CloudWatch Logs
  - CloudWatch Alarms
  - SNS
  - EventBridge
  - Kinesis Data Firehose
  - IAM roles and policies
  - Optional EC2 resources if included
- Access to AWS billing and budget configuration is recommended

### 3.2 Local Requirements

Install the following tools on the deployment workstation:

- Terraform
- AWS CLI
- Git
- Bash or compatible shell

Optional but helpful:

- 'jq'
- 'curl'

### 3.3 Splunk Requirements

- A reachable Splunk instance
- Splunk HTTP Event Collector enabled
- A valid HEC token
- HEC endpoint URL
- A target Splunk index for ingested AWS security events

### 3.4 Validation Requirements

- A valid email address for SNS subscription
- Ability to log into AWS Console for validation
- Access to Splunk Search and Reporting

---

## 4. Recommended Lab Safety and Cost Controls

Before deploying anything, review and apply the following guardrails:

- Use a dedicated AWS lab account if possible
- Keep the deployment in a single region
- Use short CloudWatch log retention periods
- Forward only high-value events to Splunk
- Use GuardDuty sample findings instead of sustained testing
- Destroy the environment when validation is complete
- Avoid manually creating resources outside Terraform unless documented

If budget access is available, configure a small monthly budget and billing alert before deployment.

---

## 5. Repository Preparation

Clone the repository locally.

    git clone https://github.com/[your-username]/cloud-security-monitoring-lab.git
    cd cloud-security-monitoring-lab

Review the repository structure and confirm the following directories exist:

- 'terraform/'
- 'scripts/'
- 'splunk/'
- 'documentation/'
- 'logs/'
- 'screenshots/'

---

## 6. AWS CLI Configuration

Authenticate the AWS CLI with credentials that have sufficient permissions.

Check the current identity:

    aws sts get-caller-identity

If needed, configure the AWS CLI:

    aws configure

Provide:

- AWS Access Key ID
- AWS Secret Access Key
- Default region
- Default output format

Confirm the correct region is set, since the Terraform deployment and Splunk integration should be validated within the same intended AWS region.

---

## 7. Splunk HEC Preparation

Before deploying Firehose, prepare the Splunk HTTP Event Collector.

### 7.1 Enable HEC in Splunk

In Splunk:

1. Go to Settings
2. Select Data Inputs
3. Select HTTP Event Collector
4. Enable HEC if it is not already enabled

### 7.2 Create a New HEC Token

Create a token specifically for this lab. Recommended settings:

- Name: 'aws-cloud-soc-lab'
- Source type: 'aws:security:events' or another clear convention
- Index: choose a dedicated test or lab index
- App context: default is acceptable for a lab

Record the following values:

- HEC token
- HEC endpoint URL
- Index name

Example endpoint format:

    https://splunk.example.com:8088/services/collector

### 7.3 Validate HEC Connectivity

Send a basic test event from the command line.

    curl -k https://splunk.example.com:8088/services/collector \
      -H 'Authorization: Splunk YOUR_HEC_TOKEN' \
      -d '{"event":"hec connectivity test","sourcetype":"manual:test"}'

Then confirm the event appears in Splunk.

If the event does not appear:

- confirm HEC is enabled
- confirm the token is correct
- confirm the index exists and is writable
- confirm the endpoint is reachable from AWS if Firehose will use it

Document the final HEC values securely and do not commit secrets to Git.

---

## 8. Terraform Configuration

Move into the Terraform directory:

    cd terraform

Initialize Terraform:

    terraform init

If a 'terraform.tfvars.example' file is provided, copy it to a working variables file:

    cp terraform.tfvars.example terraform.tfvars

Edit 'terraform.tfvars' and populate values appropriate for the lab.

### 8.1 Example Variables to Configure

Expected variables may include:

- 'aws_region'
- 'project_name'
- 'environment'
- 'alert_email'
- 'splunk_hec_endpoint'
- 'splunk_hec_token'
- 'splunk_hec_acknowledgment_timeout'
- 'enable_guardduty'
- 'enable_firehose'
- 'enable_ec2'
- 'cloudwatch_log_retention_days'

### 8.2 Example Variable File

    aws_region                    = "us-east-1"
    project_name                  = "cloud-security-monitoring-lab"
    environment                   = "lab"
    alert_email                   = "your-email@example.com"
    splunk_hec_endpoint           = "https://splunk.example.com:8088/services/collector"
    splunk_hec_token              = "REPLACE_WITH_HEC_TOKEN"
    enable_guardduty              = true
    enable_firehose               = true
    enable_ec2                    = false
    cloudwatch_log_retention_days = 7

Do not commit real secrets or production endpoints into source control.

---

## 9. Terraform Deployment

Validate the configuration:

    terraform validate

Review the execution plan:

    terraform plan

Apply the deployment:

    terraform apply

Type 'yes' when prompted if the plan looks correct.

### 9.1 Expected Resources

Depending on the final Terraform modules enabled, deployment may create:

- CloudTrail trail
- CloudWatch log group
- GuardDuty detector
- SNS topic and subscription
- EventBridge rule and target
- CloudWatch metric filters
- CloudWatch alarms
- IAM roles for service integrations
- Kinesis Data Firehose delivery stream
- Optional EC2 resources for controlled event generation

### 9.2 Save Deployment Outputs

After deployment, review outputs:

    terraform output

Capture useful values such as:

- SNS topic ARN
- CloudWatch log group name
- GuardDuty detector ID
- Firehose stream name
- Any IAM role names created for integration

Store these values in deployment notes if needed for validation.

---

## 10. Confirm SNS Subscription

After deployment, check the inbox for the SNS email subscription confirmation.

- Open the confirmation email
- Confirm the subscription
- Return to AWS and confirm the subscription state is active

If SNS is not confirmed, alerts may not be delivered even if alarms and EventBridge rules fire successfully.

---

## 11. Post-Deployment Validation in AWS

Confirm the following resources exist and are healthy.

### 11.1 CloudTrail

In AWS Console:

- Open CloudTrail
- Confirm the trail exists
- Confirm logging is enabled
- Confirm management events are being captured

### 11.2 CloudWatch Logs

In CloudWatch:

- Open Log Groups
- Confirm the expected log group exists
- Confirm retention is set as expected
- Confirm CloudTrail events are appearing

### 11.3 GuardDuty

In GuardDuty:

- Confirm the detector is enabled
- Review finding categories
- Confirm the service is active in the correct region

### 11.4 CloudWatch Metric Filters and Alarms

In CloudWatch:

- Confirm metric filters are present
- Confirm alarms were created
- Review alarm thresholds and SNS actions

### 11.5 EventBridge

In EventBridge:

- Confirm the GuardDuty rule exists
- Confirm the target is mapped correctly to SNS or other downstream services

### 11.6 Firehose

In Kinesis Data Firehose:

- Confirm the delivery stream exists
- Confirm Splunk destination settings are correct
- Review delivery status and error metrics if available

---

## 12. Detection Logic Validation

After infrastructure deployment, validate that both managed and custom detection paths work.

### 12.1 Validate GuardDuty Findings

Use GuardDuty sample findings where possible.

In AWS Console:

1. Open GuardDuty
2. Generate sample findings
3. Confirm findings appear in the GuardDuty dashboard
4. Confirm EventBridge routes the finding
5. Confirm SNS notification is received if configured
6. Confirm the event is forwarded to Splunk if Firehose integration includes findings

Capture screenshots of:

- GuardDuty sample finding
- SNS email alert
- Splunk search result

### 12.2 Validate CloudWatch Metric Filter Detections

Depending on the detections configured, validate one or more of the following:

- Failed console login attempt
- IAM policy change
- Security group modification

For each test, confirm the following sequence:

1. Event occurs in AWS
2. Event appears in CloudTrail
3. CloudTrail log is available in CloudWatch Logs
4. Metric filter matches the event
5. CloudWatch alarm evaluates and triggers
6. SNS notification is sent
7. Optional forwarding to Splunk is confirmed

---

## 13. Suggested Test Scenarios

Use small, controlled tests only.

### 13.1 Failed Console Login

Attempt a failed login in a safe and controlled way using a test account if allowed.

Validate:

- CloudTrail records the event
- CloudWatch metric filter increments
- Alarm changes state
- SNS notification is received
- Event is searchable in Splunk if forwarded

### 13.2 IAM Policy Change

Make a benign change to a test IAM policy or attach and detach a test policy.

Validate:

- CloudTrail records the change
- Metric filter matches the event
- Alarm triggers if configured
- Splunk receives the event if forwarded

### 13.3 Security Group Change

Add or remove a test inbound rule from a lab security group.

Validate:

- CloudTrail records the event
- Alarming logic detects it if configured
- Event appears in Splunk if forwarded

### 13.4 GuardDuty Sample Finding

Generate a sample finding and confirm end-to-end visibility.

This is the preferred low-cost method for validating the GuardDuty path.

---

## 14. Splunk Validation

Open Splunk and verify that AWS security events are arriving.

### 14.1 Example Searches

Search all recent lab events:

```spl
index=your_index_name
```

Search GuardDuty findings:

```spl
index=your_index_name guardduty
```

Search CloudTrail events:

```spl
index=your_index_name cloudtrail
```

Search for IAM changes:

```spl
index=your_index_name policy OR AttachUserPolicy OR PutUserPolicy OR CreatePolicyVersion
```

Search for security group changes:

```spl
index=your_index_name AuthorizeSecurityGroupIngress OR RevokeSecurityGroupIngress OR ModifySecurityGroupRules
```

### 14.2 Splunk Validation Checklist

Confirm:

- events are arriving in the expected index
- timestamps are correct
- sourcetypes are consistent
- key fields are searchable
- events from GuardDuty and CloudTrail can be distinguished

If field extraction is incomplete, update `props.conf` or related Splunk configuration as needed.

---

## 15. Validation Evidence Collection

As the environment is validated, collect evidence for documentation.

Recommended screenshots:

- CloudTrail configuration
- GuardDuty sample finding
- CloudWatch alarm in triggered state
- SNS email notification
- Firehose delivery stream overview
- Splunk search results or dashboard panel

Recommended sample artifacts:

- redacted GuardDuty finding JSON
- redacted CloudTrail event JSON
- exported test results notes
- screenshots stored under `screenshots/`
- supporting logs stored under `logs/`

---

## 16. Documentation Tasks After Setup

After technical deployment and validation, update the following documentation:

- [README.md](README.md)
- [ARCHITECTURE.md](ARCHITECTURE.md)
- [COST.md](COST.md)
- `documentation/detections/detection-catalog.md`
- `documentation/validation/test-results.md`
- `documentation/nist-csf/nist-csf-mapping.md`
- `documentation/mitre-attack/cloud-matrix-mapping.md`
- `documentation/playbooks/`

Make sure the documentation reflects the actual deployed architecture, not just the intended design.

---

## 17. Common Troubleshooting

### 17.1 Terraform Apply Fails

Possible causes:

- insufficient IAM permissions
- missing required variables
- invalid Splunk endpoint
- region mismatch
- pre-existing naming conflict

Actions:

- review Terraform error output
- run `terraform validate`
- verify credentials with `aws sts get-caller-identity`
- confirm required variables are set

### 17.2 SNS Alerts Not Received

Possible causes:

- email subscription not confirmed
- alarm did not trigger
- EventBridge rule target not configured
- notification routed to wrong topic

Actions:

- confirm subscription status
- inspect CloudWatch alarm history
- inspect EventBridge rule and targets
- verify SNS topic ARN in Terraform outputs

### 17.3 Splunk Not Receiving Events

Possible causes:

- incorrect HEC URL
- invalid HEC token
- SSL or firewall issue
- Firehose delivery failure
- wrong index configuration

Actions:

- test HEC manually with `curl`
- inspect Firehose delivery errors
- confirm Splunk HEC is enabled
- confirm the token is allowed to write to the target index

### 17.4 No CloudTrail Events in CloudWatch Logs

Possible causes:

- CloudTrail not configured for CloudWatch delivery
- IAM role issue
- logging delay
- wrong region or log group

Actions:

- inspect CloudTrail settings
- verify CloudTrail integration role
- wait several minutes and retry
- confirm the correct region in the AWS Console

---

## 18. Cleanup

Destroy the lab environment as soon as validation is complete.

### 18.1 Terraform Destroy

From the `terraform/` directory:

```bash
terraform destroy
```

Review the destroy plan carefully before approving it.

### 18.2 Manual Cleanup Checks

After destroy completes, confirm that the following are gone or intentionally preserved:

- CloudTrail trail
- CloudWatch log groups if not retained
- GuardDuty detector if managed by Terraform
- SNS topics and subscriptions
- EventBridge rules
- Firehose delivery stream
- IAM roles created for the lab
- Optional EC2 instance or attached volumes
- Any manually created test artifacts

### 18.3 Splunk Cleanup

Optional cleanup tasks:

- disable or remove the lab HEC token
- remove temporary dashboards or saved searches
- archive screenshots and redacted sample data

---

## 19. Security and Secret Handling Notes

Do not store real secrets in version control.

Avoid committing:

- AWS credentials
- Splunk HEC tokens
- private endpoint details
- account-specific sensitive identifiers if not redacted

Recommended practices:

- use `terraform.tfvars` locally only
- commit only `terraform.tfvars.example`
- use `.gitignore` to exclude secret files
- redact screenshots and event samples before publishing

---

## 20. Recommended Completion Checklist

Use this checklist before marking setup complete.

- AWS CLI configured and verified
- Splunk HEC enabled and tested
- Terraform initialized successfully
- Terraform apply completed successfully
- SNS subscription confirmed
- CloudTrail logging verified
- GuardDuty enabled
- CloudWatch metric filters present
- CloudWatch alarms present
- EventBridge rule present
- Firehose delivery stream present
- Splunk receiving events
- At least one GuardDuty sample finding validated
- At least one CloudTrail-based detection validated
- Screenshots collected
- Documentation updated
- Terraform destroy tested or ready

---

## 21. Notes

This setup guide is intentionally optimized for a live but low-cost lab deployment. The design favors small-scale validation, reproducibility, and rapid teardown over broad telemetry collection or production-scale coverage.

For architectural rationale, see [ARCHITECTURE.md](ARCHITECTURE.md).  
For project overview, see [README.md](README.md).  
For cost management and teardown strategy, see [COST.md](COST.md).