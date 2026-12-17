﻿# ============================================================
#  Starforge - Tune: measures what is really fastest on THIS PC, and saves it.
#  Full: every engine build you have (latest + pinned, with/without its MoE-cache option)
#        x every downloaded model size x the guess-ahead helpers (MTP, DFlash2 N=2/3/4/7).
#  Each one is timed on a real-size agent step: ~50k tokens of context, read new input, write a reply.
#  Close Start.bat first; don't game meanwhile. Results: data\logs\tune.txt
# ============================================================
param([switch]$DraftsOnly, [switch]$Quick)    # -DraftsOnly: only the helpers on your current engine/model
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - tune"
Show-Banner "speed tuning"
if (-not (Test-CoreInstalled)) { Fail "Install the Core first." @("Install.bat > 1 (Core).") }
if ($Backend -eq "rocm") { [void](Use-HipPath) }
if (Test-PortBusy $LlamaPort) { Fail "The model is running (port $LlamaPort is busy)." @("Close the Start.bat window first: the test needs all the graphics memory.") }
$port = 8090
$out  = Join-Path $LogDir "tune.txt"
$log  = Join-Path $LogDir "tune-server.log"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

# ---------- what can be tested ----------
# engines: the latest build (engine\<backend>) and any pinned one (engine\<backend>-bNNNNN)
$engines = @()
foreach ($d in @(Get-ChildItem $EngineDir -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq $Backend -or $_.Name -like "$Backend-b*" })) {
    $exe = Join-Path $d.FullName "llama-server.exe"
    if (-not (Test-Path $exe)) { continue }
    $build = if ($d.Name -eq $Backend) { "" } else { $d.Name.Substring($Backend.Length + 1) }
    $ver = if (Test-Path (Join-Path $d.FullName "VERSION.txt")) { ((Get-Content (Join-Path $d.FullName "VERSION.txt") -Raw).Trim() -split ' ')[0] } else { "?" }
    $engines += [pscustomobject]@{ Build = $build; Label = $(if ($build) { $build } else { "latest ($ver)" }); Exe = $exe; Help = (Invoke-Native $exe @("--help")) }
}
if (-not $engines.Count) { Fail "No engine found in data\engine." @("Install.bat > 1 (Core).") }
# models: every complete quant in data\models
$models = @(Get-ChildItem $ModelDir -Filter "Qwen4-35B-A3B-*.gguf" | Where-Object { $_.Name -notmatch "mtp|mmproj|Dflash" -and (Test-Path "$($_.FullName).done") } |
            ForEach-Object { [pscustomobject]@{ Quant = ($_.BaseName -replace '^Qwen4-35B-A3B-', ''); File = $_.FullName; GB = [math]::Round($_.Length / 1GB, 1) } })

if ($DraftsOnly) {
    $engines = @($engines | Where-Object { $_.Build -eq $EngineBuild })
    $models  = @($models | Where-Object { $_.Quant -eq $Quant })
}

# the DFlash2 drafter is small (~0.4 GB): fetch it so it can be tested
$dfPath = Join-Path $ModelDir $DFlashFile
if (@($engines | Where-Object { $_.Help -match "draft-dflash2" }).Count -and -not (Test-Path "$dfPath.done")) {
    Step "Downloading the DFlash2 drafter (~0.4 GB) to test it"
    curl.exe -L --fail --retry 3 -C - -o $dfPath (Get-DraftUrl "dflash2")
    if ($LASTEXITCODE -eq 0) { New-Item -ItemType File -Force -Path "$dfPath.done" | Out-Null } else { Warn "download failed - DFlash2 not tested" }
}

# ---------- test text: code-like lines, like what an agent reads ----------
$sb = New-Object System.Text.StringBuilder
$i = 0
while ($sb.Length -lt 170000) { [void]$sb.AppendLine("function step_$i(state) { const v = state.items[$i % 17] * $i; if (v > $($i*3)) { log('step $i over', v); } return { ...state, total: state.total + v, last: 'step_$i' }; }"); $i++ }
$bigText = $sb.ToString()
$smallText = $bigText.Substring(0, 6000)
$newText = "`n// New file to review:`n" + $bigText.Substring(0, 9000)

