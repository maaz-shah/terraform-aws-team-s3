# terraform-aws-team-s3

Reusable Terraform module that provisions an isolated IAM role and one or more S3 buckets for a product team.

## Guardrails

- **Explicit bucket visibility**: Every bucket entry must explicitly specify `visibility = "public"` or `visibility = "private"` with no default.
- **At least one bucket**: Declaring an empty `buckets` list fails input validation.
- **Consistent naming**: Buckets are named `<org_prefix>-<team_name>-<environment>-<bucket_name>-<account_id>`, and the IAM role is named `<org_prefix>-<team_name>-<environment>-s3`.
- **Safe public buckets**: Public buckets keep `block_public_acls = true`, `ignore_public_acls = true`, and `BucketOwnerEnforced` ownership controls, exposing only read-only `s3:GetObject` via bucket policy while enforcing TLS (`aws:SecureTransport`).
- **Least-privilege IAM**: The team role grants `s3:ListBucket`, `s3:GetObject`, `s3:PutObject`, and `s3:DeleteObject` strictly on that team's own bucket ARNs, and denies insecure transport.

## Usage

```hcl
module "team_s3" {
  source = "git::https://github.com/example-org/terraform-aws-team-s3.git?ref=v1.0.0"

  team_name   = "payments"
  environment = "prod"

  buckets = [
    {
      name       = "invoices"
      visibility = "private"
    },
    {
      name       = "public-downloads"
      visibility = "public"
    }
  ]

  common_tags = {
    Owner      = "payments@example.com"
    CostCenter = "CC-1234"
  }
}
```

## Testing

```bash
terraform init -backend=false
terraform test
```
