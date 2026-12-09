# Contributing

## 数据不进镜像

镜像只承担「跑服务」，不携带任何课程内容；内容（课件正文 / 场景 / 救援方案 / 验收标准 / 视频地址）一律存对象存储，由 `cmd/seed` 写入。

- 新增内容：改课件事实源（profile 仓），或改数据桶 `source/` 下的素材源（视频课时、目录），跑 `seed --profile <profile 仓> --overwrite`，**不发镜像版本**
- 服务启动不自带 seed：容器起来只读存储，改了内容不需要重建镜像
- 桶由 terraform 声明（`manifests/terraform/oss.tf`，私有 ACL），桶名与凭证经 FC 环境变量注入（`QTCLOUD_OSS_*`）
- 部署流程在 Terraform Apply 之后调用 `Load course content into OSS` 完成装载；本地验证用 `QTCLOUD_COURSE_STORE=local`

判据：同一份数据只活在一处——课件改了只动存储，代码改了才动镜像。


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
