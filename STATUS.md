# qtcloud-course 状态报告

> 更新日期：2027-01-02
> 仓库：quanttide/qtcloud-course
> 最新提交：见 `git log -1`
> 版本记录：`CHANGELOG.md`、`src/provider/CHANGELOG.md`、`src/lite/CHANGELOG.md`、`src/site/CHANGELOG.md`、`src/studio/CHANGELOG.md`、`src/cli/CHANGELOG.md`、`docs/CHANGELOG.md`、`tests/CHANGELOG.md`
> 本文件只写当前可核实事实。规划正本为根 [ROADMAP.md](ROADMAP.md)（2026-12-30 起），AI 维护规则见 [AGENTS.md](AGENTS.md)。

## Scope 状态

| Scope | 当前版本 | tag 与证据 | 最近发布 / 回读 |
| :-- | :-- | :-- | :-- |
| Provider (`src/provider`) | `v0.3.1-alpha.7`（预发布；正式版 `v0.3.0`） | tag `provider/v0.3.1-alpha.7`（2027-01-02，指向 `8d990f4`）；`src/provider/CHANGELOG.md` 最新 `[0.3.1-alpha.7] - 2027-01-02`（`version.go` 未改，仍为 `0.3.1` / `alpha.6`）；正式版 `provider/v0.3.0`（2026-12-23） | 2027-01-02 Deploy Provider（Release 触发，staging）run `53299307249` success；staging 回读见「预发布环境 staging」节 |
| Lite (`src/lite`) | `v0.2.2-alpha.1`（预发布；正式版 `v0.2.1`） | tag `lite/v0.2.2-alpha.1`（2027-01-02，指向 `8d990f4`）；`src/lite/package.json` = `0.2.2-alpha.1`；`src/lite/CHANGELOG.md` 最新 `[0.2.2-alpha.1] - 2027-01-02` | 2027-01-02 Deploy Lite（Release 触发，staging）run `53299817858` success；staging 回读见下节 |
| Site (`src/site`) | `v0.1.5-alpha.1`（预发布；正式版 `v0.1.4`） | tag `site/v0.1.5-alpha.1`（2027-01-02，指向 `8d990f4`）；`src/site/package.json` = `0.1.5-alpha.1`；`src/site/CHANGELOG.md` 最新 `[0.1.5-alpha.1] - 2027-01-02` | 2027-01-02 Deploy Site（Release 触发，staging）run `53299866347` success；staging 回读见下节 |
| Studio (`src/studio`) | `v0.2.1-alpha.2`（预发布；正式版 `v0.2.0`） | tag `studio/v0.2.1-alpha.2`（2027-01-02，指向 `8d990f4`）；`src/studio/pubspec.yaml` `version: 0.2.1-alpha.2`；`src/studio/CHANGELOG.md` 最新 `[0.2.1-alpha.2] - 2027-01-02` | 2027-01-02 Deploy Studio（Release 触发，staging）run `53299914869` success；staging 回读见下节 |
| CLI (`src/cli`) | `v0.3.0` | tag `cli/v0.3.0`（2026-12-23）；`src/cli/Cargo.toml` = `0.3.0`；`src/cli/CHANGELOG.md` 最新 `[0.3.0] - 2026-12-23`；GitHub Release `cli/v0.3.0`（2026-12-23） | 无部署流水线，tag + Release 即发布；2026-12-23 `build-cli` run `51315718546` failure、`publish-cli` run `51318651102` skipped（见已知缺口） |
| Docs (`docs/`) | `docs/v0.2.1-alpha.1`（预发布；正式版 `docs/v0.2.0`） | tag `docs/v0.2.1-alpha.1`（2027-01-02，指向 `8d990f4`）；`docs/CHANGELOG.md` 最新 `[0.2.1-alpha.1] - 2027-01-02` | 2027-01-02 Deploy Docs（Release 触发，staging）run `53299963615` success；staging 回读见下节；2026-12-30 Deploy Docs run `52761113896` success（prod：`/`、`/intro/`、`/user-guide/`、`/dev-guide/`、`/api-references/provider/`、`/api-references/cli/` 均 200，旧 `/api-references/studio/`、`/api-references/lite/`、`/api-references/site/` 仍 200） |
| Tests (`tests/`) | `v0.1.0` | tag `tests/v0.1.0`（2026-12-15）；版本在根 `pyproject.toml`（项目名 `qtcloud-course`，`version = "0.1.0"`）；`tests/CHANGELOG.md` 最新已发条目 `[0.1.0] - 2026-12-15`，另有未发版 `[Unreleased]` 条目 | tests 无部署流水线，tag + Release 即发布；本次未复跑 `uv run pytest -v`，本地用例结果未核实 |
| 主仓（root） | `v0.1.0` | tag `v0.1.0`（2026-12-15）；根 `pyproject.toml` = `0.1.0`；根 `CHANGELOG.md` 最新已发条目 `[0.1.0] - 2026-12-15`，另有 `[Unreleased]` 跨端收口条目 | 主仓不单独部署 |

## 预发布环境 staging（2027-01-02 建立并首次上线）

