#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="$(cd "$(dirname "$0")/../.." && pwd)/.ack-local/env.sh"
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/bootstrap"

cd "$(dirname "$0")/../bootstrap"

if [[ ! -f terraform.tfvars ]]; then
  cp terraform.tfvars.example terraform.tfvars
  echo "已生成 bootstrap/terraform.tfvars，请确认 region_id 后重新运行。"
  exit 1
fi

terraform init
terraform apply -auto-approve

echo ""
echo "==> 远程 state bucket"
terraform output -raw state_bucket
echo ""
