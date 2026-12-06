variable "region" {
  description = "AWS region for the new bucket."
  type        = string
}

variable "name" {
  description = "Exact reviewed bucket name."
  type        = string
}

variable "binding" {
  description = "Stable 32-character lowercase hexadecimal ownership identifier."
  type        = string
}

variable "provision_role" {
  description = "ARN of the IAM role used by this AWS provider."
  type        = string
}

variable "data_role" {
  description = "Workload-account IAM role with access to the data prefix."
  type        = string
}

variable "reader_role" {
  description = "Optional workload-account IAM role ARN for reading current objects by key."
  type        = string
  default     = ""
}

variable "recovery_role" {
  description = "Independent IAM role with version read access."
  type        = string
}

variable "prefix" {
  description = "Literal data prefix ending with a slash."
  type        = string
}
