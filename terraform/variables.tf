# ==============================================================
# 📐 GLOBAL CONFIGURATION VARIABLES
# ==============================================================

variable "project_name" {
  type        = string
  description = "The prefix used for naming all security lab resources"
  default     = "cloud-security-monitoring-lab"
}

variable "aws_region" {
  type        = string
  description = "The AWS Region where all resources will be deployed"
  default     = "us-east-1"
}

variable "environment" {
  type        = string
  description = "The deployment environment name (e.g., lab, dev, prod)"
  default     = "lab"
}

# ==============================================================
# 🚨 SECURITY ALERTING & TELEMETRY
# ==============================================================

variable "alert_email" {
  type        = string
  description = "The email address to which security alerts will be sent"
}

variable "cloudwatch_log_retention_days" {
  type        = number
  description = "The number of days to retain CloudWatch Logs (crucial cost control)"
  default     = 7
}

# ==========================================
# 📡 SPLUNK INTEGRATION CONFIGURATION
# ==========================================

variable "splunk_hec_endpoint" {
  type        = string
  description = "The Splunk HTTP Event Collector (HEC) endpoint URL"
  default     = "https://splunk.example.com:8088/services/collector"
}

variable "splunk_hec_token" {
  type        = string
  description = "The Splunk HEC authentication token"
  sensitive   = true
}

# ==========================================
# 🎛️ FEATURE TOGGLES (COST OPTIMIZATION)
# ==========================================

variable "enable_guardduty" {
  type        = bool
  description = "Feature toggle to enable AWS GuardDuty threat detection"
  default     = true
}
variable "enable_firehose" {
  type        = bool
  description = "Feature toggle to enable Kinesis Data Firehose integration with Splunk"
  default     = true
}
variable "enable_ec2" {
  type        = bool
  description = "Feature toggle to deploy a test EC2 honeypot instance"
  default     = false
}