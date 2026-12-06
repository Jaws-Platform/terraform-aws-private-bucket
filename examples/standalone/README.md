# Plan a private S3 bucket

Start with an empty directory containing this example. Install OpenTofu 1.13.11 and configure AWS credentials for your provisioning role. The role must belong to the workload account. All named IAM roles must exist before apply. Omit `reader_role` if the application has no separate reader.

```sh
cp terraform.tfvars.example terraform.tfvars
```

Set your AWS region, globally available bucket name and role ARNs. Choose the literal object prefix and a stable binding identifier. For a new reservation, `openssl rand -hex 16` produces an identifier. Keep the same identifier for the lifetime of the bucket.

```sh
tofu init -lockfile=readonly
tofu validate
tofu plan -out=bucket.tfplan
tofu show bucket.tfplan
```

With empty state, expect six creates for the chosen bucket and its ownership controls, public-access block, versioning, encryption and policy. The plan uses the exact registry module and AWS provider pinned in `main.tf`. The caller owns state and locking. Configure the desired backend before the first apply. An existing bucket needs its own ownership verification and state migration.
