# DSH memory skill · 安装说明

本包安装**文件化长期记忆**：skill（流程 + `memory.py` CLI）、记忆库目录、以及写进 `AGENTS.md` 的导航块。可沉淀偏好、项目事实、**源码/架构分析结论**等；解释型问题应先 `search`，再按需读仓库。

## 从 GitHub clone 安装（推荐）

完整仓库 clone 后，在 `packaging/` 下运行安装脚本即可（会自动使用 `../skills/memory`，不必先打 zip）：

```powershell
git clone https://github.com/jlh775835868/jaye-memory-skill.git
cd jaye-memory-skill\packaging
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

```bash
git clone https://github.com/jlh775835868/jaye-memory-skill.git
cd jaye-memory-skill/packaging && ./install.sh
```

## 装在哪：两种模式

| | DSH 专用（默认） | 通用（`-Shared`） |
|---|---|---|
| skill | `~/.dsh/skills/memory/` | `~/.agents/skills/memory/` |
| 记忆库 | `~/.dsh/memory/` | `~/.agents/memory/` |
| 导航规则 | `~/.dsh/AGENTS.md` | `~/.agents/AGENTS.md` |
| 谁能用 | 只有 DSH | DSH 以及任何读 `~/.agents/AGENTS.md` + `~/.agents/skills/` 的 agent |

**现在默认装 DSH 专用**：两者都放在 `~/.dsh` 下，namespace 干净，不会和别的 agent 的工具混在一起。

**什么时候改用共享模式**：当你希望同一份记忆同时被多个 agent（比如 Claude Code、Codex 等约定读 `~/.agents` 的工具）使用时再切。DSH 的注入链本来就包含 `~/.agents/AGENTS.md`，因此共享模式对 DSH 同样生效，不需要装两遍。

注意：共享模式下记忆库里可能同时有多个 agent 写的记录，建议给 `value` 写清来源（谁确认的、哪个 agent 观察到的），避免互相覆盖。

## Windows

Windows PowerShell 5.1 与 PowerShell 7 均可运行。脚本以 UTF-8 BOM 保存，5.1 也能正确读出中文提示；`memory.py` 自带 `sys.stdout.reconfigure(encoding="utf-8")`，两个版本下中文输出都正常。若习惯 `pwsh`，把下面的 `powershell -ExecutionPolicy Bypass -File` 换成 `pwsh -File` 即可。

```powershell
# DSH 专用
powershell -ExecutionPolicy Bypass -File .\install.ps1

# 通用（所有 agent）
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Shared

# 自定义
powershell -ExecutionPolicy Bypass -File .\install.ps1 -DshHome "$env:USERPROFILE\.dsh" -DataHome "D:\记忆库"
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Shared -AgentsHome D:\shared-agents

# 只装 skill，不动 AGENTS.md
powershell -ExecutionPolicy Bypass -File .\install.ps1 -NoAgents

# 卸载（默认保留记忆库；加 -PurgeData 一起删；共享模式加 -Shared）
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

## macOS / Linux

```bash
./install.sh                          # DSH 专用
SHARED=1 ./install.sh                 # 通用
NO_AGENTS=1 ./install.sh              # 不动 AGENTS.md
DSH_MEMORY_HOME=/data/memory ./install.sh
```

## 安装脚本做了什么

1. 把 `skill/SKILL.md` 与 `skill/scripts/memory.py` 复制到技能目录（覆盖旧版本，不动数据）。
2. 在记忆库里创建 `records/`、`archive/`；`MEMORY.md`、`config.yml` 只缺才建，**不覆盖已有内容**。
3. 用 `<!-- dsh-memory:begin/end -->` 标记把约 8 行导航写进 `AGENTS.md`；改前自动备份为 `AGENTS.md.bak-<时间>`，重复执行只替换标记之间，不会重复追加。
4. 数据目录不是默认位置时，提示设置 `DSH_MEMORY_HOME`。

## 验证

```bash
python ~/.dsh/skills/memory/scripts/memory.py stats
```

DSH 里新开一个会话，说「记住：以后先给结论」或输入 `/memory`，能看到它先检索再回答，就说明装好了。

## 要求

- Python 3（无第三方依赖）。Windows 上用 `python`，`python3` 可能是应用商店存根。
- DSH `0.2.1-rc.2+`（用到 `~/.dsh/skills`、`~/.agents/skills` 两层技能扫描与 `user-invocable`）。
