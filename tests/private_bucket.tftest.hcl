mock_provider "aws" {}

variables {
  provision_role = "arn:aws:iam::111122223333:role/provision"
  name           = "results"
  binding        = "00000000000000000000000000000000"
  recovery_role  = "arn:aws:iam::111122223333:role/recovery"
  data_role      = "arn:aws:iam::111122223333:role/importer"
  prefix         = "data/"
}

run "private_bucket_plan" {
  command = plan
  assert {
    condition = (
      length(jsondecode(aws_s3_bucket_policy.private.policy).Statement) == 11 &&
      alltrue([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : !startswith(s.Sid, "Reader")])
    )
    error_message = "Omitting reader_role must preserve the original three-role policy."
  }
  assert {
    condition     = aws_s3_bucket.private.force_destroy == false && aws_s3_bucket.private.tags.JAWSBinding == var.binding
    error_message = "bucket must retain data and identify its reservation"
  }
  assert {
    condition     = aws_s3_bucket_public_access_block.private.block_public_acls && aws_s3_bucket_public_access_block.private.block_public_policy && aws_s3_bucket_public_access_block.private.ignore_public_acls && aws_s3_bucket_public_access_block.private.restrict_public_buckets
    error_message = "all public access blocks must be enabled"
  }
  assert {
    condition     = aws_s3_bucket_ownership_controls.private.rule[0].object_ownership == "BucketOwnerEnforced"
    error_message = "S3 ownership must be enforced by the bucket owner."
  }
  assert {
    condition     = one(one(aws_s3_bucket_server_side_encryption_configuration.private.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256"
    error_message = "New versions must default to S3-managed encryption."
  }
  assert {
    condition     = output.bucket_name == var.name
    error_message = "The returned name must match the reviewed name."
  }
  assert {
    condition     = aws_s3_bucket_versioning.private.versioning_configuration[0].status == "Enabled"
    error_message = "versioning is required"
  }
}

run "prefixed_bucket_preserves_role_and_object_prefix" {
  command = plan
  variables { name = "finance-results" }
  assert {
    condition = (
      aws_s3_bucket.private.bucket == "finance-results" &&
      one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Resource if s.Sid == "Data"]) == "arn:aws:s3:::finance-results/data/*" &&
      one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Principal.AWS if s.Sid == "Data"]) == var.data_role &&
      toset(one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Condition.ArnNotEquals["aws:PrincipalArn"] if s.Sid == "PrivateRoles"])) == toset([var.data_role, var.recovery_role, var.provision_role])
    )
    error_message = "Data access and the principal boundary must use the reviewed bucket, object prefix and original role ARNs."
  }
}

run "account_fallback_grants_recovery_on_exact_bucket" {
  command = plan
  variables {
    name           = "finance-results-333333333333"
    provision_role = "arn:aws:iam::333333333333:role/provision"
    data_role      = "arn:aws:iam::333333333333:role/importer"
  }
  assert {
    condition = (
      aws_s3_bucket.private.bucket == var.name &&
      one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Resource if s.Sid == "RecoveryList"]) == "arn:aws:s3:::finance-results-333333333333" &&
      one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Resource if s.Sid == "RecoveryVersions"]) == "arn:aws:s3:::finance-results-333333333333/*" &&
      one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Principal.AWS if s.Sid == "RecoveryVersions"]) == var.recovery_role
    )
    error_message = "The recovery role must receive version access on the reviewed account fallback."
  }
}

run "recorded_legacy_bucket_preserves_recovery" {
  command = plan
  variables { name = "jaws-0123456789abcdef0123456789abcdef0123456789abcdef" }
  assert {
    condition = (
      aws_s3_bucket.private.bucket == var.name &&
      one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Resource if s.Sid == "RecoveryVersions"]) == "arn:aws:s3:::${var.name}/*" &&
      contains(one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Action if s.Sid == "RecoveryVersions"]), "s3:GetObjectVersion") &&
      one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Principal.AWS if s.Sid == "RecoveryVersions"]) == var.recovery_role
    )
    error_message = "The original bucket and recovery principal must retain access to stored versions."
  }
}

run "reader_can_only_fetch_current_objects_under_the_selected_prefix" {
  command = plan
  variables {
    name        = "science-fixtures"
    prefix      = "samples/pinned/"
    reader_role = "arn:aws:iam::111122223333:role/workloads/sample-reader"
  }
  assert {
    condition = (
      length(jsondecode(aws_s3_bucket_policy.private.policy).Statement) == 14 &&
      toset(one([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s.Condition.ArnNotEquals["aws:PrincipalArn"] if s.Sid == "PrivateRoles"])) == toset([var.provision_role, var.recovery_role, var.data_role, var.reader_role])
    )
    error_message = "Only the four selected roles may cross the bucket's principal boundary."
  }
  assert {
    condition = jsonencode([for s in jsondecode(aws_s3_bucket_policy.private.policy).Statement : s if startswith(s.Sid, "Reader")]) == jsonencode([
      {
        Sid       = "Reader"
        Effect    = "Allow"
        Principal = { AWS = var.reader_role }
        Action    = "s3:GetObject"
        Resource  = "arn:aws:s3:::science-fixtures/samples/pinned/*"
      },
      {
        Sid       = "ReaderActions"
        Effect    = "Deny"
        Principal = { AWS = var.reader_role }
        NotAction = "s3:GetObject"
        Resource  = ["arn:aws:s3:::science-fixtures", "arn:aws:s3:::science-fixtures/*"]
      },
      {
        Sid         = "ReaderPrefixBoundary"
        Effect      = "Deny"
        Principal   = { AWS = var.reader_role }
        Action      = "s3:GetObject"
        NotResource = "arn:aws:s3:::science-fixtures/samples/pinned/*"
      }
    ])
    error_message = "Deny all other S3 actions and reads outside the approved prefix even under broader identity grants."
  }
}

run "reject_reader_in_another_account" {
  command = plan
  variables { reader_role = "arn:aws:iam::444455556666:role/reader" }
  expect_failures = [var.reader_role]
}

run "reject_reader_wildcard" {
  command = plan
  variables { reader_role = "arn:aws:iam::111122223333:role/*" }
  expect_failures = [var.reader_role]
}

run "reject_reader_as_data_role" {
  command = plan
  variables { reader_role = "arn:aws:iam::111122223333:role/importer" }
  expect_failures = [var.reader_role]
}

run "reject_reader_as_recovery_role" {
  command = plan
  variables { reader_role = "arn:aws:iam::111122223333:role/recovery" }
  expect_failures = [var.reader_role]
}

run "reject_reader_as_provision_role" {
  command = plan
  variables { reader_role = "arn:aws:iam::111122223333:role/provision" }
  expect_failures = [var.reader_role]
}

run "reject_wildcard_prefix" {
  command = plan
  variables { prefix = "data/*/" }
  expect_failures = [var.prefix]
}

run "reject_parent_segment" {
  command = plan
  variables { prefix = "data/../" }
  expect_failures = [var.prefix]
}

run "reject_reserved_bucket_name" {
  command = plan
  variables { name = "forbidden-s3alias" }
  expect_failures = [var.name]
}

run "reject_reused_recovery_role" {
  command = plan
  variables { recovery_role = "arn:aws:iam::111122223333:role/importer" }
  expect_failures = [var.recovery_role]
}

run "reject_data_identity_from_another_account" {
  command = plan
  variables { data_role = "arn:aws:iam::444455556666:role/importer" }
  expect_failures = [var.data_role]
}

run "reject_ambiguous_binding" {
  command = plan
  variables { binding = "" }
  expect_failures = [var.binding]
}
