# ============================================================
#  Starforge - hardware detection -> writes config.ps1 tuned for THIS PC
#  Your own choices (model name, folders, tuned speed settings) are kept when you re-detect.
# ============================================================
param([switch]$Force)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"

function Line($k, $v, $c = "White") { Write-Host ("    {0,-12} " -f $k) -NoNewline -ForegroundColor DarkCyan; Write-Host $v -ForegroundColor $c }

if ($HasConfig -and -not $Force) {
    $ans = Read-Host "config.ps1 already exists. Detect again and rewrite it? (y/N)"
    if ($ans -notmatch '^(y|o|yes|oui)$') { Write-Host "Kept the existing config.ps1"; return }
}

Step "Looking at this PC"
$oldBackend = $Backend; $oldQuant = $Quant      # (PowerShell names ignore case: $backend below is the same variable)

# ---------- RAM / CPU ----------
$ramGB   = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
$cpus    = @(Get-CimInstance Win32_Processor)
$cores   = ($cpus | Measure-Object NumberOfCores -Sum).Sum
$cpuName = ($cpus[0].Name -replace '\s+', ' ').Trim()

# ---------- GPUs (real VRAM from the driver registry: WMI caps it at 4 GB) ----------
$vramByName = @{}
Get-ItemProperty 'HKLM:\SYSTEM\ControlSet001\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*' -ErrorAction SilentlyContinue |
  ForEach-Object {
    $name = $_.DriverDesc
    $q = $_.'HardwareInformation.qwMemorySize'
    $d = $_.'HardwareInformation.MemorySize'
    $bytes = 0
    if ($q) { $bytes = [double]$q }
    elseif ($d -is [byte[]]) { $bytes = [double][BitConverter]::ToUInt32($d, 0) }
    elseif ($d) { $bytes = [double]$d }
    if ($name -and $bytes -gt 0 -and (-not $vramByName[$name] -or $bytes -gt $vramByName[$name])) { $vramByName[$name] = $bytes }
  }
$gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Microsoft|Basic Display|Virtual|Parsec|Meta|Remote|Citrix|DisplayLink|Mirage' } | ForEach-Object {
    $bytes = $vramByName[$_.Name]
    if (-not $bytes) { $bytes = [double]$_.AdapterRAM }
    $vendor = if ($_.Name -match 'NVIDIA|GeForce|RTX|Quadro') { 'nvidia' } elseif ($_.Name -match 'AMD|Radeon') { 'amd' } elseif ($_.Name -match 'Intel|Arc') { 'intel' } else { 'other' }
    $integrated = ($bytes -lt 3.5GB) -or ($_.Name -match 'Radeon\(TM\) Graphics|Radeon Graphics|Vega \d+ Graphics|UHD|Iris|HD Graphics|Radeon 7\d0M|Radeon 8\d0M')
    [pscustomobject]@{ Name = $_.Name; VramGB = [math]::Round($bytes / 1GB, 1); Vendor = $vendor; Integrated = $integrated }
})
# a 4 GB NVIDIA card counts as a real GPU even if the "integrated" heuristic says otherwise
$gpu = $gpus | Where-Object { -not $_.Integrated -or ($_.Vendor -eq 'nvidia' -and $_.VramGB -ge 3.5) } | Sort-Object VramGB -Descending | Select-Object -First 1
$hipTip = $false
if ($gpu) {
    $vramGB = $gpu.VramGB
    $backend = switch ($gpu.Vendor) { 'nvidia' { 'cuda' } default { 'vulkan' } }
    if ($gpu.Vendor -eq 'amd') {
        # AMD + HIP SDK installed -> ROCm build (reads prompts ~2x faster than Vulkan)
        if ($env:HIP_PATH -and (Test-Path (Join-Path $env:HIP_PATH "bin\hipInfo.exe"))) { $backend = 'rocm' } else { $hipTip = $true }
    }
    $gpuLabel = "$($gpu.Name) ($vramGB GB)"
} else { $vramGB = 0; $backend = 'cpu'; $gpuLabel = "none usable (CPU mode)" }

