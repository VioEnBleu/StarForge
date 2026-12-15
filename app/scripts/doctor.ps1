# ============================================================
#  Starforge - Doctor: checks everything and explains what's wrong, in plain words.
#  Writes data\logs\doctor.txt to send to someone helping you.
# ============================================================
$ErrorActionPreference = "Continue"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - doctor"
$report = New-Object System.Collections.Generic.List[string]
$problems = New-Object System.Collections.Generic.List[string]
function R($k, $v, [string]$state = "ok") {
    $color = @{ ok = "Green"; warn = "Yellow"; bad = "Red"; info = "Gray" }[$state]
    $mark  = @{ ok = "[ok]"; warn = "[! ]"; bad = "[X ]"; info = "[  ]" }[$state]
    Write-Host ("   {0} {1,-16} {2}" -f $mark, $k, $v) -ForegroundColor $color
    $report.Add(("{0} {1,-16} {2}" -f $mark, $k, $v))
}
function Problem($text) { $problems.Add($text) }
Show-Banner "doctor"

# ---- this PC ----
$os = [Environment]::OSVersion.Version
R "Windows" "$($os.Major) build $($os.Build)" $(if ($os.Build -ge 17763) { "ok" } else { "bad" })
$ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
$freeRam = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1)
R "RAM" "$ram GB total, $freeRam GB free now" $(if ($ram -ge 32) { "ok" } else { "warn" })
Get-CimInstance Win32_VideoController | ForEach-Object { R "Graphics" "$($_.Name) (driver $($_.DriverVersion))" "info" }
R "Folder" $Root $(if ($Root -match '[^\x00-\x7F]') { "warn" } else { "ok" })
if ($Root -match '[^\x00-\x7F]') { Problem "The folder path has accents/special characters: move Starforge to e.g. D:\Starforge if things fail." }
$drive = (Get-Item $Root).PSDrive
R "Free disk" ("{0:N1} GB on {1}:" -f ($drive.Free / 1GB), $drive.Name) $(if ($drive.Free -gt 10GB) { "ok" } else { "warn" })
$vc = Test-Path "$env:SystemRoot\System32\vcruntime140.dll"
R "VC++ runtime" $(if ($vc) { "present" } else { "MISSING" }) $(if ($vc) { "ok" } else { "bad" })
if (-not $vc) { Problem "Install https://aka.ms/vs/17/release/vc_redist.x64.exe" }

# ---- Starforge ----
if (-not $HasConfig) { R "Settings" "missing - not installed yet" "bad"; Problem "Run Install.bat > 1 (Core)." }
else {
    R "Engine type" "$Backend" "info"
    R "Model" "$ModelFile" "info"
    R "Context" "$Context tokens, batch $UBatch, KV $KvType" "info"
    $server = Join-Path $BinDir "llama-server.exe"
    if (Test-Path $server) {
        $ver = if (Test-Path (Join-Path $BinDir "VERSION.txt")) { (Get-Content (Join-Path $BinDir "VERSION.txt") -Raw).Trim() } else { "?" }
        R "Engine" $ver "ok"
        if ($Backend -eq "rocm") {
            if (Use-HipPath) { R "HIP SDK" $env:HIP_PATH "ok" } else { R "HIP SDK" "not found" "bad"; Problem "ROCm needs AMD's HIP SDK: install it, or switch to Vulkan (Install > Hardware, then Update)." }
        }
        $devs = Invoke-Native $server @("--list-devices")
        $gpu = @($devs -split "`n" | Where-Object { $_ -match '^\s*(CUDA|ROCm|Vulkan)\d+:' } | ForEach-Object { $_.Trim() })
        if ($gpu.Count) { $gpu | ForEach-Object { R "Engine sees" $_ "ok" } }
        elseif ($Backend -ne "cpu") { R "Engine sees" "NO graphics card" "bad"; Problem "The engine doesn't see the graphics card: update the GPU driver and reboot, then Install > Update." }
    } else { R "Engine" "not installed" "bad"; Problem "Run Install.bat > 1 (Core)." }

    $m = Join-Path $ModelDir $ModelFile
    if (Test-Path "$m.done") { R "Model file" ("{0:N1} GB, complete" -f ((Get-Item $m).Length / 1GB)) "ok" }
    elseif (Test-Path $m) { R "Model file" ("{0:N1} GB, INCOMPLETE" -f ((Get-Item $m).Length / 1GB)) "bad"; Problem "The model download isn't finished: Install.bat > 1 (Core) continues it." }
    else { R "Model file" "missing" "bad"; Problem "Run Install.bat > 1 (Core) to download the model." }

    if (Test-Venv $WebUIVenv "open_webui") { R "Chat page" "installed" "ok" }
    elseif (Test-Path $WebUIVenv) { R "Chat page" "installed but BROKEN" "bad"; Problem "The chat page's Python environment is broken: Install.bat > 4 (Update) rebuilds it (chats are kept)." }
    else { R "Chat page" "not installed" "bad"; Problem "Run Install.bat > 1 (Core)." }

    foreach ($p in @(@{ n = "model"; port = $LlamaPort }, @{ n = "chat page"; port = $WebUIPort }, @{ n = "tools"; port = $McpoPort }, @{ n = "web search"; port = $SearxPort })) {
        if (Test-PortBusy $p.port) { R "Port $($p.port)" "in use by $(Get-PortOwner $p.port) ($($p.n))" "info" } else { R "Port $($p.port)" "free ($($p.n) not running)" "info" }
    }
}

