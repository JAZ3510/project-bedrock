variable "use_emulator" {
  type        = bool
  default     = false
  description = "Point the provider at the local AWS Emulator (Stage 1 rehearsal)."
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "student_id" {
  type        = string
  default     = "bar00000"
  description = "Lowercase student ID (letters and digits only). Set by scripts/configure.sh."
}

variable "github_repo" {
  type        = string
  default     = "OWNER/project-bedrock"
  description = "GitHub repository in owner/name form; the OIDC role trusts only this repo."
}

variable "alert_email" {
  type        = string
  default     = "you@example.com"
  description = "Email address for the 80% budget alert."
}

variable "create_github_oidc_provider" {
  type        = bool
  default     = true
  description = "Set to false if token.actions.githubusercontent.com already exists in the account."
}

variable "kubernetes_version" {
  type    = string
  default = "1.37"
}

variable "ecr_services" {
  type = list(string)
  default = [
    "adservice",
    "cartservice",
    "checkoutservice",
    "currencyservice",
    "emailservice",
    "frontend",
    "loadgenerator",
    "paymentservice",
    "productcatalogservice",
    "recommendationservice",
    "shippingservice",
  ]
}
