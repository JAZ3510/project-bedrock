#!/usr/bin/env bash
# Stage 2.1 - the only resource created outside Terraform.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SID=$(python3 -c "import json;print(json.load(open('$ROOT/submission.json'))['student_id'])")
B="bedrock-tfstate-${SID}"
aws s3api create-bucket --bucket "$B" --region us-east-1
aws s3api put-bucket-versioning --bucket "$B" --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$B" --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-tagging --bucket "$B" --tagging 'TagSet=[{Key=Project,Value=barakat-2026-capstone}]'
echo "Created s3://$B"