# ---- optional parts ----
$uv = Get-Uv; R "uv" $(if ($uv) { "installed" } else { "not installed" }) $(if ($uv) { "ok" } else { "warn" })
R "Tools" $(if (Test-ToolsInstalled) { "installed" } else { "not installed (optional)" }) "info"
R "Extensions" $(if (Test-ExtrasInstalled) { "installed" } else { "not installed (optional)" }) "info"
if (Get-Command docker -ErrorAction SilentlyContinue) { $null = Invoke-Native "docker" @("info"); R "Docker" $(if ($LASTEXITCODE -eq 0) { "running" } else { "installed but NOT running" }) $(if ($LASTEXITCODE -eq 0) { "ok" } else { "warn" }) }
else { R "Docker" "not installed (only for web search / Strix)" "info" }
$node = Get-Command node -ErrorAction SilentlyContinue
R "Node.js" $(if ($node) { (Invoke-Native "node" @("--version")).Trim() } else { "not installed (only for the files tool)" }) $(if ($node) { "ok" } else { "info" })

# ---- logs ----
$srvLog = Join-Path $LogDir "llama-server.log"
if (Test-Path $srvLog) {
    $t = Get-Content $srvLog -Raw
    if ($t -match "exceeds the available context size") { R "Context" "a chat went over the limit" "warn"; Problem "A chat went over the memory limit: start a new chat, or add the auto-compactor (docs\ADVANCED.md)." }
    foreach ($tip in (Explain-ServerLog $srvLog)) { if ($tip -notmatch "^Read the last lines") { Problem $tip } }
}
$mcpoLog = Join-Path $LogDir "mcpo.log"
if ((Test-Path $mcpoLog) -and ((Get-Content $mcpoLog -Raw) -match "JSONDecodeError|Traceback")) { Problem "The tool bridge crashed: run Install.bat > 2 (Tools) again." }

Write-Host ""
if ($problems.Count) {
    Write-Host "   Things to fix:" -ForegroundColor Yellow
    $i = 1; foreach ($p in ($problems | Select-Object -Unique)) { Write-Host "    $i. $p" -ForegroundColor Yellow; $i++ }
} else { Write-Host "   Everything looks fine." -ForegroundColor Green }

New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$report.Add(""); $report.Add("Problems:"); $problems | Select-Object -Unique | ForEach-Object { $report.Add(" - $_") }
foreach ($l in "llama-server.log", "openwebui.log", "openwebui.out.log", "mcpo.log") {
    $f = Join-Path $LogDir $l
    if (Test-Path $f) { $report.Add(""); $report.Add("===== $l (last 40 lines) ====="); Get-Content $f -Tail 40 | ForEach-Object { $report.Add($_) } }
}
$out = Join-Path $LogDir "doctor.txt"
$report | Set-Content $out -Encoding utf8
Write-Host "`n   Report saved: data\logs\doctor.txt" -ForegroundColor DarkGray
