# terraform test. AWS is mocked, so this needs no account and creates nothing.

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/api" }
  }
  mock_resource "aws_lambda_function" {
    defaults = {
      arn        = "arn:aws:lambda:us-west-2:123456789012:function:api"
      invoke_arn = "arn:aws:apigateway:us-west-2:lambda:path/functions/api/invocations"
    }
  }
  mock_resource "aws_cloudfront_function" {
    defaults = { arn = "arn:aws:cloudfront::123456789012:function/pages" }
  }
  mock_resource "aws_apigatewayv2_api" {
    defaults = {
      api_endpoint  = "https://abc.execute-api.us-west-2.amazonaws.com"
      execution_arn = "arn:aws:execute-api:us-west-2:123456789012:abc"
    }
  }
}

variables {
  alert_email = "owner@example.com"
  web_dir     = "bb_app/web" # The tests run without a build.
}

run "site" {
  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.web.block_public_acls,
      aws_s3_bucket_public_access_block.web.block_public_policy,
      aws_s3_bucket_public_access_block.web.ignore_public_acls,
      aws_s3_bucket_public_access_block.web.restrict_public_buckets,
    ])
    error_message = "Only CloudFront may read the bucket."
  }

  assert {
    condition     = aws_lambda_function.api.timeout < 30
    error_message = "API Gateway gives up after 30 seconds, so the function must answer sooner."
  }

  assert {
    condition     = aws_apigatewayv2_stage.api.default_route_settings[0].throttling_rate_limit <= 10
    error_message = "The request rate caps the bill. Raise it on purpose, not by accident."
  }

  assert {
    condition     = length(aws_cloudfront_function.pages.code) < 10240
    error_message = "CloudFront refuses functions over 10 KB."
  }

  assert {
    condition     = strcontains(aws_cloudfront_function.pages.code, "\"trail_mix\"")
    error_message = "The recipe list is missing from the page function."
  }

  assert {
    condition = strcontains(
      aws_cloudfront_response_headers_policy.security.security_headers_config[0].content_security_policy[0].content_security_policy,
      "script-src 'self'",
    )
    error_message = "The security policy of the page is missing."
  }

  assert {
    condition     = !contains(keys(aws_lambda_function.api.environment[0].variables), "GROQ_API_KEY")
    error_message = "Provider keys belong in Parameter Store, not in the Terraform state."
  }

  assert {
    condition     = tonumber(aws_budgets_budget.monthly.limit_amount) == var.monthly_budget_usd
    error_message = "The budget must follow the variable."
  }
}
