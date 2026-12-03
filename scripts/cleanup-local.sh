#!/usr/bin/env bash
set -euo pipefail

ROOT="C:/Users/pc/WorkBuddy/2026-12-02-19-51-28/.ack-local"

echo "==> 将删除统一本地目录：$ROOT"
echo "包含：Terraform 缓存/数据、kubeconfig、日志"
echo "不会删除云上资源；云资源请执行 scripts/destroy.sh"
read -r -p "确认删除请输入 yes: " CONFIRM

if [[ "$CONFIRM" != "yes" ]]; then
  echo "已取消"
  exit 0
fi

rm -rf "$ROOT"
echo "已删除 $ROOT"

echo ""
echo "工具本体由 winget 安装，不在上述目录内。如需一并卸载："
echo "  winget uninstall --id Hashicorp.Terraform"
echo "  winget uninstall --id Kubernetes.kubectl"
echo "  winget uninstall --id Git.Git"
