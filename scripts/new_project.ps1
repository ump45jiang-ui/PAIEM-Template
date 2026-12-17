<#
.SYNOPSIS
    基于模板快速创建一个新的 PAIEM 活跃项目 (R2 级安全新建，不覆盖已有项目)。
.EXAMPLE
    .\scripts\new_project.ps1 -Id PRJ-001 -Name SmartController
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^PRJ-\d{3}$')]
    [string]$Id,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_\-\u4e00-\u9fa5]+$')]
    [string]$Name
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PaiemRoot = Split-Path -Parent $ScriptDir
$TemplateDir = Join-Path $PaiemRoot "Templates\Project_Template"
$FolderName = "{0}_{1}" -f $Id, $Name
$TargetDir = Join-Path $PaiemRoot ("Projects\Active\{0}" -f $FolderName)

if (Test-Path -LiteralPath $TargetDir) {
    throw "项目目录已存在，已阻止覆盖：$TargetDir"
}

# 检查是否已有同编号项目
$existingId = Get-ChildItem -LiteralPath (Join-Path $PaiemRoot "Projects") -Recurse -Directory -Filter "$Id*" -ErrorAction SilentlyContinue
if ($existingId) {
    throw "编号冲突：项目中已存在以 $Id 开头的目录 ($($existingId[0].FullName))，请递增编号！"
}

Copy-Item -LiteralPath $TemplateDir -Destination $TargetDir -Recurse

$today = Get-Date -Format "yyyy-MM-dd"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

foreach ($md in (Get-ChildItem -LiteralPath $TargetDir -Recurse -Filter "*.md" -File)) {
    $text = Get-Content -LiteralPath $md.FullName -Raw -Encoding UTF8
    $text = $text.Replace("PRJ-XXX", $Id).Replace("<项目名称>", $Name).Replace("<RepoName>", $Name).Replace("YYYY-MM-DD", $today)
    [System.IO.File]::WriteAllText($md.FullName, $text, $utf8NoBom)
}

Write-Host "[OK] 已创建项目目录：$TargetDir" -ForegroundColor Green
Write-Host "请记得将 $Id 登记到 00_HOME.md 和 Projects\INDEX.md 中（或让本地 agy 自动补登并汇报）。" -ForegroundColor Cyan
