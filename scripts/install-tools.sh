#!/usr/bin/env bash
set -euo pipefail

echo "==> 检查 Git"
if ! command -v git >/dev/null 2>&1; then
  winget install -e --id Git.Git --accept-package-agreements --accept-source-agreements
  echo "Git 已安装。如果当前终端提示找不到命令，请重新打开终端。"
fi

echo "==> 检查 Terraform"
if ! command -v terraform >/dev/null 2>&1; then
  winget install -e --id Hashicorp.Terraform --accept-package-agreements --accept-source-agreements
  echo "Terraform 已安装。如果当前终端提示找不到命令，请重新打开终端。"
fi

echo "==> 检查 kubectl"
if ! command -v kubectl >/dev/null 2>&1; then
  winget install -e --id Kubernetes.kubectl --accept-package-agreements --accept-source-agreements
  echo "kubectl 已安装。如果当前终端提示找不到命令，请重新打开终端。"
fi

echo "==> 版本确认"
git --version
terraform version
kubectl version --client || true

echo "提示：Docker 镜像由 GitHub Actions 在 CI 里构建，本地不需要安装 Docker Desktop。"
