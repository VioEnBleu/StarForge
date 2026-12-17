# ============================================================
#  Starforge - shared paths, settings and helpers
#  Dot-sourced by every script ( . "$PSScriptRoot\common.ps1" ), never run directly.
# ============================================================

$Product = "Starforge"
$Version = try { (Get-Content (Join-Path (Split-Path (Split-Path $PSScriptRoot)) "VERSION") -ErrorAction Stop | Select-Object -First 1).Trim() } catch { "dev" }

# ---------- folders ----------
$AppDir     = Split-Path $PSScriptRoot                   # ...\app
$Root       = Split-Path $AppDir                         # the Starforge folder
$DataDir    = Join-Path $Root "data"                     # everything downloaded / generated (not in git)
$ConfigFile = Join-Path $Root "config.ps1"               # your settings (made by the hardware detection)
$ModelDir   = Join-Path $DataDir "models"
$EngineDir  = Join-Path $DataDir "engine"                # llama.cpp builds: engine\cuda, engine\rocm, engine\vulkan, engine\cpu
$WebUIData  = Join-Path $DataDir "webui"                 # chats, users, settings of Open WebUI
$WebUIVenv  = Join-Path $DataDir "venv\webui"
$ConsoleVenv = Join-Path $DataDir "venv\console"
$CacheDir   = Join-Path $DataDir "cache"
$LogDir     = Join-Path $DataDir "logs"
$KvDir      = Join-Path $DataDir "kvcache"
$ToolsDir   = Join-Path $DataDir "tools"
$ExtrasDir  = Join-Path $DataDir "extras"
$Workspace  = Join-Path $Root "workspace"                # default folder the AI may read/write

# keep every download inside the Starforge folder
$env:UV_CACHE_DIR          = Join-Path $CacheDir "uv"
$env:UV_PYTHON_INSTALL_DIR = Join-Path $CacheDir "python"
$env:HF_HOME               = Join-Path $CacheDir "huggingface"

# ---------- settings ----------
$HasConfig = Test-Path $ConfigFile
if ($HasConfig) { . $ConfigFile }
# defaults for anything an older config.ps1 doesn't have
if (-not $ModelName)       { $ModelName = "Qwen4 Uncensored" }
if (-not $LlamaPort)       { $LlamaPort = 8080 }
if (-not $WebUIPort)       { $WebUIPort = 3000 }
if (-not $SearxPort)       { $SearxPort = 8888 }
if (-not $McpoPort)        { $McpoPort = 8000 }
if (-not $Slots)           { $Slots = 1 }
if (-not $UBatch)          { $UBatch = 1024 }
if (-not $Dashboard)       { $Dashboard = "cockpit" }
if (-not $KvType)          { $KvType = "q8_0" }
if (-not $ReasoningEffort) { $ReasoningEffort = "high" }
if (-not $CacheRamMB)      { $CacheRamMB = 4096 }
if ($null -eq $CtxCheckpoints) { $CtxCheckpoints = 32 }
if ($null -eq $KeepAwake)  { $KeepAwake = $true }
if ($null -eq $AutoRestart){ $AutoRestart = $true }
if ($null -eq $UseVision)  { $UseVision = $true }
if (-not $HfRepo)          { $HfRepo = "dealignai/Qwen4-35B-A3B-UNCENSORED-GGUF" }
if ($Quant -and -not $ModelFile) { $ModelFile = "Qwen4-35B-A3B-$Quant.gguf" }
if (-not $MmprojFile)      { $MmprojFile = "mmproj-Qwen4-35B-A3B-BF16.gguf" }
if (-not $MtpFile)         { $MtpFile = "mtp-Qwen4-35B-A3B-Q8_0.gguf" }
if (-not $DFlashFile)      { $DFlashFile = "Qwen4-35B-A3B-Dflash2-Q8_0.gguf" }    # in the model repo's dflash2/ folder
# speculative decoding ("draft"): a small helper guesses the next words, the model checks them in one go
if (-not $Draft)           { $Draft = if ($UseMTP) { "mtp" } else { "none" } }  # none | mtp | dflash2
if (-not $DraftN)          { $DraftN = if ($Draft -eq "dflash2") { 4 } else { 3 } }  # words guessed per step

