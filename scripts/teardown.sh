#!/usr/bin/env bash
# End-of-session teardown (README steps 1-3). Pass --all to also do step 4 (only after your grade is published).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
kubectl delete -f k8s/ingress.yaml --ignore-not-found
echo "Waiting for the ALB to disappear..."
for i in $(seq 1 40); do
  n=$(aws elbv2 describe-load-balancers --query "length(LoadBalancers[?contains(LoadBalancerName,'k8s-onlinebo')])" --output text 2>/dev/null || echo 0)
  [ "$n" = "0" ] && break; sleep 15
done
helm uninstall kps -n monitoring
helm uninstall onlineboutique -n online-boutique
helm uninstall aws-load-balancer-controller -n kube-system
terraform -chdir=terraform destroy -auto-approve
if [ "${1:-}" = "--all" ]; then
  for k in $(aws iam list-access-keys --user-name bedrock-dev-view --query 'AccessKeyMetadata[].AccessKeyId' --output text 2>/dev/null); do
    aws iam delete-access-key --user-name bedrock-dev-view --access-key-id "$k"; done
  SID=$(python3 -c "import json;print(json.load(open('submission.json'))['student_id'])")
  aws s3 rb "s3://bedrock-tfstate-${SID}" --force
fi
