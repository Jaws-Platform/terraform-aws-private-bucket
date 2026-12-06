[![JAWS](https://raw.githubusercontent.com/Jaws-Platform/jaws-branding/main/assets/banner/jaws-readme-banner.png)](https://github.com/Jaws-Platform)

# terraform-aws-private-bucket

[![GitHub release](https://img.shields.io/github/v/release/Jaws-Platform/terraform-aws-private-bucket?label=release)](https://github.com/Jaws-Platform/terraform-aws-private-bucket/releases/latest)
[![CI](https://github.com/Jaws-Platform/terraform-aws-private-bucket/actions/workflows/ci.yml/badge.svg?event=pull_request)](https://github.com/Jaws-Platform/terraform-aws-private-bucket/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/Jaws-Platform/terraform-aws-private-bucket/blob/main/LICENSE)

Create a versioned S3 general purpose bucket with bucket-owner-enforced ownership, all four public access blocks and AES256 server-side encryption. The bucket policy restricts access to the provisioning role, a data role scoped to one object prefix, an optional reader for current objects in that prefix and an independent recovery role that can list and read object versions. The bucket has `prevent_destroy` enabled.

## Use the module

Configure the default or an aliased AWS provider in your calling root. Use the commercial AWS partition with OpenTofu **1.13.11** and `hashicorp/aws` **6.73.0**. The module applies the exact name you supply. [OpenTofu Registry listing](https://search.opentofu.org/module/jaws-platform/private-bucket/aws/latest) · [Runnable standalone example](examples/standalone/README.md)

```hcl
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
```

## Inputs

All inputs are strings. Only `reader_role` is optional.

| Input | Meaning |
| --- | --- |
| `name` | Exact physical bucket name, including any prefix or collision suffix already selected by the caller. |
| `binding` | Stable 32-character lowercase hexadecimal identifier written to the `JAWSBinding` ownership tag. |
| `provision_role` | IAM role ARN for the caller's AWS provider. This role needs identity-based permission to manage the bucket. |
| `data_role` | Distinct IAM role in the provisioning account. It can put and read objects and read specific versions under `prefix`, and list keys in that prefix. |
| `reader_role` | Distinct IAM role in the provisioning account. It can read current objects under `prefix` using `s3:GetObject`. Omission or an empty string preserves the three-role policy. |
| `recovery_role` | Independent IAM role that can list versions and read any object version. Cross-account recovery also requires permission on the role in its home account. |
| `prefix` | Literal object-key directory path ending in `/`, such as `results/daily/`. Segments accept letters, digits, underscores, dots, hyphens and `+=,@`. Wildcards and traversal segments are rejected. |

Use the reader for consumers that know their object keys. The policy explicitly denies reads outside the prefix and all other S3 actions on this bucket, including listing, version reads, writes and deletes. These restrictions also apply when the reader's identity policy grants broader permissions. The prefix is shared with the data role.

## Outputs

| Output | Value |
| --- | --- |
| `bucket_name` | Physical S3 bucket name. |
| `bucket_arn` | S3 bucket ARN. |

## Operating an existing bucket

Keep its recorded name, binding, role ARNs and prefix. The caller manages credentials, backend, state locking, approval and recovery. JAWS Core also verifies ownership and enforces quota and grants. Switching from Core’s original root resources requires a qualified state move for each of the six resources. The standalone example is for a new bucket.

[Contributing and releases](CONTRIBUTING.md) · [MIT license](LICENSE)
