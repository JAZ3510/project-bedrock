#!/usr/bin/env bash
# Run the Section 9 checks yourself before the deadline. Uses your normal admin credentials plus the 'dev' profile.
cd "$(dirname "$0")/.."
pass=0; fail=0
chk() { if eval "$2" >/dev/null 2>&1; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1"; fail=$((fail+1)); fi; }
SID=$(python3 -c "import json;print(json.load(open('submission.json'))['student_id'])")
STORE=$(python3 -c "import json;print(json.load(open('submission.json'))['store_url'])")

for p in README.md submission.json grading.json architecture.png terraform/{backend,providers,variables,vpc,eks,ecr,elasticache,secrets,iam,budget,outputs}.tf terraform/emulator.tfvars \
  src helm-chart helm/values-eks.yaml k8s/ingress.yaml monitoring/kps-values.yaml \
  evidence/{emulator-apply.txt,emulator-replan.txt,grafana-boutique.png} .github/workflows/{terraform,deploy}.yml; do
  chk "STD-01 $p exists" "test -e $p"
done
chk "STD-03 grading.json has 8 outputs" "python3 -c \"import json;d=json.load(open('grading.json'));assert len(d)==8 and not any(v.get('sensitive') for v in d.values())\""
chk "EMU-03 apply evidence" "grep -q 'Apply complete!' evidence/emulator-apply.txt && grep -q project-bedrock-cluster evidence/emulator-apply.txt"
chk "EMU-04 replan evidence" "grep -q 'No changes.' evidence/emulator-replan.txt"
chk "EMU-05 override/state not tracked" "test -z \"\$(git ls-files | grep -E 'emulator_override.tf|emulator.tfstate')\""
chk "INF-07 no tfstate committed" "test -z \"\$(git ls-files | grep -E '\.tfstate')\""
chk "DEV-06 no AWS keys in history" "! git log -p --all | grep -qE '(AKIA|ASIA)[A-Z0-9]{16}'"
chk "DOC-01 README headings" "grep -n '^## ' README.md | sed 's/^[0-9]*://' | grep -E '^## (Architecture|Prerequisites|Rehearsal on the AWS Emulator|Deploy|Pipeline|Teardown)\$' | wc -l | grep -q 6"
chk "CI-01 no aws-access-key-id" "! grep -r 'aws-access-key-id' .github/workflows"
chk "INF-04 cluster" "[ \"\$(aws eks describe-cluster --name project-bedrock-cluster --query 'cluster.[status,version,upgradePolicy.supportType]' --output text | tr '\t' ' ')\" = 'ACTIVE 1.37 STANDARD' ]"
chk "INF-03 one NAT" "[ \"\$(aws ec2 describe-nat-gateways --filter Name=state,Values=available --query 'length(NatGateways)' --output text)\" = 1 ]"
chk "DAT-04 secret described by dev" "aws secretsmanager describe-secret --secret-id project-bedrock/cart-redis --profile dev"
chk "DEV-03 get-secret-value denied" "! aws secretsmanager get-secret-value --secret-id project-bedrock/cart-redis --profile dev"
chk "DAT-05 no redis-cart deployment" "! kubectl get deploy redis-cart -n online-boutique"
chk "APP-01 pods" "[ \"\$(kubectl get deploy -n online-boutique --no-headers | wc -l)\" -ge 11 ]"
chk "APP-04 healthz 200" "[ \"\$(curl -s -o /dev/null -w '%{http_code}' $STORE/_healthz)\" = 200 ]"
chk "DEV-04 can-i create deployments = no" "[ \"\$(kubectl auth can-i create deployments -n online-boutique)\" = no ] "
chk "MON-01 kps" "helm status kps -n monitoring"
echo; echo "passed=$pass failed=$fail"
