# Cloud Security Monitoring Lab

> **Author:** George Nyamao  
> **Role:** Cybersecurity Analyst | SOC Analyst | Cloud Security  
> **Background:** 10+ Years Enterprise Data Engineering & Cloud Infrastructure (AWS, Azure, GCP)  
> **Certifications:** AWS Solutions Architect – Associate, CompTIA Security+ (In Progress), Splunk Core Certified User (In Progress)

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Architecture Diagram](#architecture-diagram)
3. [Prerequisites](#prerequisites)
4. [Phase 1: AWS Environment Setup](#phase-1-aws-environment-setup)
5. [Phase 2: GuardDuty Configuration](#phase-2-guardduty-configuration)
6. [Phase 3: CloudWatch Logs & Alarms](#phase-3-cloudwatch-logs--alarms)
7. [Phase 4: Simulating Security Events](#phase-4-simulating-security-events)
8. [Phase 5: NIST CSF & MITRE ATT&CK Mapping](#phase-5-nist-csf--mitre-attck-mapping)
9. [Phase 6: Splunk Integration](#phase-6-splunk-integration)
10. [Phase 7: Documentation & Incident Response Playbooks](#phase-7-documentation--incident-response-playbooks)
11. [Cost Optimization & Cleanup](#cost-optimization--cleanup)
12. [Interview Talking Points](#interview-talking-points)

---

## Project Overview

This lab demonstrates enterprise-grade cloud security monitoring by building a complete detection and response pipeline in AWS. The architecture mirrors real-world SOC workflows:

- **Threat Detection:** AWS GuardDuty for intelligent threat detection
- **Log Aggregation:** CloudWatch Logs for centralized logging
- **Real-time Alerting:** CloudWatch Alarms + SNS for immediate notification
- **SIEM Integration:** Splunk for cross-environment correlation
- **Framework Mapping:** NIST CSF and MITRE ATT&CK for structured analysis
- **Incident Response:** Documented playbooks for triage and escalation

### Learning Objectives

By completing this lab, you will demonstrate ability to:
- Configure native AWS security monitoring services
- Design detection logic for cloud-specific attack vectors
- Integrate cloud logs with enterprise SIEM platforms
- Apply industry frameworks (NIST CSF, MITRE ATT&CK) to real incidents
- Document security operations for compliance and audit readiness

---

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         AWS CLOUD ENVIRONMENT                          │
│                                                                         │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐             │
│  │   EC2 Lab    │    │   S3 Bucket  │    │   IAM Users  │             │
│  │   Instance   │    │  (Data Lake) │    │  (Simulated) │             │
│  └──────┬───────┘    └──────┬───────┘    └──────┬───────┘             │
│         │                   │                   │                     │
│         └───────────────────┼───────────────────┘                     │
│                             │                                         │
│                    ┌──────────▼──────────┐                            │
│                    │   VPC Flow Logs     │                            │
│                    │   CloudTrail Logs   │                            │
│                    └──────────┬──────────┘                            │
│                               │                                       │
│         ┌─────────────────────┼─────────────────────┐                 │
│         │                     │                     │                 │
│  ┌──────▼──────┐     ┌────────▼────────┐   ┌───────▼──────┐         │
│  │ CloudWatch  │     │   GuardDuty     │   │   CloudWatch │         │
│  │   Logs      │     │  (Threat Intel) │   │   Alarms     │         │
│  └──────┬──────┘     └────────┬────────┘   └───────┬──────┘         │
│         │                     │                    │                 │
│         │              ┌──────▼──────┐            ┌──▼───┐            │
│         │              │   SNS       │            │ SNS  │            │
│         │              │  (Email)    │            │(Email│            │
│         │              └─────────────┘            └──────┘            │
│         │                                                             │
│         └─────────────────────┬───────────────────────────────────────┘
│                               │
│                    ┌──────────▼──────────┐
│                    │  Kinesis Firehose   │
│                    │  (Log Streaming)    │
│                    └──────────┬──────────┘
│                               │
├───────────────────────────────┼─────────────────────────────────────────┤
│                    ┌──────────▼──────────┐
│                    │    Splunk HEC       │
│                    │  (HTTP Event Collector)
│                    └──────────┬──────────┘
│                               │
│                    ┌──────────▼──────────┐
│                    │   Splunk Enterprise │
│                    │   (SIEM Dashboards) │
│                    └─────────────────────┘
│
│  ┌─────────────────────────────────────────────────────────────────┐
│  │              DOCUMENTATION & FRAMEWORK MAPPING                   │
│  │  • NIST CSF Workbooks (Identify, Protect, Detect, Respond)      │
│  │  • MITRE ATT&CK Cloud Matrix Mapping                            │
│  │  • Incident Response Playbooks                                  │
│  │  • Audit-Ready Confluence-Style Documentation                   │
│  └─────────────────────────────────────────────────────────────────┘
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Prerequisites

### AWS Account Setup
- [ ] AWS Free Tier or personal account (monitor costs ~$5-15/month during active lab)
- [ ] AWS CLI installed and configured (`aws configure`)
- [ ] IAM user with AdministratorAccess (for lab setup only)

### Local Tools
- [ ] AWS CLI v2
- [ ] Python 3.9+
- [ ] Terraform (optional but recommended for IaC)
- [ ] Splunk Enterprise free trial or Splunk Cloud instance
- [ ] GitHub account for documentation

### Knowledge Prerequisites
- Basic AWS services (EC2, S3, IAM, VPC)
- Familiarity with JSON and log formats
- Understanding of networking fundamentals (TCP/IP, ports)
- Basic Linux command line

---

## Phase 1: AWS Environment Setup

### 1.1 Create Isolated VPC for Security Lab

**Why this matters:** Isolating the lab prevents accidental exposure of production resources and simulates enterprise network segmentation.

```bash
# Create VPC
aws ec2 create-vpc --cidr-block 10.0.0.0/16 --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=SecurityLab-VPC},{Key=Environment,Value=SecurityLab}]'

# Capture VPC_ID
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=SecurityLab-VPC" --query 'Vpcs[0].VpcId' --output text)

# Create Subnet
aws ec2 create-subnet --vpc-id $VPC_ID --cidr-block 10.0.1.0/24 --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=SecurityLab-Subnet}]'

# Create Internet Gateway
aws ec2 create-internet-gateway --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=SecurityLab-IGW}]'
IGW_ID=$(aws ec2 describe-internet-gateways --filters "Name=tag:Name,Values=SecurityLab-IGW" --query 'InternetGateways[0].InternetGatewayId' --output text)

# Attach IGW to VPC
aws ec2 attach-internet-gateway --internet-gateway-id $IGW_ID --vpc-id $VPC_ID

# Create Route Table and Route
RT_ID=$(aws ec2 create-route-table --vpc-id $VPC_ID --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id $RT_ID --destination-cidr-block 0.0.0.0/0 --gateway-id $IGW_ID
```

### 1.2 Enable CloudTrail (Organization-Level Logging)

**Why this matters:** CloudTrail is the audit log of AWS. Every API call is recorded here—critical for detecting unauthorized access.

```bash
# Create S3 bucket for CloudTrail logs
aws s3api create-bucket --bucket securitylab-cloudtrail-logs-$(date +%s) --region us-east-1

# Set bucket policy for CloudTrail (replace BUCKET_NAME)
cat > cloudtrail-bucket-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AWSCloudTrailAclCheck",
      "Effect": "Allow",
      "Principal": {"Service": "cloudtrail.amazonaws.com"},
      "Action": "s3:GetBucketAcl",
      "Resource": "arn:aws:s3:::BUCKET_NAME"
    },
    {
      "Sid": "AWSCloudTrailWrite",
      "Effect": "Allow",
      "Principal": {"Service": "cloudtrail.amazonaws.com"},
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::BUCKET_NAME/AWSLogs/*",
      "Condition": {"StringEquals": {"s3:x-amz-acl": "bucket-owner-full-control"}}
    }
  ]
}
EOF

aws s3api put-bucket-policy --bucket BUCKET_NAME --policy file://cloudtrail-bucket-policy.json

# Create multi-region CloudTrail
aws cloudtrail create-trail --name SecurityLab-Trail --s3-bucket-name BUCKET_NAME --is-multi-region-trail --enable-log-file-validation --include-global-service-events
aws cloudtrail start-logging --name SecurityLab-Trail
```

### 1.3 Enable VPC Flow Logs

**Why this matters:** Flow logs capture IP traffic information, enabling detection of anomalous network behavior and data exfiltration.

```bash
# Create CloudWatch Logs group for Flow Logs
aws logs create-log-group --log-group-name /aws/vpc/SecurityLab-FlowLogs

# Create IAM role for Flow Logs
cat > flowlogs-trust-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {"Service": "vpc-flow-logs.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

aws iam create-role --role-name SecurityLab-FlowLogsRole --assume-role-policy-document file://flowlogs-trust-policy.json

# Attach policy
cat > flowlogs-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogGroups", "logs:DescribeLogStreams"],
      "Resource": "*"
    }
  ]
}
EOF

aws iam put-role-policy --role-name SecurityLab-FlowLogsRole --policy-name FlowLogsPolicy --policy-document file://flowlogs-policy.json

# Enable Flow Logs (replace SUBNET_ID)
aws ec2 create-flow-logs --resource-type Subnet --resource-ids SUBNET_ID --traffic-type ALL --log-destination-type cloud-watch-logs --log-group-name /aws/vpc/SecurityLab-FlowLogs --deliver-logs-permission-arn arn:aws:iam::ACCOUNT_ID:role/SecurityLab-FlowLogsRole
```

### 1.4 Create Lab EC2 Instance (Honeypot)

```bash
# Create Security Group allowing SSH (we'll monitor for brute force)
SG_ID=$(aws ec2 create-security-group --group-name SecurityLab-SG --description "Security lab honeypot SG" --vpc-id $VPC_ID --output text)

# Allow SSH from anywhere (intentionally permissive for lab detection)
aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 22 --cidr 0.0.0.0/0

# Launch EC2 instance
aws ec2 run-instances   --image-id ami-0c02fb55956c7d316   --instance-type t2.micro   --key-name YOUR_KEY_PAIR   --security-group-ids $SG_ID   --subnet-id SUBNET_ID   --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=SecurityLab-Honeypot},{Key=Environment,Value=SecurityLab}]'
```

---

## Phase 2: GuardDuty Configuration

### 2.1 Enable GuardDuty

**Why this matters:** GuardDuty uses machine learning and threat intelligence to detect anomalies without requiring you to write detection rules from scratch.

```bash
# Enable GuardDuty
DETECTOR_ID=$(aws guardduty create-detector --enable --finding-publishing-frequency FIFTEEN_MINUTES --query 'DetectorId' --output text)

# Verify status
aws guardduty get-detector --detector-id $DETECTOR_ID
```

### 2.2 Configure GuardDuty Findings Export to S3

```bash
# Create findings bucket
aws s3api create-bucket --bucket securitylab-guardduty-findings-$(date +%s) --region us-east-1

# Enable findings export
aws guardduty create-publishing-destination   --detector-id $DETECTOR_ID   --destination-type S3   --destination-properties DestinationArn=arn:aws:s3:::BUCKET_NAME,KmsKeyArn=arn:aws:kms:us-east-1:ACCOUNT_ID:key/KEY_ID
```

### 2.3 Key GuardDuty Finding Types to Monitor

| Finding Type | Severity | MITRE ATT&CK Mapping | Description |
|-------------|----------|---------------------|-------------|
| `UnauthorizedAccess:IAMUser/ConsoleLogin` | High | T1078 - Valid Accounts | Console login from anomalous location |
| `UnauthorizedAccess:IAMUser/MaliciousIPCaller` | High | T1078 - Valid Accounts | API call from known malicious IP |
| `Stealth:S3/ServerAccessLoggingDisabled` | Medium | T1562 - Impair Defenses | S3 logging disabled (covering tracks) |
| `Discovery:S3/BucketEnumeration` | Medium | T1580 - Cloud Service Discovery | S3 bucket enumeration |
| `Exfiltration:S3/ObjectRead.Unusual` | High | T1041 - Exfiltration Over C2 | Unusual S3 data access pattern |
| `Impact:EC2/AbusedDomainRequest.Reputation` | Medium | T1498 - Network Denial of Service | EC2 communicating with known bad domain |
| `CryptoCurrency:EC2/BitcoinTool.B!DNS` | High | T1496 - Resource Hijacking | Cryptocurrency mining detected |

---

## Phase 3: CloudWatch Logs & Alarms

### 3.1 Create CloudWatch Log Groups

```bash
# Central security log group
aws logs create-log-group --log-group-name /security/central
aws logs put-retention-policy --log-group-name /security/central --retention-in-days 30

# CloudTrail log group (if not using S3)
aws logs create-log-group --log-group-name /security/cloudtrail
aws logs put-retention-policy --log-group-name /security/cloudtrail --retention-in-days 90
```

### 3.2 Create Metric Filters for Security Events

**Why this matters:** Metric filters transform raw logs into actionable metrics that trigger alarms.

```bash
# Metric Filter: Unauthorized API Calls (Console Login Failures)
aws logs put-metric-filter   --log-group-name /security/cloudtrail   --filter-name UnauthorizedAPICalls   --filter-pattern '{ ($.eventName = ConsoleLogin) && ($.errorMessage = "Failed authentication") }'   --metric-transformations metricName=UnauthorizedAPICalls,metricNamespace=SecurityMetrics,metricValue=1

# Metric Filter: Root Account Usage
aws logs put-metric-filter   --log-group-name /security/cloudtrail   --filter-name RootAccountUsage   --filter-pattern '{ $.userIdentity.type = "Root" && $.userIdentity.invokedBy NOT EXISTS && $.eventType != "AwsServiceEvent" }'   --metric-transformations metricName=RootAccountUsage,metricNamespace=SecurityMetrics,metricValue=1

# Metric Filter: IAM Policy Changes
aws logs put-metric-filter   --log-group-name /security/cloudtrail   --filter-name IAMPolicyChanges   --filter-pattern '{ ($.eventName = PutGroupPolicy) || ($.eventName = PutRolePolicy) || ($.eventName = PutUserPolicy) || ($.eventName = AttachGroupPolicy) || ($.eventName = AttachRolePolicy) || ($.eventName = AttachUserPolicy) }'   --metric-transformations metricName=IAMPolicyChanges,metricNamespace=SecurityMetrics,metricValue=1

# Metric Filter: S3 Bucket Policy Changes
aws logs put-metric-filter   --log-group-name /security/cloudtrail   --filter-name S3PolicyChanges   --filter-pattern '{ ($.eventSource = s3.amazonaws.com) && (($.eventName = PutBucketAcl) || ($.eventName = PutBucketPolicy) || ($.eventName = PutBucketCors) || ($.eventName = PutBucketLifecycle) || ($.eventName = PutBucketReplication) || ($.eventName = DeleteBucketPolicy)) }'   --metric-transformations metricName=S3PolicyChanges,metricNamespace=SecurityMetrics,metricValue=1
```

### 3.3 Create CloudWatch Alarms with SNS Notifications

```bash
# Create SNS Topic for Security Alerts
TOPIC_ARN=$(aws sns create-topic --name SecurityAlerts --query 'TopicArn' --output text)

# Subscribe your email
aws sns subscribe --topic-arn $TOPIC_ARN --protocol email --notification-endpoint gmnyamao@gmail.com

# Confirm subscription via email before proceeding

# Alarm: Unauthorized API Calls
aws cloudwatch put-metric-alarm   --alarm-name Unauthorized-API-Calls-Alert   --alarm-description "Alert on failed console login attempts or unauthorized API calls"   --metric-name UnauthorizedAPICalls   --namespace SecurityMetrics   --statistic Sum   --period 300   --evaluation-periods 1   --threshold 1   --comparison-operator GreaterThanOrEqualToThreshold   --alarm-actions $TOPIC_ARN

# Alarm: Root Account Usage
aws cloudwatch put-metric-alarm   --alarm-name Root-Account-Usage-Alert   --alarm-description "CRITICAL: Root account has been used"   --metric-name RootAccountUsage   --namespace SecurityMetrics   --statistic Sum   --period 60   --evaluation-periods 1   --threshold 1   --comparison-operator GreaterThanOrEqualToThreshold   --alarm-actions $TOPIC_ARN

# Alarm: IAM Policy Changes
aws cloudwatch put-metric-alarm   --alarm-name IAM-Policy-Change-Alert   --alarm-description "IAM policy modification detected"   --metric-name IAMPolicyChanges   --namespace SecurityMetrics   --statistic Sum   --period 300   --evaluation-periods 1   --threshold 1   --comparison-operator GreaterThanOrEqualToThreshold   --alarm-actions $TOPIC_ARN

# Alarm: S3 Policy Changes
aws cloudwatch put-metric-alarm   --alarm-name S3-Policy-Change-Alert   --alarm-description "S3 bucket policy or ACL modification detected"   --metric-name S3PolicyChanges   --namespace SecurityMetrics   --statistic Sum   --period 300   --evaluation-periods 1   --threshold 1   --comparison-operator GreaterThanOrEqualToThreshold   --alarm-actions $TOPIC_ARN
```

### 3.4 Create CloudWatch Dashboard

```bash
# Create dashboard JSON
cat > security-dashboard.json << 'EOF'
{
  "widgets": [
    {
      "type": "metric",
      "properties": {
        "title": "Unauthorized API Calls",
        "metrics": [["SecurityMetrics", "UnauthorizedAPICalls"]],
        "period": 300,
        "stat": "Sum",
        "region": "us-east-1"
      }
    },
    {
      "type": "metric",
      "properties": {
        "title": "Root Account Usage",
        "metrics": [["SecurityMetrics", "RootAccountUsage"]],
        "period": 60,
        "stat": "Sum",
        "region": "us-east-1"
      }
    },
    {
      "type": "log",
      "properties": {
        "title": "Recent CloudTrail Events",
        "query": "SOURCE '/security/cloudtrail' | fields @timestamp, eventName, userIdentity.arn, sourceIPAddress | sort @timestamp desc | limit 20",
        "region": "us-east-1"
      }
    }
  ]
}
EOF

aws cloudwatch put-dashboard --dashboard-name SecurityOperationsDashboard --dashboard-body file://security-dashboard.json
```

---

## Phase 4: Simulating Security Events

### 4.1 Simulate Unauthorized Access Attempts

**Scenario:** Brute force console login attempts from an anomalous IP.

```bash
# Attempt console login with invalid credentials (do NOT use your real password)
# This will trigger CloudTrail events and GuardDuty findings

# Simulate using AWS CLI with invalid credentials
aws configure set aws_access_key_id AKIAIOSFODNN7EXAMPLE
aws configure set aws_secret_access_key wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
aws s3 ls  # This will fail and log unauthorized access

# Restore your credentials after simulation
aws configure set aws_access_key_id YOUR_REAL_KEY
aws configure set aws_secret_access_key YOUR_REAL_SECRET
```

### 4.2 Simulate S3 Bucket Enumeration

**Scenario:** Attacker enumerating S3 buckets to find misconfigured data stores.

```bash
# Create a test bucket
aws s3api create-bucket --bucket securitylab-test-data-$(date +%s) --region us-east-1

# Attempt to list all buckets (normal operation, but we'll simulate enumeration)
aws s3api list-buckets

# Attempt to access bucket without permissions (generates AccessDenied)
aws s3api get-bucket-acl --bucket securitylab-test-data-12345  # Use non-existent bucket
```

### 4.3 Simulate IAM Policy Change

**Scenario:** Privilege escalation through IAM policy modification.

```bash
# Create a test IAM policy (simulate attacker adding permissions)
cat > test-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:*",
      "Resource": "*"
    }
  ]
}
EOF

aws iam create-policy --policy-name SecurityLab-TestPolicy --policy-document file://test-policy.json

# This triggers the IAM Policy Change alarm
```

### 4.4 Simulate Network Anomaly (VPC Flow Logs)

**Scenario:** Unusual outbound connection from EC2 instance.

```bash
# SSH into your lab EC2 instance
ssh -i YOUR_KEY.pem ec2-user@INSTANCE_IP

# Simulate data exfiltration to external endpoint (safe test)
curl -I https://httpbin.org/get

# Check VPC Flow Logs in CloudWatch for connection records
```

### 4.5 Generate GuardDuty Findings

Use the GuardDuty tester script provided by AWS:

```bash
# Download GuardDuty tester
wget https://raw.githubusercontent.com/awslabs/amazon-guardduty-tester/master/guardduty-tester.sh
chmod +x guardduty-tester.sh

# Run specific tests (run from your lab EC2 instance)
# This generates findings like CryptoCurrency, Backdoor, etc.
```

---

## Phase 5: NIST CSF & MITRE ATT&CK Mapping

### 5.1 NIST Cybersecurity Framework Mapping

Document each finding using the NIST CSF categories:

#### Template: NIST CSF Incident Workbook

```markdown
### Incident ID: SEC-2024-001
**Date:** [DATE]  
**Severity:** High  
**Status:** Detected → Analyzed → Contained

#### NIST CSF Mapping

| Function | Category | Subcategory | Implementation |
|----------|----------|-------------|------------------|
| **IDENTIFY** | Asset Management (ID.AM) | ID.AM-1: Physical devices are inventoried | AWS Config enabled for resource inventory |
| | | ID.AM-2: Software platforms are inventoried | CloudTrail logs all API interactions |
| **PROTECT** | Access Control (PR.AC) | PR.AC-1: Identities are managed | IAM policies enforce least privilege |
| | | PR.AC-4: Access permissions are managed | S3 bucket policies restrict unauthorized access |
| **DETECT** | Anomalies & Events (DE.AE) | DE.AE-1: Event data is collected | CloudTrail, VPC Flow Logs, GuardDuty |
| | | DE.AE-2: Detection processes are tested | Simulated events validate alarm configuration |
| | | DE.AE-3: Event data is analyzed | CloudWatch metric filters and Splunk correlation |
| **RESPOND** | Analysis (RS.AN) | RS.AN-1: Incidents are investigated | Timeline reconstruction from CloudTrail logs |
| | | RS.AN-2: Incident impact is understood | Affected resources: S3 bucket, IAM role |
| **RECOVER** | Recovery Planning (RC.RP) | RC.RP-1: Recovery plan is executed | Revoked compromised credentials, rotated keys |
```

### 5.2 MITRE ATT&CK Cloud Matrix Mapping

Map detected behaviors to specific techniques:

#### Detection: Unauthorized Console Login

| Attribute | Value |
|-----------|-------|
| **MITRE Technique** | T1078 - Valid Accounts |
| **Sub-technique** | T1078.004 - Cloud Accounts |
| **Tactic** | Initial Access, Persistence, Privilege Escalation, Defense Evasion |
| **Detection Method** | CloudTrail ConsoleLogin events + GuardDuty UnauthorizedAccess finding |
| **Data Source** | AWS CloudTrail Logs |
| **Detection Logic** | `eventName = ConsoleLogin AND errorMessage = "Failed authentication" AND sourceIPAddress NOT IN corporate_ip_range` |

#### Detection: S3 Bucket Enumeration

| Attribute | Value |
|-----------|-------|
| **MITRE Technique** | T1580 - Cloud Service Discovery |
| **Tactic** | Discovery |
| **Detection Method** | CloudTrail ListBuckets events with anomalous frequency |
| **Data Source** | AWS CloudTrail Logs |
| **Detection Logic** | `eventName IN (ListBuckets, ListObjects) AND userAgent != expected_user_agent AND count > threshold` |

#### Detection: IAM Policy Modification

| Attribute | Value |
|-----------|-------|
| **MITRE Technique** | T1098 - Account Manipulation |
| **Sub-technique** | T1098.001 - Additional Cloud Credentials |
| **Tactic** | Persistence, Privilege Escalation |
| **Detection Method** | CloudTrail IAM policy change events |
| **Data Source** | AWS CloudTrail Logs |
| **Detection Logic** | `eventSource = iam.amazonaws.com AND eventName IN (PutUserPolicy, AttachUserPolicy, CreateAccessKey)` |

#### Detection: Cryptocurrency Mining (GuardDuty)

| Attribute | Value |
|-----------|-------|
| **MITRE Technique** | T1496 - Resource Hijacking |
| **Tactic** | Impact |
| **Detection Method** | GuardDuty CryptoCurrency finding |
| **Data Source** | GuardDuty Threat Intelligence |
| **Detection Logic** | GuardDuty managed detector for Bitcoin DNS queries |

### 5.3 Create Mapping Spreadsheet

Create a CSV file for systematic tracking:

```csv
Finding_ID,AWS_Service,Event_Name,GuardDuty_Finding,NIST_Function,NIST_Category,MITRE_Technique,MITRE_Tactic,Severity,Response_Action
SEC-001,CloudTrail,ConsoleLogin,UnauthorizedAccess:IAMUser/ConsoleLogin,DETECT,DE.AE,T1078.004,Initial Access,High,Disable credentials; review IAM policy
SEC-002,CloudTrail,PutBucketPolicy,N/A,DETECT,DE.AE,T1098,Persistence,Medium,Review bucket policy; check access logs
SEC-003,GuardDuty,N/A,CryptoCurrency:EC2/BitcoinTool.B!DNS,DETECT,DE.AE,T1496,Impact,High,Isolate EC2; forensic analysis
SEC-004,VPC Flow Logs,N/A,N/A,DETECT,DE.AE,T1041,Exfiltration,Medium,Review outbound connections; check data volume
```

---

## Phase 6: Splunk Integration

### 6.1 Architecture: CloudWatch Logs → Kinesis Firehose → Splunk

```
CloudWatch Logs → Kinesis Firehose → Splunk HEC → Splunk Indexers → Dashboards
```

### 6.2 Configure Splunk HTTP Event Collector (HEC)

1. In Splunk Web, navigate to **Settings > Data Inputs > HTTP Event Collector**
2. Click **New Token**
3. Name: `AWS_CloudWatch_Logs`
4. Source type: `aws:cloudtrail` (or create custom: `aws:securitylogs`)
5. Index: `security`
6. Save and copy the HEC Token

### 6.3 Create Kinesis Firehose Delivery Stream

```bash
# Create Firehose role
cat > firehose-trust-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {"Service": "firehose.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

aws iam create-role --role-name SecurityLab-FirehoseRole --assume-role-policy-document file://firehose-trust-policy.json

# Create Firehose delivery stream to Splunk
aws firehose create-delivery-stream   --delivery-stream-name SecurityLogs-To-Splunk   --delivery-stream-type DirectPut   --splunk-destination-configuration   'HECEndpoint=https://YOUR_SPLUNK_INSTANCE:8088/services/collector/event,HECToken=YOUR_HEC_TOKEN,HECEndpointType=Event,HECAcknowledgmentTimeoutInSeconds=180,RetryOptions=DurationInSeconds=300,S3BackupMode=FailedEventsOnly,S3Configuration={RoleARN=arn:aws:iam::ACCOUNT_ID:role/SecurityLab-FirehoseRole,BucketARN=arn:aws:s3:::securitylab-firehose-backup,BufferingHints={SizeInMBs=5,IntervalInSeconds=60}}'
```

### 6.4 Create CloudWatch Logs Subscription Filter

```bash
# Subscribe CloudWatch log group to Firehose
aws logs put-subscription-filter   --log-group-name /security/cloudtrail   --filter-name SplunkIntegration   --filter-pattern ""   --destination-arn arn:aws:firehose:us-east-1:ACCOUNT_ID:deliverystream/SecurityLogs-To-Splunk   --role-arn arn:aws:iam::ACCOUNT_ID:role/SecurityLab-FirehoseRole
```

### 6.5 Splunk Search Queries for Threat Hunting

Create these saved searches in Splunk:

```spl
# Query 1: Failed Console Logins by Source IP
index=security eventName=ConsoleLogin errorMessage="*Failed authentication*"
| stats count by sourceIPAddress, userIdentity.arn, awsRegion
| where count > 3
| eval risk_score=case(count>10, "Critical", count>5, "High", 1=1, "Medium")
| table sourceIPAddress, userIdentity.arn, awsRegion, count, risk_score
| sort -count

# Query 2: IAM Policy Changes Timeline
index=security eventSource=iam.amazonaws.com eventName IN (PutUserPolicy, AttachUserPolicy, PutRolePolicy, AttachRolePolicy)
| eval time_bucket=round(_time/300)*300
| stats count by time_bucket, eventName, userIdentity.arn, requestParameters.policyName
| sort -time_bucket

# Query 3: Anomalous S3 Access Patterns
index=security eventSource=s3.amazonaws.com
| bucket _time span=1h
| stats dc(requestParameters.bucketName) as bucket_count, count as event_count by _time, userIdentity.arn
| where bucket_count > 5 OR event_count > 100
| eval alert=if(bucket_count > 10 OR event_count > 500, "Critical", "Warning")

# Query 4: VPC Flow Log Anomaly Detection
index=security sourcetype=aws:cloudwatchlogs:vpcflow
| eval bytes_in=if(srcaddr LIKE "10.%", bytes, 0)
| eval bytes_out=if(dstaddr LIKE "10.%", bytes, 0)
| stats sum(bytes_in) as total_in, sum(bytes_out) as total_out by srcaddr, dstaddr
| eval ratio=total_out/total_in
| where ratio > 10 AND total_out > 1000000
| table srcaddr, dstaddr, total_in, total_out, ratio

# Query 5: GuardDuty Findings Dashboard
index=security sourcetype=aws:guardduty
| stats count by severity, type, resource.instanceDetails.instanceId
| sort -count
| eval severity_order=case(severity="High", 1, severity="Medium", 2, severity="Low", 3)
| sort severity_order
```

### 6.6 Splunk Dashboard Configuration

Save this as `aws_security_dashboard.xml` in Splunk:

```xml
<dashboard>
  <label>AWS Cloud Security Operations</label>
  <row>
    <panel>
      <title>Critical Alerts (Last 24h)</title>
      <single>
        <search>
          <query>index=security (eventName=ConsoleLogin errorMessage="*Failed*") OR sourcetype=aws:guardduty severity=High | stats count</query>
        </search>
        <option name="colorBy">value</option>
        <option name="colorMode">block</option>
        <option name="rangeColors">["0x53a051","0x0877a6","0xf8be34","0xf1813f","0xdc4e41"]</option>
        <option name="rangeValues">[0,3,5,10]</option>
      </single>
    </panel>
    <panel>
      <title>GuardDuty Findings</title>
      <chart>
        <search>
          <query>index=security sourcetype=aws:guardduty | stats count by severity</query>
        </search>
        <option name="charting.chart">pie</option>
      </chart>
    </panel>
  </row>
  <row>
    <panel>
      <title>Failed Login Attempts by IP</title>
      <table>
        <search>
          <query>index=security eventName=ConsoleLogin errorMessage="*Failed*" | stats count by sourceIPAddress | sort -count | head 10</query>
        </search>
      </table>
    </panel>
    <panel>
      <title>IAM Changes Timeline</title>
      <chart>
        <search>
          <query>index=security eventSource=iam.amazonaws.com | timechart count by eventName</query>
        </search>
        <option name="charting.chart">line</option>
      </chart>
    </panel>
  </row>
</dashboard>
```

---

## Phase 7: Documentation & Incident Response Playbooks

### 7.1 Create Incident Response Playbooks

#### Playbook: Unauthorized Console Login

```markdown
# IR Playbook: Unauthorized Console Login (T1078.004)

## Detection
- **Source:** CloudTrail + GuardDuty
- **Trigger:** `UnauthorizedAccess:IAMUser/ConsoleLogin` OR CloudWatch Alarm `Unauthorized-API-Calls-Alert`

## Triage (First 15 Minutes)
1. [ ] Verify alert is not from known/approved location
2. [ ] Check `sourceIPAddress` against corporate IP whitelist
3. [ ] Review `userAgent` string for anomalies
4. [ ] Query Splunk: `index=security eventName=ConsoleLogin sourceIPAddress=X.X.X.X | stats count by userIdentity.arn`

## Containment (Next 15 Minutes)
1. [ ] Disable compromised IAM user: `aws iam update-login-profile --user-name USERNAME --password-reset-required`
2. [ ] Deactivate access keys: `aws iam update-access-key --access-key-id AKIA... --status Inactive --user-name USERNAME`
3. [ ] Revoke active sessions: `aws iam generate-service-last-accessed-details`
4. [ ] Apply IP restriction policy to IAM user

## Eradication
1. [ ] Force password reset for affected user
2. [ ] Rotate all long-term access keys
3. [ ] Review and revoke unnecessary IAM permissions

## Recovery
1. [ ] Re-enable user after MFA enrollment verification
2. [ ] Update security group rules if brute force originated from EC2
3. [ ] Verify no resource modifications occurred during compromise window

## Lessons Learned
- Document timeline in NIST CSF workbook
- Update detection logic if false positive
- Add IP to threat intelligence feed if malicious
```

#### Playbook: S3 Data Exfiltration Detection

```markdown
# IR Playbook: S3 Data Exfiltration (T1041)

## Detection
- **Source:** GuardDuty `Exfiltration:S3/ObjectRead.Unusual` OR VPC Flow Logs anomaly
- **Trigger:** Unusual S3 GetObject volume OR large outbound data transfer

## Triage
1. [ ] Identify affected S3 bucket and objects
2. [ ] Correlate with CloudTrail `GetObject` events
3. [ ] Check if access was from known application or unexpected IP
4. [ ] Review bucket policy for unauthorized principals

## Containment
1. [ ] Apply bucket policy to block public access immediately
2. [ ] Enable S3 Block Public Access at account level if not already
3. [ ] Revoke temporary credentials if used
4. [ ] Consider enabling S3 Object Lock if ransomware suspected

## Investigation
1. [ ] Query Athena for detailed object access logs:
   ```sql
   SELECT requester, key, bytes_sent, remote_ip, time
   FROM s3_access_logs
   WHERE bucket = 'affected-bucket'
   AND operation = 'REST.GET.OBJECT'
   AND time > timestamp '2024-01-01'
   ORDER BY bytes_sent DESC;
   ```
2. [ ] Calculate total data transferred in anomaly window
3. [ ] Check for data compression/encryption bypass attempts

## Recovery
1. [ ] Restore from versioning if objects deleted
2. [ ] Implement lifecycle policy for compliance retention
3. [ ] Enable S3 Inventory for future detection
```

### 7.2 GitHub Repository Structure

```
cloud-security-monitoring-lab/
├── README.md                          # Project overview and quick start
├── ARCHITECTURE.md                    # Detailed architecture decisions
├── SETUP.md                           # Complete setup instructions (this doc)
├── terraform/                         # Infrastructure as Code
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── modules/
│       ├── vpc/
│       ├── cloudtrail/
│       ├── guardduty/
│       └── cloudwatch/
├── cloudformation/                    # Alternative IaC
│   └── security-lab-template.yaml
├── scripts/
│   ├── setup.sh                       # Automated setup script
│   ├── simulate-attacks.sh            # Attack simulation scripts
│   └── cleanup.sh                     # Resource cleanup
├── splunk/
│   ├── dashboards/
│   │   └── aws_security_dashboard.xml
│   ├── savedsearches.conf
│   └── props.conf                     # Field extractions
├── documentation/
│   ├── nist-csf/
│   │   ├── incident-workbook-template.md
│   │   └── example-incident-sec-001.md
│   ├── mitre-attack/
│   │   ├── technique-mapping.csv
│   │   └── cloud-matrix-mapping.md
│   └── playbooks/
│       ├── ir-unauthorized-login.md
│       ├── ir-s3-exfiltration.md
│       └── ir-iam-compromise.md
├── logs/
│   ├── sample-cloudtrail-events.json
│   ├── sample-guardduty-findings.json
│   └── sample-vpc-flowlogs.csv
├── screenshots/
│   ├── cloudwatch-alarms.png
│   ├── guardduty-findings.png
│   ├── splunk-dashboard.png
│   └── sns-notifications.png
└── .gitignore
```

---

## Cost Optimization & Cleanup

### Estimated Monthly Costs (Active Lab)

| Service | Cost | Notes |
|---------|------|-------|
| CloudTrail | ~$2.00 | First trail free; additional ~$2/GB |
| GuardDuty | ~$4.50 | $4.50/1M events for CloudTrail; $0.20/GB VPC Flow Logs |
| CloudWatch Logs | ~$3.00 | $0.50/GB ingested; 30-day retention |
| CloudWatch Alarms | ~$0.10 | 5 alarms at $0.10/month each |
| SNS Notifications | ~$0.50 | Email notifications |
| EC2 t2.micro | ~$8.50 | Only if running 24/7; use Spot for cheaper |
| Kinesis Firehose | ~$1.00 | Minimal for low volume |
| **Total** | **~$20/month** | Scale down when not actively testing |

### Cleanup Script

```bash
#!/bin/bash
# cleanup.sh - Remove all lab resources

echo "Starting Security Lab Cleanup..."

# Delete CloudWatch alarms
aws cloudwatch describe-alarms --alarm-name-prefix "Unauthorized\|Root\|IAM\|S3" --query 'MetricAlarms[*].AlarmName' --output text | xargs -n1 aws cloudwatch delete-alarms --alarm-names

# Delete SNS topic
TOPIC_ARN=$(aws sns list-topics --query 'Topics[?contains(TopicArn, `SecurityAlerts`)].TopicArn' --output text)
aws sns delete-topic --topic-arn $TOPIC_ARN

# Delete CloudWatch log groups
aws logs delete-log-group --log-group-name /security/central || true
aws logs delete-log-group --log-group-name /security/cloudtrail || true
aws logs delete-log-group --log-group-name /aws/vpc/SecurityLab-FlowLogs || true

# Disable GuardDuty
DETECTOR_ID=$(aws guardduty list-detectors --query 'DetectorIds[0]' --output text)
aws guardduty delete-detector --detector-id $DETECTOR_ID

# Delete CloudTrail
aws cloudtrail stop-logging --name SecurityLab-Trail || true
aws cloudtrail delete-trail --name SecurityLab-Trail || true

# Terminate EC2 instances
aws ec2 describe-instances --filters "Name=tag:Environment,Values=SecurityLab" --query 'Reservations[*].Instances[*].InstanceId' --output text | xargs -n1 aws ec2 terminate-instances --instance-ids

echo "Cleanup complete. Verify in AWS Console."
```

---

## Interview Talking Points

### 1. Cloud-Native Security Monitoring
> "I designed and implemented a cloud-native security monitoring pipeline using AWS GuardDuty, CloudWatch, and CloudTrail. This mirrors enterprise SOC workflows where native cloud telemetry is critical for detecting cloud-specific attack vectors like IAM privilege escalation, S3 bucket enumeration, and cryptocurrency mining."

### 2. Framework-Driven Analysis
> "Every detection in my lab is mapped to both NIST CSF and MITRE ATT&CK Cloud Matrix. For example, a GuardDuty finding for unauthorized console login maps to MITRE T1078.004 (Valid Accounts: Cloud Accounts) and NIST DE.AE-1 (Anomalies and Events). This structured approach ensures compliance alignment and helps prioritize response efforts."

### 3. SIEM Integration & Data Engineering Background
> "My 10+ years in data engineering directly informs my security approach. I built the Splunk integration using Kinesis Firehose for real-time log streaming, created optimized Splunk SPL queries for threat hunting, and designed dashboards that correlate cloud events with on-premises data. I understand log pipeline architecture, data normalization, and query optimization—skills that translate directly to SIEM engineering and detection engineering roles."

### 4. Automation & DevSecOps
> "I applied infrastructure-as-code principles using Terraform and AWS CLI automation to ensure the lab is reproducible, version-controlled, and audit-ready. This reflects my experience at Citi and Wells Fargo building CI/CD pipelines with embedded security controls."

### 5. Compliance & Audit Readiness
> "The lab includes comprehensive documentation aligned with financial services compliance requirements. CloudTrail log file validation ensures integrity, retention policies meet regulatory standards, and incident response playbooks follow structured frameworks—directly applicable to regulated environments like banking and healthcare."

### 6. Cost-Conscious Operations
> "I designed the lab with cost optimization in mind, keeping monthly AWS costs under $25 while demonstrating enterprise-grade capabilities. This reflects practical cloud operations knowledge—understanding that security solutions must be sustainable and scalable."

---

## Next Steps & Certification Alignment

### CompTIA Security+ Alignment
- **Domain 1.0 (Attacks, Threats, and Vulnerabilities):** MITRE ATT&CK mapping, attack simulation
- **Domain 2.0 (Architecture and Design):** Cloud security architecture, defense in depth
- **Domain 3.0 (Implementation):** AWS security controls, IAM policies, encryption
- **Domain 4.0 (Operations and Incident Response):** IR playbooks, log analysis, alerting

### Splunk Core Certified User Alignment
- **Search Processing Language (SPL):** All Splunk queries in Phase 6
- **Field Extraction:** CloudTrail JSON parsing, VPC Flow Log field normalization
- **Dashboard Creation:** AWS Security Operations dashboard
- **Data Onboarding:** HTTP Event Collector configuration, Kinesis Firehose integration

### Recommended Extensions
1. **Add AWS Security Hub** for centralized finding aggregation
2. **Implement AWS Config Rules** for compliance monitoring (CIS Benchmarks)
3. **Add Lambda automated response** (e.g., auto-isolate compromised EC2)
4. **Integrate with Jira/ServiceNow** for ticket creation from alerts
5. **Add WAF logs** for application-layer attack detection
6. **Implement CloudWatch Cross-Account** for multi-account enterprise setup

---

## Conclusion

This lab demonstrates practical, enterprise-grade cloud security monitoring capabilities. By completing all phases, you will have:

- ✅ A fully operational AWS security monitoring environment
- ✅ Real-time alerting for critical security events
- ✅ Structured incident documentation using industry frameworks
- ✅ SIEM integration skills applicable to Splunk, Elastic, or QRadar
- ✅ A professional GitHub portfolio piece for interview discussions
- ✅ Hands-on experience with the exact tools and workflows used in SOC operations

**Remember:** The value is not just in building it, but in understanding *why* each control exists, *how* attackers bypass them, and *what* the logs reveal about compromise. Document your thought process, failures, and iterations—that's what interviewers want to hear.

---

*Built by George Nyamao | Cybersecurity Analyst | SOC Analyst | Cloud Security*  
*10+ Years Enterprise Data Engineering & Cloud Infrastructure | AWS, Azure, GCP*  
*CompTIA Security+ (In Progress) | Splunk Core Certified User (In Progress)*
