data "alicloud_zones" "this" {
  available_resource_creation = "VSwitch"
}

data "alicloud_instance_types" "this" {
  cpu_core_count = 2
  memory_size    = 8
}

locals {
  worker_instance_type = var.instance_type != "" ? var.instance_type : data.alicloud_instance_types.this.instance_types[0].id
}

resource "alicloud_vpc" "this" {
  vpc_name   = "${var.cluster_name}-vpc"
  cidr_block = var.vpc_cidr
}

resource "alicloud_vswitch" "this" {
  count        = 2
  vswitch_name = "${var.cluster_name}-vsw-${count.index}"
  vpc_id       = alicloud_vpc.this.id
  cidr_block   = cidrsubnet(var.vpc_cidr, 8, count.index + 1)
  zone_id      = element(data.alicloud_zones.this.zones[*].id, count.index)
}

resource "alicloud_cs_managed_kubernetes" "this" {
  name         = var.cluster_name
  cluster_spec = "ack.pro.small"
  version      = var.kubernetes_version != "" ? var.kubernetes_version : null

  vswitch_ids     = alicloud_vswitch.this[*].id
  pod_vswitch_ids = alicloud_vswitch.this[*].id

  new_nat_gateway              = true
  proxy_mode                   = "ipvs"
  service_cidr                 = var.service_cidr
  slb_internet_enabled         = true
  is_enterprise_security_group = true

  addons {
    name = "terway-eniip"
  }

  addons {
    name = "csi-plugin"
  }

  addons {
    name = "csi-provisioner"
  }

  addons {
    name = "metrics-server"
  }

  addons {
    name     = "nginx-ingress-controller"
    disabled = true
  }
}

resource "alicloud_cs_kubernetes_node_pool" "this" {
  node_pool_name = "${var.cluster_name}-np"
  cluster_id     = alicloud_cs_managed_kubernetes.this.id
  vswitch_ids    = [alicloud_vswitch.this[0].id]
  instance_types = [local.worker_instance_type]

  password     = var.node_password
  desired_size = 1

  instance_charge_type = "PostPaid"
  system_disk_category = "cloud_efficiency"
  system_disk_size     = 40

  depends_on = [alicloud_cs_managed_kubernetes.this]
}

data "alicloud_cs_cluster_credential" "this" {
  cluster_id                 = alicloud_cs_managed_kubernetes.this.id
  temporary_duration_minutes = 480

  depends_on = [alicloud_cs_kubernetes_node_pool.this]
}
