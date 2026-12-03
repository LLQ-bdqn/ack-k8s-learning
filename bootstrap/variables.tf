variable "region_id" {
  description = "OSS bucket 所在地域"
  type        = string
  default     = "cn-hangzhou"
}

variable "state_bucket_name" {
  description = "远程 state 的 OSS bucket 名；留空则自动生成"
  type        = string
  default     = ""
}
