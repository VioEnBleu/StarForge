# ============================================================
#  Starforge - launcher + live dashboard (Start.bat)
#  Starts the model, the tools and the chat page, then shows what the AI is doing.
#  Built for long unattended runs: keeps the PC awake, restarts the model if it crashes,
#  saves the conversation cache to disk. Close the window (or press Q) to stop everything.
# ============================================================
param([switch]$ServerOnly)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - $ModelName"
if (-not $HasConfig) { Fail "Starforge isn't installed yet." @("Double-click Install.bat and choose 1 (Core).") }

# Start-Process joins arguments with spaces and does NOT quote them: quote anything with spaces ourselves
function Q([object[]]$list) { @($list | ForEach-Object { $v = "$_"; if ($v -match '\s' -and $v -notmatch '^".*"$') { '"' + $v + '"' } else { $v } }) }

$server = Join-Path $BinDir "llama-server.exe"
$model  = Join-Path $ModelDir $ModelFile
if ($Backend -eq "rocm" -and -not (Use-HipPath)) { Fail "The ROCm engine is selected but AMD's HIP SDK isn't installed." @("Install 'AMD HIP SDK for Windows', reboot, then Start.bat again.", "Or use Vulkan: Install.bat > 7 (Hardware), then 4 (Update).") }
if (-not (Test-Path $server)) { Fail "The engine isn't installed ($BinDir)." @("Install.bat > 1 (Core).") }
if (-not (Test-Path $model) -or -not (Test-Path "$model.done")) { Fail "The model $ModelFile isn't fully downloaded." @("Install.bat > 1 (Core): it continues the download.") }
if (Test-PortBusy $LlamaPort) { Fail "Port $LlamaPort is already used by $(Get-PortOwner $LlamaPort)." @("Is Start.bat already open in another window? Use that one.", "LM Studio / Ollama running? Close it, or change `$LlamaPort in config.ps1.") }
if (-not $ServerOnly -and (Test-PortBusy $WebUIPort)) { Fail "Port $WebUIPort (chat page) is already used by $(Get-PortOwner $WebUIPort)." @("Close the other program, or change `$WebUIPort in config.ps1.") }

Show-Banner "$ModelName  ·  starting up"

# ---------- engine arguments ----------
$help = Invoke-Native $server @("--help")
function Has($flag) { return $help -match [regex]::Escape($flag) }
$srvArgs = @(
    "-m", $model, "--alias", $ApiModel,
    "-c", $Context, "-np", $Slots,
    "-fa", "on", "--jinja",                       # proper chat template = working tool calls
    "-b", ([math]::Max(2048, [int]$UBatch)), "-ub", $UBatch,
    "-ctk", $KvType, "-ctv", $KvType,
    "--temp", $Temp, "--top-p", $TopP, "--top-k", $TopK,
    "--host", "127.0.0.1", "--port", $LlamaPort
)
if ($Threads) { $srvArgs += @("-t", $Threads) }
if ($Slots -gt 1) { $srvArgs += @("--kv-unified") }
if (Has "--fit") { $srvArgs += @("--fit", "on") } else { $srvArgs += @("-ngl", "999", "--n-cpu-moe", $NCpuMoe) }   # don't pass -ngl with --fit: it disables it
if (Has "--cache-ram") { $srvArgs += @("--cache-ram", $CacheRamMB) }
if ((Has "--ctx-checkpoints") -and $CtxCheckpoints -gt 0) { $srvArgs += @("--ctx-checkpoints", $CtxCheckpoints) }
$useKv = Has "--slot-save-path"
if ($useKv) { New-Item -ItemType Directory -Force -Path $KvDir | Out-Null; $srvArgs += @("--slot-save-path", $KvDir) }
if (Has "--load-mode") { $srvArgs += @("--load-mode", "none") }      # experts in RAM: fully loaded is faster than memory-mapped
# keep old "thinking" in prompts: stripping it changes the conversation at every tool step and this
# hybrid-attention model then has to re-read everything since the last user message
if ($DropOldThinking -and (Has "--no-reasoning-preserve")) { $srvArgs += @("--no-reasoning-preserve") }
if ((Has "--chat-template-kwargs") -and $ReasoningEffort -ne "high") { $srvArgs += @("--chat-template-kwargs", ('{\"reasoning_effort\":\"' + $ReasoningEffort + '\"}')) }
if ($UseVision -and (Test-Path (Join-Path $ModelDir $MmprojFile))) { $srvArgs += @("--mmproj", (Join-Path $ModelDir $MmprojFile)) }
if ($EngineArgs.Count) { $srvArgs += $EngineArgs }      # your own extra engine arguments (config.ps1)
$mtpArgs = @()          # draft (speculative decoding) arguments: MTP or DFlash2, see $Draft in config.ps1
if ($Draft -ne "none" -and $Slots -eq 1) {
    $mtpArgs = @(Get-DraftArgs $Draft $DraftN $help)
    if (-not $mtpArgs.Count) { Warn "`$Draft = $Draft but its file or engine support is missing - Install.bat > 4 (Update). Running without it." }
}

