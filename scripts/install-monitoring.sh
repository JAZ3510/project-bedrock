#!/usr/bin/env bash
# Stage 7 - kube-prometheus-stack as release "kps" in namespace "monitoring".
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
helm upgrade --install kps oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack \
  -n monitoring --create-namespace -f "$ROOT/monitoring/kps-values.yaml" --wait --timeout 10m
kubectl get pods -n monitoring
echo
echo "Next: kubectl port-forward -n monitoring svc/kps-grafana 3000:80"
echo "Login admin / $(kubectl get secret -n monitoring kps-grafana -o jsonpath='{.data.admin-password}' | base64 -d)"
echo "Open 'Kubernetes / Compute Resources / Namespace (Pods)', namespace online-boutique, and save evidence/grafana-boutique.png"
