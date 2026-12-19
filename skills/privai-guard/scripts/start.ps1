[CmdletBinding()]
param(
    [string]$InstallDir = "",
    [ValidateRange(1, 65535)][int]$Port = 8000,
    [switch]$SkipNer,
    [switch]$DemoOnly
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$ProjectRoot = Resolve-PrivAiProjectRoot $InstallDir
if (-not (Test-PrivAiProjectRoot $ProjectRoot)) {
    throw "找不到 PrivAI Guard 安裝。請先執行 install.ps1。"
}

$VenvPython = Join-Path $ProjectRoot ".venv\Scripts\python.exe"
if (-not (Test-Path -LiteralPath $VenvPython)) {
    throw "找不到 .venv。請先執行 install.ps1。"
}

if ($DemoOnly) {
    $LauncherArgs = @((Join-Path $ProjectRoot "tools\launcher.py"), "--port", "$Port")
    $LauncherArgs += $(if ($SkipNer) { "--no-ner" } else { "--ner" })
    & $VenvPython @LauncherArgs
    exit $LASTEXITCODE
}

$Runner = Join-Path $ProjectRoot "tools\run_claude_demo.ps1"
$RunnerArgs = @("-Port", "$Port")
if ($SkipNer) {
    $RunnerArgs += "-SkipNer"
}
& $Runner @RunnerArgs
exit $LASTEXITCODE
