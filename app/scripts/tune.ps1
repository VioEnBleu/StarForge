# ============================================================
#  Starforge - Tune: measures which engine settings are fastest on THIS PC
#  Tries a few batch sizes, KV cache types and MTP, with a short and a long prompt,
#  then offers to save the winner in config.ps1. Takes ~20-30 min. Close Start.bat first.
#  (Your graphics card and RAM are busy during the test: don't game meanwhile.)
# ============================================================
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - tune"
Show-Banner "speed tuning"
if (-not (Test-CoreInstalled)) { Fail "Install the Core first." @("Install.bat > 1 (Core).") }
if ($Backend -eq "rocm") { [void](Use-HipPath) }
$server = Join-Path $BinDir "llama-server.exe"
$model  = Join-Path $ModelDir $ModelFile
if (Test-PortBusy $LlamaPort) { Fail "The model is running (port $LlamaPort is busy)." @("Close the Start.bat window first: the test needs all the graphics memory.") }
$port = 8090
$help = Invoke-Native $server @("--help")
$out  = Join-Path $LogDir "tune.txt"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

# test text: code-like lines (similar to what an agent reads)
$sb = New-Object System.Text.StringBuilder
$i = 0
while ($sb.Length -lt 110000) { [void]$sb.AppendLine("function step_$i(state) { const v = state.items[$i % 17] * $i; if (v > $($i*3)) { log('step $i over', v); } return { ...state, total: state.total + v, last: 'step_$i' }; }"); $i++ }
$long = $sb.ToString()
$short = $long.Substring(0, 7000)

function Bench($prompt, $n) {
    $body = @{ prompt = $prompt + "`n// Explain what these functions do:`n"; n_predict = $n; cache_prompt = $false; temperature = 0.7 } | ConvertTo-Json
    $r = Invoke-RestMethod "http://127.0.0.1:$port/completion" -Method Post -ContentType "application/json" -Body $body -TimeoutSec 3600
    return $r.timings
}

$base = @("-m", $model, "-c", "65536", "-fa", "on", "--jinja", "--host", "127.0.0.1", "--port", $port, "-np", "1")
if ($Threads) { $base += @("-t", $Threads) }
if ($help -match "--fit") { $base += @("--fit", "on") } else { $base += @("-ngl", "999", "--n-cpu-moe", $NCpuMoe) }
if ($help -match "--load-mode") { $base += @("--load-mode", "none") }
$mtpPath = Join-Path $ModelDir $MtpFile
$canMtp = (Test-Path $mtpPath) -and ($help -match "draft-mtp")

function Try-Config($name, $ub, $kv, [bool]$mtp) {
    Step "Testing: $name"
    $a = $base + @("-b", ([math]::Max(2048, $ub)), "-ub", $ub, "-ctk", $kv, "-ctv", $kv)
    if ($mtp) { $a += @("-md", $mtpPath, "--spec-type", "draft-mtp", "--spec-draft-n-max", "3") }
    $log = Join-Path $LogDir "tune-server.log"   # (data\logs)
    $p = Start-Process -FilePath $server -ArgumentList ($a | ForEach-Object { if ("$_" -match '\s') { "`"$_`"" } else { "$_" } }) -NoNewWindow -PassThru -RedirectStandardError $log -RedirectStandardOutput (Join-Path $LogDir "tune-server.out.log")
    try {
        $ok = $false
        for ($k = 0; $k -lt 300; $k++) {
            Start-Sleep 2
            if ($p.HasExited) { break }
            try { if ((Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2).status -eq "ok") { $ok = $true; break } } catch {}
        }
        if (-not $ok) { Warn "didn't start (see data\logs\tune-server.log) - skipped"; return $null }
        [void](Bench "warm up" 8)
        $s = Bench $short 200
        $l = Bench $long 200
        $res = [pscustomobject]@{
            Name = $name; UBatch = $ub; Kv = $kv; Mtp = $mtp
            ShortRead = [math]::Round($s.prompt_per_second); ShortGen = [math]::Round($s.predicted_per_second, 1)
            LongTokens = $l.prompt_n; LongRead = [math]::Round($l.prompt_per_second); LongGen = [math]::Round($l.predicted_per_second, 1)
        }
        # score = seconds for a typical agent step late in a session: read 30k tokens + write 400
        $res | Add-Member Score ([math]::Round(30000 / [math]::Max(1, $l.prompt_per_second) + 400 / [math]::Max(0.1, $l.predicted_per_second), 1))
        Ok ("read {0} t/s, write {1} t/s (short) | read {2} t/s, write {3} t/s at {4:N0} tokens -> {5} s per agent step" -f $res.ShortRead, $res.ShortGen, $res.LongRead, $res.LongGen, $res.LongTokens, $res.Score)
        return $res
    } catch { Warn "test failed: $($_.Exception.Message)"; return $null }
    finally { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue; Start-Sleep 3 } }
}

Write-Host "    This runs the model several times with different settings (~20-30 min)." -ForegroundColor Cyan
$results = @()
foreach ($ub in 512, 1024, 2048) { $r = Try-Config "batch $ub, KV q8_0" $ub "q8_0" $false; if ($r) { $results += $r } }
if (-not $results.Count) { Fail "No configuration started." (Explain-ServerLog (Join-Path $LogDir "tune-server.log")) }
$best = $results | Sort-Object Score | Select-Object -First 1
$r = Try-Config "batch $($best.UBatch), KV f16" $best.UBatch "f16" $false; if ($r) { $results += $r }
$best = $results | Sort-Object Score | Select-Object -First 1
if ($canMtp) { $r = Try-Config "batch $($best.UBatch), KV $($best.Kv), MTP" $best.UBatch $best.Kv $true; if ($r) { $results += $r } }
else { Info "MTP test skipped (no $MtpFile or this llama.cpp has no MTP)" }
$best = $results | Sort-Object Score | Select-Object -First 1

$table = $results | Sort-Object Score | Format-Table Name, ShortRead, ShortGen, LongRead, LongGen, Score -AutoSize | Out-String
$report = "Tune results $(Get-Date)`n(read/write = tokens per second; Score = seconds per agent step late in a session, lower is better)`n$table`nBest: $($best.Name)"
[IO.File]::WriteAllText($out, $report)
Write-Host $report
Info "Saved to data\logs\tune.txt"

$ans = Read-Host "Save '$($best.Name)' in config.ps1? (Y/N)"
if ($ans -match '^[Yy]') {
    $cfgPath = $ConfigFile
    $cfg = Get-Content $cfgPath -Raw
    $set = @{ "UBatch" = "$($best.UBatch)"; "KvType" = "`"$($best.Kv)`""; "UseMTP" = $(if ($best.Mtp) { '$true' } else { '$false' }) }
    foreach ($k in $set.Keys) {
        $v = $set[$k]
        if ($cfg -match "(?m)^\`$$k\s*=") { $cfg = [regex]::Replace($cfg, "(?m)^(\`$$k\s*=\s*)[^#\r\n]+?(\s*(#.*)?)$", { param($m) $m.Groups[1].Value + $v + $m.Groups[2].Value }) }
        else { $cfg = $cfg.TrimEnd() + "`r`n`$$k = $v`r`n" }
    }
    [IO.File]::WriteAllText($cfgPath, $cfg, (New-Object System.Text.UTF8Encoding $true))
    Ok "Saved - restart Start.bat to use it"
}
