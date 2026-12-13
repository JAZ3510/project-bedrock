#!/usr/bin/env bash
# Stage 1 - run Terraform against the AWS Emulator (no AWS account, no cost).
# Start the emulator first (see README, "Rehearsal on the AWS Emulator").
# Run with:  source scripts/emulator-rehearsal.sh   (so the env vars stay in your shell)  or  bash scripts/emulator-rehearsal.sh
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE
export AWS_ENDPOINT_URL=https://127.0.0.1:9297
export AWS_SHARED_CREDENTIALS_FILE=~/.aws/emulator/9297/emulator_credentials
export AWS_CONFIG_FILE=~/.aws/emulator/9297/config
export AWS_CA_BUNDLE=~/.aws/emulator/9297/ca.pem
export AWS_REGION=us-east-1 AWS_EC2_METADATA_DISABLED=true AWS_DISABLE_HOST_PREFIX_INJECTION=true

ACCT=$(aws sts get-caller-identity --query Account --output text)
[ "$ACCT" = "000000000000" ] || { echo "Not talking to the emulator (account $ACCT). Aborting."; exit 1; }

cd "$ROOT/terraform"
# Local backend, only on this machine (gitignored).
cat > emulator_override.tf <<'TF'
terraform {
  backend "local" {
    path = "emulator.tfstate"
  }
}
TF
rm -f emulator.tfstate emulator.tfstate.backup
export TF_DATA_DIR=.terraform-emulator

terraform init -input=false -reconfigure
terraform apply -auto-approve -var-file=emulator.tfvars -no-color | tee ../evidence/emulator-apply.txt
terraform plan -var-file=emulator.tfvars -no-color | tee ../evidence/emulator-replan.txt

echo
tail -n 3 ../evidence/emulator-apply.txt | grep -q "Apply complete!" && echo "OK: Apply complete!" || echo "FAIL: no 'Apply complete!'"
grep -q "No changes." ../evidence/emulator-replan.txt && echo "OK: No changes." || echo "FAIL: replan shows changes"
