# ============================================================
#  Starforge - Tools: web search (SearXNG) + file / web / time tools (mcpo) + live docs (Context7)
#  Safe to run again: it updates everything.
# ============================================================
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - installing tools"
Show-Banner "tools install"
if (-not $HasConfig) { Fail "Install the Core first." @("Install.bat > 1 (Core).") }
$uv = Get-Uv
if (-not $uv) { Fail "uv (Python manager) not found." @("Install.bat > 1 (Core) installs it.") }
$uvx = Join-Path (Split-Path $uv) "uvx.exe"
New-Item -ItemType Directory -Force -Path $ToolsDir, $Workspace | Out-Null

# ---------- 1. Web search: SearXNG in Docker ----------
Step "Web search (SearXNG, needs Docker Desktop)"
$dockerOk = $false
if (Get-Command docker -ErrorAction SilentlyContinue) { $null = Invoke-Native "docker" @("info"); $dockerOk = ($LASTEXITCODE -eq 0) }
if (-not $dockerOk) {
    Warn "Docker Desktop isn't installed or isn't running - web search skipped."
    Info "Get it at docker.com (keep 'WSL 2'), start it, then run Tools again. Everything else below still works."
} else {
    $sx = Join-Path $ToolsDir "searxng"
    $settings = Join-Path $sx "settings.yml"
    if (-not (Test-Path $settings)) {
        $secret = -join ((1..48) | ForEach-Object { "{0:x}" -f (Get-Random -Maximum 16) })
        Save-Text $settings @"
use_default_settings: true
general:
  instance_name: "Starforge search"
server:
  secret_key: "$secret"
  limiter: false
  image_proxy: false
search:
  safe_search: 0
  formats:
    - html
    - json
"@
    }
    $null = Invoke-Native "docker" @("rm", "-f", "searxng")
    $null = Invoke-Native "docker" @("run", "-d", "--name", "searxng", "--restart", "unless-stopped", "-p", "127.0.0.1:${SearxPort}:8080", "-v", "${sx}:/etc/searxng", "searxng/searxng:latest")
    $ok = $false
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep 2
        try { $r = Invoke-RestMethod "http://127.0.0.1:$SearxPort/search?q=test&format=json" -TimeoutSec 5; if ($r.results) { $ok = $true; break } } catch {}
    }
    if ($ok) { Ok "web search answering at http://127.0.0.1:$SearxPort" } else { Warn "started, but no results yet - check later with: docker logs searxng" }
}

# ---------- 2. Tool bridge (mcpo) + tools ----------
Step "Tools for the chat page (mcpo bridge)"
& $uv tool install --python 3.12 --upgrade mcpo
if ($LASTEXITCODE -ne 0) { Fail "mcpo install failed." @("Try again (network hiccups happen).") }
Ok "mcpo installed"
$servers = [ordered]@{
    fetch = @{ command = $uvx; args = @("mcp-server-fetch") }        # read any web page
    time  = @{ command = $uvx; args = @("mcp-server-time") }         # real date and time
}
$npx = (Get-Command npx.cmd -ErrorAction SilentlyContinue).Source
if ($npx) {
    $servers["files"] = @{ command = $npx; args = @("-y", "@modelcontextprotocol/server-filesystem", $Workspace) }   # folders refreshed by Start.bat
    Ok "files tool enabled (folders: Install > Folders)"
} else {
    Warn "Node.js not found -> files tool skipped. Install Node.js LTS (nodejs.org) and run Tools again to get it."
}
Save-Text (Join-Path $ToolsDir "mcpo.json") (@{ mcpServers = $servers } | ConvertTo-Json -Depth 6)
Ok "tools: $($servers.Keys -join ', ')"

# ---------- 3. Context7 for the coding agent ----------
Step "Live library docs (Context7) for the coding agent"
$ocFile = Join-Path $env:USERPROFILE ".config\opencode\opencode.json"
if (Test-Path $ocFile) { Ok "already in the coding agent settings" } else { Info "run Install > Core first to write the coding agent settings" }

Step "Tools ready!"
Write-Host "    Restart Start.bat, then do the 2-minute setup in the chat page: docs\TOOLS.md" -ForegroundColor Green
