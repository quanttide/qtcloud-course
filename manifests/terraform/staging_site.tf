# ============================================================
# staging 课程云产品站（course.cloud.${var.base_domain}），只在 environment=staging 建。
#
# 说明：
#   - site 的 prod 桶 / CDN / DNS 不在本目录 state（历史原因，见 deploy-site.yml），
#     故这里只给 staging 建一套，count = var.environment == "staging" ? 1 : 0，
#     prod state 不出现这些资源。
#   - 域名由 var.base_domain 派生（staging 传 quanttidetech.com）：
#     staging 为 course.cloud.quanttidetech.com；桶名由 var.oss_site_bucket 传入
#     （staging 为 qtcloud-course-staging-site）。
#   - 桶私有，CDN 走私有回源鉴权（l2_oss_key：private_oss_auth=on），根路径
#     改写直接回源 /index.html，https_force 在证书手工绑定后打开。
#   - 证书：terraform 不管理证书内容（避免私钥入库），手工绑定 CDN。
#   - 前置：基域已完成 ICP 备案。
# ============================================================

resource "alicloud_oss_bucket" "staging_site" {
  count  = var.environment == "staging" ? 1 : 0
  bucket = var.oss_site_bucket

  tags = {
    App         = "qtcloud-course-site"
    Environment = var.environment
  }

  website {
    index_document = "index.html"
    error_document = "index.html"
  }
}

resource "alicloud_cdn_domain_new" "staging_site" {
  count       = var.environment == "staging" ? 1 : 0
  domain_name = "course.cloud.${var.base_domain}"
  cdn_type    = "web"

  sources {
    content  = "${var.oss_site_bucket}.${var.oss_endpoint}"
    type     = "oss"
    port     = 80
    priority = 20
  }
}

# 私有 Bucket 回源开关（l2_oss_key：private_oss_auth=on）
resource "alicloud_cdn_domain_config" "staging_site_private_back" {
  count         = var.environment == "staging" ? 1 : 0
  domain_name   = alicloud_cdn_domain_new.staging_site[0].domain_name
  function_name = "l2_oss_key"
  function_args {
    arg_name  = "private_oss_auth"
    arg_value = "on"
  }
}

# 根路径改写：私有回源与 OSS 网站托管默认首页重写的已知冲突（/ 回源 403）
resource "alicloud_cdn_domain_config" "staging_site_root_rewrite" {
  count         = var.environment == "staging" ? 1 : 0
  domain_name   = alicloud_cdn_domain_new.staging_site[0].domain_name
  function_name = "back_to_origin_url_rewrite"
  function_args {
    arg_name  = "source_url"
    arg_value = "^/$"
  }
  function_args {
    arg_name  = "target_url"
    arg_value = "/index.html"
  }
  function_args {
    arg_name  = "flag"
    arg_value = "break"
  }
}

# 强制 HTTPS：证书绑定到 CDN 后打开
resource "alicloud_cdn_domain_config" "staging_site_https_force" {
  count         = var.environment == "staging" ? 1 : 0
  domain_name   = alicloud_cdn_domain_new.staging_site[0].domain_name
  function_name = "https_force"
  function_args {
    arg_name  = "enable"
    arg_value = "on"
  }
}

# ── DNS：CNAME 接入 ─────────────────────────────────────────

resource "alicloud_alidns_record" "staging_site" {
  count       = var.environment == "staging" ? 1 : 0
  domain_name = var.base_domain
  rr          = "course.cloud"
  type        = "CNAME"
  value       = alicloud_cdn_domain_new.staging_site[0].cname
  ttl         = 600
}