function Post($body) { Invoke-RestMethod "http://127.0.0.1:$port/completion" -Method Post -ContentType "application/json" -Body ($body | ConvertTo-Json) -TimeoutSec 3600 }
function Bench {
    $q = "`n// Explain what these functions do, then suggest improvements:`n"
    $samp = @{ temperature = $Temp; top_p = $TopP; top_k = $TopK }
    [void](Post (@{ prompt = "warm up"; n_predict = 8 } + $samp))
    $s = (Post (@{ prompt = $smallText + $q; n_predict = 256; cache_prompt = $false } + $samp)).timings
    # agent step late in a session: a big cached context, then new input arrives and a reply is written
    [void](Post (@{ prompt = $bigText; n_predict = 1; cache_prompt = $true } + $samp))
    $l = (Post (@{ prompt = $bigText + $newText + $q; n_predict = 600; cache_prompt = $true } + $samp)).timings
    return @($s, $l)
}

$base = @("-c", "65536", "-fa", "on", "--jinja", "--host", "127.0.0.1", "--port", $port, "-np", "1",
          "-b", ([math]::Max(2048, [int]$UBatch)), "-ub", $UBatch, "-ctk", $KvType, "-ctv", $KvType)
if ($Threads) { $base += @("-t", $Threads) }
if ($CtxCheckpoints -gt 0) { $base += @("--ctx-checkpoints", $CtxCheckpoints) }

