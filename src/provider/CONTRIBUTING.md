# Contributing

## 数据不进镜像

镜像只承担"跑服务"，不携带任何课程内容；内容（课程 / 课时 / 场景 / 验收标准）一律存对象存储，**数据桶根对象是唯一事实源**。

- 改内容：走课程云 provider 的写入 API（鉴权 + ETag），或显式改数据桶根对象（`courses.json` / `lessons.json` / `scenes.json` / `criteria.json`）；**不发镜像版本**
- 服务启动不自带 seed：容器起来只读存储，改了内容不需要重建镜像
- 部署流程只发服务（Terraform Apply 更新 FC 镜像），**不自动写数据桶**；内容写入是独立显式操作
- `cmd/seed` / `cmd/seed-catalog` 是历史播种工具（读 profile 仓或旧 `source/` 素材），不是生产事实源维护路径；旧 `source/` 已归档至 `_backup/2026-12-15/`
- 桶由 terraform 声明（`manifests/terraform/oss.tf`，私有 ACL），桶名与凭证经 FC 环境变量注入（`QTCLOUD_OSS_*`）

判据：同一份数据只活在一处——内容改了只动课程云存储，代码改了才动镜像。


## 发布流程

### 前置条件

- 已安装 [qtcloud-devops](https://github.com/quanttide/qtcloud-devops)
- 拥有仓库的推送权限

### 步骤

1. **更新版本号**

   ```bash
   # 编辑 version.go，修改 Version 常量
   vim version.go
   ```

2. **检查变更**

   ```bash
   git --no-pager log --oneline <上次标签>..HEAD
   ```

3. **提交版本号变更**

   ```bash
   git add version.go
   git commit -m "chore(provider): bump version to x.y.z"
   git push
   ```

4. **发布**

   ```bash
   # 从子模块根目录运行
   cd ../..
   qtcloud-devops release publish --version provider/x.y.z --yes
   ```

   命令会自动：
   - 更新 `CHANGELOG.md`
   - 创建并推送 Git 标签 `provider/x.y.z`
   - 创建 GitHub Release

### 版本号规则

- 遵循语义化版本 `MAJOR.MINOR.PATCH`
- 初始开发阶段使用 `0.MINOR.PATCH`
- 查看已有版本：
  ```bash
  git tag -l 'provider/*'
  ```
