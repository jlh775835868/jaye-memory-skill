# DSH 记忆系统 · Phase 1 实现

文件化长期记忆：**一个 skill + 确定性 CLI + 记忆库目录 + AGENTS.md 导航片段**。面向 DSH（也可 `-Shared` 装到 `~/.agents` 给其它 agent 用）。零第三方 Python 依赖。

**Cursor 用户**：本仓库是 DSH 安装路径（`~/.dsh/skills/memory`）。Cursor IDE 请用单独的 `memory-jaye`（`~/.cursor/skills` + `~/.cursor/memory-jaye`），两套数据不互通。

## 目录

```
skills/memory/
  SKILL.md                    # 按需加载的流程正文（判定表、命令、话术）
  scripts/memory.py           # 确定性 CLI（唯一会写盘的东西）
memory/                       # 演示用全局记忆库
  MEMORY.md                   # 人读总览，脚本自动重建
  config.yml                  # 检索预算默认值
  records/                    # 一条记忆一个 .md
  archive/                    # 退役留痕，不进检索
导航片段.md                   # 要追加到 ~/.dsh/AGENTS.md 末尾的 10 行
packaging/                    # install.ps1 / install.sh / uninstall.ps1
build-package.ps1             # 生成 dist/dsh-memory-skill-<版本>.zip
tests/验收用例.py             # §11.1 A1–A12 的自动化验收
```

## Phase 1 运行流程

```mermaid
flowchart TD
    S([会话开始]) --> I[首个请求注入\nAGENTS.md 导航 + skill catalog]
    I --> Q{这轮要查历史\n或用户要求记住?}
    Q -- 都不用 --> A1[正常回答]
    Q -- 要查 --> R[用 skill 工具加载 memory 正文]
    Q -- 要记 --> W1{命中提议信号?}
    W1 -- 否 --> A1
    W1 -- 是 --> C1>提议: 记忆候选 type/key/value]
    C1 --> U{用户点头?}
    U -- 否 --> A1
    U -- 是 --> W2[memory.py add]
    R --> R1[memory.py search]
    R1 --> F{命中?}
    F -- 否 --> N[直说没有记录, 不编造]
    F -- 是 --> O[按标注输出: 已验证/未验证/待复核 + 来源]
    N --> A1
    O --> A1
    W2 --> D1{脚本确定性校验}
    D1 -- 凭证/空值/超长/无依据 --> X[exit 3 拒绝并说明]
    D1 -- 低来源冲突 --> Y[exit 4 提示冲突, 不落盘]
    D1 -- 通过 --> OK[原子写 records/ + 重建索引]
    OK --> NV{review_after 到期}
    NV -- 仍有效 --> RV1[review confirm 顺延周期]
    NV -- 已变更 --> RV2[supersede 写入新值]
    NV -- 两轮无人确认 --> RV3[expired, 之后 gc 归档]
```

## 装到真实环境

### 从 GitHub 安装（换电脑推荐）

```powershell
git clone https://github.com/jlh775835868/jaye-memory-skill.git
cd jaye-memory-skill\packaging
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

```bash
git clone https://github.com/jlh775835868/jaye-memory-skill.git
cd jaye-memory-skill/packaging
chmod +x install.sh && ./install.sh
```

安装脚本会优先用仓库里的 `skills/memory/`（无需先打包 zip）；重复执行只更新 skill 文件，**不覆盖**已有 `records/`。升级后若 `AGENTS.md` 里导航块有变，脚本会替换 `<!-- dsh-memory:begin/end -->` 之间内容。

发布新版本：更新 [CHANGELOG.md](CHANGELOG.md) 的 `[Unreleased]` → 新版本号与日期，打 tag（如 `v0.0.4`），`git push origin main --tags`；他人 `git pull` 后在 `packaging/` 再跑一遍安装脚本即可。

### 从 zip 安装

在 [Releases](https://github.com/jlh775835868/jaye-memory-skill/releases) 下载 `dsh-memory-skill-x.y.z.zip`，解压后于解压目录执行 `powershell -ExecutionPolicy Bypass -File .\install.ps1` / `./install.sh`（包内自带 `skill/` 目录）。

### 两种安装模式

| | DSH 专用（默认） | 通用（`-Shared`） |
|---|---|---|
| skill | `~/.dsh/skills/memory/` | `~/.agents/skills/memory/` |
| 记忆库 | `~/.dsh/memory/` | `~/.agents/memory/` |
| 导航规则 | `~/.dsh/AGENTS.md` | `~/.agents/AGENTS.md` |
| 谁生效 | 只有 DSH | DSH + 任何读 `~/.agents` 约定的 agent |

默认走 DSH 专用：现在只给 DSH 用，`skill` 和记忆都待在 `~/.dsh` 下，namespace 干净。以后想让所有 agent 共用同一份记忆，再用 `-Shared` 装到 `~/.agents`，DSH 也能读到（它的注入链本来就包含 `~/.agents/AGENTS.md` 和 `~/.agents/skills`）。

```powershell
# DSH 专用（推荐，当前场景）— 在 packaging 目录下执行
powershell -ExecutionPolicy Bypass -File .\install.ps1

