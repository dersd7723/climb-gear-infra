# 1. Data & Monitoring 서버 (Medium: 2 vCPU / 4GB)
resource "cloudstack_instance" "data" {
  name             = "data-${var.name_prefix}"
  display_name     = "data-${var.name_prefix}"
  service_offering = data.cloudstack_service_offering.medium.id
  template         = data.cloudstack_template.ubuntu.id
  zone             = data.cloudstack_zone.dku.name
  network_id       = var.shared_network_id
  root_disk_size   = 20
  expunge          = true

  user_data = templatefile("${path.module}/templates/cloud-init-data.tftpl", {
    vm_password    = var.vm_password
    redis_password = var.redis_password
  })
}

# 2. Application 서버 2대 이중화 (Small x 2: 2 vCPU / 4GB)
resource "cloudstack_instance" "app" {
  count            = var.app_count
  name             = "app-${count.index + 1}-${var.name_prefix}"
  display_name     = "app-${count.index + 1}-${var.name_prefix}"
  service_offering = data.cloudstack_service_offering.small.id
  template         = data.cloudstack_template.ubuntu.id
  zone             = data.cloudstack_zone.dku.name
  network_id       = var.shared_network_id
  root_disk_size   = 20
  expunge          = true

  user_data = templatefile("${path.module}/templates/cloud-init-app.tftpl", {
    vm_password    = var.vm_password
    node_index     = count.index + 1
    redis_host     = cloudstack_instance.data.ip_address
    redis_password = var.redis_password
  })
}

# 3. Proxy & Cache 서버 (Small: 1 vCPU / 2GB)
resource "cloudstack_instance" "proxy" {
  name             = "proxy-${var.name_prefix}"
  display_name     = "proxy-${var.name_prefix}"
  service_offering = data.cloudstack_service_offering.small.id
  template         = data.cloudstack_template.ubuntu.id
  zone             = data.cloudstack_zone.dku.name
  network_id       = var.shared_network_id
  root_disk_size   = 20
  expunge          = true

  user_data = templatefile("${path.module}/templates/cloud-init-proxy.tftpl", {
    vm_password = var.vm_password
    app_ips     = cloudstack_instance.app[*].ip_address
  })
}