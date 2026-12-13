variable "api_url" {
  description = "CloudStack API 엔드포인트"
  type        = string
  default     = "https://dku.kloud.zone/client/api"
}

variable "api_key" {
  description = "Solid Cloud API Key"
  type        = string
  sensitive   = true
}

variable "secret_key" {
  description = "Solid Cloud Secret Key"
  type        = string
  sensitive   = true
}

variable "name_prefix" {
  description = "학번 (VM 이름 접미사)"
  type        = string
}

variable "shared_network_id" {
  description = "Shared Network UUID"
  type        = string
}

variable "app_count" {
  description = "Flask 애플리케이션 서버 대수"
  type        = number
  default     = 2
}

variable "vm_password" {
  description = "실습 VM ubuntu 계정 비밀번호"
  type        = string
  sensitive   = true
}

variable "redis_password" {
  description = "Redis 인증 비밀번호"
  type        = string
  sensitive   = true
}