# 📐 Security Monitoring Architecture & Design

This document describes the architectural design, service interactions, and security monitoring workflow for the Cloud Security Monitoring Lab. The lab is designed as a Terraform-managed, cost-conscious, minimum viable cloud SOC pipeline that uses AWS-native security monitoring services and integrates with Splunk for centralized analysis.

---

## 1. Architecture Overview

The goal of this project is to simulate an enterprise-style cloud security monitoring workflow in AWS while keeping the deployment small, reproducible, and affordable. The architecture is intentionally scoped as an MVP that demonstrates:

- AWS-native telemetry collection
- managed threat detection
- custom alerting logic
- event routing and notification
- SIEM forwarding into Splunk
- framework mapping and incident response documentation

Rather than building a full production-scale environment, the lab focuses on the smallest set of components necessary to prove detection, alerting, validation, and SIEM integration end to end.

---

## 2. Architectural Objectives

The architecture was designed to satisfy the following objectives:

- Use Terraform as the primary deployment method
- Centralize security-relevant AWS activity
- Detect both managed and custom security events
- Route alerts in near real time
- Forward selected events into Splunk
- Support low-cost validation and rapid teardown
- Produce documentation that reflects real security operations workflows

This design balances realism with practicality. It is intentionally modular so that the environment can be deployed briefly, validated, and destroyed without maintaining a persistent cloud footprint.

---

## 3. High-Level Architecture

The environment consists of six major functional layers:

1. Telemetry Sources
2. Logging and Telemetry Aggregation
3. Detection and Alerting
4. Event Routing and Notification
5. SIEM Integration
6. Documentation and Response

### 3.1 Telemetry Sources

Telemetry originates from AWS account activity and selected lab-generated actions. Key sources include:

- AWS management API activity through CloudTrail
- GuardDuty findings generated from AWS-native analysis
- Optional controlled administrative changes used for validation
- Optional EC2 activity if a test instance is included

### 3.2 Logging and Telemetry Aggregation

CloudTrail is used to record AWS API activity. Relevant logs are centralized into CloudWatch Logs, where custom metric filters can be applied to detect specific patterns of interest.

### 3.3 Detection and Alerting

Detection occurs through two paths:

- Managed detection using GuardDuty
- Custom detection using CloudWatch Logs, Metric Filters, and Alarms

### 3.4 Event Routing and Notification

EventBridge routes GuardDuty findings to downstream notification targets. SNS is used to send email-based alerts for both GuardDuty findings and alarmed events.

### 3.5 SIEM Integration

Selected findings and security events are delivered to Splunk using Kinesis Data Firehose and Splunk HEC. The forwarding scope is intentionally limited to keep the environment low-cost and focused on high-value data.

### 3.6 Documentation and Response

The final layer includes mapping detections to NIST CSF and MITRE ATT&CK, documenting validation results, and creating incident response playbooks for common cloud security scenarios.

---

## 4. High-Level Data Flow

The architecture supports both AWS-native alerting and SIEM-based analysis.

### 4.1 CloudTrail Detection Path

1. An AWS API event occurs
2. CloudTrail records the event
3. CloudTrail logs are delivered to CloudWatch Logs
4. Metric Filters evaluate matching patterns
5. CloudWatch Alarms trigger when thresholds are met
6. SNS sends notifications
7. Selected events may also be forwarded to Splunk

### 4.2 GuardDuty Detection Path

1. GuardDuty generates a finding
2. EventBridge captures the finding event
3. EventBridge routes the finding to SNS and other configured targets
4. Selected findings are delivered through Firehose to Splunk
5. Splunk indexes the event for search, correlation, and dashboarding

These two paths demonstrate the difference between custom detection logic and managed detection services.

---

## 5. Core Architecture Diagram

A simplified conceptual architecture is shown in the interactive diagram below:

