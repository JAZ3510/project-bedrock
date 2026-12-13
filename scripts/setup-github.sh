#!/usr/bin/env bash
# After the first terraform apply: give GitHub the role ARN (a variable, not a secret - no AWS keys are stored)
# and create the "production" environment with you as required reviewer. Needs the gh CLI, logged in.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO=$(python3 -c "import json;print(json.load(open('$ROOT/submission.json'))['github_repo'].split('github.com/')[1])")
ROLE=$(terraform -chdir="$ROOT/terraform" output -raw github_actions_role_arn)
gh variable set AWS_ROLE_ARN --body "$ROLE" --repo "$REPO"
UID_=$(gh api user --jq .id)
gh api -X PUT "repos/$REPO/environments/production" \
  -F "reviewers[][type]=User" -F "reviewers[][id]=$UID_" >/dev/null
echo "Set AWS_ROLE_ARN and created environment 'production' (reviewer: you) on $REPO"
