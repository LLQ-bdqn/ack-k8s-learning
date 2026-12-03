#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="$(cd "$(dirname "$0")/../.." && pwd)/.ack-local/env.sh"
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/infra"

BUCKET="${1:?用法: init-infra.sh <state_bucket_name>}"
REGION="${ALICLOUD_REGION:-cn-hangzhou}"

cd "$(dirname "$0")/../infra"

terraform init \
  -backend-config=bucket="$BUCKET" \
  -backend-config=region="$REGION"