```mermaid
graph TD
    %% Styling definitions
    classDef telemetry fill:#EAF2F8,stroke:#2980B9,stroke-width:2px,color:#1B4F72;
    classDef aws fill:#FEF9E7,stroke:#D68910,stroke-width:2px,color:#7E5109;
    classDef splunk fill:#F2E6FF,stroke:#6600CC,stroke-width:2px,color:#330066;
    classDef alert fill:#FDEDEC,stroke:#CB4335,stroke-width:2px,color:#78281F;

    %% Nodes
    Events[AWS Activity & Lab Events]:::telemetry
    Trail(AWS CloudTrail):::aws
    CWLogs[CloudWatch Logs]:::aws
    Filters{Metric Filters}:::aws
    Alarms[CloudWatch Alarms]:::aws
    SNS_CW[SNS Email Notification]:::alert
    
    GD[AWS GuardDuty Findings]:::aws
    EB(Amazon EventBridge):::aws
    SNS_GD[SNS Finding Notification]:::alert
    
    Firehose[Kinesis Data Firehose]:::aws
    HEC[Splunk HEC Endpoint]:::splunk
    Splunk[Splunk Enterprise / Cloud]:::splunk

    %% Data Flow Connections
    Events --> Trail
    Trail --> CWLogs
    CWLogs --> Filters
    Filters -->|Threshold Met| Alarms
    Alarms --> SNS_CW
    
    GD --> EB
    EB --> SNS_GD
    EB --> Firehose
    Trail -->|Selected Telemetry| Firehose
    
    Firehose --> HEC
    HEC --> Splunk

    %% Subgraphs for organization
    subgraph AWS [AWS Cloud Environment]
        Trail
        CWLogs
        Filters
        Alarms
        SNS_CW
        GD
        EB
        SNS_GD
        Firehose
    end

    subgraph SIEM [Splunk SIEM Integration]
        HEC
        Splunk
    end
```

Supporting documentation, screenshots, framework mappings, and playbooks sit alongside this technical workflow in the repository.

---

## 6. Architectural Components

### 6.1 Terraform

Terraform is used as the primary Infrastructure as Code framework for the project.

#### Why Terraform Was Chosen

- repeatable deployment
- rapid teardown
- strong portfolio value
- easier cost control
- clear separation between configuration and execution

Terraform also reduces the risk of leaving cloud resources behind after testing.

### 6.2 CloudTrail

CloudTrail provides the core audit telemetry for AWS management activity.

#### Role in the Architecture

- records AWS API calls
- supports detection of administrative changes
- provides a source for CloudWatch-based detections
- supplies selected events for Splunk ingestion

#### Design Choice

The project focuses primarily on management events rather than broad data event collection to reduce cost and noise.

### 6.3 CloudWatch Logs

CloudWatch Logs serves as the centralized log analysis point for CloudTrail-derived detections.

#### Role in the Architecture

- receives CloudTrail log data
- stores logs for short-term analysis
- supports metric filters for pattern matching

#### Design Choice

Log retention is intentionally short to reduce cost. This environment is not meant for long-term archival.

### 6.4 CloudWatch Metric Filters

Metric Filters transform matching log patterns into CloudWatch metrics.

#### Role in the Architecture

- detect suspicious or notable activities
- support custom detections such as:
  - failed console logins
  - IAM policy changes
  - security group modifications

#### Design Choice

Only a small number of high-value detections are implemented for the MVP. The goal is to show detection engineering, not maximize rule count.

### 6.5 CloudWatch Alarms

CloudWatch Alarms evaluate metrics derived from the filters and trigger actions when thresholds are met.

#### Role in the Architecture

- trigger notifications on matched detection logic
- provide a clear alerting mechanism for custom events

#### Design Choice

Only essential alarms are created to keep the implementation manageable and reduce complexity.

### 6.6 GuardDuty

GuardDuty provides managed threat detection for the AWS environment.

#### Role in the Architecture

- identifies suspicious or malicious patterns
- generates findings without requiring custom rule creation
- demonstrates native AWS threat detection capability

#### Design Choice

GuardDuty findings are validated primarily through sample findings to minimize cost and avoid unnecessary or noisy testing.

### 6.7 EventBridge

EventBridge routes GuardDuty findings to configured targets.

#### Role in the Architecture

- captures GuardDuty findings as events
- forwards findings to SNS
- supports downstream integration pathways

#### Design Choice

EventBridge is included to reflect modern AWS event-driven alert routing rather than relying only on CloudWatch or manual review.

### 6.8 SNS

SNS provides email-based alert notification.

#### Role in the Architecture

- sends alert notifications when CloudWatch alarms trigger
- sends notifications for GuardDuty findings routed by EventBridge

#### Design Choice

Email is sufficient for a lab environment and easy to validate with screenshots and test evidence.

### 6.9 Kinesis Data Firehose

Kinesis Data Firehose is used to deliver selected events into Splunk.

#### Role in the Architecture

- streams selected findings and events to Splunk HEC
- supports the SIEM integration requirement

#### Design Choice

Only a narrow set of events is forwarded to keep volume and complexity low.

### 6.10 Splunk HEC and Splunk Enterprise

Splunk provides centralized visibility beyond native AWS dashboards.

#### Role in the Architecture

- receives AWS security events
- supports search and correlation
- provides a platform for dashboards and saved searches
- demonstrates cross-platform SIEM integration

#### Design Choice

Splunk is used as a required integration point, but the ingestion scope is intentionally minimal. The objective is to prove the pipeline works, not to operate a full enterprise-scale Splunk deployment.

---

## 7. Detection Design

The architecture supports two different detection models.

### 7.1 Managed Detection

