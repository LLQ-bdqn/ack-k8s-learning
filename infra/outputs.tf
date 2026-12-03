output "cluster_id" {
  description = "ACK 集群 ID"
  value       = alicloud_cs_managed_kubernetes.this.id
}

output "kube_config" {
  description = "可直接写入 ~/.kube/config 的 kubeconfig 内容"
  value       = data.alicloud_cs_cluster_credential.this.kube_config
  sensitive   = true
}

output "kube_config_expiration" {
  description = "kubeconfig 过期时间（UTC, RFC3339）"
  value       = data.alicloud_cs_cluster_credential.this.expiration
}
