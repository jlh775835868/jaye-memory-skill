# 变更记录

本文件记录**对外发布版本**（Git tag / GitHub Release）之间的差异。安装脚本、skill 行为以 tag 对应 commit 为准。

格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)：按 **Added / Changed / Fixed / Removed** 归类。

## [Unreleased]

### Removed

- README 中误写入的本地 Git / 其它托管平台账号说明（仅属维护者本机配置，不属于项目文档）。

## [0.0.1] - 2026-11-01

首个公开发布（tag `v0.0.1`）。

### Added

- 根目录 `CHANGELOG.md`：各 tag 版本的变更说明（Keep a Changelog 格式）。
- DSH 长期记忆 Phase 1：`skills/memory/SKILL.md` + `scripts/memory.py`（检索 / 写入 / supersede / 复核 / gc 等）。
- 演示用记忆库骨架 `memory/`（`config.yml`、`MEMORY.md`）。
- `packaging/`：`install.ps1`、`install.sh`、`uninstall.ps1`；支持从 zip 的 `skill/` 或 clone 后的 `../skills/memory` 安装。
- `packaging/install` 写入 `AGENTS.md` 的 `dsh-memory` 导航块（含「先检索、再读源码」说明）。
- `build-package.ps1` 打 zip；`tests/验收用例.py`（A1–A12）。
- `导航片段.md`（手工安装 AGENTS 时用）。

### Changed

- 安装说明中的 clone 地址指向 `jlh775835868/jaye-memory-skill`。
- 打包默认版本号 `0.0.1`。