# ---------- logs: keep the previous runs (data\logs\old\<date-time>, last 10) ----------
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$prev = @(Get-ChildItem $LogDir -Filter "*.log" -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 })
if ($prev.Count) {
    $arch = Join-Path $LogDir ("old\" + (Get-Date -Format "yyyy-MM-dd_HH-mm-ss"))
    New-Item -ItemType Directory -Force -Path $arch | Out-Null
    $prev | Move-Item -Destination $arch -Force -ErrorAction SilentlyContinue
    Get-ChildItem (Join-Path $LogDir "old") -Directory | Sort-Object Name -Descending | Select-Object -Skip 10 | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
}
$serverLog = Join-Path $LogDir "llama-server.log"
$webuiLog  = Join-Path $LogDir "openwebui.out.log"

# ---------- model server ----------
$events = New-Object System.Collections.Generic.List[object]
function Note([string]$text, [string]$color = "Gray") { $events.Add(@((Get-Date -Format "HH:mm"), $text, $color)); while ($events.Count -gt 7) { $events.RemoveAt(0) } }
# saved conversation state: one file per model size and context size (another one can crash the engine)
$kvName = "last-$Quant-$Context.bin"      # per model size too: a state saved by another model file is useless
$kvBody = '{"filename":"' + $kvName + '"}'
$kvFlag = Join-Path $KvDir "restoring.flag"
function Save-Kv {
    if (-not $useKv) { return $false }
    try { Invoke-RestMethod "http://127.0.0.1:$LlamaPort/slots/0?action=save" -Method Post -ContentType "application/json" -Body $kvBody -TimeoutSec 300 | Out-Null; return $true } catch { return $false }
}
function Restore-Kv {
    $f = Join-Path $KvDir $kvName
    if (-not $useKv) { return }
    if (Test-Path $kvFlag) {
        # the last restore crashed the engine: set that file aside instead of crashing again
        Remove-Item $kvFlag -Force -ErrorAction SilentlyContinue
        if (Test-Path $f) { Move-Item $f "$f.bad" -Force -ErrorAction SilentlyContinue }
        Note "the saved conversation crashed the model last time - skipped it" "Yellow"
        return
    }
    if (-not (Test-Path $f)) { return }
    New-Item -ItemType File -Force -Path $kvFlag | Out-Null
    try {
        $r = Invoke-RestMethod "http://127.0.0.1:$LlamaPort/slots/0?action=restore" -Method Post -ContentType "application/json" -Body $kvBody -TimeoutSec 600
        Note ("last conversation restored from disk ({0:N0} tokens)" -f $r.n_restored) "Green"
    } catch {}
    Start-Sleep 3
    if ($srv -and -not $srv.HasExited) { Remove-Item $kvFlag -Force -ErrorAction SilentlyContinue }
}
function Start-Model([switch]$NoMtp, [switch]$Quiet) {
    $a = $srvArgs; if (-not $NoMtp) { $a += $mtpArgs }
    $p = Start-Process -FilePath $server -ArgumentList (Q $a) -NoNewWindow -PassThru `
            -RedirectStandardError $serverLog -RedirectStandardOutput (Join-Path $LogDir "llama-server.out.log")
    try { $p.PriorityClass = "AboveNormal" } catch {}
    for ($i = 0; $i -lt 300; $i++) {
        Start-Sleep 2
        if ($p.HasExited) { return $null }
        try { if ((Invoke-RestMethod "http://127.0.0.1:$LlamaPort/health" -TimeoutSec 2).status -eq "ok") { return $p } } catch {}
        if (-not $Quiet -and $i % 5 -eq 0) { Write-Host "    loading the model into memory... $([int]($i*2))s" -ForegroundColor DarkGray }
    }
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    return $null
}

Step "Engine: $Backend · $Quant · $Context tokens · batch $UBatch · thinking $ReasoningEffort$(if ($mtpArgs.Count) { " · draft $Draft x$DraftN" })"
$srv = Start-Model
if (-not $srv -and $mtpArgs.Count) {
    Warn "Didn't start with the $Draft draft - retrying without it (set `$Draft = ""none"" in config.ps1 to skip this)."
    $mtpArgs = @(); $srv = Start-Model -NoMtp
}
if (-not $srv) {
    Write-Host "`n    --- last lines of data\logs\llama-server.log ---" -ForegroundColor DarkGray
    Get-Content $serverLog -Tail 15 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
    Fail "The model didn't start." (Explain-ServerLog $serverLog)
}
Ok "Model online"
Restore-Kv

