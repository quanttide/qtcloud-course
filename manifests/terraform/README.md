# qtcloud-course 部署选型（IaC）

对齐 quanttide-platform 的系统级/应用级分层（系统级资源由 quanttide-platform 管理），作为 Terraform 基础设施代码的设计依据。

## 环境与状态

| 环境 | `environment` | `base_domain` | 状态 key（桶 `quanttide-terraform-state`） | 独立桶名 |
| :-- | :-- | :-- | :-- | :-- |
| prod | `prod` | `quanttide.com` | `qtcloud-course/terraform.tfstate` | `oss_data_bucket=qtcloud-course-provider`、`oss_site_bucket=qtcloud-course-site`、`oss_lite_bucket=qtcloud-course-lite`、`oss_studio_bucket=qtcloud-course-studio`、`oss_docs_bucket=qtcloud-course-docs` |
| staging | `staging` | `quanttidetech.com` | `qtcloud-course/staging.tfstate` | `oss_data_bucket=qtcloud-course-staging-data`、`oss_site_bucket=qtcloud-course-staging-site`、`oss_lite_bucket=qtcloud-course-staging-lite`、`oss_studio_bucket=qtcloud-course-staging-studio`、`oss_docs_bucket=qtcloud-course-staging-docs` |

- 两份状态互不覆盖：prod 与 staging 用不同 `TF_STATE_KEY`；staging 只操作自己的状态文件与独立桶，不碰 prod 资源、CDN 与 DNS。
- 资源命名：FC 函数与 RAM 角色按 `app_name_prefix = <project>-<environment>` 区分（prod 为 `qtcloud-course-prod`，staging 为 `qtcloud-course-staging`）；CDN 域名与 DNS 根域由 `var.base_domain` 派生（`course.cloud.${var.base_domain}`、`lite.course.cloud.${var.base_domain}`、`studio.course.cloud.${var.base_domain}`、`docs.course.cloud.${var.base_domain}`）；桶名由 `oss_data_bucket` / `oss_site_bucket` / `oss_lite_bucket` / `oss_studio_bucket` / `oss_docs_bucket` 传入，staging 使用上表新桶名，不复用 prod 桶。
- prod 默认值保持不变（`environment=prod`、`base_domain=quanttide.com`、prod 桶名）；不重建已有 prod 资源。site 的 prod 桶/CDN/DNS 不在本目录 state，`staging_site.tf` 只为 staging 建一套（`count = var.environment == "staging" ? 1 : 0`）。
- staging 初始化示例（只读 plan，不写状态）：

  ```sh
  terraform init \
    -backend-config="bucket=quanttide-terraform-state" \
    -backend-config="key=qtcloud-course/staging.tfstate" \
    -backend-config="region=cn-hangzhou"
  terraform plan \
    -var="environment=staging" -var="base_domain=quanttidetech.com" \
    -var="oss_data_bucket=qtcloud-course-staging-data" \
    -var="oss_site_bucket=qtcloud-course-staging-site" \
    -var="oss_lite_bucket=qtcloud-course-staging-lite" \
    -var="oss_studio_bucket=qtcloud-course-staging-studio" \
    -var="oss_docs_bucket=qtcloud-course-staging-docs" \
    -var="api_base_url=https://api.quanttidetech.com" \
    -var="image=unused-by-plan" \
    -var="deepseek_api_key=unused-by-plan" \
    -var="oss_access_key_id=unused-by-plan" \
    -var="oss_access_key_secret=unused-by-plan"
  ```

- 前端 static 站点的 staging 回读域名为 `course.cloud.quanttidetech.com` / `lite.course.cloud.quanttidetech.com` / `studio.course.cloud.quanttidetech.com` / `docs.course.cloud.quanttidetech.com`；后端 provider 的 staging 网关域名为 `api.quanttidetech.com`（网关域名登记不在本目录）。

## 使用

```sh
terraform init \
  -backend-config="bucket=quanttide-terraform-state" \
  -backend-config="key=qtcloud-course/terraform.tfstate" \
  -backend-config="region=cn-hangzhou"
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```
