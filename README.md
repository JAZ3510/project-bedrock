# Project Bedrock

InnovateMart's Online Boutique (microservices-demo **v0.10.7**) on Amazon EKS 1.37, us-east-1: Terraform, ElastiCache Redis, ECR, ALB via the AWS Load Balancer Controller, GitHub Actions (OIDC) and kube-prometheus-stack.

## Architecture

![Architecture](architecture.png)

Internet → ALB (from `k8s/ingress.yaml`) → `frontend` pods in private subnets. Cart data lives in ElastiCache (`bedrock-cart-redis`); its endpoint is stored in Secrets Manager (`project-bedrock/cart-redis`) and passed to Helm at deploy time. Images are built by GitHub Actions for linux/amd64 and pushed to 11 ECR repositories. All resources carry `Project = barakat-2026-capstone`.

## Prerequisites

Git, Docker (4 CPU / 8 GB), Terraform >= 1.11, AWS CLI v2, kubectl, Helm 3, jq, GitHub CLI (`gh`). Work as an IAM user (never root) with MFA on root, and create `bedrock-budget` on day one.

Fill in your values once:

```bash
scripts/configure.sh <student-id> "<Full Name>" <aws-account-id> <github-owner/repo> <alert-email>
```

## Rehearsal on the AWS Emulator

Start the emulator (Linux package, or the Docker recipe in the exam brief), then:

```bash
bash scripts/emulator-rehearsal.sh   # apply, then re-plan, against https://127.0.0.1:9297
```

The script refuses to run unless `sts get-caller-identity` shows account `000000000000`, writes the gitignored `terraform/emulator_override.tf` (local backend), and saves `evidence/emulator-apply.txt` and `evidence/emulator-replan.txt`. Budgets are skipped (`count = var.use_emulator ? 0 : 1`).

## Deploy

```bash
bash scripts/bootstrap-state-bucket.sh        # state bucket, versioned, public access blocked
cd terraform && terraform init && terraform apply && cd ..
aws eks update-kubeconfig --name project-bedrock-cluster --region us-east-1
bash scripts/create-dev-credentials.sh        # console password + access key -> ~/bedrock-dev-credentials.txt (not in Git)
bash scripts/setup-github.sh                  # AWS_ROLE_ARN variable + 'production' environment with you as reviewer
git push origin main                          # deploy.yml builds 11 images, installs LBC, deploys, applies the Ingress, checks /_healthz
bash scripts/install-monitoring.sh            # kps in monitoring
cd terraform && terraform output -json > ../grading.json
bash scripts/verify.sh
```

`scripts/deploy-manual.sh` runs the same build and deploy by hand. Put the ALB hostname in `submission.json` as `store_url`.

## Pipeline

- `terraform.yml`: on PRs touching `terraform/**` runs fmt, validate and plan and comments `### Terraform plan`; on push to `main` applies in the `production` environment (required reviewer).
- `deploy.yml`: on push to `main` for `src/**`, `helm/**`, `k8s/**` (or manual) builds 11 images in a matrix, tags them `${{ github.sha }}`, runs `helm upgrade --install onlineboutique` with the Redis string from Secrets Manager, applies the Ingress and fails unless `/_healthz` returns 200.
- Both authenticate with OIDC to role `bedrock-github-actions` (aud `sts.amazonaws.com`, sub `repo:<owner>/<repo>:*`). No AWS keys are stored.

## Teardown

1. `kubectl delete -f k8s/ingress.yaml`, then wait until the ALB is gone from the EC2 console.
2. `helm uninstall kps -n monitoring`, `helm uninstall onlineboutique -n online-boutique`, `helm uninstall aws-load-balancer-controller -n kube-system`.
3. `terraform destroy` (from `terraform/`).
4. Delete the access key of `bedrock-dev-view` if Terraform did not, then empty and delete the state bucket.

Steps 1 to 3 every session (`bash scripts/teardown.sh`); all four only after your grade is published (`--all`).
