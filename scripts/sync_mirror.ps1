<#
.SYNOPSIS
    PAIEM V3.1 Stable 安全单向云端镜像 & Notebook 汇总包生成脚本。
.DESCRIPTION
    1. 同步前强制运行 scan_secrets.ps1，发现疑似密钥立即中止。
    2. 对目标镜像路径做安全校验，严禁对盘符根目录或非专用目录执行 /MIR。

# [V3.1.1 安全加固] 验证目标目录身份标记，防止 /MIR 误删非 PAIEM 目录
$markerFile = Join-Path $MirrorDir ".paiem-mirror-id"
if (Test-Path $MirrorDir) {
    $existingItems = Get-ChildItem -Path $MirrorDir -Force -ErrorAction SilentlyContinue
    $hasIdentity = (Test-Path $markerFile) -or (Test-Path (Join-Path $MirrorDir "AGENTS.md"))
    if ($existingItems.Count -gt 0 -and -not $hasIdentity) {
        throw "安全拦截：目标目录 [$MirrorDir] 非空且不含 .paiem-mirror-id 或 AGENTS.md 身份标记，已拒绝执行 /MIR 以防误删无关数据！"
    }
}
if (-not $DryRun) {
    if (-not (Test-Path $MirrorDir)) { New-Item -ItemType Directory -Path $MirrorDir -Force | Out-Null }
    if (-not (Test-Path $markerFile)) {
        "PAIEM_MIRROR_MARKER`nSource: $PaiemRoot`nCreated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Set-Content -Path $markerFile -Encoding UTF8
    }
}
    3. 支持 -DryRun (对应 robocopy /L 预演)，首次同步务必先加 -DryRun 检查！
    4. 排除 .git、logs 与 _Notebook_Bundles 后单向镜像至 Google Drive 专用目录。
    5. 自动将 Knowledge/ 与活跃项目台账/ACTIVE 方案打包为 2 份干净的 Notebook 汇总 Markdown，降低语义检索刷新摩擦。
.EXAMPLE
    .\scripts\sync_mirror.ps1 -MirrorDir "G:\My Drive\PAIEM_Mirror" -DryRun
    .\scripts\sync_mirror.ps1 -MirrorDir "G:\My Drive\PAIEM_Mirror"
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$MirrorDir,
    [switch]$DryRun,
    [switch]$SkipBundles
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PaiemRoot = Split-Path -Parent $ScriptDir
$GitShortSha = (git -C $PaiemRoot rev-parse --short HEAD 2>$null)
if (-not $GitShortSha) { $GitShortSha = 'N/A' }

$ScanScript = Join-Path $ScriptDir "scan_secrets.ps1"

