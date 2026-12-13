#!/usr/bin/env bash
# Stages 3-4 by hand (the pipeline does the same). Use for the very first deploy or debugging.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
PREFIX=$(terraform -chdir=terraform output -raw ecr_repository_prefix)
VPC_ID=$(terraform -chdir=terraform output -raw vpc_id)
TAG=$(git rev-parse HEAD)
aws eks update-kubeconfig --name project-bedrock-cluster --region us-east-1

aws ecr get-login-password | docker login --username AWS --password-stdin "${PREFIX%%/*}"
for pair in adservice:src/adservice cartservice:src/cartservice/src checkoutservice:src/checkoutservice \
  currencyservice:src/currencyservice emailservice:src/emailservice frontend:src/frontend \
  loadgenerator:src/loadgenerator paymentservice:src/paymentservice \
  productcatalogservice:src/productcatalogservice recommendationservice:src/recommendationservice \
  shippingservice:src/shippingservice; do
  docker buildx build --platform linux/amd64 -t "$PREFIX/${pair%%:*}:$TAG" --push "${pair#*:}"
done

helm repo add eks https://aws.github.io/eks-charts && helm repo update
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller --version 3.7.1 \
  -n kube-system --set clusterName=project-bedrock-cluster --set region=us-east-1 \
  --set vpcId="$VPC_ID" --set serviceAccount.create=true --set serviceAccount.name=aws-load-balancer-controller \
  --wait --timeout 5m

REDIS=$(aws secretsmanager get-secret-value --secret-id project-bedrock/cart-redis --query SecretString --output text)
helm upgrade --install onlineboutique ./helm-chart -n online-boutique --create-namespace \
  -f helm/values-eks.yaml --set images.repository="$PREFIX" --set images.tag="$TAG" \
  --set cartDatabase.connectionString="$REDIS" --wait --timeout 10m
kubectl apply -f k8s/ingress.yaml
echo "Waiting for the ALB..."
for i in $(seq 1 60); do
  ALB=$(kubectl get ingress boutique-ingress -n online-boutique -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
  [ -n "$ALB" ] && break; sleep 10
done
echo "Store URL: http://$ALB  (put this in submission.json as store_url)"
curl -s -o /dev/null -w '%{http_code}\n' "http://$ALB/_healthz"