# ---------- coding agent settings follow this install (only if they're ours) ----------
$ocUser = Join-Path $env:USERPROFILE ".config\opencode\opencode.json"
$ocOurs = Join-Path $DataDir "opencode.json"
if ((Test-Path $ocOurs) -and (Test-Path $ocUser) -and (Select-String -Path $ocUser -Pattern '"starforge"|"qwen4-local"' -Quiet)) {
    if ((Get-Content $ocOurs -Raw) -ne (Get-Content $ocUser -Raw)) { Copy-Item $ocOurs $ocUser -Force }
}

$webui = $null; $mcpo = $null
if (-not $ServerOnly) {
    # ---------- tools (Install > Tools) ----------
    if (Test-ToolsInstalled) {
        Step "Tools"
        if (Get-Command docker -ErrorAction SilentlyContinue) {
            $null = Invoke-Native "docker" @("start", "searxng")
            if ($LASTEXITCODE -eq 0) { Ok "web search ready" } else { Info "web search off (Docker Desktop not running)" }
        }
        $uv = Get-Uv
        $uvBin = if ($uv) { (Invoke-Native $uv @("tool", "dir", "--bin")).Trim() } else { $null }
        $mcpoExe = if ($uvBin) { Join-Path $uvBin "mcpo.exe" } else { $null }
        $mcpoCfg = Join-Path $ToolsDir "mcpo.json"
        if (-not $mcpoExe -or -not (Test-Path $mcpoExe)) { Warn "tool bridge (mcpo) missing - run Install.bat > 2 (Tools)"; Note "tools missing: Install.bat > 2 (Tools)" "Yellow" }
        elseif (Test-PortBusy $McpoPort) { Warn "port $McpoPort is used by $(Get-PortOwner $McpoPort) - tools not started"; Note "tools not started: port $McpoPort busy" "Yellow" }
        else {
            # folders the files tool may use: config.ps1 + every subfolder of the project roots
            $mc = Get-Content $mcpoCfg -Raw | ConvertFrom-Json
            $wanted = @($AllowedFolders)
            foreach ($pr in @($ProjectRoots)) {
                if ($pr -and (Test-Path $pr)) {
                    $wanted += @(Get-ChildItem $pr -Directory -ErrorAction SilentlyContinue |
                                 Where-Object { -not $_.Name.StartsWith(".") -and -not ($_.Attributes -band [IO.FileAttributes]::Hidden) } | ForEach-Object { $_.FullName })
                }
            }
            $ok = @($wanted | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique)
            if ($mc.mcpServers.files -and $ok.Count) {
                $mc.mcpServers.files.args = @("-y", "@modelcontextprotocol/server-filesystem") + $ok
                Save-Text $mcpoCfg ($mc | ConvertTo-Json -Depth 6)
            }
            $mcpo = Start-Process -FilePath $mcpoExe -ArgumentList (Q @("--host", "127.0.0.1", "--port", $McpoPort, "--config", $mcpoCfg)) `
                    -NoNewWindow -PassThru -RedirectStandardError (Join-Path $LogDir "mcpo.log") -RedirectStandardOutput (Join-Path $LogDir "mcpo.out.log")
            Ok "tools ready ($(@($mc.mcpServers.PSObject.Properties.Name) -join ', '))$(if ($ok.Count) { " · $($ok.Count) folders" })"
        }
    }

    # ---------- chat page (Open WebUI) ----------
    Step "Chat page"
    $env:DATA_DIR                = $WebUIData
    $env:WEBUI_SECRET_KEY_FILE   = Join-Path $WebUIData ".webui_secret_key"
    $env:OPENAI_API_BASE_URL     = "http://127.0.0.1:$LlamaPort/v1"
    $env:OPENAI_API_KEY          = "sk-local"
    $env:ENABLE_OLLAMA_API       = "False"
    $env:AIOHTTP_CLIENT_TIMEOUT  = "86400"      # long prompts can take minutes to read: never cut a request (it would be re-read)
    $env:ENABLE_WEB_SEARCH       = "True"       # defaults, used only until you change them in Settings > Web Search
    $env:WEB_SEARCH_ENGINE       = "searxng"
    $env:SEARXNG_QUERY_URL       = "http://127.0.0.1:$SearxPort/search?q=<query>"
    $env:WEB_SEARCH_RESULT_COUNT = "5"
    $py = Join-Path $WebUIVenv "Scripts\python.exe"
    Repair-Venv $WebUIVenv
    if (-not (Test-Path $py)) { Warn "The chat page isn't installed - only the model API runs. Install.bat > 1 (Core) adds it." }
    else {
        # files the chat page stored with the folder's old location (after moving/renaming Starforge)
        $db = Join-Path $WebUIData "webui.db"
        if (Test-Path $db) {
            $msg = (Invoke-Native $py @((Join-Path $AppDir "webui\fix_paths.py"), $db, $WebUIData)).Trim()
            if ($msg -match "updated") { Note $msg "Cyan" }
            # recommended chat-page settings, once: no follow-up/tags requests (they resend the whole chat), lazy skills
            $msg = (Invoke-Native $py @((Join-Path $AppDir "webui\tune_webui.py"), $db, (Join-Path $WebUIData ".starforge-settings"))).Trim()
            if ($msg -match "applied") { Note $msg "Cyan" }
        }
        # auto-compaction filter: installed / updated in the chat page's database (needs the first account to exist)
        $db = Join-Path $WebUIData "webui.db"
        if (Test-Path $db) {
            $msg = (Invoke-Native $py @((Join-Path $AppDir "webui\install_compactor.py"), $db, (Join-Path $AppDir "webui\compactor.py"), "$([math]::Min([int]$Context, 65536))")).Trim()
            if ($msg -match "installed|updated") { Ok $msg; Note $msg "Cyan" }
        }
        # started through Python itself: keeps working even if the folder is moved or renamed
        $webui = Start-Process -FilePath $py -ArgumentList @("-c", '"from open_webui import app; app()"', "serve", "--host", "127.0.0.1", "--port", $WebUIPort) `
                  -NoNewWindow -PassThru -RedirectStandardError (Join-Path $LogDir "openwebui.log") -RedirectStandardOutput $webuiLog
        $up = $false
        for ($i = 0; $i -lt 150; $i++) {
            Start-Sleep 2
            if ($webui.HasExited) { break }
            try { Invoke-WebRequest "http://127.0.0.1:$WebUIPort/health" -UseBasicParsing -TimeoutSec 2 | Out-Null; $up = $true; break } catch {}
            if ($i % 10 -eq 0) { Write-Host "    starting the chat page... $([int]($i*2))s" -ForegroundColor DarkGray }
        }
        if ($up) { Ok "chat page ready"; Start-Process "http://127.0.0.1:$WebUIPort" }
        else {
            Get-Content (Join-Path $LogDir "openwebui.log") -Tail 8 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
            Warn "The chat page didn't start (the model API still works). Fix: Install.bat > 4 (Update). Your chats are safe in data\webui."
            Note "chat page didn't start: Install.bat > 4 (Update)" "Yellow"
            Start-Sleep 5
        }
    }
}

# ---------- keep the PC awake ----------
if ($KeepAwake) {
    try {
        Add-Type -Namespace Win32 -Name Power -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);' -ErrorAction Stop
        [void][Win32.Power]::SetThreadExecutionState([uint32]2147483649)   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED (the screen can still turn off)
    } catch { Note "couldn't block sleep: set Windows to never sleep for overnight runs" "Yellow" }
}

