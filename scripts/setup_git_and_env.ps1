<#
.SYNOPSIS
    PAIEM V3.1 Stable 首次初始化脚本 (Git 仓库 + pre-commit 密钥拦截 + 资产目录与环境变量)。
.DESCRIPTION
    在克隆好的本地 PAIEM 根目录运行一次即可：
    .\scripts\setup_git_and_env.ps1
#>
param(
    [string]$CodeRoot = "",
    [string]$AssetsRoot = "",
    [switch]$SkipEnvVar
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$PaiemRoot   = Split-Path -Parent $ScriptDir
$ParentRoot  = Split-Path -Parent $PaiemRoot
if ([string]::IsNullOrWhiteSpace($CodeRoot))   { $CodeRoot   = Join-Path $ParentRoot "Code" }
if ([string]::IsNullOrWhiteSpace($AssetsRoot)) { $AssetsRoot = Join-Path $ParentRoot "Engineering_Assets" }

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

    git config core.quotepath false

    # 4. 安装 Git pre-commit 密钥拦截钩子（若已有自定义钩子则先自动备份）
    $hooksDir = Join-Path $PaiemRoot ".git\hooks"
    if (!(Test-Path -LiteralPath $hooksDir)) {
        New-Item -ItemType Directory -Path $hooksDir -Force | Out-Null
    }
    $preCommitPath = Join-Path $hooksDir "pre-commit"
    $hookContent = "#!/bin/sh`n# PAIEM_MANAGED_PRE_COMMIT (Managed by PAIEM; do not add custom commands here)`npowershell.exe -NoProfile -ExecutionPolicy Bypass -File `"scripts/scan_secrets.ps1`" -StagedOnly`nexit `$?`n"
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)

    if (Test-Path -LiteralPath $preCommitPath) {
        $existingHook = Get-Content -LiteralPath $preCommitPath -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($existingHook -match 'PAIEM_MANAGED_PRE_COMMIT') {
            [System.IO.File]::WriteAllText($preCommitPath, $hookContent, $utf8NoBom)
            Write-Host "[OK] 已更新 PAIEM 托管的 Git pre-commit 敏感信息拦截钩子。" -ForegroundColor Green
        } else {
            Write-Host "[WARN] 检测到已有自定义 pre-commit 钩子，已完整保留且未覆盖！" -ForegroundColor Yellow
            Write-Host "       请手动将以下调用追加到你的 .git/hooks/pre-commit 中：" -ForegroundColor Yellow
            Write-Host '       powershell.exe -NoProfile -ExecutionPolicy Bypass -File "scripts/scan_secrets.ps1" -StagedOnly || exit 1' -ForegroundColor Yellow
        }
    } else {
        [System.IO.File]::WriteAllText($preCommitPath, $hookContent, $utf8NoBom)
        Write-Host "[OK] 已安装 Git pre-commit 敏感信息拦截钩子。" -ForegroundColor Green
    }

    # 5. 安全检查是否已有首次提交（避免空仓库报红字）
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    git rev-parse --verify HEAD 2>$null | Out-Null
    $hasCommit = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = $prevPref

    if (-not $hasCommit) {
        Write-Host ">>> 首次提交前执行独立敏感信息扫描..." -ForegroundColor Cyan
        & (Join-Path $ScriptDir "scan_secrets.ps1") -TargetDir $PaiemRoot
        if ($LASTEXITCODE -ne 0) {
            throw "敏感信息扫描未通过，已中止首次自动提交！"
        }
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
Write-Host "3. 先用 -DryRun 预演云端镜像同步：.\scripts\sync_mirror.ps1 -MirrorDir '<Your_Cloud_Drive>\PAIEM_Mirror' -DryRun"