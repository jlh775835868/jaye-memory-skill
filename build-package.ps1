param(
    [string]$Version = "0.0.4"
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$dist = Join-Path $root "dist"
$stage = Join-Path $dist "_stage"

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $stage "skill\scripts") | Out-Null

Copy-Item (Join-Path $root "skills\memory\SKILL.md") (Join-Path $stage "skill\SKILL.md")
Copy-Item (Join-Path $root "skills\memory\scripts\memory.py") (Join-Path $stage "skill\scripts\memory.py")
foreach ($name in @("install.ps1", "install.sh", "uninstall.ps1", "README.md")) {
    Copy-Item (Join-Path $root "packaging\$name") (Join-Path $stage $name)
}
Set-Content -Path (Join-Path $stage "VERSION") -Value $Version -Encoding utf8

$zip = Join-Path $dist "dsh-memory-skill-$Version.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zip -CompressionLevel Optimal

$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
$size = (Get-Item $zip).Length
Remove-Item $stage -Recurse -Force

Write-Host "打包完成：$zip"
Write-Host "大小：$size 字节"
Write-Host "SHA256：$hash"
