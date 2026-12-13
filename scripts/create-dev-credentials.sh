#!/usr/bin/env bash
# Stage 5 - console password + access key for bedrock-dev-view, created by hand so no secret
# enters Terraform state or Git. Output goes to ~/bedrock-dev-credentials.txt (outside the repo).
set -euo pipefail
U=bedrock-dev-view
OUT="$HOME/bedrock-dev-credentials.txt"
PW="$(python3 - <<'PY'
import secrets, string
a = string.ascii_letters + string.digits
p = [secrets.choice(string.ascii_lowercase), secrets.choice(string.ascii_uppercase),
     secrets.choice(string.digits), secrets.choice("!@#%^*-_")]
p += [secrets.choice(a) for _ in range(16)]
secrets.SystemRandom().shuffle(p); print("".join(p))
PY
)"
ACCT=$(aws sts get-caller-identity --query Account --output text)

aws iam create-login-profile --user-name "$U" --password "$PW" --no-password-reset-required
KEY=$(aws iam create-access-key --user-name "$U" --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)
AK=$(echo "$KEY" | cut -f1); SK=$(echo "$KEY" | cut -f2)

umask 077
cat > "$OUT" <<TXT
Console sign-in URL: https://${ACCT}.signin.aws.amazon.com/console
Username: ${U}
Password: ${PW}
Access key ID: ${AK}
Secret access key: ${SK}
TXT
aws configure set aws_access_key_id "$AK" --profile dev
aws configure set aws_secret_access_key "$SK" --profile dev
aws configure set region us-east-1 --profile dev
echo "Saved to $OUT (do NOT commit it). CLI profile 'dev' configured."
