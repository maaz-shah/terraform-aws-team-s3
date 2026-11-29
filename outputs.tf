output "team_role_arn" {
  description = "ARN of the IAM role scoped to this team's S3 buckets."
  value       = aws_iam_role.team.arn
}

output "team_role_name" {
  description = "Name of the IAM role scoped to this team's S3 buckets."
  value       = aws_iam_role.team.name
}

output "bucket_names" {
  description = "Map of declared bucket short names to full S3 bucket names."
  value = {
    for name, bucket in aws_s3_bucket.team : name => bucket.bucket
  }
}

output "bucket_arns" {
  description = "Map of declared bucket short names to S3 bucket ARNs."
  value = {
    for name, bucket in aws_s3_bucket.team : name => bucket.arn
  }
}

output "bucket_visibility" {
  description = "Map of declared bucket short names to explicit visibility ('public' or 'private')."
  value = {
    for name, bucket in local.buckets : name => bucket.visibility
  }
}
