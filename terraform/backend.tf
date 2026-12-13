terraform {
  required_version = ">= 1.11.0"

  # Bucket is created by hand (scripts/bootstrap-state-bucket.sh); it is the only
  # resource that lives outside Terraform. Replace <student-id> via scripts/configure.sh.
  backend "s3" {
    bucket       = "bedrock-tfstate-altsoebar0260060"
    key          = "project-bedrock/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