# ---------- model size ----------
# memory the model can use: most of the VRAM + RAM minus ~10 GB for Windows and apps
$budget = [math]::Round($vramGB * 0.92 + [math]::Max(0, $ramGB - 10), 1)
$quants = @(
    @{ Name = "Q6_K";    GB = 51.3; Note = "near-full quality" },
    @{ Name = "Q4_K_M";  GB = 37.4; Note = "great quality / speed balance" },
    @{ Name = "IQ2_XXS"; GB = 22.4; Note = "smallest - noticeably less smart" })
$pick = $quants | Where-Object { $_.GB + 6 -le $budget } | Select-Object -First 1
$tooSmall = -not $pick
if ($tooSmall) { $pick = $quants[-1] }
$left = $budget - $pick.GB
# this model's context memory is tiny (~11 KB/token); agents compact at ~98k anyway, so more than 131k only takes VRAM
$context  = if ($left -ge 7) { 131072 } elseif ($left -ge 4) { 65536 } else { 32768 }
$cacheRam = if ($ramGB -ge 56) { 12288 } elseif ($ramGB -ge 40) { 8192 } elseif ($ramGB -ge 24) { 4096 } else { 1024 }
$threads  = [math]::Max(4, $cores)
$onGpu    = if ($vramGB -gt 0) { [math]::Min(1, ($vramGB * 0.85) / $pick.GB) } else { 0 }
$speed = if ($backend -eq 'cpu') { "slow (processor only): ~3-10 words/s" }
         elseif ($onGpu -ge 0.9) { "fast: 60+ tokens/s" }
         elseif ($onGpu -ge 0.4) { "good: 20-40 tokens/s" }
         else { "ok: 8-20 tokens/s (most of the model sits in RAM)" }

Line "Processor" "$cpuName ($cores cores)"
Line "RAM" "$ramGB GB"
Line "Graphics" $gpuLabel
foreach ($g in @($gpus | Where-Object { $gpu -and $_.Name -ne $gpu.Name })) { Line "  other" "$($g.Name) ($($g.VramGB) GB) - not used" "DarkGray" }
Line "Engine" $backend "Green"
if ($hipTip) { Line "  tip" "Install AMD's 'HIP SDK for Windows', reboot, then Install > Hardware: about 2x faster reading" "Yellow" }
Line "Model" "$($pick.Name)  ($($pick.GB) GB, $($pick.Note))" "Green"
Line "Memory" "$context tokens per conversation" "Green"
Line "Expected" $speed "Green"
if ($tooSmall) {
    Write-Host ""
    Warn "This PC has little memory for this model (about $budget GB usable, it needs ~28)."
    Warn "It may be very slow or fail. 32 GB of RAM (or more) is the realistic minimum."
}

# ---------- keep the user's own choices from the previous config ----------
$keep = @{ Dash = "cockpit"; Name = "Qwen4 Uncensored"; Allowed = @('(Join-Path $Root "workspace")'); Roots = @(); UBatch = 1024; Kv = "q8_0"; Draft = "none"; DraftN = 4; Effort = "high" }
if ($HasConfig) {
    $keep.Name = $ModelName; $keep.Dash = $Dashboard
    $keep.Allowed = @($AllowedFolders | ForEach-Object { if ($_ -eq $Workspace) { '(Join-Path $Root "workspace")' } else { '"' + $_ + '"' } })
    $keep.Roots = @($ProjectRoots | ForEach-Object { '"' + $_ + '"' })
    $keep.UBatch = $UBatch; $keep.Kv = $KvType; $keep.Effort = $ReasoningEffort
    $keep.Draft = $Draft; $keep.DraftN = $DraftN
    Copy-Item $ConfigFile "$ConfigFile.bak" -Force
}
$allowedBlock = ($keep.Allowed | ForEach-Object { "    $_" }) -join "`r`n"
$rootsBlock   = ($keep.Roots   | ForEach-Object { "    $_" }) -join "`r`n"

