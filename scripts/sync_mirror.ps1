<#
.SYNOPSIS
    PAIEM V3.1 Stable 安全单向云端镜像 & Notebook 汇总包生成脚本。
.DESCRIPTION
    1. 同步前强制运行 scan_secrets.ps1，发现疑似密钥立即中止。
    2. 对目标镜像路径做严格安全校验（禁止盘符根目录、禁止主库子目录、非空目录必须校验 .paiem-mirror-id 来源匹配）。
    3. 支持 -DryRun (对应 robocopy /L 预演)，首次同步务必先加 -DryRun 检查。
    4. 排除 .git、logs 与 _Notebook_Bundles 后单向镜像至专用目录。
    5. 自动打包全局 Knowledge 与活跃项目台账/有效规范，附带 Git Commit SHA 与工作区状态。
.EXAMPLE
    .\scripts\sync_mirror.ps1 -MirrorDir "<Your_Cloud_Drive>\PAIEM_Mirror" -DryRun
    .\scripts\sync_mirror.ps1 -MirrorDir "<Your_Cloud_Drive>\PAIEM_Mirror"
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$MirrorDir,
    [switch]$DryRun,
    [switch]$SkipBundles
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$PaiemRoot  = [System.IO.Path]::GetFullPath((Split-Path -Parent $ScriptDir)).TrimEnd('\', '/')
$ScanScript = Join-Path $ScriptDir "scan_secrets.ps1"

function Test-PaiemMirrorTarget {
    param(
        [string]$TargetPath,
        [string]$ExpectedSource
    )

    if ($TargetPath.Length -le 3 -or $TargetPath -match '^[A-Za-z]:$') {
        throw "安全拦截：禁止将盘符根目录 ($TargetPath) 作为镜像目标！"
    }

    $leafName = Split-Path -Leaf $TargetPath
    if ($leafName -notmatch '(?i)(PAIEM|Mirror)') {
        throw "安全拦截：目标目录名 ('$leafName') 必须包含 'PAIEM' 或 'Mirror'，防止 /MIR 误删无关目录。"
    }

    $normTarget = $TargetPath.ToLowerInvariant()
    $normSource = $ExpectedSource.ToLowerInvariant()
    if ($normTarget -eq $normSource -or $normTarget.StartsWith($normSource + [System.IO.Path]::DirectorySeparatorChar)) {
        throw "安全拦截：镜像目录不能位于本地主库 ($ExpectedSource) 内部！"
    }

    if (Test-Path -LiteralPath $TargetPath) {
        $existingItems = @(Get-ChildItem -LiteralPath $TargetPath -Force -ErrorAction SilentlyContinue)
        if ($existingItems.Count -gt 0) {
            $markerFile = Join-Path $TargetPath ".paiem-mirror-id"
            if (!(Test-Path -LiteralPath $markerFile)) {
                throw "安全拦截：目标目录 [$TargetPath] 非空且缺少专用身份标记 .paiem-mirror-id，拒绝执行 /MIR！"
            }
            $markerRaw = Get-Content -LiteralPath $markerFile -Raw -Encoding UTF8
            if ($markerRaw -notmatch "(?m)^Source:\s*$([regex]::Escape($ExpectedSource))\s*$") {
                throw "安全拦截：目标目录 [$TargetPath] 的 .paiem-mirror-id 来源与当前主库 ($ExpectedSource) 不匹配，拒绝覆盖！"
            }
        }
    }
    return $true
}

# --- 安全校验 1：验证镜像目标身份 ---
$cleanMirror = [System.IO.Path]::GetFullPath($MirrorDir).TrimEnd('\', '/')
Test-PaiemMirrorTarget -TargetPath $cleanMirror -ExpectedSource $PaiemRoot | Out-Null

# --- 安全校验 2：同步前敏感信息扫描 ---
Write-Host ">>> [1/3] 正在执行同步前敏感信息检查..." -ForegroundColor Cyan
& $ScanScript -TargetDir $PaiemRoot
if ($LASTEXITCODE -ne 0) {
    throw "敏感信息扫描未通过，已中止云端同步！"
}

# 获取当前 Git 版本与工作区状态
$prevPref = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$GitShortSha = (git -C $PaiemRoot rev-parse --short HEAD 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($GitShortSha)) { $GitShortSha = "N/A" }
$gitDirty = git -C $PaiemRoot status --porcelain 2>$null
$WorkingTreeState = if ($LASTEXITCODE -ne 0) {
    "unknown (not a valid Git repository)"
} elseif ($gitDirty) {
    "dirty (uncommitted changes)"
} else {
    "clean"
}
$ErrorActionPreference = $prevPref

# 准备日志目录
$LogDir = Join-Path $PaiemRoot "logs"
if (!(Test-Path -LiteralPath $LogDir)) {
    New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
}
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$LogFile = Join-Path $LogDir ("sync_{0}.log" -f $Timestamp)

if ($DryRun) {
    if (!(Test-Path -LiteralPath $cleanMirror)) {
        Write-Host "[DryRun] 目标目录尚不存在，正式执行时将创建：$cleanMirror" -ForegroundColor Yellow
    }
} else {
    if (!(Test-Path -LiteralPath $cleanMirror)) {
        New-Item -ItemType Directory -Path $cleanMirror -Force | Out-Null
    }
    $markerFile = Join-Path $cleanMirror ".paiem-mirror-id"
    if (!(Test-Path -LiteralPath $markerFile)) {
        $markerText = "PAIEM_MIRROR_MARKER`r`nSource: $PaiemRoot`r`nCreated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        [System.IO.File]::WriteAllText($markerFile, $markerText, (New-Object System.Text.UTF8Encoding($false)))
    }
}

# --- 步骤 2：Robocopy 单向镜像 (排除 .git / logs / _Notebook_Bundles / 标记文件) ---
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

& robocopy @roboArgs | Out-Null
$rc = $LASTEXITCODE
if ($rc -ge 8) {
    Write-Host "[ERROR] Robocopy 同步失败，退出码：$rc。请检查日志：$LogFile" -ForegroundColor Red
    exit $rc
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
        [void]$sb.AppendLine("> 自动生成时间：$nowStr | 来源主库：$PaiemRoot | Commit: $GitShortSha ($WorkingTreeState)")
        [void]$sb.AppendLine("> 注意：仅用于只读语义检索；台账中标记为 SUPERSEDED / DEPRECATED / REJECTED 的条目严禁作为现行方案执行，核实请回本地原文。")
        [void]$sb.AppendLine("")

        $included = 0
        foreach ($f in $Files) {
            $raw = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ([string]::IsNullOrWhiteSpace($raw)) { continue }

            # 01_LEDGER.md 为多卡片台账，始终全量保留以维持历史追溯；
            # 仅对单篇规范/知识文档检查前 20 行元数据头，过滤整篇已废弃或被替代的旧文档。
            if ($f.Name -ine "01_LEDGER.md") {
                $headerLines = ($raw -split "`r?`n" | Select-Object -First 20) -join "`n"
                if ($headerLines -match '(?m)(?:当前状态|状态|status)\*{0,2}\s*[:：].*?\b(DEPRECATED|SUPERSEDED|REJECTED)\b') {
                    continue
                }
            }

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

    $knowFiles = @(Get-ChildItem -LiteralPath (Join-Path $PaiemRoot "Knowledge") -Recurse -Filter "*.md" -File -ErrorAction SilentlyContinue | Sort-Object FullName)
    Build-Bundle -Title "PAIEM 全局知识库汇总包 (Knowledge)" -Files $knowFiles -OutPath (Join-Path $BundleDir "01_Knowledge_Bundle.md")

    $activeDir = Join-Path $PaiemRoot "Projects\Active"
    $projFiles = @(Get-ChildItem -LiteralPath $activeDir -Recurse -Filter "*.md" -File -ErrorAction SilentlyContinue | Where-Object {
        ($_.Name -ieq "01_LEDGER.md") -or ($_.FullName -match '[\\/]02_SPECS[\\/]')
    } | Sort-Object FullName)
    Build-Bundle -Title "PAIEM 活跃项目台账与有效规范汇总包 (Active Projects)" -Files $projFiles -OutPath (Join-Path $BundleDir "02_Active_Projects_Bundle.md")
}

Write-Host ""
Write-Host "================ 同步完成提醒 ================" -ForegroundColor Cyan
Write-Host "1. 镜像 != 备份：请定期执行 'git push' 推送至私有远程 Git 仓库，并定期冷备。"
Write-Host "2. 如汇总包内容有新增，请按需在 Gemini Notebook 中更新/刷新对应汇总来源。"
Write-Host "==============================================" -ForegroundColor Cyan