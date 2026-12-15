# ============================================================
#  Starforge - Extensions: unslop (UI-design skill) + Strix (AI security scanner)
#  Safe to run again: it updates both.
# ============================================================
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - installing extensions"
Show-Banner "extensions install"
if (-not $HasConfig) { Fail "Install the Core first." @("Install.bat > 1 (Core).") }
New-Item -ItemType Directory -Force -Path $ExtrasDir, $CacheDir | Out-Null

# ---------- 1. unslop (CC BY 4.0, Damir Sokolovsky - github.com/heydamir/unslop) ----------
Step "unslop: makes the AI design cleaner, less 'AI-looking' interfaces"
$zip = Join-Path $CacheDir "unslop.zip"
curl.exe -L --fail -s -o $zip "https://codeload.github.com/heydamir/unslop/zip/refs/heads/main"
if ($LASTEXITCODE -ne 0) { Fail "unslop download failed." @("Check your internet and try again.") }
$tmp = Join-Path $CacheDir "unslop-src"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Expand-Archive $zip -DestinationPath $tmp -Force
$src = Get-ChildItem $tmp -Recurse -Directory | Where-Object { $_.FullName -match "skills\\unslop$" } | Select-Object -First 1
if (-not $src -or -not (Test-Path (Join-Path $src.FullName "SKILL.md"))) { Fail "unslop: SKILL.md not found in the download (the project changed?)." }
$dst = Join-Path $env:USERPROFILE ".config\opencode\skills\unslop"
Remove-Item $dst -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
Copy-Item $src.FullName $dst -Recurse -Force
$local = Join-Path $ExtrasDir "unslop"
Remove-Item $local -Recurse -Force -ErrorAction SilentlyContinue
Copy-Item $src.FullName $local -Recurse -Force
Remove-Item $zip, $tmp -Recurse -Force
Ok "installed for the coding agent (chat page: Workspace > Skills > Import > data\extras\unslop)"

# ---------- 2. Strix (Apache-2.0, github.com/usestrix/strix) ----------
Step "Strix: AI security scanner for YOUR OWN projects"
$uv = Get-Uv
if (-not $uv) { Fail "uv not found." @("Install.bat > 1 (Core) installs it.") }
& $uv tool install --python 3.12 --upgrade strix-agent
if ($LASTEXITCODE -ne 0) { Fail "Strix install failed." @("Try again (network hiccups happen).") }
Ok "Strix installed"
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { Warn "Strix needs Docker Desktop (docker.com) running to scan." }

Step "Extensions ready!"
Write-Host "    Restart the coding agent to load unslop. Scan a project: Install.bat > 9 (Strix)." -ForegroundColor Green
