# ============================================================
#  Starforge - Core install / update
#  1. checks the PC  2. detects the hardware (first time)  3. llama.cpp engine for your GPU
#  4. the model, sized for this PC  5. Open WebUI (chat page)  6. coding-agent config + skills
#  Safe to run again any time: finished steps are skipped, downloads resume, things update.
# ============================================================
param([switch]$SkipModel)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - installing the core"
Show-Banner "core install  ·  $Root"

# ---------- 0. Pre-flight checks ----------
Step "Checking this PC"
$os = [Environment]::OSVersion.Version
if ($os.Major -lt 10 -or $os.Build -lt 17763) { Fail "Windows 10 (version 1809 or newer) or Windows 11 is required (this is $os)." @("Update Windows, then try again.") }
if (-not [Environment]::Is64BitOperatingSystem) { Fail "A 64-bit Windows is required." }
if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) { Fail "curl.exe is missing (it ships with Windows 10 1803+)." @("Run Windows Update, then try again.") }
Ok "Windows $($os.Major) build $($os.Build), 64-bit"
if ($Root -match '[^\x00-\x7F]') { Warn "The folder path has accents or special characters ($Root). If anything fails, move Starforge to a simple path like D:\Starforge" }
if ($Root -match 'OneDrive') { Warn "This folder is inside OneDrive, which will try to upload 20-60 GB of model files. Better move Starforge to e.g. D:\Starforge" }
if ((Test-PortBusy $LlamaPort) -or (Test-PortBusy $WebUIPort)) {
    Fail "Starforge (or another AI app) is running, so its files are locked." @("Close the Start.bat window (it stops everything), then try again.", "LM Studio / Ollama open? Close them too.")
}
if (-not (Test-Path "$env:SystemRoot\System32\vcruntime140.dll")) {
    Warn "Microsoft Visual C++ runtime not found - the engine needs it."
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Info "Installing it with winget..."
        winget install --id Microsoft.VCRedist.2015+.x64 -e --accept-package-agreements --accept-source-agreements --silent | Out-Null
    }
    if (-not (Test-Path "$env:SystemRoot\System32\vcruntime140.dll")) { Fail "Visual C++ runtime still missing." @("Install https://aka.ms/vs/17/release/vc_redist.x64.exe", "Then try again.") }
    Ok "Visual C++ runtime installed"
} else { Ok "Visual C++ runtime present" }
try { Invoke-WebRequest "https://api.github.com" -UseBasicParsing -TimeoutSec 15 -Headers @{ "User-Agent" = "starforge" } | Out-Null; Ok "Internet OK" }
catch { Fail "Can't reach github.com: $($_.Exception.Message)" @("Check your internet connection.", "A VPN, proxy, firewall or antivirus may block PowerShell downloads - allow it or pause it during the install.") }

# ---------- 1. Hardware ----------
if (-not $HasConfig) {
    & "$PSScriptRoot\detect.ps1" -Force
    if (-not (Test-Path $ConfigFile)) { Fail "The hardware detection didn't finish." @("Read its messages above, then try again.") }
    . "$PSScriptRoot\common.ps1"
}
foreach ($d in $BinDir, $ModelDir, $WebUIData, $CacheDir, $LogDir, $Workspace) { New-Item -ItemType Directory -Force -Path $d | Out-Null }

# ---------- 2. Disk space ----------
$drive = (Get-Item $Root).PSDrive.Name
Step "Free space on ${drive}:"
$freeGB = [math]::Round((Get-PSDrive $drive).Free / 1GB, 1)
$needGB = if (Test-Path (Join-Path $ModelDir "$ModelFile.done")) { 8 } else { [math]::Ceiling($ModelGB + 12) }
if ($freeGB -lt $needGB) {
    Fail "Only $freeGB GB free on ${drive}:, about $needGB GB needed." @(
        "Free some space, or move the whole Starforge folder to a bigger drive and run Install.bat from there.",
        "Or pick a smaller model: in config.ps1 set `$Quant = ""IQ2_XXS"" and `$ModelGB = 22.4")
}
Ok "$freeGB GB free"

