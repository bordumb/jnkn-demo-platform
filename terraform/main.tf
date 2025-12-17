# Shared platform infrastructure
# This module is used across all services in the organization.
#
# Repository: github.com/jnkn-dev/jnkn-demo-platform
#
# This is a demo repository for jnkn - the Pre-Flight Impact Analysis Engine.
# It demonstrates how jnkn tracks dependencies across remote Git repositories.

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    datadog = {
      source  = "DataDog/datadog"
      version = "~> 3.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# -----------------------------------------------------------------------------
# Variables
# -----------------------------------------------------------------------------

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "service_name" {
  description = "Name of the service using this platform module"
  type        = string
}

variable "team" {
  description = "Team responsible for the service"
  type        = string
  default     = "platform"
}

# -----------------------------------------------------------------------------
# Monitoring & Observability
# -----------------------------------------------------------------------------

resource "datadog_monitor" "service_health" {
  name    = "${var.service_name}-health-${var.environment}"
  type    = "service check"
  message = <<-EOT
    Service ${var.service_name} is unhealthy in ${var.environment}!
    
    @slack-${var.team}-alerts
    @pagerduty-${var.team}
  EOT

  query = "\"process.up\".over(\"service:${var.service_name},env:${var.environment}\").by(\"host\").last(2).count_by_status()"

  monitor_thresholds {
    critical = 1
    warning  = 1
  }

  tags = [
    "service:${var.service_name}",
    "env:${var.environment}",
    "team:${var.team}",
    "managed-by:terraform",
  ]
}

resource "datadog_monitor" "error_rate" {
  name    = "${var.service_name}-error-rate-${var.environment}"
  type    = "query alert"
  message = "Error rate for ${var.service_name} exceeds threshold!"

  query = "sum(last_5m):sum:trace.http.request.errors{service:${var.service_name},env:${var.environment}}.as_count() / sum:trace.http.request.hits{service:${var.service_name},env:${var.environment}}.as_count() > 0.05"

  monitor_thresholds {
    critical = 0.05
    warning  = 0.02
  }

  tags = [
    "service:${var.service_name}",
    "env:${var.environment}",
  ]
}

# -----------------------------------------------------------------------------
# Outputs - These are consumed by dependent services
# -----------------------------------------------------------------------------

# ✅ This output is consumed by services via DD_API_ENDPOINT
output "datadog_api_endpoint" {
  value       = "https://api.datadoghq.com/api/v1"
  description = "Datadog API endpoint for metrics submission"
}

# ✅ Standard logging endpoint
output "log_aggregator_url" {
  value       = "https://logs.internal.company.com/ingest"
  description = "Central log aggregation endpoint"
}

# ✅ Tracing endpoint for distributed tracing
output "tracing_endpoint" {
  value       = "https://trace.internal.company.com/v1/traces"
  description = "APM tracing collector endpoint"
}

# -----------------------------------------------------------------------------
# Networking Defaults
# -----------------------------------------------------------------------------

output "vpc_id" {
  value       = "vpc-shared-platform-001"
  description = "Shared VPC for all services"
}

output "private_subnet_ids" {
  value       = ["subnet-private-1a", "subnet-private-1b", "subnet-private-1c"]
  description = "Private subnets for service deployment"
}

output "public_subnet_ids" {
  value       = ["subnet-public-1a", "subnet-public-1b", "subnet-public-1c"]
  description = "Public subnets for load balancers"
}

# -----------------------------------------------------------------------------
# Security Defaults
# -----------------------------------------------------------------------------

output "kms_key_arn" {
  value       = "arn:aws:kms:us-east-1:123456789012:key/platform-encryption-key"
  description = "KMS key for encrypting secrets and data at rest"
}

output "secrets_prefix" {
  value       = "/${var.environment}/services/${var.service_name}"
  description = "AWS Secrets Manager path prefix for this service"
}