# ============================================================
#  Live dashboard
# ============================================================
$st = @{ Phase = "idle"; Pct = 0; Done = 0; Speed = 0.0; Gen = 0; GenSpeed = 0.0; Ctx = 0; CtxMax = [int]$Context
         LastRead = ""; LastWrite = ""; Requests = 0; Restarts = 0; Saved = "-"; Ram = ""; Gpu = ""; Started = Get-Date; SharedBase = $null }
$tails = @{}
function Read-New([string]$path) {
    # new complete lines since last time; survives the file being recreated (restart)
    if (-not (Test-Path $path)) { return @() }
    if (-not $tails.ContainsKey($path)) { $tails[$path] = @{ Pos = 0L; Rest = "" } }
    $t = $tails[$path]
    try {
        $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
        try {
            if ($fs.Length -lt $t.Pos) { $t.Pos = 0L; $t.Rest = "" }
            if ($fs.Length -eq $t.Pos) { return @() }
            [void]$fs.Seek($t.Pos, [IO.SeekOrigin]::Begin)
            $buf = New-Object byte[] ([int][math]::Min(4MB, $fs.Length - $t.Pos))
            $n = $fs.Read($buf, 0, $buf.Length)
            $t.Pos += $n
            $text = $t.Rest + [Text.Encoding]::UTF8.GetString($buf, 0, $n)
        } finally { $fs.Dispose() }
    } catch { return @() }
    $lines = $text -split "`n"
    $t.Rest = $lines[-1]
    if ($lines.Count -gt 1) { return $lines[0..($lines.Count - 2)] } else { return @() }
}
function Parse-Server([string]$l) {
    if ($l -match "n_ctx_slot = (\d+)") { $st.CtxMax = [int]$Matches[1] }
    elseif ($l -match "launch_slot_.*task \d+") { $st.Requests++; $st.Phase = "reading"; $st.Pct = 0; $st.Speed = 0; $st.Gen = 0 }
    elseif ($l -match "prompt processing, n_tokens =\s*(\d+), progress = ([\d.]+).*?/\s*([\d.]+) tokens per second") {
        $st.Phase = "reading"; $st.Done = [int]$Matches[1]; $st.Pct = [int]([double]$Matches[2] * 100); $st.Speed = [double]$Matches[3] }
    elseif ($l -match "n_gen =\s*(\d+), tg =\s*([\d.]+) t/s") { $st.Phase = "writing"; $st.Gen = [int]$Matches[1]; $st.GenSpeed = [double]$Matches[2] }
    elseif ($l -match "prompt eval time =\s*([\d.]+) ms /\s*(\d+) tokens.*?([\d.]+) tokens per second\)") {
        $st.LastRead = "read {0:N0} in {1:N1}s ({2:N0}/s)" -f [int]$Matches[2], ([double]$Matches[1] / 1000), [double]$Matches[3] }
    elseif ($l -match "\|\s+eval time =\s*([\d.]+) ms /\s*(\d+) tokens.*?([\d.]+) tokens per second\)") {
        $st.LastWrite = "wrote {0:N0} in {1:N1}s ({2:N1}/s)" -f [int]$Matches[2], ([double]$Matches[1] / 1000), [double]$Matches[3] }
    elseif ($l -match "stop processing: n_tokens = (\d+)") { $st.Phase = "idle"; $st.Ctx = [int]$Matches[1] }
    elseif ($l -match "(?i)\berror\b|out of memory|failed to" -and $l -notmatch "Flash Attention|log_server_r") {
        $msg = ($l.Trim() -replace '^\S+\s+\S+\s+', ''); if ($msg.Length -gt 90) { $msg = $msg.Substring(0, 90) }
        Note $msg "Red" }
}
function Parse-WebUI([string]$l) {
    if ($l -match "\[compactor\] compacted .*? (\d+) -> (\d+) tokens.*took (\d+)s") { Note ("compacted a long chat: {0:N0}k -> {1:N0}k tokens in {2}s" -f ([int]$Matches[1] / 1000), ([int]$Matches[2] / 1000), $Matches[3]) "Cyan" }
    elseif ($l -match "\[compactor\] FAILED") { Note "compaction failed - full chat sent instead" "Yellow" }
}
function Sample-Memory {
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $st.Ram = "RAM {0:N1} / {1:N1} GB" -f (($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB), ($os.TotalVisibleMemorySize / 1MB)
    } catch {}
    try {
        # WMI class names don't depend on the Windows language (performance counter names do)
        $ded = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUAdapterMemory -ErrorAction Stop |
               Sort-Object { [double]$_.DedicatedUsage } -Descending | Select-Object -First 1
        $tot = if ($VramGB) { " / {0:N0}" -f $VramGB } else { "" }
        $st.Gpu = "VRAM {0:N1}{1} GB" -f ([double]$ded.DedicatedUsage / 1GB), $tot
        # "shared" GPU memory: experts kept in RAM already count here right after loading (normal).
        # Only a growth above that first reading means the graphics card is overflowing (slower).
        $shared = [double]$ded.SharedUsage
        if ($null -eq $st.SharedBase) { $st.SharedBase = $shared }
        if ($shared - $st.SharedBase -gt 1.5GB) { $st.Gpu += "  (overflowing {0:N1} GB into RAM: slower)" -f (($shared - $st.SharedBase) / 1GB) }
    } catch {}
}
function Bar([double]$frac, [int]$w = 24) {
    $frac = [math]::Max(0, [math]::Min(1, $frac)); $f = [int]($frac * $w)
    return ("█" * $f) + ("░" * ($w - $f))
}
function W([int]$row, [string]$text, [string]$color = "Gray") {
    $width = [math]::Max(40, [Console]::WindowWidth - 1)
    if ($text.Length -gt $width) { $text = $text.Substring(0, $width) }
    [Console]::SetCursorPosition(0, $row)
    Write-Host $text.PadRight($width) -ForegroundColor $color -NoNewline
}
function Draw {
    $up = (Get-Date) - $st.Started
    W 0 ("  ★ STARFORGE  ·  $ModelName  ·  online {0:00}:{1:mm}:{1:ss}" -f [int]$up.TotalHours, $up) "Magenta"
    W 1 ("  " + ("─" * 70)) "DarkGray"
    W 2 ("  Chat page   http://127.0.0.1:$WebUIPort" + $(if (-not $webui -or $webui.HasExited) { "  (not running)" })) "Cyan"
    W 3 "  API         http://127.0.0.1:$LlamaPort/v1   (model id: $ApiModel)" "DarkCyan"
    if ($compact) {
        # the cockpit window shows the live details: keep this one short
        W 4 ""
        $state = switch ($st.Phase) { "reading" { "reading a message ($($st.Pct)%)" } "writing" { "writing ({0:N1} tokens/s)" -f $st.GenSpeed } default { "idle" } }
        W 5 "  Status      $state   ·   live view in the CHAOS CORE window" $(if ($st.Phase -eq "idle") { "DarkGray" } else { "Green" })
        $top = 6
    } else {
        W 4 ""
        switch ($st.Phase) {
            "reading" { W 5 ("  ● Reading   {0} {1,3}%   {2:N0} tokens/s" -f (Bar ($st.Pct / 100)), $st.Pct, $st.Speed) "Yellow" }
            "writing" { W 5 ("  ● Writing   {0:N0} tokens   {1:N1} tokens/s" -f $st.Gen, $st.GenSpeed) "Green" }
            default   { W 5 "  ○ Idle      waiting for a message" "DarkGray" }
        }
        W 6 ("  Last        " + $(if ($st.LastRead) { "$($st.LastRead) · $($st.LastWrite)" } else { "-" })) "Gray"
        $cf = if ($st.CtxMax) { $st.Ctx / $st.CtxMax } else { 0 }
        W 7 ("  Context     {0} {1:N0} / {2:N0} tokens" -f (Bar $cf), $st.Ctx, $st.CtxMax) $(if ($cf -gt 0.85) { "Yellow" } else { "Gray" })
        W 8 ("  Memory      " + $(if ($st.Gpu) { "$($st.Gpu) · " }) + $st.Ram) $(if ($st.Gpu -match "overflowing") { "Yellow" } else { "Gray" })
        W 9 ("  Requests    {0}   ·   restarts {1}   ·   cache saved {2}" -f $st.Requests, $st.Restarts, $st.Saved) "Gray"
        $top = 10
    }
    W $top ("  " + ("─" * 70)) "DarkGray"
    for ($i = 0; $i -lt 7; $i++) {
        if ($i -lt $events.Count) { $e = $events[$i]; W ($top + 1 + $i) ("  {0}  {1}" -f $e[0], $e[1]) $e[2] } else { W ($top + 1 + $i) "" }
    }
    W ($top + 8) ("  " + ("─" * 70)) "DarkGray"
    W ($top + 9) "  [C] cockpit   [W] open chat   [L] logs   [Q] stop everything" "Cyan"
}