# llama-server arguments for the chosen draft ($help = the engine's --help text); empty = no draft
function Get-DraftArgs([string]$kind, [int]$n, [string]$help) {
    switch ($kind) {
        "mtp" {
            $f = Join-Path $ModelDir $MtpFile
            if ((Test-Path $f) -and $help -match "draft-mtp") { return @("-md", $f, "--spec-type", "draft-mtp", "--spec-draft-n-max", $n) }
        }
        "dflash2" {
            $f = Join-Path $ModelDir $DFlashFile
            if ((Test-Path $f) -and $help -match "draft-dflash2") {
                $a = @("-md", $f, "--spec-type", "draft-dflash2", "--spec-draft-n-max", $n)
                if ($help -match "-ctkd") { $a += @("-ctkd", "f16", "-ctvd", "f16") }   # the drafter wants an unquantized cache
                return $a
            }
        }
    }
    return @()
}
function Get-DraftUrl([string]$kind) {
    switch ($kind) {
        "mtp"     { return "https://huggingface.co/$HfRepo/resolve/main/$MtpFile" }
        "dflash2" { return "https://huggingface.co/$HfRepo/resolve/main/dflash2/$DFlashFile" }
    }
    return $null
}
if ($null -eq $Temp)       { $Temp = 1.0 }
if ($null -eq $TopP)       { $TopP = 0.95 }
if ($null -eq $TopK)       { $TopK = 20 }
if ($null -eq $AllowedFolders) { $AllowedFolders = @() }
if ($null -eq $EngineArgs)     { $EngineArgs = @() }      # extra llama-server arguments, e.g. @("--moe-cache-cpu-share", "1")
if ($null -eq $EngineBuild)    { $EngineBuild = "" }      # "" = latest llama.cpp; "b13267" = stay on that build
if ($null -eq $ProjectRoots)   { $ProjectRoots = @() }
$BinDir = if ($Backend) { Join-Path $EngineDir $Backend } else { $null }
# a pinned build lives next to the latest one (engine\rocm-b13267), so switching back and forth is instant
if ($Backend -and $EngineBuild) { $BinDir = Join-Path $EngineDir "$Backend-$EngineBuild" }
$ApiModel = "qwen4-uncensored"        # model id on the local API (OpenCode, Open WebUI, Strix use it)

# ---------- console output ----------
function Step($m) { Write-Host "`n  > $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "    $m" -ForegroundColor Green }
function Info($m) { Write-Host "    $m" -ForegroundColor Gray }
function Warn($m) { Write-Host "    [!] $m" -ForegroundColor Yellow }

function Show-Banner([string]$subtitle = "") {
    $art = @(
        "  ███████╗████████╗ █████╗ ██████╗ ███████╗ ██████╗ ██████╗  ██████╗ ███████╗",
        "  ██╔════╝╚══██╔══╝██╔══██╗██╔══██╗██╔════╝██╔═══██╗██╔══██╗██╔════╝ ██╔════╝",
        "  ███████╗   ██║   ███████║██████╔╝█████╗  ██║   ██║██████╔╝██║  ███╗█████╗  ",
        "  ╚════██║   ██║   ██╔══██║██╔══██╗██╔══╝  ██║   ██║██╔══██╗██║   ██║██╔══╝  ",
        "  ███████║   ██║   ██║  ██║██║  ██║██║     ╚██████╔╝██║  ██║╚██████╔╝███████╗",
        "  ╚══════╝   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝      ╚═════╝ ╚═╝  ╚═╝ ╚═════╝ ╚══════╝")
    $colors = "Magenta", "Magenta", "Cyan", "Cyan", "Blue", "Blue"
    Write-Host ""
    for ($i = 0; $i -lt $art.Count; $i++) { Write-Host $art[$i] -ForegroundColor $colors[$i] }
    if ($subtitle) { Write-Host "  $subtitle" -ForegroundColor DarkGray }
    Write-Host ""
}

# Clear, friendly fatal error: what went wrong + what to do. Exits the script.
function Fail([string]$what, [string[]]$fixes = @()) {
    Write-Host ""
    Write-Host "  ======================================================" -ForegroundColor Red
    Write-Host "  [X] $what" -ForegroundColor Red
    Write-Host "  ======================================================" -ForegroundColor Red
    if ($fixes.Count) {
        Write-Host "  How to fix:" -ForegroundColor Yellow
        $n = 1; foreach ($f in $fixes) { Write-Host "   $n. $f" -ForegroundColor Yellow; $n++ }
    }
    Write-Host "  Still stuck? Run Doctor.bat and send data\logs\doctor.txt to whoever helps you." -ForegroundColor DarkGray
    Write-Host ""
    exit 1
}

function Save-Text([string]$path, [string]$text, [switch]$Bom) {
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    [IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding ([bool]$Bom)))   # JSON/YAML for Python: no BOM
}

