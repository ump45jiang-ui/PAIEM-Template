<#
.SYNOPSIS
    PAIEM V3.1 Stable 首次初始化脚本 (Git 仓库 + pre-commit 密钥拦截 + 资产目录与环境变量)。
.DESCRIPTION
    解压 PAIEM_V3.1_Stable.zip 到 C:\PAIEM 后，在 C:\PAIEM 目录运行一次即可：
    .\scripts\setup_git_and_env.ps1
#>
param(
    [string]$CodeRoot = "C:\Code",
    [string]$AssetsRoot = "C:\Engineering_Assets",
    [switch]$SkipEnvVar
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PaiemRoot = Split-Path -Parent $ScriptDir

Write-Host ">>> PAIEM 主库路径：$PaiemRoot" -ForegroundColor Cyan

# 1. 创建分离的代码目录与大型硬件资产目录
foreach ($dir in @(
    $CodeRoot,
    $AssetsRoot,
    (Join-Path $AssetsRoot "Datasheets"),
    (Join-Path $AssetsRoot "PCB"),
    (Join-Path $AssetsRoot "CAD"),
    (Join-Path $AssetsRoot "Oscilloscope"),
    (Join-Path $AssetsRoot "3D_Models"),
    (Join-Path $AssetsRoot "Firmware_Archives")
)) {
    if (!(Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Write-Host "[NEW] 创建目录：$dir" -ForegroundColor Green
    }
}

# 2. 配置用户级环境变量 PAIEM_ASSETS_ROOT
if (-not $SkipEnvVar) {
    [Environment]::SetEnvironmentVariable("PAIEM_ASSETS_ROOT", $AssetsRoot, "User")
    $env:PAIEM_ASSETS_ROOT = $AssetsRoot
    Write-Host "[OK] 已设置用户环境变量 PAIEM_ASSETS_ROOT = $AssetsRoot (重开终端后全局生效)" -ForegroundColor Green
}

# 3. 初始化 Git 仓库与中文文件名显示
Push-Location $PaiemRoot
try {
    if (!(Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host "[WARN] 未检测到 git 命令，请先安装 Git for Windows 后重新运行本脚本。" -ForegroundColor Yellow
        exit 1
    }

    if (!(Test-Path -LiteralPath (Join-Path $PaiemRoot ".git"))) {
        git init | Out-Null
        Write-Host "[OK] 已初始化本地 Git 仓库。" -ForegroundColor Green
    } else {
        Write-Host "[SKIP] 已存在 .git 目录，保留现有历史。" -ForegroundColor Yellow
    }

    # 让中文文件名正常显示，避免八进制转义乱码
    git config core.quotepath false

    # 4. 安装 Git pre-commit 密钥拦截钩子
    $hooksDir = Join-Path $PaiemRoot ".git\hooks"
    if (!(Test-Path -LiteralPath $hooksDir)) {
        New-Item -ItemType Directory -Path $hooksDir -Force | Out-Null
    }
    $preCommitPath = Join-Path $hooksDir "pre-commit"
    $hookContent = @"
#!/bin/sh
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "scripts/scan_secrets.ps1" -StagedOnly
exit `$?
"@
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($preCommitPath, $hookContent.Replace("`r`n", "`n"), $utf8NoBom)
    Write-Host "[OK] 已安装 Git pre-commit 敏感信息拦截钩子。" -ForegroundColor Green

    # 5. 检查是否已有首次提交
    $hasCommit = $true
    git rev-parse --verify HEAD 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { $hasCommit = $false }

    if (-not $hasCommit) {
        git add .
        git commit -m "chore: initialize PAIEM V3.1 Stable repository"
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] 已完成首次 Git 提交！" -ForegroundColor Green
        } else {
            Write-Host "[WARN] 首次提交未完成（如首次使用 Git，请先执行 git config --global user.name 和 user.email 后再手动 commit）。" -ForegroundColor Yellow
        }
    }
} finally {
    Pop-Location
}

Write-Host ""
Write-Host "PAIEM V3.1 Stable 初始化完成！下一步建议：" -ForegroundColor Cyan
Write-Host "1. 新建你的第一个真实项目：.\scripts\new_project.ps1 -Id PRJ-001 -Name YourProject"
Write-Host "2. 绑定一个私有远程 Git 仓库用于历史备份：git remote add origin <你的私有仓库URL>"
Write-Host "3. 先用 -DryRun 预演云端镜像同步：.\scripts\sync_mirror.ps1 -MirrorDir 'G:\My Drive\PAIEM_Mirror' -DryRun"