# --- 安全校验 1：防误删无辜目录 ---
$cleanMirror = $MirrorDir.TrimEnd('\', '/')
if ($cleanMirror.Length -le 3 -or $cleanMirror -match '^[A-Za-z]:$') {
    throw "安全拦截：禁止将盘符根目录 ($MirrorDir) 作为镜像目标！"
}
$leafName = Split-Path -Leaf $cleanMirror
if ($leafName -notmatch '(?i)(PAIEM|Mirror)') {
    throw "安全拦截：为防止 /MIR 误删其他文件，目标目录名 ('$leafName') 必须包含 'PAIEM' 或 'Mirror' (例如 G:\My Drive\PAIEM_Mirror)。"
}
if ($cleanMirror.ToLowerInvariant().StartsWith($PaiemRoot.ToLowerInvariant())) {
    throw "安全拦截：镜像目录不能位于本地主库 ($PaiemRoot) 内部！"
}

# --- 安全校验 2：同步前敏感信息扫描 ---
Write-Host ">>> [1/3] 正在执行同步前敏感信息检查..." -ForegroundColor Cyan
& $ScanScript -TargetDir $PaiemRoot
if ($LASTEXITCODE -ne 0) {
    throw "敏感信息扫描未通过，已中止云端同步！"
}

# 准备日志目录
$LogDir = Join-Path $PaiemRoot "logs"
if (!(Test-Path -LiteralPath $LogDir)) {
    New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
}
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$LogFile = Join-Path $LogDir ("sync_{0}.log" -f $Timestamp)

if (!(Test-Path -LiteralPath $cleanMirror)) {
    if ($DryRun) {
        Write-Host "[DryRun] 目标目录尚不存在，正式执行时将创建：$cleanMirror" -ForegroundColor Yellow
    } else {
        New-Item -ItemType Directory -Path $cleanMirror -Force | Out-Null
    }
}


# [V3.1.1 安全加固] 验证目标目录身份标记，防止 /MIR 误删非 PAIEM 目录
$markerFile = Join-Path $MirrorDir ".paiem-mirror-id"
if (Test-Path $MirrorDir) {
    $existingItems = Get-ChildItem -Path $MirrorDir -Force -ErrorAction SilentlyContinue
    $hasIdentity = (Test-Path $markerFile) -or (Test-Path (Join-Path $MirrorDir "AGENTS.md"))
    if ($existingItems.Count -gt 0 -and -not $hasIdentity) {
        throw "安全拦截：目标目录 [$MirrorDir] 非空且不含 .paiem-mirror-id 或 AGENTS.md 身份标记，已拒绝执行 /MIR 以防误删无关数据！"
    }
}
if (-not $DryRun) {
    if (-not (Test-Path $MirrorDir)) { New-Item -ItemType Directory -Path $MirrorDir -Force | Out-Null }
    if (-not (Test-Path $markerFile)) {
        "PAIEM_MIRROR_MARKER`nSource: $PaiemRoot`nCreated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Set-Content -Path $markerFile -Encoding UTF8
    }
}
# --- 步骤 2：Robocopy 单向镜像 (排除 .git / logs / _Notebook_Bundles) ---
Write-Host ">>> [2/3] 正在执行单向镜像 ($PaiemRoot -> $cleanMirror)..." -ForegroundColor Cyan
$roboArgs = @(
    $PaiemRoot,
    $cleanMirror,
    "/MIR",
    "/XD", ".git", "logs", "_Notebook_Bundles", ".vscode", ".idea", "node_modules", "__pycache__",
    "/XF", ".paiem-mirror-id", "*.key", "*.pem", ".env", ".env.*", "*.log", "*.tmp",
    "/R:2", "/W:2",
    "/NP", "/NDL",
    "/UNILOG+:$LogFile"
)
if ($DryRun) {
    $roboArgs += "/L"
    Write-Host "[DryRun 模式] 仅预演 (/L)，不会改动任何目标文件！" -ForegroundColor Yellow
}


# [V3.1.1 安全加固] 验证目标目录身份标记，防止 /MIR 误删非 PAIEM 目录
$markerFile = Join-Path $MirrorDir ".paiem-mirror-id"
if (Test-Path $MirrorDir) {
    $existingItems = Get-ChildItem -Path $MirrorDir -Force -ErrorAction SilentlyContinue
    $hasIdentity = (Test-Path $markerFile) -or (Test-Path (Join-Path $MirrorDir "AGENTS.md"))
    if ($existingItems.Count -gt 0 -and -not $hasIdentity) {
        throw "安全拦截：目标目录 [$MirrorDir] 非空且不含 .paiem-mirror-id 或 AGENTS.md 身份标记，已拒绝执行 /MIR 以防误删无关数据！"
    }
}
if (-not $DryRun) {
    if (-not (Test-Path $MirrorDir)) { New-Item -ItemType Directory -Path $MirrorDir -Force | Out-Null }
    if (-not (Test-Path $markerFile)) {
        "PAIEM_MIRROR_MARKER`nSource: $PaiemRoot`nCreated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Set-Content -Path $markerFile -Encoding UTF8
    }
}
& robocopy @roboArgs | Out-Null
$rc = $LASTEXITCODE

# [V3.1.1 安全加固] 验证目标目录身份标记，防止 /MIR 误删非 PAIEM 目录
$markerFile = Join-Path $MirrorDir ".paiem-mirror-id"
if (Test-Path $MirrorDir) {
    $existingItems = Get-ChildItem -Path $MirrorDir -Force -ErrorAction SilentlyContinue
    $hasIdentity = (Test-Path $markerFile) -or (Test-Path (Join-Path $MirrorDir "AGENTS.md"))
    if ($existingItems.Count -gt 0 -and -not $hasIdentity) {
        throw "安全拦截：目标目录 [$MirrorDir] 非空且不含 .paiem-mirror-id 或 AGENTS.md 身份标记，已拒绝执行 /MIR 以防误删无关数据！"
    }
}
if (-not $DryRun) {
    if (-not (Test-Path $MirrorDir)) { New-Item -ItemType Directory -Path $MirrorDir -Force | Out-Null }
    if (-not (Test-Path $markerFile)) {
        "PAIEM_MIRROR_MARKER`nSource: $PaiemRoot`nCreated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Set-Content -Path $markerFile -Encoding UTF8
    }
}
# Robocopy 规范：0-7 属于正常/已复制/有差异；>= 8 表示发生严重错误
if ($rc -ge 8) {

# [V3.1.1 安全加固] 验证目标目录身份标记，防止 /MIR 误删非 PAIEM 目录
$markerFile = Join-Path $MirrorDir ".paiem-mirror-id"
if (Test-Path $MirrorDir) {
    $existingItems = Get-ChildItem -Path $MirrorDir -Force -ErrorAction SilentlyContinue
    $hasIdentity = (Test-Path $markerFile) -or (Test-Path (Join-Path $MirrorDir "AGENTS.md"))
    if ($existingItems.Count -gt 0 -and -not $hasIdentity) {
        throw "安全拦截：目标目录 [$MirrorDir] 非空且不含 .paiem-mirror-id 或 AGENTS.md 身份标记，已拒绝执行 /MIR 以防误删无关数据！"
    }
}
if (-not $DryRun) {
    if (-not (Test-Path $MirrorDir)) { New-Item -ItemType Directory -Path $MirrorDir -Force | Out-Null }
    if (-not (Test-Path $markerFile)) {
        "PAIEM_MIRROR_MARKER`nSource: $PaiemRoot`nCreated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Set-Content -Path $markerFile -Encoding UTF8
    }
}
    Write-Host "[ERROR] Robocopy 同步失败，退出码：$rc。请检查日志：$LogFile" -ForegroundColor Red
    exit $rc
}

# [V3.1.1 安全加固] 验证目标目录身份标记，防止 /MIR 误删非 PAIEM 目录
$markerFile = Join-Path $MirrorDir ".paiem-mirror-id"
if (Test-Path $MirrorDir) {
    $existingItems = Get-ChildItem -Path $MirrorDir -Force -ErrorAction SilentlyContinue
    $hasIdentity = (Test-Path $markerFile) -or (Test-Path (Join-Path $MirrorDir "AGENTS.md"))
    if ($existingItems.Count -gt 0 -and -not $hasIdentity) {
        throw "安全拦截：目标目录 [$MirrorDir] 非空且不含 .paiem-mirror-id 或 AGENTS.md 身份标记，已拒绝执行 /MIR 以防误删无关数据！"
    }
}
if (-not $DryRun) {
    if (-not (Test-Path $MirrorDir)) { New-Item -ItemType Directory -Path $MirrorDir -Force | Out-Null }
    if (-not (Test-Path $markerFile)) {
        "PAIEM_MIRROR_MARKER`nSource: $PaiemRoot`nCreated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Set-Content -Path $markerFile -Encoding UTF8
    }
}
Write-Host ("[OK] Robocopy 完成 (退出码: {0})，详细日志：{1}" -f $rc, $LogFile) -ForegroundColor Green

# --- 步骤 3：生成 Gemini Notebook 精简汇总包 ---
if (-not $SkipBundles) {
    Write-Host ">>> [3/3] 正在生成 Notebook 语义检索汇总包..." -ForegroundColor Cyan
    $BundleDir = Join-Path $cleanMirror "_Notebook_Bundles"

    function Build-Bundle {
        param(
            [string]$Title,
            [System.IO.FileInfo[]]$Files,
            [string]$OutPath
        )
        $sb = New-Object System.Text.StringBuilder
        $nowStr = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        [void]$sb.AppendLine("# $Title")
        [void]$sb.AppendLine("> 自动生成时间：$nowStr | 来源主库：$PaiemRoot (Commit: $GitShortSha) (仅用于只读语义检索，核实请回本地原文)")
        [void]$sb.AppendLine("")

        $included = 0
        foreach ($f in $Files) {
            $raw = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ([string]::IsNullOrWhiteSpace($raw)) { continue }
            # 过滤已废弃或已被替代的旧方案文档，防僵尸记忆污染
            if ($raw -match '(?m)(?:当前状态|status)\s*[:：].*?\b(DEPRECATED|SUPERSEDED|REJECTED)\b') { continue }

            $relPath = $f.FullName.Substring($PaiemRoot.Length).TrimStart('\')
            [void]$sb.AppendLine("---")
            [void]$sb.AppendLine("")
            [void]$sb.AppendLine("## [SOURCE] $relPath")
            [void]$sb.AppendLine("")
            [void]$sb.AppendLine($raw.Trim())
            [void]$sb.AppendLine("")
            $included++
        }

        if ($DryRun) {
            Write-Host ("[DryRun] 预计生成汇总包：{0} (包含 {1} 份文件)" -f $OutPath, $included) -ForegroundColor Yellow
        } else {
            if (!(Test-Path -LiteralPath $BundleDir)) {
                New-Item -ItemType Directory -Path $BundleDir -Force | Out-Null
            }
            $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
            [System.IO.File]::WriteAllText($OutPath, $sb.ToString(), $utf8NoBom)
            Write-Host ("[OK] 已生成汇总包：{0} (包含 {1} 份文件)" -f $OutPath, $included) -ForegroundColor Green
        }
    }

    # 汇总包 1：全局跨项目知识库
    $knowFiles = Get-ChildItem -LiteralPath (Join-Path $PaiemRoot "Knowledge") -Recurse -Filter "*.md" -File -ErrorAction SilentlyContinue | Sort-Object FullName
    Build-Bundle -Title "PAIEM 全局知识库汇总包 (Knowledge)" -Files $knowFiles -OutPath (Join-Path $BundleDir "01_Knowledge_Bundle.md")

    # 汇总包 2：活跃项目的台账 (01_LEDGER.md) 与有效技术方案 (02_SPECS/*.md) —— 刻意排除热状态 00_STATE.md
    $activeDir = Join-Path $PaiemRoot "Projects\Active"
    $projFiles = Get-ChildItem -LiteralPath $activeDir -Recurse -Filter "*.md" -File -ErrorAction SilentlyContinue | Where-Object {
        ($_.Name -ieq "01_LEDGER.md") -or ($_.FullName -match '[\\/]02_SPECS[\\/]')
    } | Sort-Object FullName
    Build-Bundle -Title "PAIEM 活跃项目台账与有效规范汇总包 (Active Projects)" -Files $projFiles -OutPath (Join-Path $BundleDir "02_Active_Projects_Bundle.md")
}

Write-Host ""
Write-Host "================ 同步完成提醒 ================" -ForegroundColor Cyan
Write-Host "1. 镜像 != 备份：请定期执行 'git push' 推送至私有远程 Git 仓库，并定期冷备。"
Write-Host "2. 如汇总包内容有新增，请按需在 Gemini Notebook 中更新/刷新对应汇总来源。"
Write-Host "==============================================" -ForegroundColor Cyan
