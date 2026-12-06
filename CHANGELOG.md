# 变更记录

本文件记录**对外发布版本**（Git tag / GitHub Release）之间的差异。安装脚本、skill 行为以 tag 对应 commit 为准。

格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)：按 **Added / Changed / Fixed / Removed** 归类。

## [Unreleased]

## [0.0.4] - 2026-12-06

回退 `0.0.3` 中引入的 PowerShell 版本门禁（tag `v0.0.4`）。

`0.0.3` 除了修 BOM，还加了「非 PowerShell 7 一律拒绝」的入口检查。实测表明这一步是多余的：脚本以 UTF-8 BOM 保存后，Windows PowerShell 5.1 能完整跑通安装、卸载，中文提示与生成的 `AGENTS.md` 导航块都正常；`memory.py` 自身有 `sys.stdout.reconfigure(encoding="utf-8")`，两个版本下中文输出均正常。门禁把一个原本可用的环境挡住了。

### Removed

- `install.ps1` / `uninstall.ps1` 的 `$PSVersionTable.PSVersion.Major -lt 7` 入口检查。
- 两份 README 中「Windows 上必须用 PowerShell 7」的说明，改为「5.1 与 7 均可运行」。

### Changed

- 文档中的安装命令回退为 `powershell -ExecutionPolicy Bypass -File .\install.ps1`，并注明偏好 `pwsh` 的可以换成 `pwsh -File`。
- `UTF-8 BOM` 与 `.gitattributes` 两项保留，它们是 `0.0.3` 中真正有效的修复。

## [0.0.3] - 2026-12-06

安装脚本在 Windows PowerShell 5.1 下的兼容性修复（tag `v0.0.3`）。

### Fixed

- `packaging/install.ps1` / `uninstall.ps1` 在 Windows PowerShell 5.1 下会因文件是 UTF-8 无 BOM 而被按 ANSI 读取，中文提示全部乱码，`install.ps1` 里的中文字符串被解析成语法错误，报出十几条无关的 `ParserError` 而不是有用的失败原因。
- 两个脚本改存为 UTF-8 BOM，5.1 也能正确识别编码。

### Added

- `.gitattributes`：固定 `*.ps1` 为 `text eol=crlf`，避免 `core.autocrlf` 反复触发重规范化。
- （`0.0.4` 已移除）入口的 PowerShell 7 版本门禁。

## [0.0.2] - 2026-12-06

检索相关性修复（tag `v0.0.2`）。

### Fixed

- 检索相关性：`score_record` 增加相关性门槛——query 的 token 在 `key` / `tags` / `value` 上一个都没命中时直接判 0 分，不再靠 `verified`、来源、新鲜度、`hit_count` 这些与 query 无关的固定加分拿到 5 分以上底线分。此前任何查询都会返回全部记录，`score <= 0` 的过滤形同虚设。
- 顺带修掉两个由此引发的副作用：无关查询不再把每条被展示记录的 `hit_count` 加一并重写文件、刷新 `last_used_at`；`--include-expired` 等翻页参数也不会再把无关记录捞回来。
- `tokenize` 先做 NFKC 归一化，全角字符可正常匹配；分词结果过滤空串，并补上 `.` `:` `/` `\` `|` 作为分隔符。

### Added

- `tests/验收用例.py` 新增 A13：无关查询必须返回「未命中任何记录」，且不得增加 `hit_count`。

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
