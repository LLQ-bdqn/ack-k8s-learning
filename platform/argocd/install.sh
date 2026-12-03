#!/usr/bin/env bash
set -euo pipefail

echo "==> 安装 Argo CD"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo "==> 等待 argocd-server 就绪"
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

echo "==> 初始 admin 密码"
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
echo ""