$content = @"
# ============================================================
#  Starforge - your settings
#  Made by the hardware detection on $(Get-Date -Format 'yyyy-MM-dd HH:mm') for:
#  $cpuName | $ramGB GB RAM | $gpuLabel
#  Edit freely, then restart Start.bat. Install > Hardware rewrites the hardware part
#  (your name, folders and tuned settings are kept).
# ============================================================

# --- Identity ---
`$ModelName   = "$($keep.Name)"     # the AI's name in the Start window and console (rename it!)

# --- Hardware (detected) ---
`$Backend     = "$backend"             # cuda (NVIDIA) | rocm (AMD + HIP SDK) | vulkan (any GPU) | cpu
`$GpuName     = "$($gpuLabel -replace '"', '')"
`$VramGB      = $vramGB
`$Threads     = $threads

# --- Model (DealignAI uncensored Qwen4-35B-A3B) ---
# Q6_K = 51.3 GB (near-full quality) | Q4_K_M = 37.4 GB (balanced) | IQ2_XXS = 22.4 GB (smallest)
# Rule of thumb: model size + 6 GB must fit in (VRAM + RAM - 10 GB). Picked for this PC: $($pick.Name)
`$Quant       = "$($pick.Name)"
`$ModelGB     = $($pick.GB)
`$UseVision   = `$true         # lets you send images (adds 0.9 GB)

# --- Memory ---
`$Context     = $context      # tokens per conversation (more = longer chats, but slower and more memory)
`$CacheRamMB  = $cacheRam     # RAM that keeps recent conversations ready (no full re-read when switching chats)
`$Slots       = 1             # conversations processed at the same time (1 = all power to one)

# --- Speed (Install > Tune measures the best values for this PC) ---
`$UBatch      = $($keep.UBatch)          # prompt-reading batch size: 512 / 1024 / 2048
`$KvType      = "$($keep.Kv)"        # q8_0 (half size) or f16
`$Draft       = "$($keep.Draft)"        # guess-ahead helper: none | mtp | dflash2 (faster on some PCs, slower on others)
`$DraftN      = $($keep.DraftN)             # words it guesses per step
`$ReasoningEffort = "$($keep.Effort)"    # how much it thinks before answering: xhigh | high | low | off
`$CtxCheckpoints = 32         # saved points in a chat: an edited message only re-reads from the nearest one
`$NCpuMoe     = $([int][math]::Max(0, [math]::Min(40, [math]::Ceiling(40 * (1 - $onGpu)))))           # only for old engines without automatic memory split

# --- Long runs ---
`$KeepAwake   = `$true         # keep the PC awake while Start.bat runs
`$AutoRestart = `$true         # restart the model by itself if it crashes (max 5 per hour)
`$Dashboard   = "$($keep.Dash)"     # cockpit = CHAOS CORE live window opens at start | simple = text dashboard only
`$EngineBuild = "$EngineBuild"            # "" = latest llama.cpp, or a build like "b13267" to stay on it
`$EngineArgs  = @($(($EngineArgs | ForEach-Object { '"' + $_ + '"' }) -join ', '))   # extra engine arguments
`$DropOldThinking = `$false    # `$true strips old "thinking" from prompts: saves room but forces big re-reads

# --- Folders the AI may read AND write (Install > Folders edits these) ---
`$AllowedFolders = @(
$allowedBlock
)
# every subfolder of these is added automatically at each start (e.g. "D:\Projects")
`$ProjectRoots = @(
$rootsBlock
)

# --- Network ports (change only if something else uses them) ---
`$LlamaPort = 8080; `$WebUIPort = 3000; `$SearxPort = 8888; `$McpoPort = 8000

# --- Sampling recommended by the model card ---
`$Temp = 1.0; `$TopP = 0.95; `$TopK = 20
"@
Save-Text $ConfigFile $content -Bom
Write-Host ""
Ok "Saved your settings in config.ps1"
if ($HasConfig -and ($backend -ne $oldBackend -or $pick.Name -ne $oldQuant)) {
    Warn "Engine or model changed: run Install > Update (4) to download what's needed."
}
