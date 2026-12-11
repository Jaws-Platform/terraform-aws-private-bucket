variable "name" {
  description = "Exact reviewed name of the S3 general purpose bucket in the commercial AWS partition."
  type        = string
  nullable    = false
  validation {
    condition = (
      can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.name)) &&
      !strcontains(var.name, "..") &&
      !can(regex("^([0-9]{1,3}[.]){3}[0-9]{1,3}$", var.name)) &&
      !can(regex("^(xn--|sthree-|amzn-s3-demo-)", var.name)) &&
      !can(regex("([.]mrap|-s3alias|--ol-s3|--x-s3|--table-s3|-an)$", var.name))
    )
    error_message = "Use a 3–63 character S3 general purpose bucket name without reserved prefixes or suffixes."
  }
}

variable "binding" {
  description = "Stable ownership identifier recorded in the JAWSBinding bucket tag."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[0-9a-f]{32}$", var.binding))
    error_message = "Supply a stable 32-character lowercase hexadecimal binding identifier."
  }
}

variable "provision_role" {
  description = "IAM role ARN used by the caller's AWS provider to manage the bucket."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/([A-Za-z0-9+=,.@_-]+/)*[A-Za-z0-9+=,.@_-]+$", var.provision_role))
    error_message = "Supply a commercial AWS IAM role ARN for provisioning."
  }
}

variable "data_role" {
  description = "IAM role ARN in the workload account for read and write access under prefix."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/([A-Za-z0-9+=,.@_-]+/)*[A-Za-z0-9+=,.@_-]+$", var.data_role))
    error_message = "Supply a commercial AWS IAM role ARN for the data caller."
  }
  validation {
    condition     = var.data_role != var.provision_role && try(split(":", var.data_role)[4] == split(":", var.provision_role)[4], false)
    error_message = "Data and provisioning roles must be distinct roles in the same AWS account."
  }
}

variable "recovery_role" {
  description = "Independent IAM role ARN for listing and reading every version. It may belong to another AWS account."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/([A-Za-z0-9+=,.@_-]+/)*[A-Za-z0-9+=,.@_-]+$", var.recovery_role))
    error_message = "Supply a commercial AWS IAM role ARN for recovery."
  }
  validation {
    condition     = var.recovery_role != var.provision_role && var.recovery_role != var.data_role
    error_message = "Supply a recovery role independent of the provisioning and data roles."
  }
}

variable "reader_role" {
  description = "Optional workload-account IAM role ARN for reading current objects under prefix by exact key."
  type        = string
  default     = ""
  nullable    = false
  validation {
    condition = var.reader_role == "" || (
      can(regex("^arn:aws:iam::[0-9]{12}:role/([A-Za-z0-9+=,.@_-]+/)*[A-Za-z0-9+=,.@_-]+$", var.reader_role)) &&
      try(split(":", var.reader_role)[4] == split(":", var.provision_role)[4], false) &&
      !contains([var.provision_role, var.data_role, var.recovery_role], var.reader_role)
    )
    error_message = "Omit reader_role or supply a distinct IAM role ARN in the provisioning account."
  }
}

variable "prefix" {
  description = "Literal object-key directory prefix allowed for the data and optional reader roles, including its trailing slash."
  type        = string
  nullable    = false
  validation {
    condition = (
      can(regex("^([A-Za-z0-9_+=,@.-]+/)+$", var.prefix)) &&
      !strcontains("/${var.prefix}", "/./") && !strcontains("/${var.prefix}", "/../")
    )
    error_message = "Use nonempty literal directory segments, exclude . and .., and end with a slash."
  }
}