# ---------- 3. Engine (llama.cpp) ----------
Step "Engine: llama.cpp ($Backend build)"
# $EngineBuild in config.ps1 pins one build (e.g. when a newer one is slower on your PC)
$relUrl = if ($EngineBuild) { "https://api.github.com/repos/ggml-org/llama.cpp/releases/tags/$EngineBuild" } else { "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=40" }
if ($EngineBuild) { Info "Pinned build: $EngineBuild (`$EngineBuild in config.ps1)" }
try { $releases = @(Invoke-RestMethod $relUrl -Headers @{ "User-Agent" = "starforge" }) }
catch {
    if (Test-Path (Join-Path $BinDir "llama-server.exe")) { Warn "Couldn't check for engine updates - keeping the installed one"; $releases = @() }
    else { Fail "Couldn't list llama.cpp releases on GitHub: $($_.Exception.Message)" @("GitHub limits anonymous requests to 60 per hour - wait a bit and retry.", "Check your connection / firewall.") }
}
$patterns = @{
    cuda   = "bin-win-cuda-12[\d.]*-x64\.zip$"
    rocm   = "bin-win-(rocm|hip)[-\w.]*-x64\.zip$"
    vulkan = "bin-win-vulkan-x64\.zip$"
    cpu    = "bin-win-cpu-x64\.zip$"
}
function Find-Asset($pattern) {
    foreach ($r in $releases) {
        $a = $r.assets | Where-Object { $_.name -match $pattern -and $_.name -notmatch "^cudart" } | Select-Object -First 1
        if ($a) { return @($r, $a) }
    }
    return $null
}
function Set-Backend([string]$b) {
    $script:Backend = $b
    $script:BinDir = Join-Path $EngineDir $b
    $c = Get-Content $ConfigFile -Raw
    $c = [regex]::Replace($c, '(?m)^\$Backend\s*=\s*"[^"]*"', "`$`$Backend     = ""$b""")   # $$ = a literal $ in a regex replacement
    Save-Text $ConfigFile $c -Bom
    New-Item -ItemType Directory -Force -Path $script:BinDir | Out-Null
}
function Install-Engine {
    if (-not $releases.Count) { return }
    $found = Find-Asset $patterns[$Backend]
    if (-not $found) {
        if ($Backend -notin "vulkan", "cpu") { Warn "No $Backend build in recent releases - using Vulkan (works on every GPU)"; Set-Backend "vulkan"; $found = Find-Asset $patterns.vulkan }
        if (-not $found) { Fail "No Windows $Backend build found in the last 40 llama.cpp releases." @("Try again later.") }
    }
    $rel, $asset = $found
    $verFile = Join-Path $BinDir "VERSION.txt"
    $current = if (Test-Path $verFile) { (Get-Content $verFile -Raw).Trim() } else { "" }
    $wanted = "$($rel.tag_name) $Backend"
    if ($current -eq $wanted -and (Test-Path (Join-Path $BinDir "llama-server.exe"))) { Ok "Up to date ($wanted)"; return }
    Info "Downloading $($asset.name)..."
    $zip = Join-Path $CacheDir $asset.name
    curl.exe -L --fail --retry 3 -o $zip $asset.browser_download_url
    if ($LASTEXITCODE -ne 0) { Fail "Engine download failed (curl code $LASTEXITCODE)." @("Try again (it retries).", "If it keeps failing, your antivirus may be blocking the download.") }
    Get-ChildItem $BinDir -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    try { Expand-Archive $zip -DestinationPath $BinDir -Force }
    catch { Fail "Couldn't unzip the engine: $($_.Exception.Message)" @("Your antivirus may have quarantined a file - allow the Starforge folder, then try again.") }
    if ($Backend -eq "cuda") {   # CUDA runtime DLLs, so no CUDA toolkit is needed
        $rt = $rel.assets | Where-Object { $_.name -match "^cudart.*win-cuda-12[\d.]*-x64\.zip$" } | Select-Object -First 1
        if ($rt) { $z2 = Join-Path $CacheDir $rt.name; curl.exe -L --fail --retry 3 -o $z2 $rt.browser_download_url; Expand-Archive $z2 -DestinationPath $BinDir -Force; Remove-Item $z2 }
    }
    $exe = Get-ChildItem $BinDir -Recurse -Filter "llama-server.exe" | Select-Object -First 1
    if (-not $exe) { Fail "llama-server.exe is missing after unzipping." @("Your antivirus probably removed it: add an exception for the Starforge folder and try again.") }
    if ($exe.DirectoryName -ne $BinDir) { Get-ChildItem $exe.DirectoryName | Move-Item -Destination $BinDir -Force }
    Set-Content $verFile $wanted
    Remove-Item $zip -ErrorAction SilentlyContinue
    Ok "Installed $wanted"
}
function Get-GpuLines {
    if ($Backend -eq "rocm") { [void](Use-HipPath) }
    $devs = Invoke-Native (Join-Path $BinDir "llama-server.exe") @("--list-devices")
    return @($devs -split "`n" | Where-Object { $_ -match '^\s*(CUDA|ROCm|Vulkan)\d+:' } | ForEach-Object { $_.Trim() })
}
Install-Engine
$gpuLines = Get-GpuLines
if ($Backend -in "rocm", "cuda" -and -not $gpuLines.Count) {
    Warn "The $Backend engine doesn't see your graphics card (driver or HIP SDK mismatch) - switching to Vulkan."
    Set-Backend "vulkan"; Install-Engine
    $gpuLines = Get-GpuLines
}
if ($gpuLines.Count) { $gpuLines | ForEach-Object { Ok "Graphics card found: $_" } }
elseif ($Backend -ne "cpu") { Warn "The engine can't see a graphics card - it will run on the processor only (slow). Update your GPU driver, reboot, then Install > Update." }

