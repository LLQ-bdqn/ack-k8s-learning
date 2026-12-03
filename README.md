# ACK 企业模拟版：远程 state + Git + CI + Argo CD

## 1. 这套方案在模拟什么

把之前的「本地手动 `terraform apply`」改造成金融机构常见的平台化交付方式：

- **集群版本**：ACK 托管**基础版**（`cluster_spec = "ack.standard"`），不收集群管理费
- **远程 state**：Terraform state 放在阿里云 OSS，不再存本地 `terraform.tfstate`
- **Git 单一事实源**：基础设施代码、K8s 清单、Dockerfile 全部进 Git
- **CI 流水线**：PR 触发 `terraform plan`；合并到 main 触发 `terraform apply`；应用代码变更触发镜像构建并推送到 GHCR
- **GitOps**：Argo CD 监听 Git 里的 K8s 清单，自动同步到 ACK 集群

开发本机不再长期持有生产 kubeconfig / AccessKey（学习版仍会临时写一份到 `~/.kube/config` 便于验证）。

## 2. 架构

```mermaid
graph TD
    A[开发者本机<br/>git + kubectl] -->|push| B[GitHub 仓库]
    B -->|PR| C[CI: terraform plan]
    B -->|merge main| D[CI: terraform apply]
    D -->|远程 state| E[(OSS bucket)]
    D --> F[ACK 集群]
    B -->|应用代码变更| G[CI: 构建镜像推 GHCR]
    H[Argo CD] -->|监听 Git 清单| B
    H -->|自动同步| F
    A -->|port-forward 验证| F
```

## 3. 目录结构

```
ack-k8s-learning/
├── bootstrap/                  # 一次性创建 OSS state bucket（本地 state）
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── infra/                      # ACK 基础设施，state 放 OSS
│   ├── backend.tf              # oss backend，bucket/region 由 -backend-config 注入
│   ├── versions.tf
│   ├── variables.tf
│   ├── main.tf                 # VPC / VSwitch / ACK / Node Pool / credential
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── platform/
│   ├── argocd/
│   │   ├── install.sh          # 安装 Argo CD
│   │   └── root-app.yaml       # App-of-Apps 入口
│   └── apps/
│       ├── applications.yaml   # 子应用清单（Argo CD Application）
│       └── nginx/
│           ├── Dockerfile      # CI 构建镜像
│           ├── index.html
│           ├── deployment.yaml # 引用 GHCR 镜像
│           ├── service.yaml
│           └── kustomization.yaml
├── .github/workflows/
│   ├── terraform-plan.yml      # PR 触发 plan
│   ├── terraform-apply.yml     # main 触发 apply
│   └── image.yml               # 构建镜像推 GHCR
└── scripts/
    ├── install-tools.sh
    ├── bootstrap-state.sh
    ├── init-infra.sh
    ├── deploy.sh               # 本地一键参考脚本
    ├── destroy.sh
    └── cleanup-local.sh        # 只清理本地统一目录
```

## 4. 前置条件

1. 阿里云账号 + AccessKey ID / Secret（建议学习完禁用）
2. GitHub 账号，能创建仓库（公开仓库免 CI 分钟费）
3. 本机 Git / Terraform / kubectl（脚本或手动安装）
4. 当前 Windows 未装 Docker 也没关系：镜像在 GitHub Actions 里构建

### 4.1 统一本地存储（重要）

所有会落在本地的文件集中在一个目录，方便清理：

```
C:/Users/pc/WorkBuddy/2026-12-02-19-51-28/.ack-local/
├── env.sh              # 统一环境变量
├── tf/bootstrap/       # bootstrap 的 Terraform 数据目录
├── tf/infra/           # infra 的 Terraform 数据目录
├── tf-plugin-cache/    # provider 插件缓存
├── kube/config         # kubeconfig（不写 ~/.kube/config）
└── logs/               # 日志
```

每个新终端先执行：

```bash
source "C:/Users/pc/WorkBuddy/2026-12-02-19-51-28/.ack-local/env.sh"
```

该脚本会设置 `KUBECONFIG`、`TF_PLUGIN_CACHE_DIR`，并 `unset HISTFILE` 防止密钥进入 bash 历史。执行 Terraform 前再按组件设置 `TF_DATA_DIR`：

```bash
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/bootstrap"   # bootstrap 目录
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/infra"       # infra 目录
```

清理本地文件：

```bash
bash scripts/cleanup-local.sh
```

云资源清理仍用 `scripts/destroy.sh`。

## 5. GitHub 仓库需要配置的 Secrets

在仓库 `Settings → Secrets and variables → Actions` 添加：