# ---------- tools ----------
function Get-Uv {
    $uv = (Get-Command uv -ErrorAction SilentlyContinue).Source
    if (-not $uv) { $uv = Join-Path $env:USERPROFILE ".local\bin\uv.exe" }
    if (Test-Path $uv) { return $uv }
    return $null
}

# Run a native exe and capture output without PowerShell 5.1 turning stderr into errors
function Invoke-Native([string]$exe, [string[]]$arguments) {
    $old = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    try { return (& $exe @arguments 2>&1 | Out-String) } finally { $ErrorActionPreference = $old }
}

# A Python environment stores the absolute path of the Python it was made from (pyvenv.cfg "home").
# If that folder moved or was a broken shortcut, point it at the real Python inside data\cache\python.
function Repair-Venv([string]$venv) {
    $cfg = Join-Path $venv "pyvenv.cfg"
    if (-not (Test-Path $cfg)) { return }
    $text = Get-Content $cfg -Raw
    if ($text -notmatch '(?m)^home\s*=\s*(.+?)\s*$') { return }
    $pyHome = $Matches[1]
    if ((Test-Path (Join-Path $pyHome "python.exe")) -and ($pyHome -match '\d+\.\d+\.\d+')) { return }
    $ver = if ($text -match '(?m)^version_info\s*=\s*(\d+\.\d+)') { $Matches[1] } else { "3.11" }
    $real = Get-ChildItem $env:UV_PYTHON_INSTALL_DIR -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "^cpython-$([regex]::Escape($ver))\.\d+-windows" -and (Test-Path (Join-Path $_.FullName "python.exe")) } |
            Sort-Object Name -Descending | Select-Object -First 1
    if ($real -and $real.FullName -ne $pyHome) {
        $text = $text.Replace($pyHome, $real.FullName)
        Save-Text $cfg $text
    }
}

# Does this Python environment work, and does it have a package?
function Test-Venv([string]$venv, [string]$module = "") {
    $py = Join-Path $venv "Scripts\python.exe"
    if (-not (Test-Path $py)) { return $false }
    Repair-Venv $venv
    if (-not (Test-VenvHome $venv)) { return $false }
    if ($module) {   # look for the package on disk (fast, no Python start)
        $sp = Join-Path $venv "Lib\site-packages"
        return ((Test-Path (Join-Path $sp $module)) -or (Test-Path (Join-Path $sp "$module.py")))
    }
    return $true
}
# The Python to run for an environment. Its own python.exe normally; if that launcher is broken
# (it can hard-code where Python was when the folder is moved), the real Python + the environment's packages.
function Get-VenvPython([string]$venv) {
    $py = Join-Path $venv "Scripts\python.exe"
    if (-not (Test-Path $py)) { return $null }
    Repair-Venv $venv
    $null = Invoke-Native $py @("-c", "pass")
    if ($LASTEXITCODE -eq 0) { return @{ Exe = $py; PythonPath = $null; Broken = $false } }
    $cfg = Get-Content (Join-Path $venv "pyvenv.cfg") -Raw -ErrorAction SilentlyContinue
    if ($cfg -match '(?m)^home\s*=\s*(.+?)\s*$' -and (Test-Path (Join-Path $Matches[1] "python.exe"))) {
        return @{ Exe = (Join-Path $Matches[1] "python.exe"); PythonPath = (Join-Path $venv "Lib\site-packages"); Broken = $true }
    }
    return $null
}
function Test-VenvHome([string]$venv) {
    $cfg = Join-Path $venv "pyvenv.cfg"
    if (-not (Test-Path $cfg)) { return $false }
    if ((Get-Content $cfg -Raw) -match '(?m)^home\s*=\s*(.+?)\s*$') { return (Test-Path (Join-Path $Matches[1] "python.exe")) }
    return $false
}

