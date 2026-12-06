param(
    [string]$DshHome = (Join-Path $env:USERPROFILE ".dsh"),
    [string]$AgentsHome = "",
    [string]$DataHome = "",
    [switch]$Shared,
    [switch]$NoAgents
)

# 本脚本的提示文案是中文，且依赖 PowerShell 7 的 UTF-8 默认行为。
# Windows PowerShell 5.1 即使能读到 BOM，也仍会按系统代码页处理子进程输出，
# 与 memory.py 的 UTF-8 约定冲突，因此在这里明确拒绝，而不是留下半装状态。
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host "本脚本需要 PowerShell 7（pwsh），当前版本：$($PSVersionTable.PSVersion)" -ForegroundColor Red
    Write-Host "请改用：pwsh -File `"$PSCommandPath`"" -ForegroundColor Yellow
    Write-Host "安装 PowerShell 7：winget install --id Microsoft.PowerShell" -ForegroundColor Yellow
    exit 1
}

$ErrorActionPreference = "Stop"

$skillSrc = Join-Path $PSScriptRoot "skill"
if (-not (Test-Path (Join-Path $skillSrc "SKILL.md"))) {
    $fromRepo = Join-Path $PSScriptRoot "..\skills\memory"
    if (Test-Path (Join-Path $fromRepo "SKILL.md")) {
        $skillSrc = (Resolve-Path $fromRepo).Path
        Write-Host "    （从仓库源码目录安装：$skillSrc）"
    } else {
        throw "找不到 skill：请在本目录解压 zip（含 skill/），或在完整 clone 的仓库里运行 packaging\install.ps1"
    }
}

# DSH 专用：skill 装到 ~/.dsh/skills，规则写 ~/.dsh/AGENTS.md
# 通用：skill 装到 ~/.agents/skills，规则写 ~/.agents/AGENTS.md（DSH 也会读这条链）
if ($Shared) {
    if (-not $AgentsHome) { $AgentsHome = Join-Path $env:USERPROFILE ".agents" }
    $base = $AgentsHome
    if (-not $DataHome) { $DataHome = Join-Path $base "memory" }
} else {
    $base = $DshHome
    if (-not $DataHome) { $DataHome = Join-Path $base "memory" }
}

$skillDst = Join-Path $base "skills\memory"

Write-Host "==> 安装 skill 到 $skillDst"
New-Item -ItemType Directory -Force -Path $skillDst | Out-Null
Copy-Item (Join-Path $skillSrc "SKILL.md") (Join-Path $skillDst "SKILL.md") -Force
New-Item -ItemType Directory -Force -Path (Join-Path $skillDst "scripts") | Out-Null
Copy-Item (Join-Path $skillSrc "scripts\memory.py") (Join-Path $skillDst "scripts\memory.py") -Force

Write-Host "==> 准备记忆库 $DataHome"
foreach ($sub in @("records", "archive")) {
    New-Item -ItemType Directory -Force -Path (Join-Path $DataHome $sub) | Out-Null
}

$memoryMd = Join-Path $DataHome "MEMORY.md"
if (-not (Test-Path $memoryMd)) {
    @"
# 记忆总览

> 本文件由 ``memory.py`` 自动重建，不要手改；``private`` 记录只列 id 与 key。

（暂无 active 记录）
"@ | Set-Content -Path $memoryMd -Encoding utf8
}

$configYml = Join-Path $DataHome "config.yml"
if (-not (Test-Path $configYml)) {
    @"
defaults:
  limit: 8
  max_bytes: 8192
  include_unverified: true
  include_expired: false
"@ | Set-Content -Path $configYml -Encoding utf8
}

if (-not $NoAgents) {
    $agents = Join-Path $base "AGENTS.md"
    $scriptPath = (Join-Path $skillDst "scripts\memory.py") -replace "\\", "/"
    $scopeNote = if ($Shared) { "所有支持 AGENTS.md 的 agent" } else { "DSH" }
    $block = @"
<!-- dsh-memory:begin（由安装脚本维护，请勿手改标记之间的内容） -->
## 长期记忆（DSH Memory）
- 面向：$scopeNote。记忆库：``$DataHome``；项目记忆 `<workspace>/.dsh/memory/`；总览见各自 ``MEMORY.md``。
- 涉及历史偏好、项目事实、源码/架构分析结论（含 Harness、插件、profile 等）、既往经验，或「忘了/上次分析过」时，**先检索再回答**：
  ``python $scriptPath search "<关键词>" --limit 8``
- 解释型问题：有 ``[已验证]`` 命中则优先用记忆；不够或为空再读源码，稳定结论按 memory skill 写入。
- 写入/更新/淘汰走 memory skill（skill 目录内 ``SKILL.md``），不要手改 ``records/`` 与 ``.index.json``。
- 只有「稳定、可复用、有来源、会影响决策」才写；推测只存 ``verified:false`` 并带 evidence。
- 凭证、密码、Token、私钥永不入库。
<!-- dsh-memory:end -->
"@

    Write-Host "==> 更新 $agents"
    if (Test-Path $agents) {
        $backup = "$agents.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item $agents $backup
        Write-Host "    已备份 $backup"
        $text = Get-Content $agents -Raw -Encoding utf8
    } else {
        $text = ""
    }
    $pattern = "(?s)<!-- dsh-memory:begin.*?<!-- dsh-memory:end -->"
    if ($text -match $pattern) {
        $text = [regex]::Replace($text, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $block })
    } else {
        $separator = if ($text.Trim().Length -gt 0) { "`r`n`r`n" } else { "" }
        $text = $text.TrimEnd() + $separator + $block + "`r`n"
    }
    Set-Content -Path $agents -Value $text -Encoding utf8 -NoNewline
}

Write-Host ""
Write-Host "安装完成。skill: $skillDst"
Write-Host "            数据: $DataHome"
Write-Host ""
if ($Shared) {
    Write-Host "共享模式：其他支持 AGENTS.md + 技能目录的 agent 也会看到这条技能与规则。"
    Write-Host "DSH 读取 ~/.agents/AGENTS.md 与 ~/.agents/skills，同样生效。"
    Write-Host ""
}
Write-Host "自检（新开一个终端）："
Write-Host "  python `"$skillDst\scripts\memory.py`" stats"