- **环境与边界**：GitHub 仓库级 Environment `staging`（无保护规则，当前唯一 environment）；预发布用独立基域 `quanttidetech.com`、独立状态 key `qtcloud-course/staging.tfstate`（桶 `quanttide-terraform-state`）与独立桶 `qtcloud-course-staging-data` / `qtcloud-course-staging-site` / `qtcloud-course-staging-lite` / `qtcloud-course-staging-studio` / `qtcloud-course-staging-docs`；FC 函数 `qtcloud-course-staging`；staging 不碰 prod 资源。
- **站点与网关域名**：`course.cloud.quanttidetech.com`（site）、`lite.course.cloud.quanttidetech.com`（lite）、`studio.course.cloud.quanttidetech.com`（studio）、`docs.course.cloud.quanttidetech.com`（docs）；API 网关 `api.quanttidetech.com/qtcloud-course`（网关侧同日接入课程云 60 条路由）。
- **证书**：四域各一张 Let's Encrypt 单域名 ECC 证书（DNS-01，`--server letsencrypt`），`CertOrg=Let's Encrypt`，到期 2027-04-02；续期回绑钩子 `~/.acme.sh/deploy-cdn-cert-qtcourse-{site,lite,studio,docs}-staging.sh`（`aliyun cdn SetCdnDomainSSLCertificate`，`Reload successful`）。
- **部署触发**：五个 Deploy workflow 由 push tag 改为 GitHub Release `published` 触发；`github.event.release.prerelease == true` → staging（Environment staging），正式 Release → prod；配置按 prerelease 分流（`BASE_DOMAIN`、`TF_STATE_KEY`、`TF_VAR_*`、各端 `OSS_BUCKET` / `CDN_DOMAIN` / API 基址）；每端 job 只响应本端 tag 前缀。
- **首次预发布（2027-01-02，均 prerelease，指向 `8d990f4`）**：`provider/v0.3.1-alpha.7` run `53299307249` success；`lite/v0.2.2-alpha.1` run `53299817858` success；`site/v0.1.5-alpha.1` run `53299866347` success；`studio/v0.2.1-alpha.2` run `53299914869` success；`docs/v0.2.1-alpha.1` run `53299963615` success；各 Release 触发的其他端位 run 均 skipped。
- **回读（2027-01-02）**：`https://api.quanttidetech.com/qtcloud-course/health` → 200；`/courses` → 200（0 条）、`/lessons` → 200（0 条）、`/levels` → 200（6 条）；四站 HTTPS 根路径均 200；`https://docs.course.cloud.quanttidetech.com/intro/` → 200；`https://studio.course.cloud.quanttidetech.com/version.json` → `{"app_name":"qtcloud_course_studio","version":"0.2.1-alpha.2","package_name":"qtcloud_course_studio"}`；`aliyun cdn DescribeUserDomains` 四域 `DomainStatus=online`；`http://docs.course.cloud.quanttidetech.com/` 仍为 200（未强制 301）。

## 规划正本

- 规划正本为根 [ROADMAP.md](ROADMAP.md)（2026-12-30 起；此前指向 provider plan 的规则已取消）。
- 历史：本地 `ROADMAP.md`、`src/{lite,cli,studio,provider,site}/ROADMAP.md` 与 `src/{studio,provider}/TODO.md` 曾于提交 `2d13ca1`（2026-12-27）按迁移条目移除。

## 线上数据事实（2026-12-30 回读）

- `GET https://api.quanttide.com/qtcloud-course/courses` → HTTP 200，18 门课程；按 `level` 分布：大一 6、大二 2、大三 5、大四 2、研一 3；`online=true` 11 门、`online=false` 7 门。
- 三门已上架研究生课：高级计量经济学 / 高级宏观经济学 / 高级微观经济学（均 `level: 研一`、`online: true`）；`advanced-econometrics` 在 `/lessons` 中有 17 条课时。
- `GET https://api.quanttide.com/qtcloud-course/lessons` → HTTP 200，91 条课时；`status` 分布：`published` 71、`draft` 20。
- `GET https://lite.course.cloud.quanttide.com/` → HTTP 200；`https://studio.course.cloud.quanttide.com/version.json` → HTTP 200，内容 `{"app_name":"qtcloud_course_studio","version":"0.2.0","package_name":"qtcloud_course_studio"}`；`https://course.cloud.quanttide.com/` → HTTP 200；`https://docs.course.cloud.quanttide.com/` → HTTP 200。

## 已知缺口

- **staging 课程数据为空**：`https://api.quanttidetech.com/qtcloud-course` 的 `courses` / `lessons` 均 0 条，仅 `levels` 6 条（2027-01-02 回读）；staging 尚需种子数据才能演练课程流程。
- **lite staging 无构建戳**：lite 产物未注入 `qtcloud-course-lite@<版本>` 构建戳（源码与 `index.html` 均无），staging 首页只有引用 `/assets/index-umy0dmA8.js`，无版本戳可核。

- **CLI 流水线与 Release 不一致**：`cli/v0.3.0` 分支上的 `build-cli` run `51315718546` conclusion failure，`main` 上的 `publish-cli` run `51318651102` conclusion skipped（均为 2026-12-23），但 GitHub Release `cli/v0.3.0` 已存在（2026-12-23）。CLI 二进制产物是否完整发布未核实。
- **lessons 中有未挂课课程**：`/lessons` 的 12 条课时（`courseId` 为 `cour-1` / `cour-2` / `cour-3`，各 4 条）在 `/courses` 的 18 门课里查不到对应课程；`advanced-macroeconomics`（`online=true`）在 `/lessons` 中 0 条课时（2026-12-30 回读）。
- **未发版改动**：`tests/CHANGELOG.md` 的 `[Unreleased]` 有未发版条目，根 `CHANGELOG.md` 的 `[Unreleased]` 有跨端收口条目，`src/{lite,studio,cli}/CHANGELOG.md` 的 `[Unreleased]` 为空段（`src/{provider,site}/CHANGELOG.md` 无 `Unreleased` 段）；以上均尚未进入新的 tag。
