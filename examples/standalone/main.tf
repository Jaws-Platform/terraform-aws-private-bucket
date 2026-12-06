terraform {
  required_version = "= 1.13.11"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.73.0"
    }
  }
}

provider "aws" {
  region              = var.region
  allowed_account_ids = [split(":", var.provision_role)[4]]
}

module "private_bucket" {
  source  = "registry.opentofu.org/jaws-platform/private-bucket/aws"
  version = "0.2.0"

  name           = var.name
  binding        = var.binding
  provision_role = var.provision_role
  data_role      = var.data_role
  reader_role    = var.reader_role
  recovery_role  = var.recovery_role
  prefix         = var.prefix
}

output "bucket_name" {
  value = module.private_bucket.bucket_name
}

output "bucket_arn" {
  value = module.private_bucket.bucket_arn
}
