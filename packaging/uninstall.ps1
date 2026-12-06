param(
    [string]$DshHome = (Join-Path $env:USERPROFILE ".dsh"),
    [string]$AgentsHome = "",
    [string]$DataHome = "",
    [switch]$Shared,
    [switch]$PurgeData
)

# 同 install.ps1：中文提示与 UTF-8 约定需要 PowerShell 7，5.1 直接拒绝而不是半执行。
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host "本脚本需要 PowerShell 7（pwsh），当前版本：$($PSVersionTable.PSVersion)" -ForegroundColor Red
    Write-Host "请改用：pwsh -File `"$PSCommandPath`"" -ForegroundColor Yellow
    Write-Host "安装 PowerShell 7：winget install --id Microsoft.PowerShell" -ForegroundColor Yellow
    exit 1
}

$ErrorActionPreference = "Stop"

if ($Shared) {
    if (-not $AgentsHome) { $AgentsHome = Join-Path $env:USERPROFILE ".agents" }
    $base = $AgentsHome
    if (-not $DataHome) { $DataHome = Join-Path $base "memory" }
} else {
    $base = $DshHome
    if (-not $DataHome) { $DataHome = Join-Path $base "memory" }
}

$skillDst = Join-Path $base "skills\memory"
if (Test-Path $skillDst) {
    Remove-Item $skillDst -Recurse -Force
    Write-Host "已删除 skill：$skillDst"
} else {
    Write-Host "skill 不存在：$skillDst"
}

$agents = Join-Path $base "AGENTS.md"
if (Test-Path $agents) {
    $text = Get-Content $agents -Raw -Encoding utf8
    if ($text -match "(?s)<!-- dsh-memory:begin.*?<!-- dsh-memory:end -->") {
        $backup = "$agents.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item $agents $backup
        $text = [regex]::Replace($text, "(?s)<!-- dsh-memory:begin.*?<!-- dsh-memory:end -->\r?\n?", "")
        Set-Content -Path $agents -Value $text.TrimEnd() -Encoding utf8 -NoNewline
        Write-Host "已移除 AGENTS.md 导航片段（备份：$backup）"
    }
}

if ($PurgeData) {
    $resolved = [System.IO.Path]::GetFullPath($DataHome)
    $userProfilePath = [System.IO.Path]::GetFullPath($env:USERPROFILE)
    $basePath = [System.IO.Path]::GetFullPath($base)
    if ($resolved -eq $userProfilePath -or $resolved -eq $basePath -or $resolved.Length -le 3) {
        throw "拒绝删除可疑路径：$resolved"
    }
    if (Test-Path $resolved) {
        Remove-Item $resolved -Recurse -Force
        Write-Host "已删除记忆库：$resolved"
    }
} else {
    Write-Host "记忆库保留在：$DataHome（要删除加 -PurgeData）"
}
