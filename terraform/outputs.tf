output "proxy_url" {
  description = "클라이밍화 대여 시스템 접속 주소 (VPN 연결 후 브라우저 접속)"
  value       = "http://${cloudstack_instance.proxy.ip_address}"
}

output "proxy_ip" {
  value = cloudstack_instance.proxy.ip_address
}

output "app_ips" {
  value = cloudstack_instance.app[*].ip_address
}

output "data_ip" {
  value = cloudstack_instance.data.ip_address
}