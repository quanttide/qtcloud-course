# ============================================================
# 产品文档站 docs（docs.course.cloud.quanttide.com）
#
# 部署链路（.github/workflows/deploy-docs.yml）：
#   docs/* tag → Actions（myst build --html）
#   → Terraform 只 apply 本文件资源（桶 / CDN / DNS）
#   → ossutil cp → 阿里云 CDN（*.course.cloud.quanttide.com）→ 用户浏览器
#
# 说明：
#   - 本 root 与 provider / lite / studio 共用一份状态（qtcloud-course/terraform.tfstate），
#     各 workflow 只 -target 自己的资源，避免全量 apply 牵连对方。
#   - 桶私有，CDN 私有回源鉴权与根路径改写照 lite.tf / cdn.tf 同一套；
#     账号级 RAM 角色 AliyunCDNAccessingPrivateOSSRole 已存在，本仓不重复建。
#   - 加速域名用泛域名 *.course.cloud.quanttide.com：账号 CDN 加速域名配额 100 已满，
#     泛域名只占 1 个配额，覆盖 docs.course.cloud.quanttide.com；DNS 用通配 CNAME
#     *.course.cloud，已单独配置的 lite.course.cloud / studio.course.cloud 精确记录优先。
#   - 证书：须 acme.sh 泛域名证书 *.course.cloud.quanttide.com；
#     首次部署只建桶 / CDN / DNS，证书绑定后再单独 apply https_force。
#   - 前置：quanttide.com 已完成 ICP 备案。
# ============================================================

resource "alicloud_oss_bucket" "docs" {
  bucket = var.oss_docs_bucket

  tags = {
    App         = "qtcloud-course-docs"
    Environment = var.environment
  }

  # 静态网站托管：index.html 为入口，404.html 兜底
  website {
    index_document = "index.html"
    error_document = "404.html"
  }
}

resource "alicloud_cdn_domain_new" "docs" {
  domain_name = "*.course.cloud.quanttide.com"
  cdn_type    = "web"

  sources {
    content  = "${var.oss_docs_bucket}.${var.oss_endpoint}"
    type     = "oss"
    port     = 80
    priority = 20
  }
}

# 私有 Bucket 回源开关（l2_oss_key：private_oss_auth=on）
resource "alicloud_cdn_domain_config" "docs_private_back" {
  domain_name   = alicloud_cdn_domain_new.docs.domain_name
  function_name = "l2_oss_key"
  function_args {
    arg_name  = "private_oss_auth"
    arg_value = "on"
  }
}

# 根路径改写：私有回源与 OSS 网站托管默认首页重写的已知冲突（/ 回源 403）
resource "alicloud_cdn_domain_config" "docs_root_rewrite" {
  domain_name   = alicloud_cdn_domain_new.docs.domain_name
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

# 强制 HTTPS：证书绑定到 CDN 后打开，HTTP 301 到 HTTPS
# （首次部署不进 workflow target，证书就位后再 apply 本资源）
resource "alicloud_cdn_domain_config" "docs_https_force" {
  domain_name   = alicloud_cdn_domain_new.docs.domain_name
  function_name = "https_force"
  function_args {
    arg_name  = "enable"
    arg_value = "on"
  }
}

# ── DNS：CNAME 接入 ─────────────────────────────────────────

resource "alicloud_alidns_record" "docs" {
  domain_name = "quanttide.com"
  rr          = "*.course.cloud"
  type        = "CNAME"
  value       = alicloud_cdn_domain_new.docs.cname
  ttl         = 600
}