# The live view is the CHAOS CORE cockpit, right in this window (it replaces the text view).
# This script keeps running silently behind it: watchdog, cache saves. Q in the cockpit stops everything.
# If the cockpit can't start, the text view below takes over and C retries.
$cockpit = $null; $cockpitAt = Get-Date; $cockpitErr = Join-Path $LogDir "cockpit-error.log"
function Start-Cockpit {
    $vp = if (Test-Venv $ConsoleVenv "textual") { Get-VenvPython $ConsoleVenv } else { $null }
    if (-not $vp) { Note "cockpit not installed - Install.bat > 4 (Update) adds it" "Yellow"; return $null }
    $env:PYTHONIOENCODING = "utf-8"
    $env:PYTHONPATH = $vp.PythonPath           # only set when the environment's own launcher is broken
    if ([Console]::WindowWidth -lt 140) { cmd /c "mode con: cols=150 lines=46" 2>$null | Out-Null }   # room for the big logo
    Clear-Host
    $script:cockpitAt = Get-Date
    $p = Start-Process -FilePath $vp.Exe -NoNewWindow -PassThru -RedirectStandardError $cockpitErr -ArgumentList (Q @(
        (Join-Path $AppDir "console\starforge_console.py"), "--name", $ModelName, "--gpu", $GpuName, "--backend", $Backend,
        "--log", $serverLog, "--url", "http://127.0.0.1:$LlamaPort", "--webui", "http://127.0.0.1:$WebUIPort"))
    $env:PYTHONPATH = $null
    return $p
}
function Stop-Cockpit { if ($cockpit -and -not $cockpit.HasExited) { Stop-Process -Id $cockpit.Id -Force -ErrorAction SilentlyContinue } }

