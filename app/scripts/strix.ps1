# ============================================================
#  Starforge - run Strix against one of YOUR projects, with your local model as its brain.
#  Only scan things you own or have written permission to test.
# ============================================================
param([string]$Target)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
Show-Banner "Strix security scan"
try { Invoke-RestMethod "http://127.0.0.1:$LlamaPort/health" -TimeoutSec 3 | Out-Null }
catch { Fail "The model isn't running." @("Start Start.bat first, then come back here.") }
$null = Invoke-Native "docker" @("info")
if ($LASTEXITCODE -ne 0) { Fail "Docker isn't running." @("Start Docker Desktop, wait until it's ready, then try again.") }
$uv = Get-Uv
$strix = Join-Path ((Invoke-Native $uv @("tool", "dir", "--bin")).Trim()) "strix.exe"
if (-not (Test-Path $strix)) { Fail "Strix isn't installed." @("Install.bat > 3 (Extensions).") }

$env:STRIX_LLM    = "openai/$ApiModel"
$env:LLM_API_BASE = "http://127.0.0.1:$LlamaPort/v1"
$env:LLM_API_KEY  = "sk-local"
if (-not $Target) {
    Write-Host "  Target = a project folder (D:\Projects\myapp), a GitHub repo URL, or YOUR OWN website." -ForegroundColor Cyan
    $Target = Read-Host "  Target"
}
if (-not $Target) { return }
$runs = Join-Path $DataDir "strix-runs"
New-Item -ItemType Directory -Force -Path $runs | Out-Null
Push-Location $runs
try { & $strix --target $Target } finally { Pop-Location }
Write-Host "`n  Results: $runs   (browse them with:  `"$strix`" view)" -ForegroundColor Green
