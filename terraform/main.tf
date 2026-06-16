# ==============================================================
# 🔌 TERRAFORM & AWS PROVIDER CONFIGURATION
# ==============================================================

terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  # Global default tags applied automatically to all resources
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      Owner       = "George Nyamao"
      ManagedBy   = "Terraform"
    }
  }
}

# ==============================================================
# 🌐 ISOLATED NETWORK LAYER (VPC SEGMENTATION)
# ==============================================================
resource "aws_vpc" "security_lab_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags = {
    Name = "${var.project_name}-vpc"
  }
}
resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.security_lab_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.security_lab_vpc.id
  tags = {
    Name = "${var.project_name}-igw"
  }
}
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.security_lab_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = {
    Name = "${var.project_name}-public-rt"
  }
}
resource "aws_route_table_association" "public_association" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

# ==============================================================
# 🆔 DYNAMIC AWS ACCOUNT ID RESOLUTION
# ==============================================================

# Fetches the AWS Account ID dynamically to prevent naming colisions
data "aws_caller_identity" "current" {}

# ==============================================================
# 📦 CLOUDTRAIL S3 BUCKET & SECURITY POLICY
# ==============================================================

resource "aws_s3_bucket" "cloudtrail_bucket" {
  bucket        = "${var.project_name}-trail-logs-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # Allows easy cleanup of logs when we destroy the lab environment
}

resource "aws_s3_bucket_public_access_block" "cloudtrail_bucket_block" {
  bucket = aws_s3_bucket.cloudtrail_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "cloudtrail_bucket_policy" {
  bucket = aws_s3_bucket.cloudtrail_bucket.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.cloudtrail_bucket.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.cloudtrail_bucket.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}
# ==============================================================
# 🛡️ CLOUDWATCH LOG GROUP & SERVICE INTEGRATION ROLE
# ==============================================================
resource "aws_cloudwatch_log_group" "cloudtrail_log_group" {
  name              = "/aws/cloudtrail/${var.project_name}"
  retention_in_days = var.cloudwatch_log_retention_days
}
resource "aws_iam_role" "cloudtrail_to_cloudwatch_role" {
  name = "${var.project_name}-cloudtrail-cw-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
      }
    ]
  })
}
resource "aws_iam_role_policy" "cloudtrail_to_cloudwatch_policy" {
  name = "${var.project_name}-cloudtrail-cw-policy"
  role = aws_iam_role.cloudtrail_to_cloudwatch_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Effect   = "Allow"
        Resource = "${aws_cloudwatch_log_group.cloudtrail_log_group.arn}:*"
      }
    ]
  })
}
# ==============================================================
# 📝 AWS CLOUDTRAIL ENGINE
# ==============================================================
resource "aws_cloudtrail" "security_lab_trail" {
  name                          = "${var.project_name}-trail"
  s3_bucket_name                = aws_s3_bucket.cloudtrail_bucket.id
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  cloud_watch_logs_role_arn     = aws_iam_role.cloudtrail_to_cloudwatch_role.arn
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.cloudtrail_log_group.arn}:*"
  depends_on = [
    aws_s3_bucket_policy.cloudtrail_bucket_policy
  ]
}