mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
      arn        = "arn:aws:iam::123456789012:root"
      user_id    = "123456789012"
    }
  }

  mock_data "aws_region" {
    defaults = {
      name = "eu-central-1"
    }
  }
}

run "creates_private_and_public_buckets_with_team_role" {
  command = apply

  variables {
    org_prefix  = "acme"
    team_name   = "payments"
    environment = "prod"

    buckets = [
      {
        name       = "invoices"
        visibility = "private"
      },
      {
        name       = "public-assets"
        visibility = "public"
      }
    ]

    common_tags = {
      Owner      = "payments@example.com"
      CostCenter = "CC-1234"
    }
  }

  assert {
    condition     = aws_s3_bucket.team["invoices"].bucket == "acme-payments-prod-invoices-123456789012"
    error_message = "Private bucket must follow naming convention."
  }

  assert {
    condition     = aws_s3_bucket.team["public-assets"].bucket == "acme-payments-prod-public-assets-123456789012"
    error_message = "Public bucket must follow naming convention."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.team["invoices"].block_public_policy == true
    error_message = "Private bucket must block public policies."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.team["invoices"].restrict_public_buckets == true
    error_message = "Private bucket must restrict public buckets."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.team["public-assets"].block_public_policy == false
    error_message = "Public bucket must allow public bucket policy."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.team["public-assets"].block_public_acls == true
    error_message = "Public bucket must still block public ACLs."
  }

  assert {
    condition     = strcontains(aws_s3_bucket_policy.team["public-assets"].policy, "PublicReadGetObject")
    error_message = "Public bucket policy must include PublicReadGetObject."
  }

  assert {
    condition     = !strcontains(aws_s3_bucket_policy.team["invoices"].policy, "PublicReadGetObject")
    error_message = "Private bucket policy must not allow public read."
  }

  assert {
    condition     = strcontains(aws_s3_bucket_policy.team["invoices"].policy, "DenyInsecureTransport")
    error_message = "Private bucket policy must enforce TLS."
  }

  assert {
    condition     = strcontains(aws_iam_role_policy.team_s3_access.policy, aws_s3_bucket.team["invoices"].arn) && strcontains(aws_iam_role_policy.team_s3_access.policy, "${aws_s3_bucket.team["invoices"].arn}/*")
    error_message = "Team IAM role policy must be scoped to the team's own buckets."
  }

  assert {
    condition     = aws_iam_role.team.name == "acme-payments-prod-s3"
    error_message = "Team IAM role must follow consistent naming."
  }

  assert {
    condition     = aws_s3_bucket.team["invoices"].tags["Owner"] == "payments@example.com"
    error_message = "Common tags must propagate to team buckets."
  }
}

run "rejects_invalid_visibility" {
  command = plan

  variables {
    team_name   = "payments"
    environment = "dev"

    buckets = [
      {
        name       = "invoices"
        visibility = "internal"
      }
    ]
  }

  expect_failures = [
    var.buckets,
  ]
}

run "rejects_empty_buckets" {
  command = plan

  variables {
    team_name   = "payments"
    environment = "dev"
    buckets     = []
  }

  expect_failures = [
    var.buckets,
  ]
}

run "rejects_duplicate_bucket_names" {
  command = plan

  variables {
    team_name   = "payments"
    environment = "dev"

    buckets = [
      {
        name       = "invoices"
        visibility = "private"
      },
      {
        name       = "INVOICES"
        visibility = "public"
      }
    ]
  }

  expect_failures = [
    var.buckets,
  ]
}

run "rejects_invalid_team_name" {
  command = plan

  variables {
    team_name   = "Payments_Team"
    environment = "dev"

    buckets = [
      {
        name       = "invoices"
        visibility = "private"
      }
    ]
  }

  expect_failures = [
    var.team_name,
  ]
}
