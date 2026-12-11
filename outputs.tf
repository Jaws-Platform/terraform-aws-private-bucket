output "bucket_name" {
  description = "Reviewed physical name of the bucket."
  value       = aws_s3_bucket.private.bucket
}

output "bucket_arn" {
  description = "ARN of the bucket."
  value       = aws_s3_bucket.private.arn
}
