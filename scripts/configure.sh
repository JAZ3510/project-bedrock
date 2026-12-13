#!/usr/bin/env bash
# Fill in your personal values once, before anything else.
# Usage: scripts/configure.sh <student-id> "<Full Name>" <aws-account-id> <github-owner/repo> <alert-email>
set -euo pipefail
[ $# -eq 5 ] || { echo "usage: $0 <student-id> \"<Full Name>\" <aws-account-id> <owner/repo> <email>"; exit 1; }
SID="$1"; NAME="$2"; ACCT="$3"; REPO="$4"; EMAIL="$5"
[[ "$SID" =~ ^[a-z0-9]+$ ]] || { echo "student-id must be lowercase letters and digits only"; exit 1; }
[[ "$ACCT" =~ ^[0-9]{12}$ ]] || { echo "aws-account-id must be 12 digits"; exit 1; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

sed -i -E "s|bedrock-tfstate-[a-z0-9]+|bedrock-tfstate-${SID}|" "$ROOT/terraform/backend.tf"

cat > "$ROOT/terraform/terraform.auto.tfvars" <<TFV
student_id  = "${SID}"
github_repo = "${REPO}"
alert_email = "${EMAIL}"
TFV

python3 - "$ROOT/submission.json" "$SID" "$NAME" "$ACCT" "$REPO" <<'PY'
import json, sys
path, sid, name, acct, repo = sys.argv[1:]
try:
    d = json.load(open(path))
except Exception:
    d = {}
d.update(student_id=sid, full_name=name, aws_account_id=acct,
         github_repo=f"https://github.com/{repo}")
d.setdefault("store_url", "http://REPLACE-WITH-ALB-HOSTNAME")
json.dump(d, open(path, "w"), indent=2); open(path, "a").write("\n")
PY
echo "Configured. Review: git diff terraform/backend.tf submission.json; cat terraform/terraform.auto.tfvars"
