[CmdletBinding()]
param(
    [string]$InstallDir = "",
    [switch]$RequireClaude,
    [switch]$RequireNer,
    [ValidateRange(1, 65535)][int]$Port = 8000
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$ProjectRoot = Resolve-PrivAiProjectRoot $InstallDir
$Failures = New-Object System.Collections.Generic.List[string]

function Add-Check([bool]$Passed, [string]$Success, [string]$Failure) {
    if ($Passed) {
        Write-Host "[OK] $Success" -ForegroundColor Green
    }
    else {
        Write-Host "[FAIL] $Failure" -ForegroundColor Red
        $Failures.Add($Failure)
    }
}

$ProjectOk = Test-PrivAiProjectRoot $ProjectRoot
Add-Check $ProjectOk "專案檔案完整" "找不到完整的 PrivAI Guard 安裝：$ProjectRoot"
if (-not $ProjectOk) {
    exit 1
}

$VenvPython = Join-Path $ProjectRoot ".venv\Scripts\python.exe"
Add-Check (Test-Path -LiteralPath $VenvPython) "專案虛擬環境存在" "找不到 .venv；請先執行 install.ps1"

$EnvFile = Join-Path $ProjectRoot ".env"
$EnvExists = Test-Path -LiteralPath $EnvFile
Add-Check $EnvExists ".env 已建立" ".env 不存在；請先執行 configure.ps1"
if ($EnvExists) {
    foreach ($Name in @("UPSTREAM_BASE_URL", "UPSTREAM_API_KEY", "DEFAULT_MODEL")) {
        $Present = -not [string]::IsNullOrWhiteSpace((Get-PrivAiDotEnvValue $EnvFile $Name))
        Add-Check $Present "$Name 已設定（內容不顯示）" "$Name 尚未設定"
    }
}

if (Test-Path -LiteralPath $VenvPython) {
    & $VenvPython -c "import fastapi, uvicorn, httpx, dotenv, pypdf, rapidocr, onnxruntime, pypdfium2, PIL, cv2" 2>$null
    Add-Check ($LASTEXITCODE -eq 0) "Proxy 與本機 OCR 套件可載入" "Proxy 或 OCR 套件不完整；請重新執行 install.ps1"

    if ($RequireNer) {
        & $VenvPython -c "import torch, transformers" 2>$null
        Add-Check ($LASTEXITCODE -eq 0) "語意層套件可載入" "語意層套件未安裝；請執行 install.ps1 -WithNer"
    }
}

if ($RequireClaude) {
    Add-Check ($null -ne (Get-Command "claude" -ErrorAction SilentlyContinue)) "Claude Code 可執行" "找不到 Claude Code 指令"
}

try {
    $Health = Invoke-RestMethod -Uri "http://127.0.0.1:$Port/healthz" -TimeoutSec 2
    $IsPrivAiHealth = $Health.status -eq "ok" -and $null -ne $Health.mapping_entries
    Add-Check $IsPrivAiHealth "本機 Proxy 正在執行，healthz 正常" "埠 $Port 有回應，但不是可驗證的 PrivAI Guard healthz"
    if ($null -ne $Health.traffic) {
        Write-Host "[INFO] Agent 請求數：$($Health.traffic.requests)"
    }
}
catch {
    Write-Host "[INFO] 本機 Proxy 尚未啟動；安裝預檢仍可完成。"
}

if ($Failures.Count -gt 0) {
    Write-Host ""
    Write-Host "預檢失敗：$($Failures.Count) 項。" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "[OK] PrivAI Guard 預檢通過。" -ForegroundColor Green
