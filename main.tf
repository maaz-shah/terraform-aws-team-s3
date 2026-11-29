data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id            = data.aws_caller_identity.current.account_id
  region                = data.aws_region.current.name
  trusted_principal_arn = coalesce(var.trusted_principal_arn, "arn:aws:iam::${local.account_id}:root")

  bucket_prefix = "${var.org_prefix}-${var.team_name}-${var.environment}"

  buckets = {
    for bucket in var.buckets : bucket.name => {
      visibility  = bucket.visibility
      bucket_name = lower("${local.bucket_prefix}-${bucket.name}-${local.account_id}")
    }
  }
}

resource "aws_s3_bucket" "team" {
  for_each = local.buckets

  bucket = each.value.bucket_name

  tags = merge(var.common_tags, {
    Team       = var.team_name
    Visibility = each.value.visibility
    Name       = each.value.bucket_name
  })
}

resource "aws_s3_bucket_versioning" "team" {
  for_each = aws_s3_bucket.team

  bucket = each.value.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "team" {
  for_each = aws_s3_bucket.team

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_ownership_controls" "team" {
  for_each = aws_s3_bucket.team

  bucket = each.value.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "team" {
  for_each = aws_s3_bucket.team

  bucket = each.value.id

  # ACLs are always blocked because BucketOwnerEnforced disables ACLs.
  # Public buckets allow public bucket policies for read-only object access.
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = local.buckets[each.key].visibility == "public" ? false : true
  restrict_public_buckets = local.buckets[each.key].visibility == "public" ? false : true
}

resource "aws_s3_bucket_policy" "team" {
  for_each = aws_s3_bucket.team

  bucket = each.value.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid       = "DenyInsecureTransport"
          Effect    = "Deny"
          Principal = "*"
          Action    = "s3:*"
          Resource = [
            each.value.arn,
            "${each.value.arn}/*",
          ]
          Condition = {
            Bool = {
              "aws:SecureTransport" = "false"
            }
          }
        }
      ],
      local.buckets[each.key].visibility == "public" ? [
        {
          Sid       = "PublicReadGetObject"
          Effect    = "Allow"
          Principal = "*"
          Action    = "s3:GetObject"
          Resource  = "${each.value.arn}/*"
        }
      ] : []
    )
  })

  depends_on = [aws_s3_bucket_public_access_block.team]
}

resource "aws_iam_role" "team" {
  name = "${var.org_prefix}-${var.team_name}-${var.environment}-s3"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          AWS = local.trusted_principal_arn
        }
      }
    ]
  })

  tags = merge(var.common_tags, {
    Team = var.team_name
  })
}

resource "aws_iam_role_policy" "team_s3_access" {
  name = "team-s3-access"
  role = aws_iam_role.team.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "TeamBucketAccess"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
        ]
        Resource = concat(
          [for bucket in aws_s3_bucket.team : bucket.arn],
          [for bucket in aws_s3_bucket.team : "${bucket.arn}/*"],
        )
      },
      {
        Sid    = "DenyInsecureTransport"
        Effect = "Deny"
        Action = "s3:*"
        Resource = concat(
          [for bucket in aws_s3_bucket.team : bucket.arn],
          [for bucket in aws_s3_bucket.team : "${bucket.arn}/*"],
        )
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}
