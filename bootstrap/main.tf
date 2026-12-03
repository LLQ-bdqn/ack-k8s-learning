terraform {
  required_version = ">= 1.5.0"

  required_providers {
    alicloud = {
      source  = "aliyun/alicloud"
      version = "~> 2.4"
    }
  }
}

provider "alicloud" {
  region = var.region_id
}

resource "alicloud_oss_bucket" "state" {
  # 留空时 provider 会自动生成全局唯一的 bucket 名
  bucket        = var.state_bucket_name != "" ? var.state_bucket_name : null
  acl           = "private"
  storage_class = "Standard"
  force_destroy = false

  server_side_encryption_rule {
    sse_algorithm = "AES256"
  }

  tags = {
    Purpose = "terraform-remote-state"
  }
}