| Secret | 说明 |
|---|---|
| `ALICLOUD_ACCESS_KEY` | 阿里云 AccessKey ID |
| `ALICLOUD_SECRET_KEY` | 阿里云 AccessKey Secret |
| `ALICLOUD_REGION` | 例如 `cn-hangzhou` |
| `TF_STATE_BUCKET` | bootstrap 输出的 OSS bucket 名 |

`GITHUB_TOKEN` 由 GitHub 自动生成，推送 GHCR 镜像需要仓库开启 `packages: write`（workflow 里已声明）。

## 6. 从 0 到 1 的步骤

### 6.1 安装工具

先加载统一本地环境，再安装工具：

```bash
source "C:/Users/pc/WorkBuddy/2026-12-02-19-51-28/.ack-local/env.sh"
bash scripts/install-tools.sh
```

或手动安装 Git / Terraform / kubectl。**重新打开终端**让 PATH 生效，然后重新 `source` 上面的 env.sh。

### 6.2 创建 GitHub 仓库并推送代码

```bash
git init
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git add .
git commit -m "init ack gitops"
git push -u origin main
```

然后按第 5 节配置 Secrets。

### 6.3 创建远程 state bucket

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars
export ALICLOUD_ACCESS_KEY="..."
export ALICLOUD_SECRET_KEY="..."
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/bootstrap"
terraform init
terraform apply -auto-approve
terraform output -raw state_bucket
```

把输出的 bucket 名记下来，填到 GitHub Secret `TF_STATE_BUCKET`。

### 6.4 初始化 infra 远程后端并创建集群

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars   # 修改 node_password
export ALICLOUD_REGION="cn-hangzhou"
export TF_DATA_DIR="$ACK_LOCAL_ROOT/tf/infra"
terraform init \
  -backend-config=bucket=<上一步的bucket> \
  -backend-config=region=cn-hangzhou
terraform apply -auto-approve
```

本地 `terraform.tfstate` 不会出现；state 在 OSS 的 `ack-learning/terraform.tfstate`。

### 6.5 获取 kubeconfig

```bash
terraform output -raw kube_config > "$KUBECONFIG"
chmod 600 "$KUBECONFIG"
kubectl cluster-info
```

### 6.6 安装 Argo CD

```bash
bash platform/argocd/install.sh
```

### 6.7 替换 Git 仓库占位符并推送

把下面两个文件里的 `YOUR_GITHUB_USER` / `YOUR_REPO` 改成你自己的：

- `platform/apps/nginx/deployment.yaml`
- `platform/apps/applications.yaml`
- `platform/argocd/root-app.yaml`

然后提交推送：

```bash
git add . && git commit -m "configure gitops repo" && git push
```

### 6.8 创建 root app

```bash
kubectl apply -f platform/argocd/root-app.yaml
kubectl get application -n argocd
```

Argo CD 会自动创建 `nginxlearn` Application，并把 Git 里的清单同步到 ACK。

### 6.9 验证

```bash
kubectl port-forward svc/nginxlearn 8080:80
# 另开终端
curl http://127.0.0.1:8080
```

看到 "ACK GitOps demo" 即全链路打通。

## 7. 清理

顺序很重要：先删业务/集群，再删 state bucket。

```bash
bash scripts/destroy.sh
```

它会先在 infra 目录用远程 state 执行 `destroy`，再销毁 bootstrap 的 OSS bucket。

## 8. 成本与注意

- 集群用 ACK 基础版（`ack.standard`），不收集群管理费；但 ECS、NAT、公网 SLB 仍按量计费
- 生产环境如需 Pro 版，把 `infra/main.tf` 的 `cluster_spec` 改成 `ack.pro.small`（会收 0.64 元/小时管理费）
- OSS state bucket 费用极低，但不要忘记删
- 生产环境应在 OSS backend 开启 `tablestore_table` 状态锁（配置已注释在 `infra/backend.tf`）
- GitHub 私有仓库有 CI 分钟免费额度，公开仓库免费
- 镜像用 `latest` 标签是为了简化；生产应改用 commit SHA 或 Argo CD Image Updater
- 本模拟版仍会在本地写一份 kubeconfig（`~/.kube/config`），这是为了让你能 `kubectl` 验证；真实企业会通过堡垒机/平台下发短期凭证

## 9. 和手动版的对比

| 维度 | 手动版 | 企业模拟版 |
|---|---|---|
| Terraform state | 本地 `terraform.tfstate` | OSS 远程 state |
| 谁执行 apply | 你本机 | CI 流水线（main 分支） |
| 变更记录 | 无 | Git commit / PR |
| 应用发布 | `kubectl apply` | Argo CD 自动同步 |
| 镜像 | 公共 nginx 镜像 | CI 构建推 GHCR |
| 凭证 | 本机长期 AccessKey | Secrets + 短期 kubeconfig |
