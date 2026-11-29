variable "org_prefix" {
  description = "Organization prefix used in resource naming."
  type        = string
  default     = "acme"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,10}[a-z0-9]$", var.org_prefix))
    error_message = "org_prefix must be 2-12 lowercase alphanumeric characters or hyphens."
  }
}

variable "team_name" {
  description = "Unique team identifier."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,23}[a-z0-9]$", var.team_name))
    error_message = "team_name must be 3-25 lowercase alphanumeric characters or hyphens and cannot start or end with a hyphen."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "buckets" {
  description = "Team S3 bucket declarations. Each bucket must explicitly declare visibility as 'public' or 'private'."

  type = list(object({
    name       = string
    visibility = string
  }))

  validation {
    condition     = length(var.buckets) >= 1
    error_message = "At least one S3 bucket must be declared for the team."
  }

  validation {
    condition = alltrue([
      for bucket in var.buckets : can(regex("^[a-z0-9][a-z0-9-]{0,16}[a-z0-9]$", bucket.name))
    ])
    error_message = "Each bucket name must be 2-18 lowercase alphanumeric characters or hyphens so the full bucket name stays within S3's 63-character limit."
  }

  validation {
    condition = alltrue([
      for bucket in var.buckets : contains(["public", "private"], bucket.visibility)
    ])
    error_message = "Every bucket must explicitly declare visibility as either 'public' or 'private'."
  }

  validation {
    condition = length(distinct([
      for bucket in var.buckets : lower(bucket.name)
    ])) == length(var.buckets)
    error_message = "Bucket names must be unique within a team."
  }
}

variable "trusted_principal_arn" {
  description = "IAM principal ARN allowed to assume the team role. Defaults to the current AWS account root."
  type        = string
  default     = null
}

variable "common_tags" {
  description = "Tags applied to all resources for cost allocation and ownership."
  type        = map(string)
  default     = {}
}
