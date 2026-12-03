variable "region_id" {
  description = "阿里云地域 ID"
  type        = string
  default     = "cn-hangzhou"
}

variable "cluster_name" {
  description = "ACK 集群名称"
  type        = string
  default     = "ack-learn"
}

variable "kubernetes_version" {
  description = "Kubernetes 版本；留空则使用 ACK 当前最新稳定版"
  type        = string
  default     = ""
}

variable "instance_type" {
  description = "Worker 节点 ECS 规格；留空则自动选择 2 核 8G 规格"
  type        = string
  default     = ""
}

variable "node_password" {
  description = "Worker 节点密码，至少 8 位，包含大写/小写/数字/特殊字符中的三类"
  type        = string
  sensitive   = true
}

variable "vpc_cidr" {
  description = "VPC 网段"
  type        = string
  default     = "10.0.0.0/16"
}

variable "service_cidr" {
  description = "Service 网段，需与 VPC / Pod 网段不重叠"
  type        = string
  default     = "172.23.0.0/16"
}