# 通用：所有 agent 共用
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Shared

# 只装 skill，不动 AGENTS.md
powershell -ExecutionPolicy Bypass -File .\install.ps1 -NoAgents

# 卸载（-PurgeData 连数据一起删；共享模式加 -Shared）
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 [-PurgeData]
```

Windows PowerShell 5.1 与 PowerShell 7 均可运行。脚本以 UTF-8 BOM 保存，5.1 也能正确读出中文提示；`memory.py` 自带 `sys.stdout.reconfigure(encoding="utf-8")`，两个版本下中文输出都正常。若习惯 `pwsh`，把上面的 `powershell -ExecutionPolicy Bypass -File` 换成 `pwsh -File` 即可。

macOS / Linux 用 `install.sh`（`DSH_HOME`、`AGENTS_HOME`、`SHARED=1`、`NO_AGENTS=1` 控制）。

手工安装（等价动作）：

```bash
cp -r skills/memory ~/.dsh/skills/memory
mkdir -p ~/.dsh/memory/records ~/.dsh/memory/archive
cp memory/MEMORY.md memory/config.yml ~/.dsh/memory/
# 把 导航片段.md 追加到 ~/.dsh/AGENTS.md 末尾
```

Windows 上命令名用 `python`（`python3` 可能是应用商店存根）。

各版本差异见仓库根目录 [CHANGELOG.md](CHANGELOG.md)（与 Git tag 对应；GitHub 上也可在 [Releases](https://github.com/jlh775835868/jaye-memory-skill/releases) 粘贴同一段说明）。

## 打包

```powershell
.\build-package.ps1                 # 产出 dist/dsh-memory-skill-0.0.4.zip
.\build-package.ps1 -Version 0.2.0  # 换版本号
```

包内只有六样东西：`skill/SKILL.md`、`skill/scripts/memory.py`、两个安装脚本、一个卸载脚本、`packaging/README.md`（作为包内说明）、`VERSION`。安装脚本按标记维护 `AGENTS.md` 的那一段，可重复执行。


## 试一下

```bash
python skills/memory/scripts/memory.py --home ./memory add \
  --type preference --key answer.style \
  --value "先给结论，再给理由；示例短小" \
  --source user-explicit --verified --tags 回答风格

python skills/memory/scripts/memory.py --home ./memory search "回答风格"
python skills/memory/scripts/memory.py --home ./memory stats
```

## 验收

```bash
python tests/验收用例.py
```

覆盖 §11.1 的 A1–A12：写入、指纹去重、supersede 链、未验证标注、凭证拒绝、待复核降权、一次性状态拒绝、来源冲突、索引重建、状态机非法、跨 scope 同名 key、归档。用例全部在 `tests/_tmp/` 里跑，结束后自清理。

## 边界（Phase 1 明确不做）

- 不做向量检索、不做自动抽取对话、不做跨设备同步、不做自动写入（只提议，用户点头才写）。
- 不注册 `memory_search` / `memory_write` 工具；模型通过 skill 正文 + shell 调 CLI。
- 单写者：并发写靠 `.lock` 挡住，不做锁队列。
