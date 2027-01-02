variable "region" {
  description = "阿里云地域"
  type        = string
  default     = "cn-hangzhou"
}

variable "project" {
  description = "项目名（资源命名前缀）"
  type        = string
  default     = "qtcloud-course"
}

variable "environment" {
  description = "环境：prod / staging"
  type        = string
  default     = "prod"
}

variable "base_domain" {
  description = "站点与 DNS 的基域（prod：quanttide.com；staging：quanttidetech.com）"
  type        = string
  default     = "quanttide.com"
}

variable "oss_site_bucket" {
  description = "课程云产品站 OSS 桶名（staging 专用 staging_site 资源使用；prod 站点桶不在本目录 state）"
  type        = string
  default     = "qtcloud-course-site"
}

variable "image" {
  description = "FC 容器镜像（ACR 地址）。由 CI 注入"
  type        = string
}

variable "api_base_url" {
  description = "API 网关基址（provider 写入面鉴权上游 qtcloud-auth 派生：<base>/qtcloud-auth）"
  type        = string
  default     = "https://api.quanttide.com"
}

variable "oss_data_bucket" {
  description = "provider 运行时课程数据 OSS 桶（私有，QTCLOUD_OSS_BUCKET；programs.json 等 5 个对象）"
  type        = string
  default     = "qtcloud-course-provider"
}

variable "oss_endpoint" {
  description = "阿里云 OSS Endpoint（provider 运行时 QTCLOUD_OSS_ENDPOINT）"
  type        = string
  default     = "oss-cn-hangzhou.aliyuncs.com"
}

variable "deepseek_api_key" {
  description = "provider 计划组装的 DeepSeek 密钥（FC 环境变量 DEEPSEEK_API_KEY；由 CI 注入，会明文落入 tfstate）"
  type        = string
  sensitive   = true
}

variable "oss_access_key_id" {
  description = "provider 运行时访问 OSS 的 AccessKey ID（FC 环境变量 QTCLOUD_OSS_ACCESS_KEY_ID；会明文落入 tfstate，生产建议后续改用 FC 密钥管理注入）"
  type        = string
  sensitive   = true
}

variable "oss_access_key_secret" {
  description = "provider 运行时访问 OSS 的 AccessKey Secret（FC 环境变量 QTCLOUD_OSS_ACCESS_KEY_SECRET；会明文落入 tfstate，生产建议后续改用 FC 密钥管理注入）"
  type        = string
  sensitive   = true
}

variable "fc_memory" {
  description = "FC 函数内存（MB）"
  type        = number
  default     = 512
}

variable "fc_timeout" {
  description = "FC 函数超时（秒）"
  type        = number
  default     = 60
}

variable "oss_studio_bucket" {
  description = "Studio 静态站点桶名（OSS 全局唯一；可覆盖，默认 qtcloud-course-studio）"
  type        = string
  default     = "qtcloud-course-studio"
}


variable "oss_lite_bucket" {
  description = "课程清单 lite 站点桶名（OSS 全局唯一；可覆盖，默认 qtcloud-course-lite）"
  type        = string
  default     = "qtcloud-course-lite"
}

variable "oss_docs_bucket" {
  description = "产品文档站桶名（OSS 全局唯一；可覆盖，默认 qtcloud-course-docs）"
  type        = string
  default     = "qtcloud-course-docs"
}