# ---------- 4. Model ----------
if (-not $SkipModel) {
    Step "Model: $Quant ($ModelGB GB) - the long part, it resumes if interrupted"
    $headers = @(); if ($env:HF_TOKEN) { $headers = @("-H", "Authorization: Bearer $env:HF_TOKEN") }
    $files = @($ModelFile); if ($UseVision) { $files += $MmprojFile }
    if ($Draft -eq "mtp") { $files += $MtpFile } elseif ($Draft -eq "dflash2") { $files += $DFlashFile }
    foreach ($f in $files) {
        $out = Join-Path $ModelDir $f
        if (Test-Path "$out.done") { Ok "$f already here"; continue }
        Info $f
        $url = if ($f -eq $DFlashFile) { Get-DraftUrl "dflash2" } else { "https://huggingface.co/$HfRepo/resolve/main/$f" }
        curl.exe -L --fail --retry 5 --retry-delay 5 -C - @headers -o $out $url
        $code = $LASTEXITCODE
        if ($code -ne 0) {
            $why = switch ($code) {
                6  { "can't find huggingface.co (no internet / DNS)" }
                7  { "can't connect to huggingface.co (firewall / VPN?)" }
                18 { "the download was cut" }
                22 { "huggingface.co refused the file (404 = renamed/removed, 401/403 = needs login)" }
                23 { "can't write to disk (full, or folder protected)" }
                28 { "timeout - slow or unstable connection" }
                56 { "connection reset" }
                default { "curl error $code" }
            }
            Fail "Model download stopped: $why." @("Run Install > Core again: it continues where it stopped.",
                "401/403: open https://huggingface.co/$HfRepo, accept its terms, create a token, then before installing run in PowerShell:  `$env:HF_TOKEN='hf_xxx'")
        }
        New-Item -ItemType File -Path "$out.done" -Force | Out-Null
    }
    Ok "Model ready"
}

# ---------- 5. Open WebUI ----------
Step "Chat page: Open WebUI"
$uv = Get-Uv
if (-not $uv) {
    Info "Installing uv (Python manager, ~30 MB)..."
    powershell -NoProfile -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex" | Out-Null
    $uv = Get-Uv
    if (-not $uv) { Fail "uv install failed." @("Check your internet / antivirus, then try again.", "Or install it by hand: winget install astral-sh.uv") }
}
$py = Join-Path $WebUIVenv "Scripts\python.exe"
$wv = if (Test-Path $WebUIVenv) { Get-VenvPython $WebUIVenv } else { $null }
if ((Test-Path $WebUIVenv) -and (-not (Test-Venv $WebUIVenv) -or -not $wv -or $wv.Broken)) {
    $aside = "$WebUIVenv-broken-$(Get-Date -Format yyyyMMdd-HHmmss)"
    Warn "The chat page's Python environment is broken - rebuilding it (your chats are kept). Old copy: $aside"
    Rename-Item $WebUIVenv $aside
}
if (-not (Test-Venv $WebUIVenv "open_webui")) {
    Info "Installing (several minutes, ~3 GB)..."
    if (-not (Test-Path $py)) {
        & $uv venv --python 3.11 $WebUIVenv
        if ($LASTEXITCODE -ne 0) { Fail "Couldn't create the Python environment." @("Try again.", "If it repeats: delete data\venv\webui and data\cache\python, then try again.") }
    }
    & $uv pip install --python $py open-webui pip
    if ($LASTEXITCODE -ne 0) { Fail "Open WebUI install failed (see the messages above)." @("Try again: network hiccups are common.", "If it repeats: delete data\venv\webui (chats are kept) and try again.") }
    Ok "Open WebUI installed"
} else {
    Info "Updating..."
    & $uv pip install --python $py -U open-webui pip
    if ($LASTEXITCODE -ne 0) { Warn "Update failed - the installed version is kept. Try again later." } else { Ok "Open WebUI up to date" }
}

