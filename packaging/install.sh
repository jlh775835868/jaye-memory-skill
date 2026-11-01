#!/usr/bin/env bash
# 安装 memory skill（macOS / Linux）。可重复执行，已有数据不覆盖。
#
# DSH 专用（默认）：skill -> ~/.dsh/skills/memory，数据 -> ~/.dsh/memory，规则 -> ~/.dsh/AGENTS.md
# 通用：            SHARED=1 时 skill -> ~/.agents/skills/memory，数据 -> ~/.agents/memory，规则 -> ~/.agents/AGENTS.md
set -euo pipefail

SHARED="${SHARED:-0}"
DSH_HOME="${DSH_HOME:-$HOME/.dsh}"
AGENTS_HOME="${AGENTS_HOME:-$HOME/.agents}"
NO_AGENTS="${NO_AGENTS:-0}"
HERE="$(cd "$(dirname "$0")" && pwd)"
SKILL_SRC="$HERE/skill"
if [ ! -f "$SKILL_SRC/SKILL.md" ]; then
  ALT="$HERE/../skills/memory"
  if [ -f "$ALT/SKILL.md" ]; then
    SKILL_SRC="$(cd "$ALT" && pwd)"
    echo "    （从仓库源码目录安装：$SKILL_SRC）"
  else
    echo "找不到 skill：请解压 zip（含 skill/），或在完整 clone 的仓库里运行 packaging/install.sh" >&2
    exit 1
  fi
fi

if [ "$SHARED" = "1" ]; then
  BASE="$AGENTS_HOME"
  DATA_HOME="${DSH_MEMORY_HOME:-$BASE/memory}"
else
  BASE="$DSH_HOME"
  DATA_HOME="${DSH_MEMORY_HOME:-$BASE/memory}"
fi

SKILL_DST="$BASE/skills/memory"
echo "==> 安装 skill 到 $SKILL_DST"
mkdir -p "$SKILL_DST/scripts"
cp "$SKILL_SRC/SKILL.md" "$SKILL_DST/SKILL.md"
cp "$SKILL_SRC/scripts/memory.py" "$SKILL_DST/scripts/memory.py"

echo "==> 准备记忆库 $DATA_HOME"
mkdir -p "$DATA_HOME/records" "$DATA_HOME/archive"

if [ ! -f "$DATA_HOME/MEMORY.md" ]; then
  cat > "$DATA_HOME/MEMORY.md" <<'EOF'
# 记忆总览

> 本文件由 `memory.py` 自动重建，不要手改；`private` 记录只列 id 与 key。

（暂无 active 记录）
EOF
fi

if [ ! -f "$DATA_HOME/config.yml" ]; then
  cat > "$DATA_HOME/config.yml" <<'EOF'
defaults:
  limit: 8
  max_bytes: 8192
  include_unverified: true
  include_expired: false
EOF
fi

if [ "$NO_AGENTS" != "1" ]; then
  AGENTS="$BASE/AGENTS.md"
  echo "==> 更新 $AGENTS"
  SCOPE_NOTE="DSH"
  [ "$SHARED" = "1" ] && SCOPE_NOTE="所有支持 AGENTS.md 的 agent"
  DATA_HOME="$DATA_HOME" SKILL_DST="$SKILL_DST" SCOPE_NOTE="$SCOPE_NOTE" python - "$AGENTS" <<'PY'
import os, re, sys, time
agents = sys.argv[1]
data, skill, scope = os.environ["DATA_HOME"], os.environ["SKILL_DST"], os.environ["SCOPE_NOTE"]
block = f"""<!-- dsh-memory:begin（由安装脚本维护，请勿手改标记之间的内容） -->
## 长期记忆（DSH Memory）
- 面向：{scope}。记忆库：`{data}`；项目记忆 `<workspace>/.dsh/memory/`；总览见各自 `MEMORY.md`。
- 涉及历史偏好、项目事实、源码/架构分析结论（含 Harness、插件、profile 等）、既往经验，或「忘了/上次分析过」时，**先检索再回答**：
  `python {skill}/scripts/memory.py search "<关键词>" --limit 8`
- 解释型问题：有 `[已验证]` 命中则优先用记忆；不够或为空再读源码，稳定结论按 memory skill 写入。
- 写入/更新/淘汰走 memory skill（skill 目录内 `SKILL.md`），不要手改 `records/` 与 `.index.json`。
- 只有「稳定、可复用、有来源、会影响决策」才写；推测只存 `verified:false` 并带 evidence。
- 凭证、密码、Token、私钥永不入库。
<!-- dsh-memory:end -->"""
text = open(agents, encoding="utf-8").read() if os.path.exists(agents) else ""
if os.path.exists(agents):
    backup = f"{agents}.bak-{time.strftime('%Y%m%d-%H%M%S')}"
    open(backup, "w", encoding="utf-8").write(text)
    print(f"    已备份 {backup}")
pattern = re.compile(r"<!-- dsh-memory:begin.*?<!-- dsh-memory:end -->", re.S)
text = pattern.sub(lambda _: block, text) if pattern.search(text) else text.rstrip() + "\n\n" + block + "\n"
open(agents, "w", encoding="utf-8").write(text)
PY
fi

echo
echo "安装完成。skill: $SKILL_DST"
echo "            数据: $DATA_HOME"
if [ "$SHARED" = "1" ]; then
  echo "共享模式：其他支持 AGENTS.md + 技能目录的 agent 也会看到这条技能与规则。"
fi
echo "自检：python \"$SKILL_DST/scripts/memory.py\" stats"