function Try-Config($eng, $mdl, [string[]]$extra, [string]$draft, [int]$n, [string]$label) {
    Step "Testing: $label"
    $a = @("-m", $mdl.File) + $base
    if ($eng.Help -match "--fit") { $a += @("--fit", "on") } else { $a += @("-ngl", "999", "--n-cpu-moe", $NCpuMoe) }
    if ($eng.Help -match "--load-mode") { $a += @("--load-mode", "none") }
    $a += $extra
    if ($draft -ne "none") {
        $d = @(Get-DraftArgs $draft $n $eng.Help)
        if (-not $d.Count) { Info "skipped ($draft not available with this engine)"; return $null }
        $a += $d
    }
    $p = Start-Process -FilePath $eng.Exe -ArgumentList ($a | ForEach-Object { if ("$_" -match '\s') { "`"$_`"" } else { "$_" } }) -NoNewWindow -PassThru -RedirectStandardError $log -RedirectStandardOutput (Join-Path $LogDir "tune-server.out.log")
    try {
        $ok = $false
        for ($k = 0; $k -lt 300; $k++) {
            Start-Sleep 2
            if ($p.HasExited) { break }
            try { if ((Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2).status -eq "ok") { $ok = $true; break } } catch {}
        }
        if (-not $ok) { Warn "didn't start (see data\logs\tune-server.log) - skipped"; return $null }
        $s, $l = Bench
        $res = [pscustomobject]@{
            Name = $label; Engine = $eng.Build; Quant = $mdl.Quant; GB = $mdl.GB; Args = $extra; Draft = $draft; N = $n
            ChatWrite = [math]::Round($s.predicted_per_second, 1)
            Read      = [math]::Round($l.prompt_per_second)
            AgentWrite = [math]::Round($l.predicted_per_second, 1)
        }
        # score = seconds for a typical agent step at ~50k context: read 3,000 new tokens + write 800
        $res | Add-Member Score ([math]::Round(3000 / [math]::Max(1, $l.prompt_per_second) + 800 / [math]::Max(0.1, $l.predicted_per_second), 1))
        Ok ("chat write {0} t/s | at ~50k: read {1} t/s, write {2} t/s -> {3} s per agent step" -f $res.ChatWrite, $res.Read, $res.AgentWrite, $res.Score)
        return $res
    } catch { Warn "test failed: $($_.Exception.Message)"; return $null }
    finally { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue; Start-Sleep 4 } }
}

$nPlain = $engines.Count * $models.Count + @($engines | Where-Object { $_.Help -match "--moe-cache-cpu-share" }).Count * $models.Count
Write-Host ("    {0} engine build(s) x {1} model size(s) + helpers: about {2} min. Results: data\logs\tune.txt" -f $engines.Count, $models.Count, (3 * ($nPlain + 6))) -ForegroundColor Cyan

# ---------- 1. engine x model, plain ----------
$results = @()
foreach ($e in $engines) {
    foreach ($m in $models) {
        $r = Try-Config $e $m @() "none" 0 "$($e.Label) · $($m.Quant)"; if ($r) { $results += $r }
        if ($e.Help -match "--moe-cache-cpu-share" -and -not $Quick) {
            $r = Try-Config $e $m @("--moe-cache-cpu-share", "1") "none" 0 "$($e.Label) · $($m.Quant) · experts on CPU"; if ($r) { $results += $r }
        }
    }
}
if (-not $results.Count) { Fail "No configuration started." (Explain-ServerLog $log) }
$best = $results | Sort-Object Score | Select-Object -First 1
$bestEng = $engines | Where-Object { $_.Build -eq $best.Engine } | Select-Object -First 1
$bestMdl = $models | Where-Object { $_.Quant -eq $best.Quant } | Select-Object -First 1

# ---------- 2. guess-ahead helpers on the best plain setup (and DFlash2 on an engine that has it) ----------
if (Test-Path (Join-Path $ModelDir $MtpFile)) { $r = Try-Config $bestEng $bestMdl $best.Args "mtp" 3 "$($best.Name) · MTP x3"; if ($r) { $results += $r } }
if (Test-Path "$dfPath.done") {
    $dfEng = if ($bestEng.Help -match "draft-dflash2") { $bestEng } else { $engines | Where-Object { $_.Help -match "draft-dflash2" } | Select-Object -First 1 }
    if ($dfEng) {
        $dfArgs = if ($dfEng -eq $bestEng) { $best.Args } else { @() }
        foreach ($n in $(if ($Quick) { @(3, 4) } else { @(2, 3, 4, 7) })) {
            $r = Try-Config $dfEng $bestMdl $dfArgs "dflash2" $n "$($dfEng.Label) · $($bestMdl.Quant) · DFlash2 x$n"; if ($r) { $results += $r }
        }
    }
} elseif (-not @($engines | Where-Object { $_.Help -match "draft-dflash2" }).Count) { Info "DFlash2 not tested: needs a recent engine (Install.bat > 4 Update)" }
$best = $results | Sort-Object Score | Select-Object -First 1

# ---------- report ----------
$table = $results | Sort-Object Score | Format-Table @{ n = "Setup"; e = { $_.Name } }, @{ n = "Chat write"; e = { $_.ChatWrite } }, @{ n = "Read @50k"; e = { $_.Read } }, @{ n = "Write @50k"; e = { $_.AgentWrite } }, @{ n = "s/step"; e = { $_.Score } } -AutoSize | Out-String
$report = "Tune results $(Get-Date)`n(tokens per second; s/step = seconds for a typical agent step at ~50k context: read 3k + write 800, lower is better)`n$table`nBest: $($best.Name)"
[IO.File]::WriteAllText($out, $report)
Write-Host $report
if ($best.Quant -ne $Quant) { Info "Note: a smaller model file writes faster but is slightly less precise ($($best.Quant) vs $Quant)." }

$ans = Read-Host "Use '$($best.Name)' from now on? (Y/N)"
if ($ans -match '^[YyOo]') {
    $cfg = Get-Content $ConfigFile -Raw
    $argText = "@(" + (($best.Args | ForEach-Object { '"' + $_ + '"' }) -join ", ") + ")"
    $set = [ordered]@{ "EngineBuild" = "`"$($best.Engine)`""; "Quant" = "`"$($best.Quant)`""; "ModelGB" = "$(($models | Where-Object { $_.Quant -eq $best.Quant }).GB)"
                       "EngineArgs" = $argText; "Draft" = "`"$($best.Draft)`"" }
    if ($best.Draft -ne "none") { $set["DraftN"] = "$($best.N)" }
    foreach ($k in $set.Keys) {
        $v = $set[$k]
        if ($cfg -match "(?m)^\`$$k\s*=") { $cfg = [regex]::Replace($cfg, "(?m)^(\`$$k\s*=\s*)(@\([^\r\n]*?\)|[^#\r\n]+?)(\s*(#.*)?)$", { param($m) $m.Groups[1].Value + $v + $m.Groups[3].Value }) }
        else { $cfg = $cfg.TrimEnd() + "`r`n`$$k = $v`r`n" }
    }
    Save-Text $ConfigFile $cfg -Bom
    Ok "Saved - restart Start.bat to use it"
}
