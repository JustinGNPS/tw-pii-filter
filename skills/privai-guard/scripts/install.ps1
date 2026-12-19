[CmdletBinding()]
param(
    [string]$InstallDir = "",
    [string]$Ref = "main",
    [switch]$Update,
    [switch]$WithNer
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

if ($env:OS -ne "Windows_NT") {
    throw "PrivAI Guard 的這份安裝器目前只支援 Windows。"
}
if (
    [string]::IsNullOrWhiteSpace($Ref) -or
    $Ref.StartsWith("-") -or
    $Ref.Contains("..") -or
    $Ref.Contains("@{") -or
    $Ref -notmatch "^[A-Za-z0-9][A-Za-z0-9._/-]*$"
) {
    throw "Git ref 格式不安全或無效：$Ref"
}

$ProjectRoot = Resolve-PrivAiProjectRoot $InstallDir
$BundledRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\..\.."))
$UsingBundledProject = (
    [string]::IsNullOrWhiteSpace($InstallDir) -and
    (Test-PrivAiProjectRoot $BundledRoot) -and
    $ProjectRoot.Equals($BundledRoot, [System.StringComparison]::OrdinalIgnoreCase)
)

if (-not $UsingBundledProject) {
    $Git = Get-Command "git" -ErrorAction SilentlyContinue
    if ($null -eq $Git) {
        throw "找不到 Git。請先安裝 Git for Windows，再重新執行此安裝器。"
    }

    if (Test-Path -LiteralPath $ProjectRoot) {
        if (-not (Test-Path -LiteralPath (Join-Path $ProjectRoot ".git"))) {
            throw "安裝位置已存在，但不是 tw-pii-filter Git repository：$ProjectRoot"
        }
        $Origin = (& $Git.Source -C $ProjectRoot remote get-url origin).Trim()
        if ($LASTEXITCODE -ne 0 -or $Origin.TrimEnd('/') -ne $script:PrivAiRepositoryUrl.TrimEnd('/')) {
            throw "既有 repository 的 origin 不是官方 tw-pii-filter，為避免覆寫已停止。"
        }
        if (-not $Update) {
            Write-Host "[OK] 已找到既有安裝；未指定 -Update，因此不變更版本。"
        }
        else {
            $Dirty = (& $Git.Source -C $ProjectRoot status --porcelain)
            if ($LASTEXITCODE -ne 0) {
                throw "無法檢查既有安裝的 Git 狀態。"
            }
            if ($Dirty) {
                throw "既有安裝含未提交變更，為避免覆寫已停止。請先自行處理這些變更。"
            }
            Invoke-PrivAiNative $Git.Source -C $ProjectRoot fetch --tags --prune origin
            Invoke-PrivAiNative $Git.Source -C $ProjectRoot checkout $Ref
            if ($Ref -eq "main") {
                Invoke-PrivAiNative $Git.Source -C $ProjectRoot pull --ff-only origin main
            }
        }
    }
    else {
        Write-Host "即將從官方 repository 下載：$script:PrivAiRepositoryUrl"
        Write-Host "目標 Git ref：$Ref"
        $Parent = Split-Path -Parent $ProjectRoot
        New-Item -ItemType Directory -Path $Parent -Force | Out-Null
        Invoke-PrivAiNative $Git.Source clone $script:PrivAiRepositoryUrl $ProjectRoot
        Invoke-PrivAiNative $Git.Source -C $ProjectRoot checkout $Ref
    }
}
elseif ($Update) {
    throw "目前 Skill 位於專案 repository 內；請在該 repository 自行更新，不要使用 -Update。"
}

if (-not (Test-PrivAiProjectRoot $ProjectRoot)) {
    throw "安裝內容不完整，找不到 PrivAI Guard 必要檔案：$ProjectRoot"
}

$VenvPython = Join-Path $ProjectRoot ".venv\Scripts\python.exe"
if (-not (Test-Path -LiteralPath $VenvPython)) {
    $Python = Get-PrivAiPythonCommand
    Write-Host "建立專案專用 Python 虛擬環境：$ProjectRoot\.venv"
    & $Python.FilePath @($Python.Prefix) -m venv (Join-Path $ProjectRoot ".venv")
    if ($LASTEXITCODE -ne 0) {
        throw "建立 Python 虛擬環境失敗。"
    }
}

Write-Host "安裝 PrivAI Guard Proxy 與本機 OCR 相依套件..."
Invoke-PrivAiNative $VenvPython -m pip install --disable-pip-version-check -r (Join-Path $ProjectRoot "proxy\requirements.txt")

if ($WithNer) {
    Write-Host "安裝選配語意層相依套件；此步驟下載量較大，可能需要數分鐘..."
    Invoke-PrivAiNative $VenvPython -m pip install --disable-pip-version-check -r (Join-Path $ProjectRoot "core\ner\requirements.txt")
}

$EnvFile = Join-Path $ProjectRoot ".env"
if (-not (Test-Path -LiteralPath $EnvFile)) {
    Copy-Item -LiteralPath (Join-Path $ProjectRoot "tools\env.template") -Destination $EnvFile
    Write-Host "已建立本機 .env 範本；尚未寫入任何 API Key。"
}

Write-Host ""
Write-Host "[OK] PrivAI Guard 環境已安裝：$ProjectRoot" -ForegroundColor Green
Write-Host "下一步請執行 configure.ps1，再執行 doctor.ps1。"
