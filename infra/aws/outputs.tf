output "url" {
  value = "https://${aws_cloudfront_distribution.site.domain_name}"
}

output "bucket" {
  description = "Upload bb_app/build/web here, without its api folder"
  value       = aws_s3_bucket.web.id
}

output "distribution" {
  description = "Clear its cache after an upload"
  value       = aws_cloudfront_distribution.site.id
}