Note "$ModelName is online" "Green"
$compact = $false
if ($Dashboard -ne "simple") { $cockpit = Start-Cockpit }
if (-not $cockpit) { Clear-Host }
try { [Console]::CursorVisible = $false } catch {}
$lastSavedTask = $null; $tick = 0; $restartTimes = @(); $lastWidth = [Console]::WindowWidth
Sample-Memory
try {
    while ($true) {
        foreach ($l in (Read-New $serverLog)) { Parse-Server $l }
        foreach ($l in (Read-New $webuiLog))  { Parse-WebUI $l }
        $quit = $false
        if ($cockpit -and $cockpit.HasExited) {
            if (((Get-Date) - $cockpitAt).TotalSeconds -lt 15) {
                # it crashed at start: show why and keep running with the text view
                $cockpit = $null; Clear-Host
                $why = @(Get-Content $cockpitErr -ErrorAction SilentlyContinue | Where-Object { $_.Trim() }) | Select-Object -Last 1
                Note ("cockpit couldn't start: " + $(if ($why) { $why.Trim() } else { "no details" })) "Yellow"
                Note "details: data\logs\cockpit-error.log  ·  C retries" "DarkGray"
            } else { $quit = $true }                       # Q in the cockpit = stop everything
        }
        if (-not $cockpit) {
            if ([Console]::WindowWidth -ne $lastWidth) { Clear-Host; $lastWidth = [Console]::WindowWidth }
            Draw
        }

        while (-not $cockpit -and [Console]::KeyAvailable) {
            switch ([Console]::ReadKey($true).Key) {
                "Q" { $quit = $true }
                "W" { Start-Process "http://127.0.0.1:$WebUIPort" }
                "L" { Start-Process explorer.exe $LogDir }
                "C" { $script:cockpit = Start-Cockpit }
            }
        }
        if ($quit) { break }
        Start-Sleep -Milliseconds 700; $tick++

        # crash watchdog: restart the model (max 5 per hour) so unattended runs keep going
        if ($srv.HasExited) {
            # a clean exit (closing the window, Ctrl+C) is not a crash: stop everything instead of restarting
            $code = try { $srv.ExitCode } catch { $null }
            if ($null -eq $code -or $code -eq 0 -or $code -eq -1073741510 -or $code -eq 130) { break }
            $restartTimes = @($restartTimes | Where-Object { $_ -gt (Get-Date).AddHours(-1) })
            if (-not $AutoRestart -or $restartTimes.Count -ge 5) {
                if ($cockpit) { $AutoRestart = $false; Start-Sleep 2; continue }   # the cockpit shows "reactor offline"; Q there stops everything
                Note "the model stopped and won't be restarted (see data\logs)" "Red"; Draw; Read-Host | Out-Null; break }
            $restartTimes += (Get-Date); $st.Restarts++
            $crash = Join-Path $LogDir ("llama-server.crash-" + (Get-Date -Format "HH-mm-ss") + ".log")
            Copy-Item $serverLog $crash -ErrorAction SilentlyContinue
            Note "the model crashed - restarting (log kept: $(Split-Path $crash -Leaf))" "Yellow"; if (-not $cockpit) { Draw }
            $srv = Start-Model -NoMtp:($mtpArgs.Count -eq 0) -Quiet
            if (-not $srv) {
                if ($cockpit) { $AutoRestart = $false; $srv = [pscustomobject]@{ HasExited = $true }; continue }
                Note "restart failed - see data\logs\llama-server.log" "Red"; Draw; Read-Host | Out-Null; break }
            Note "model back online" "Green"; Restore-Kv
            continue
        }
        if (-not $cockpit -and $tick % 15 -eq 0) { Sample-Memory }
        # every ~20 s: if the model is idle and did something new, save its state to disk
        if ($useKv -and $tick % 28 -eq 0) {
            try {
                $sl = @(Invoke-RestMethod "http://127.0.0.1:$LlamaPort/slots" -TimeoutSec 3)[0]
                if ($sl -and -not $sl.is_processing -and $null -ne $sl.id_task -and $sl.id_task -ne $lastSavedTask) {
                    if (Save-Kv) { $lastSavedTask = $sl.id_task; $st.Saved = Get-Date -Format "HH:mm" }
                }
            } catch {}
        }
    }
}
finally {
    $wasCockpit = [bool]$cockpit
    Stop-Cockpit
    try { [Console]::CursorVisible = $true; if ($wasCockpit) { Clear-Host } else { [Console]::SetCursorPosition(0, 21) } } catch {}
    Write-Host "`n  Stopping... (saving the conversation cache)" -ForegroundColor DarkGray
    if ($srv -and -not $srv.HasExited) { [void](Save-Kv) }
    foreach ($p in $srv, $webui, $mcpo) { if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } }
    if ($KeepAwake) { try { [void][Win32.Power]::SetThreadExecutionState([uint32]2147483648) } catch {} }
    Write-Host "  Stopped. You can close this window." -ForegroundColor Green
}