# Is a TCP port already used by another program?
function Test-PortBusy([int]$port) {
    try { return [bool](Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction Stop) } catch { return $false }
}
function Get-PortOwner([int]$port) {
    try {
        $c = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction Stop | Select-Object -First 1
        $p = Get-Process -Id $c.OwningProcess -ErrorAction SilentlyContinue
        if ($p) { return "$($p.ProcessName) (PID $($p.Id))" }
    } catch {}
    return "another program"
}

# Put AMD's HIP SDK libraries on the PATH for the ROCm build
function Use-HipPath {
    if ($env:HIP_PATH -and (Test-Path (Join-Path $env:HIP_PATH "bin"))) {
        $bin = Join-Path $env:HIP_PATH "bin"
        if ($env:PATH -notlike "*$bin*") { $env:PATH = "$bin;$env:PATH" }
        return $true
    }
    return $false
}

# What is installed?
function Test-CoreInstalled {
    return ($HasConfig -and $BinDir -and (Test-Path (Join-Path $BinDir "llama-server.exe")) -and $ModelFile -and
            (Test-Path (Join-Path $ModelDir "$ModelFile.done")) -and (Test-Path (Join-Path $WebUIVenv "Scripts\python.exe")))
}
function Test-ToolsInstalled  { return (Test-Path (Join-Path $ToolsDir "mcpo.json")) }
function Test-ExtrasInstalled { return (Test-Path (Join-Path $ExtrasDir "unslop")) }

# Look at a llama-server log and translate known errors into advice
function Explain-ServerLog([string]$log) {
    if (-not (Test-Path $log)) { return @("No log was written - check that the folder isn't read-only and that your antivirus didn't block llama-server.exe.") }
    $t = Get-Content $log -Raw -ErrorAction SilentlyContinue
    $tips = @()
    if ($t -match "invalid argument") { $tips += "A path was cut at a space or special character. Move Starforge to a simple path like D:\Starforge (no accents) and try again." }
    if ($t -match "(?i)out of memory|failed to allocate|cudaMalloc|ErrorOutOfDeviceMemory|unable to allocate") { $tips += "Not enough memory. In config.ps1 lower `$Context (e.g. 65536), or pick a smaller `$Quant (Q4_K_M or IQ2_XXS) and run Install > Update." }
    if ($t -match "(?i)failed to load model|error loading model|invalid magic|tensor data is not within|unexpected end of file") { $tips += "The model file looks incomplete or damaged. Delete it and its .done file in data\models, then run Install > Core to download it again." }
    if ($t -match "(?i)unknown model architecture|unsupported model") { $tips += "This llama.cpp build is too old for the model. Run Install > Update." }
    if ($t -match "(?i)no (usable )?devices|ggml_vulkan: no devices|no CUDA-capable|hipErrorNoDevice") { $tips += "llama.cpp doesn't see the graphics card. Update the GPU driver, reboot, then Install > Update." }
    if ($t -match "(?i)address already in use|bind.*failed|couldn't bind") { $tips += "The port is used by another program (LM Studio, Ollama, another Start.bat?). Close it, or change `$LlamaPort in config.ps1." }
    if ($t -match "(?i)VCRUNTIME|MSVCP|api-ms-win") { $tips += "Microsoft Visual C++ runtime missing: install https://aka.ms/vs/17/release/vc_redist.x64.exe then try again." }
    if (-not $tips.Count) { $tips += "Read the last lines of the log above; the real error is usually the last line starting with 'E' or 'error'." }
    return $tips
}
