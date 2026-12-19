[CmdletBinding()]
param(
    [string]$InstallDir = "",
    [string]$UpstreamBaseUrl = "",
    [string]$DefaultModel = ""
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$ProjectRoot = Resolve-PrivAiProjectRoot $InstallDir
if (-not (Test-PrivAiProjectRoot $ProjectRoot)) {
    throw "找不到 PrivAI Guard 安裝。請先執行 install.ps1。"
}

$EnvFile = Join-Path $ProjectRoot ".env"
if (-not (Test-Path -LiteralPath $EnvFile)) {
    Copy-Item -LiteralPath (Join-Path $ProjectRoot "tools\env.template") -Destination $EnvFile
}

if ([string]::IsNullOrWhiteSpace($UpstreamBaseUrl)) {
    $UpstreamBaseUrl = Read-Host "請輸入上游 API Base URL（例如 https://example.edu/api/v1）"
}
if ([string]::IsNullOrWhiteSpace($DefaultModel)) {
    $DefaultModel = Read-Host "請輸入預設模型名稱"
}
if ([string]::IsNullOrWhiteSpace($UpstreamBaseUrl) -or [string]::IsNullOrWhiteSpace($DefaultModel)) {
    throw "Base URL 與模型名稱不可空白。"
}

$ParsedUri = $null
if (-not [System.Uri]::TryCreate($UpstreamBaseUrl, [System.UriKind]::Absolute, [ref]$ParsedUri)) {
    throw "Base URL 不是有效的絕對網址。"
}
$IsLoopbackHttp = $ParsedUri.Scheme -eq "http" -and $ParsedUri.IsLoopback
if ($ParsedUri.Scheme -ne "https" -and -not $IsLoopbackHttp) {
    throw "上游網址必須使用 HTTPS；只有本機 loopback 測試可使用 HTTP。"
}
if (-not [string]::IsNullOrWhiteSpace($ParsedUri.UserInfo)) {
    throw "Base URL 不可包含使用者名稱或密碼；API Key 請只輸入下方隱藏提示。"
}

$SecureKey = Read-Host "請輸入上游 API Key（輸入內容不會顯示）" -AsSecureString
$Credential = New-Object System.Management.Automation.PSCredential("ignored", $SecureKey)
$PlainKey = $Credential.GetNetworkCredential().Password
if ([string]::IsNullOrWhiteSpace($PlainKey)) {
    throw "API Key 不可空白。"
}

function ConvertTo-DotEnvValue([string]$Value) {
    return "'" + $Value.Replace("\", "\\").Replace("'", "\'") + "'"
}

function Set-DotEnvValue([string[]]$Lines, [string]$Name, [string]$Value) {
    $Pattern = "^\s*" + [regex]::Escape($Name) + "\s*="
    $Replacement = "$Name=$(ConvertTo-DotEnvValue $Value)"
    $Found = $false
    $Result = foreach ($Line in $Lines) {
        if ($Line -match $Pattern) {
            if (-not $Found) {
                $Replacement
                $Found = $true
            }
        }
        else {
            $Line
        }
    }
    if (-not $Found) {
        $Result += $Replacement
    }
    return @($Result)
}

try {
    $Lines = @(Get-Content -LiteralPath $EnvFile -Encoding UTF8)
    $Lines = Set-DotEnvValue $Lines "UPSTREAM_BASE_URL" $UpstreamBaseUrl
    $Lines = Set-DotEnvValue $Lines "UPSTREAM_API_KEY" $PlainKey
    $Lines = Set-DotEnvValue $Lines "DEFAULT_MODEL" $DefaultModel
    $Text = ($Lines -join [Environment]::NewLine) + [Environment]::NewLine
    [System.IO.File]::WriteAllText($EnvFile, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
finally {
    $PlainKey = $null
    $Credential = $null
    $SecureKey = $null
}

Write-Host "[OK] 已將上游設定寫入本機 .env；API Key 未顯示。" -ForegroundColor Green
