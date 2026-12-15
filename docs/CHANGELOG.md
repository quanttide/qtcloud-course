# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

## [0.1.1] - 2026-12-15

### Changed

- 文档站 CDN 加速域名改用泛域名 `*.course.cloud.quanttide.com`，DNS 用通配 CNAME `*.course.cloud`，访问地址仍为 `docs.course.cloud.quanttide.com`。

## [0.1.0] - 2026-12-15

### Added

- 文档站首次上线：Provider API 参考、命令行参考、Site / Lite / Studio 页面参考与 Lite / Studio 教师使用指南。
- `myst.yml` 配置站点目录，`deploy-docs.yml` 发布到 `docs.course.cloud.quanttide.com`。