Managed detection is provided by GuardDuty. This approach is useful for quickly surfacing suspicious activity without requiring custom queries or hand-built analytics.

Examples include:

- reconnaissance findings
- suspicious API activity
- anomalous behavior flagged by GuardDuty
- sample findings used for validation

### 7.2 Custom Detection

Custom detection is implemented using CloudTrail, CloudWatch Logs, Metric Filters, and Alarms.

Examples include:

- failed console login attempts
- IAM policy changes
- security group changes

### 7.3 Why Both Models Are Included

Using both GuardDuty and CloudWatch-based detections demonstrates:

- understanding of native managed security services
- ability to build custom detection logic
- knowledge of how telemetry becomes actionable alerting
- realistic SOC workflow design

---

## 8. Splunk Integration Design

Splunk is a required component of the project architecture.

### 8.1 Purpose of Splunk in This Lab

Splunk is used to demonstrate:

- ingestion of cloud security findings outside AWS
- centralized search and analysis
- the ability to extend cloud-native detections into a broader SIEM workflow

### 8.2 Data Sent to Splunk

Only selected security-relevant events are forwarded, such as:

- GuardDuty findings
- selected CloudTrail events
- optionally small alert summaries or CloudWatch-derived events

### 8.3 Why Full Ingestion Was Not Used

A full ingestion model would increase both AWS and Splunk cost and would add complexity not necessary for an MVP portfolio lab.

The architecture therefore favors:

- selective forwarding
- high-value event visibility
- low-cost validation
- simple search and dashboard demonstration

---

## 9. Cost-Conscious Architectural Decisions

Cost control is a deliberate part of the architecture.

### 9.1 Small Scope by Design

The architecture excludes or limits:

- broad data event collection
- full VPC Flow Logs pipelines
- large-scale EC2 deployments
- long retention periods
- high-volume simulation
- unnecessary always-on services

### 9.2 Terraform-Centered Lifecycle

The environment is designed to be:

- deployed on demand
- validated quickly
- destroyed immediately after use

### 9.3 Short Retention

CloudWatch Logs and any optional stored artifacts should use short retention and lifecycle settings.

### 9.4 Selective Splunk Forwarding

Only high-value events are sent to Splunk to control both delivery and ingestion costs.

---

## 10. Security Operations Workflow

The architecture supports a simplified but realistic security operations workflow.

### 10.1 Triage Flow

1. Detection occurs through GuardDuty or CloudWatch logic
2. Alert is sent through SNS
3. Analyst reviews AWS context
4. Relevant evidence is checked in Splunk
5. The event is mapped to framework references
6. A playbook is followed for validation and response

### 10.2 Documentation Flow

After detection validation, the architecture is supported by:

- detection catalog
- validation evidence
- NIST CSF mapping
- MITRE ATT&CK mapping
- incident response playbooks
- screenshots and sample logs

This helps the project represent not just tool deployment, but operational maturity.

---

## 11. Architectural Tradeoffs

Every lab architecture involves tradeoffs. The following decisions were intentional.

### 11.1 Breadth Versus Cost

The project favors narrow but meaningful coverage rather than collecting every possible log source.

### 11.2 Simplicity Versus Scale

The architecture is easy to deploy and explain, but it is not meant to represent a full enterprise multi-account AWS logging environment.

### 11.3 Validation Versus Volume

The project uses controlled simulations and sample findings rather than high-volume activity generation.

### 11.4 SIEM Demonstration Versus Full Content Development

Splunk is integrated enough to validate ingestion, searches, and dashboards, but not expanded into a full production detection content set.

These tradeoffs are appropriate for an MVP portfolio lab.

---

## 12. Future Architectural Enhancements

The architecture could be expanded in later versions to include:

- AWS Security Hub
- Lambda-based automated remediation
- AWS Organizations and multi-account aggregation
- centralized log archive account
- expanded VPC Flow Logs monitoring
- richer Splunk dashboards and field extraction
- automated validation scripts
- SOAR integration
- cross-account event routing

These are intentionally deferred to preserve the low-cost and rapid-deployment goals of the current project.

---

## 13. Summary

This architecture demonstrates a practical, cloud-native security monitoring pipeline that combines AWS telemetry, managed detection, custom alerting, event routing, and Splunk SIEM integration in a reproducible Terraform-managed lab.

The architecture is intentionally:

- modular
- low-cost
- validation-focused
- suitable for rapid teardown
- aligned with SOC-style workflows

Its main value is not in scale, but in showing how cloud detection, alerting, SIEM integration, and security operations documentation can work together in a realistic end-to-end design.

For setup instructions, see [SETUP.md](SETUP.md).  
For cost strategy, see [COST.md](COST.md).  
For the project overview, see [README.md](README.md).