# ---------- 6. Cockpit (the live view in the Start window) ----------
Step "Cockpit (live console)"
$cpy = Join-Path $ConsoleVenv "Scripts\python.exe"
$cv = if (Test-Path $ConsoleVenv) { Get-VenvPython $ConsoleVenv } else { $null }
if ((Test-Path $ConsoleVenv) -and (-not $cv -or $cv.Broken)) { Rename-Item $ConsoleVenv "$ConsoleVenv-broken-$(Get-Date -Format yyyyMMdd-HHmmss)" }
if (-not (Test-Path $cpy)) { & $uv venv --python 3.11 $ConsoleVenv }
& $uv pip install --python $cpy -U textual psutil httpx
if ($LASTEXITCODE -eq 0) { Ok "cockpit ready" } else { Warn "cockpit install failed - Start.bat will use the simple view. Try Install > Update later." }

# ---------- 7. Coding agent (OpenCode) config + skills ----------
Step "Coding agent settings + skills"
$ocDir  = Join-Path $env:USERPROFILE ".config\opencode"
$ocFile = Join-Path $ocDir "opencode.json"
New-Item -ItemType Directory -Force -Path $ocDir | Out-Null
# agent window smaller than the server's: OpenCode compacts early, and long contexts are slower on every step
$ocCtx = [math]::Min([int]$Context, 98304); $ocOut = [math]::Min(16384, [int]($ocCtx / 4))
$ocJson = (Get-Content (Join-Path $AppDir "opencode\opencode.template.json") -Raw).Replace("__CTX__", "$ocCtx").Replace("__OUT__", "$ocOut").Replace("__PORT__", "$LlamaPort")
$ocOurs = Join-Path $DataDir "opencode.json"
Save-Text $ocOurs $ocJson
if ((Test-Path $ocFile) -and -not (Select-String -Path $ocFile -Pattern '"starforge"|"qwen4-local"' -Quiet)) {
    Copy-Item $ocOurs (Join-Path $ocDir "opencode.starforge.json") -Force
    Warn "You already have your own $ocFile - kept it. Merge the 'provider' block from opencode.starforge.json into it."
} else {
    if (Test-Path $ocFile) { Copy-Item $ocFile "$ocFile.bak" -Force }
    Copy-Item $ocOurs $ocFile -Force
    Ok "OpenCode settings written"
}
$skillDst = Join-Path $ocDir "skills"
$n = 0
Get-ChildItem (Join-Path $AppDir "skills") -Filter "skill.*.md" -ErrorAction SilentlyContinue | ForEach-Object {
    $dir = Join-Path $skillDst $_.BaseName.Substring(6)
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item $_.FullName (Join-Path $dir "SKILL.md") -Force
    $n++
}
Ok "$n skills installed"
$agents = Join-Path $ocDir "AGENTS.md"
$ourAgents = Join-Path $AppDir "opencode\AGENTS.md"
if (-not (Test-Path $agents) -or ((Get-Content $agents -Raw) -match "^# How to work \(applies to every project\)")) { Copy-Item $ourAgents $agents -Force; Ok "Working rules for the agent updated" }
else { Info "Kept your own $agents" }

Step "Core ready!"
Write-Host "    Next: double-click Start.bat - the chat opens in your browser." -ForegroundColor Green
