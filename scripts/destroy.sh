#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="$(cd "$(dirname "$0")/../.." && pwd)/.ack-local/env.sh"
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

REGION="${ALICLOUD_REGION:-cn-hangzhou}"

export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/bootstrap"
cd bootstrap
BUCKET="$(terraform output -raw state_bucket 2>/dev/null || true)"
cd "$ROOT"

if [[ -n "$BUCKET" ]]; then
  echo "==> 销毁 infra（远程 state bucket: $BUCKET）"
  export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/infra"
  cd infra
  terraform init -backend-config=bucket="$BUCKET" -backend-config=region="$REGION"
  terraform destroy -auto-approve
  cd "$ROOT"
fi

echo "==> 销毁远程 state bucket"
cd bootstrap
terraform destroy -auto-approve

echo "完成。"
echo "提示：~/.kube/config 仍保留旧集群配置，如不再使用可手动删除或重命名。"
