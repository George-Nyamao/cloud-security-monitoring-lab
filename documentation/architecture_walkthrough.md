# 📐 Security Lab Architecture Walkthrough

This document maps out the architectural layout, network flows, telemetry aggregation, and alerting paths configured in the Cloud Security Monitoring Lab. 

Understanding these flows ensures you can confidently explain the engineering rationale during technical discussions and interviews.

---

## 🗺️ Visual Architectural Flow

The diagram below outlines how raw cloud activity is captured, evaluated, and forwarded to your Splunk SIEM.

![Cloud Security Architecture Diagram](file:///C:/Users/gmnya/.gemini/antigravity/brain/2122d0f7-dee7-4440-95bd-eb50f19596ed/cloud_security_architecture_1781585064402.png)

### Data Path Flowchart (Mermaid)

```mermaid
graph TD
    %% Styling Definitions
    classDef boundary fill:#f5f5f5,stroke:#999,stroke-width:1px,stroke-dasharray: 5 5;
    classDef network fill:#EAF2F8,stroke:#2980B9,stroke-width:2px,color:#1B4F72;
    classDef telemetry fill:#FEF9E7,stroke:#D68910,stroke-width:2px,color:#7E5109;
    classDef routing fill:#EAFAF1,stroke:#27AE60,stroke-width:2px,color:#145A32;
    classDef splunk fill:#F2E6FF,stroke:#6600CC,stroke-width:2px,color:#330066;
    classDef alert fill:#FDEDEC,stroke:#CB4335,stroke-width:2px,color:#78281F;

    %% Nodes
    Attacker[External Attacker]:::network -->|1. SSH Brute Force| EC2[EC2 Honeypot<br/>10.0.1.150]:::network
    
    EC2 -->|2. Network Traffic| FlowLogs[VPC Flow Logs]:::telemetry
    Attacker -->|1. API Actions| Trail[AWS CloudTrail]:::telemetry
    
    Trail -->|3. Store Audit Logs| S3[S3 Log Bucket]:::telemetry
    Trail -->|3. Stream Events| CWLogs[CloudWatch Log Group]:::telemetry
    
    CWLogs -->|4. Query Matching| Filters{Metric Filters}:::routing
    Filters -->|5. Increment Metric| Alarms[CloudWatch Alarms]:::alert
    Alarms -->|6. Trigger Alert| SNS[SNS Alerts Topic]:::alert
    
    FlowLogs -.->|Analyze Out-of-Band| GuardDuty[AWS GuardDuty]:::routing
    Trail -.->|Analyze Out-of-Band| GuardDuty
    
    GuardDuty -->|4. Generate Finding| EB[Amazon EventBridge]:::routing
    EB -->|5. Route Alert| SNS
    EB -->|5. Forward Finding| Firehose[Kinesis Data Firehose]:::routing
    CWLogs -->|5. Stream Selected Logs| Firehose
    
    Firehose -->|6. HTTPS POST| HEC[Splunk HEC Endpoint]:::splunk
    HEC -->|7. Index & Parse| Splunk[Splunk SIEM]:::splunk
    
    SNS -->|7. Email Notification| Inbox[Analyst Inbox]:::alert

    %% Subgraphs
    subgraph VPC_Border [SecurityLab-VPC: 10.0.0.0/16]
        EC2
    end
    class VPC_Border boundary;
```

---

## 1. Network Topology & Segmentation

To minimize risk, the laboratory is segmented into an isolated subnet. Here is how the network layer operates:

*   **VPC (Virtual Private Cloud):** CIDR block `10.0.0.0/16` provides a private network container. No resources inside this VPC can communicate with other VPCs in your account unless explicitly routed (e.g., via VPC peering or Transit Gateway).
*   **Public Subnet:** CIDR block `10.0.1.0/24` resides within a single Availability Zone. 
*   **Internet Gateway (IGW):** Bridges your private VPC network to the public internet.
*   **Route Table:** Directs all outbound traffic (`0.0.0.0/0`) originating from the subnet to pass through the IGW, allowing public internet reachability.
*   **IP Allocation:**
    *   **Private IP:** The EC2 honeypot is assigned a private IP within the subnet's range (e.g., `10.0.1.150`). It uses this IP for internal routing.
    *   **Public IP:** To simulate a vulnerable machine exposed to the internet, the EC2 instance maps a dynamic Public IP from AWS's pool. This allows external crawlers and scanners to discover the SSH port.

---

## 2. Telemetry and Audit Logging

Security monitoring is only as good as its logging. The lab implements two native logging engines:

*   **AWS CloudTrail (API Audit Logging):**
    *   Acts as a secure, write-once recorder of every action taken inside your AWS account (e.g., console logins, policy edits, EC2 state changes).
    *   **Storage (S3):** CloudTrail writes logs in compressed JSON batches to your log S3 bucket. Access is strictly blocked to prevent tampering.
    *   **Stream (CloudWatch Logs):** Management events are streamed instantly to CloudWatch Logs so custom detection filters can inspect them.
*   **VPC Flow Logs (Network Metadata Logging):**
    *   Records network metadata (source IP, destination IP, port, protocol, packet count, and ALLOW/REJECT status) for all packets traversing the network interfaces in your subnet.
    *   It does **not** perform deep packet inspection (it doesn't read the payload), keeping costs low and compliant with data-privacy standards.

---

## 3. The Detection Engines (Managed vs. Custom)

Detections are split into two parallel tracks to demonstrate modern cloud security engineering capabilities.

### Track A: Managed ML-Driven Detection (AWS GuardDuty)
*   **Operation:** GuardDuty is an **out-of-band** threat detection service. It reads your VPC Flow Logs, CloudTrail logs, and DNS query logs directly from the AWS hypervisor layer.
*   **Impact:** Because it runs out-of-band, it requires **zero agent installation** on your EC2 instance and consumes **zero CPU/memory overhead**, keeping compute costs at absolute zero.
*   **Alert Flow:** When GuardDuty detects an anomaly (e.g., an EC2 instance communicating with a known Bitcoin mining pool), it publishes a JSON finding. Amazon EventBridge captures this finding instantly and routes it to SNS.

### Track B: Custom Pattern-Based Detection (CloudWatch Log Filters)
*   **Operation:** CloudWatch Metric Filters parse incoming CloudTrail text logs in real-time using pattern-matching rules.
*   **Logic Example:** The filter `{($.eventName = "ConsoleLogin") && ($.errorMessage = "Failed authentication")}` looks for console credential failures.
*   **Alert Flow:** Every time the pattern matches, a custom metric counter increments. If the counter reaches `1` within a 5-minute window, a CloudWatch Alarm shifts to the `ALARM` state and sends a notification payload to SNS.

---

## 4. SIEM Log Forwarding (Kinesis Firehose & Splunk)

To prove enterprise-level SIEM maturity, the architecture includes a real-time log ingestion pipeline:

*   **Kinesis Data Firehose:** A fully managed, serverless streaming delivery service. It subscribes directly to your CloudWatch Log Groups.
*   **Aggregation:** As events arrive, Firehose buffers them (e.g., by 1MB or 60 seconds) to compress the stream and reduce Splunk API ingestion costs.
*   **Splunk HEC (HTTP Event Collector):** A secure HTTPS endpoint on your Splunk server (`port 8088`). Firehose performs HTTPS POST requests directly to this port.
*   **HEC Token:** A pre-shared cryptographic key included in the Firehose header. Splunk inspects this token to verify the sender and route the events to the dedicated `security` index.

---

## 🛡️ Operational Walkthrough: An Attack Scenario

Here is how the components communicate step-by-step during an incident:

```
[Attacker] 
   │ 
   │ (1) SSH Brute Force
   ▼
[EC2 Honeypot] (Subnet: 10.0.1.0/24)
   │ 
   ├─► (2a) Network flow records (source IP, destination IP, Port 22 REJECTS)
   │        │
   │        ▼
   │     [VPC Flow Logs] ──► [GuardDuty ML Analysis] ──► [EventBridge] ──► [SNS Alerts] ──► [Inbox]
   │                                                             │
   │                                                             └─► [Kinesis Firehose] ─► [Splunk SIEM]
   │ 
   └─► (2b) API Authentication Failures (ConsoleLogin -> Failed authentication)
            │
            ▼
         [AWS CloudTrail] ──► [CloudWatch Log Group] ──► [Metric Filter] ──► [Alarm] ──► [SNS Alerts]
```

1.  **The Attack:** An attacker launches a brute-force SSH attack on your EC2 public IP.
2.  **Telemetry Generation:** 
    *   The OS logs SSH failures, and VPC Flow Logs record a high frequency of rejected connections on Port 22.
    *   If the attacker tries logging into the AWS Console using guessed credentials, CloudTrail logs a `ConsoleLogin` event with `errorMessage = "Failed authentication"`.
3.  **Detection & Alerting:**
    *   **Custom path:** The CloudWatch Metric Filter catches the failed console login, increments the metric, triggers the CloudWatch Alarm, and SNS sends a critical email to your inbox.
    *   **Managed path:** GuardDuty identifies the brute-force pattern from Flow Logs and generates a `Recon:EC2/Portscan` or `UnauthorizedAccess:EC2/SSHBruteForce` finding.
4.  **SIEM Visualization:** The finding is routed via EventBridge to Kinesis Firehose, which streams it directly to Splunk HEC. You open your Splunk dashboard to search `index=security guardduty` and instantly reconstruct the attack timeline.
