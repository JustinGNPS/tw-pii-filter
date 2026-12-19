Set-StrictMode -Version Latest

$script:PrivAiRepositoryUrl = "https://github.com/JustinGNPS/tw-pii-filter.git"
function Get-PrivAiDefaultInstallDir {
    if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
        throw "找不到 LOCALAPPDATA，無法決定使用者層級的安裝位置。"
    }
    return Join-Path $env:LOCALAPPDATA "PrivAIGuard\tw-pii-filter"
}

function Test-PrivAiProjectRoot([string]$Path) {
    return (
        (Test-Path -LiteralPath (Join-Path $Path "proxy\requirements.txt")) -and
        (Test-Path -LiteralPath (Join-Path $Path "tools\run_claude_demo.ps1")) -and
        (Test-Path -LiteralPath (Join-Path $Path "tools\env.template"))
    )
}

function Resolve-PrivAiProjectRoot([string]$InstallDir) {
    if (-not [string]::IsNullOrWhiteSpace($InstallDir)) {
        return [System.IO.Path]::GetFullPath($InstallDir)
    }

    $BundledRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\..\.."))
    if (Test-PrivAiProjectRoot $BundledRoot) {
        return $BundledRoot
    }

    return Get-PrivAiDefaultInstallDir
}

function Invoke-PrivAiNative {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments
    )

    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "指令執行失敗（exit $LASTEXITCODE）：$FilePath $($Arguments -join ' ')"
    }
}

function Get-PrivAiPythonCommand {
    $Py = Get-Command "py" -ErrorAction SilentlyContinue
    if ($null -ne $Py) {
        foreach ($Version in @("3.11", "3.12", "3.10")) {
            & $Py.Source "-$Version" -c "import sys" 2>$null
            if ($LASTEXITCODE -eq 0) {
                return [pscustomobject]@{ FilePath = $Py.Source; Prefix = @("-$Version") }
            }
        }
    }

    $Python = Get-Command "python" -ErrorAction SilentlyContinue
    if ($null -ne $Python) {
        & $Python.Source -c "import sys; raise SystemExit(0 if (3,10) <= sys.version_info[:2] <= (3,12) else 1)" 2>$null
        if ($LASTEXITCODE -eq 0) {
            return [pscustomobject]@{ FilePath = $Python.Source; Prefix = @() }
        }
    }

    throw "找不到 Python 3.10～3.12。請先從 python.org 安裝 Python 3.11，並勾選 Add python.exe to PATH。"
}

function Get-PrivAiDotEnvValue([string]$EnvFile, [string]$Name) {
    if (-not (Test-Path -LiteralPath $EnvFile)) {
        return ""
    }
    $Line = Get-Content -LiteralPath $EnvFile -Encoding UTF8 |
        Where-Object { $_ -match ("^\s*" + [regex]::Escape($Name) + "\s*=") } |
        Select-Object -Last 1
    if ($null -eq $Line) {
        return ""
    }
    return (($Line -split "=", 2)[1].Trim().Trim('"').Trim("'"))
}
