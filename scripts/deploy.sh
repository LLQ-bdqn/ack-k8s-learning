#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="$(cd "$(dirname "$0")/../.." && pwd)/.ack-local/env.sh"
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"

GITHUB_USER="${1:?用法: deploy.sh <GitHub用户名> <仓库名>}"
REPO="${2:?用法: deploy.sh <GitHub用户名> <仓库名>}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -z "${ALICLOUD_ACCESS_KEY:-}" || -z "${ALICLOUD_SECRET_KEY:-}" ]]; then
  echo "ERROR: 请先设置 ALICLOUD_ACCESS_KEY 和 ALICLOUD_SECRET_KEY"
  exit 1
fi
REGION="${ALICLOUD_REGION:-cn-hangzhou}"

if [[ ! -f bootstrap/terraform.tfvars ]]; then
  cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars
fi
if [[ ! -f infra/terraform.tfvars ]]; then
  cp infra/terraform.tfvars.example infra/terraform.tfvars
  echo "已生成 infra/terraform.tfvars，请修改 node_password 后重新运行。"
  exit 1
fi

echo "==> 1/5 创建远程 state bucket"
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/bootstrap"
cd bootstrap
terraform init
terraform apply -auto-approve
BUCKET="$(terraform output -raw state_bucket)"
cd "$ROOT"

echo "==> 2/5 初始化 infra 远程后端"
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/infra"
cd infra
terraform init -backend-config=bucket="$BUCKET" -backend-config=region="$REGION"

echo "==> 3/5 创建 ACK 集群与节点池"
terraform apply -auto-approve

echo "==> 4/5 写入 kubeconfig"
mkdir -p "$HOME/.kube"
terraform output -raw kube_config > "$HOME/.kube/config"
chmod 600 "$HOME/.kube/config"
cd "$ROOT"

echo "==> 5/5 安装 Argo CD 并创建 root app"
sed -i "s|YOUR_GITHUB_USER|$GITHUB_USER|g" platform/apps/nginx/deployment.yaml platform/apps/applications.yaml platform/argocd/root-app.yaml
sed -i "s|YOUR_REPO|$REPO|g" platform/apps/applications.yaml platform/argocd/root-app.yaml
bash platform/argocd/install.sh
kubectl apply -f platform/argocd/root-app.yaml

echo ""
echo "完成。验证命令："
echo "  kubectl get pods -n argocd"
echo "  kubectl get application -n argocd"
echo "  kubectl port-forward svc/nginxlearn 8080:80"
