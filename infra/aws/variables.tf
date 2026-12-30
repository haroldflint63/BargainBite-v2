variable "region" {
  description = "Where the bucket and the function live"
  type        = string
  default     = "us-west-2"
}

variable "alert_email" {
  description = "Who hears about spending"
  type        = string
}

variable "monthly_budget_usd" {
  description = "AWS writes at 80% of this, and when it expects to pass it. It does not stop the spending."
  type        = number
  default     = 5
}
