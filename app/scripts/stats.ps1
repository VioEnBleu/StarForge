# ============================================================
#  Starforge - Stats: how many tokens your model read and wrote, and what that
#  would have cost on a paid API. Reads the engine logs (this run + the last 10 runs).
#  Prices: app\stats-prices.json (edit them to compare with other models).
# ============================================================
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - stats"
Show-Banner "stats  ·  $ModelName"

function Read-Shared([string]$path) {
    $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
    try { return (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
}

# one engine log -> totals. "new" input = tokens actually read; "cached" = context reused from memory
function Measure-Log([string]$path) {
    $r = @{ Requests = 0; New = 0L; Cached = 0L; Out = 0L; Ms = 0.0; EvalMs = 0.0; Peak = 0 }
    $tasks = @{}
    foreach ($l in ((Read-Shared $path) -split "`n")) {
        if ($l -notmatch '\| task (\d+) \|') { continue }
        $id = $Matches[1]
        if (-not $tasks.ContainsKey($id)) { $tasks[$id] = @{ In = 0; Out = 0; Total = 0 } }
        $t = $tasks[$id]
        if ($l -match 'prompt eval time =\s*([\d.]+) ms /\s*(\d+) tokens') { $t.In = [int]$Matches[2]; $r.Ms += [double]$Matches[1] }
        elseif ($l -match '\|\s+eval time =\s*([\d.]+) ms /\s*(\d+) tokens') { $t.Out = [int]$Matches[2]; $r.Ms += [double]$Matches[1]; $r.EvalMs += [double]$Matches[1] }
        elseif ($l -match 'stop processing: n_tokens = (\d+)') { $t.Total = [int]$Matches[1] }
    }
    foreach ($t in $tasks.Values) {
        if (-not $t.Total -and -not $t.In) { continue }
        $r.Requests++
        $r.New += $t.In; $r.Out += $t.Out
        $full = [math]::Max($t.In, $t.Total - $t.Out)          # the whole prompt this request sent
        $r.Cached += [math]::Max(0, $full - $t.In)
        if ($full -gt $r.Peak) { $r.Peak = $full }
    }
    return $r
}
function Add-To($a, $b) { foreach ($k in "Requests", "New", "Cached", "Out", "Ms", "EvalMs") { $a[$k] += $b[$k] }; if ($b.Peak -gt $a.Peak) { $a.Peak = $b.Peak } }

$now = @{ Requests = 0; New = 0L; Cached = 0L; Out = 0L; Ms = 0.0; EvalMs = 0.0; Peak = 0 }
$all = @{ Requests = 0; New = 0L; Cached = 0L; Out = 0L; Ms = 0.0; EvalMs = 0.0; Peak = 0 }
# this run = llama-server.log (+ copies kept when the model restarted); older runs = data\logs\old\<date>\
foreach ($f in (Get-ChildItem $LogDir -Filter "llama-server*.log" -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne "llama-server.out.log" })) {
    $m = Measure-Log $f.FullName; Add-To $now $m; Add-To $all $m
}
$runDirs = @(Get-ChildItem (Join-Path $LogDir "old") -Directory -ErrorAction SilentlyContinue)
$runs = 1 + $runDirs.Count
$oldest = $null
foreach ($d in $runDirs) {
    foreach ($f in (Get-ChildItem $d.FullName -Filter "llama-server*.log" -File | Where-Object { $_.Name -ne "llama-server.out.log" })) {
        Add-To $all (Measure-Log $f.FullName)
        if (-not $oldest -or $f.LastWriteTime -lt $oldest) { $oldest = $f.LastWriteTime }
    }
}
if (-not $all.Requests) { Write-Host "  No activity in the logs yet - chat a bit, then come back." -ForegroundColor Yellow; return }

$prices = Get-Content (Join-Path $AppDir "stats-prices.json") -Raw | ConvertFrom-Json

function N([double]$v) {
    if ($v -ge 1e9) { return "{0:N2} B" -f ($v / 1e9) }
    if ($v -ge 1e6) { return "{0:N2} M" -f ($v / 1e6) }
    if ($v -ge 1e3) { return "{0:N1} k" -f ($v / 1e3) }
    return "{0:N0}" -f $v
}
function Row([string]$label, [string]$a, [string]$b, [string]$color = "White") {
    Write-Host ("   {0,-26}" -f $label) -NoNewline -ForegroundColor Gray
    Write-Host ("{0,16}" -f $a) -NoNewline -ForegroundColor $color
    Write-Host ("{0,20}" -f $b) -ForegroundColor $color
}
function Cost($p, $s) { return ($s.New * $p.input + $s.Cached * $p.cache + $s.Out * $p.output) / 1e6 }
function Power($s) { return ($s.Ms / 3600000.0) * ($prices.electricity.watts / 1000.0) * $prices.electricity.price_per_kwh }

$since = if ($oldest) { "since " + $oldest.ToString("dd MMM HH:mm") } else { "" }
Write-Host ("   {0,-26}{1,16}{2,20}" -f "", "THIS RUN", "LAST $runs RUNS") -ForegroundColor Magenta
Write-Host ("   {0,-26}{1,16}{2,20}" -f "", "", $since) -ForegroundColor DarkGray
Row "Requests"                ("{0:N0}" -f $now.Requests) ("{0:N0}" -f $all.Requests)
Row "Tokens in (read)"        (N $now.New) (N $all.New) "Cyan"
Row "Tokens in (from cache)"  (N $now.Cached) (N $all.Cached) "DarkCyan"
Row "Tokens out (written)"    (N $now.Out) (N $all.Out) "Green"
Row "Total tokens"            (N ($now.New + $now.Cached + $now.Out)) (N ($all.New + $all.Cached + $all.Out)) "White"
Row "Biggest prompt"          (N $now.Peak) (N $all.Peak) "Gray"
Row "Time working"            ("{0:N1} h" -f ($now.Ms / 3600000)) ("{0:N1} h" -f ($all.Ms / 3600000)) "Gray"
function Speed($s) { if ($s.EvalMs -gt 0) { return "{0:N1} tok/s" -f ($s.Out / ($s.EvalMs / 1000)) } else { return "-" } }
Row "Avg writing speed"       (Speed $now) (Speed $all) "Gray"

Write-Host ""
Write-Host "   SAME TOKENS ON A PAID API (USD, list prices)" -ForegroundColor Magenta
foreach ($p in $prices.models) {
    Row $p.name ('$' + ("{0:N2}" -f (Cost $p $now))) ('$' + ("{0:N2}" -f (Cost $p $all))) "Yellow"
}
Write-Host ""
$cur = $prices.electricity.currency
Row "$ModelName (electricity)" (("{0:N2} " -f (Power $now)) + $cur) (("{0:N2} " -f (Power $all)) + $cur) "Green"
Write-Host ""
Write-Host ("   Electricity = time working x {0} W x {1} {2}/kWh (estimate). Thinking counts as output, as on paid APIs." -f $prices.electricity.watts, $prices.electricity.price_per_kwh, $cur) -ForegroundColor DarkGray
Write-Host "   Prices and power: app\stats-prices.json. Logs keep the last 10 runs only." -ForegroundColor DarkGray
