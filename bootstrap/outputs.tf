output "state_bucket" {
  description = "给 infra backend 使用的 OSS bucket 名"
  value       = alicloud_oss_bucket.state.id
}

output "state_bucket_endpoint" {
  description = "OSS 外网 endpoint，排查问题时用"
  value       = alicloud_oss_bucket.state.extranet_endpoint
}
