terraform {
  backend "oss" {
    prefix  = "ack-learning"
    key     = "terraform.tfstate"
    encrypt = true
    acl     = "private"

    # 生产环境建议开启状态锁：先创建 TableStore 表（主键 LockID，String 类型），
    # 再取消下面两行注释并填入实际值。本学习模拟版暂不启用，避免额外费用。
    # tablestore_endpoint = "https://xxx.cn-hangzhou.ots.aliyuncs.com"
    # tablestore_table    = "statelock"

    # bucket 和 region 不要在配置里写死，初始化时通过 -backend-config 传入：
    # terraform init \
    #   -backend-config=bucket=<state_bucket> \
    #   -backend-config=region=<region_id>
  }
}
