# ============================================================
#  Starforge - setup menu (Install.bat)
# ============================================================
$ErrorActionPreference = "Stop"
$Host.UI.RawUI.WindowTitle = "Starforge - setup"

function Run-Script([string]$name, [string[]]$extra = @()) {
    # each part runs in its own PowerShell, so an error there never closes this menu
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot $name) @extra
    Write-Host ""
    Read-Host "  Press Enter to go back to the menu" | Out-Null
}
function Mark([bool]$ok) { if ($ok) { return @("installed", "Green") } else { return @("not installed", "DarkGray") } }
function Item([string]$key, [string]$title, [string]$desc, $state = $null) {
    Write-Host "   [$key] " -NoNewline -ForegroundColor Cyan
    Write-Host ("{0,-13}" -f $title) -NoNewline -ForegroundColor White
    Write-Host ("{0,-52}" -f $desc) -NoNewline -ForegroundColor Gray
    if ($state) { Write-Host $state[0] -ForegroundColor $state[1] } else { Write-Host "" }
}

while ($true) {
    . "$PSScriptRoot\common.ps1"          # re-read every time: steps change what's installed
    $core = Test-CoreInstalled; $tools = Test-ToolsInstalled; $extras = Test-ExtrasInstalled
    Clear-Host
    Show-Banner "your own private AI  ·  setup  ·  v$Version"
    if ($HasConfig) { Write-Host "   This PC: $GpuName  ·  model $Quant  ·  $Backend" -ForegroundColor DarkGray; Write-Host "" }

    Write-Host "   INSTALL" -ForegroundColor Magenta
    Item "1" "Core"       "the AI + its chat page (start here)"                     (Mark $core)
    Item "2" "Tools"      "web search, file access, live docs (Docker, Node.js)"    (Mark $tools)
    Item "3" "Extensions" "UI-design skill + Strix security scanner"                (Mark $extras)
    Write-Host ""
    Write-Host "   MAINTAIN" -ForegroundColor Magenta
    Item "4" "Update"     "update everything that's installed"
    Item "5" "Tune"       "measure the fastest settings for this PC"
    Item "6" "Folders"    "choose which folders the AI may read and write"
    Item "7" "Hardware"   "detect again after changing GPU or RAM"
    Item "8" "Doctor"     "something's wrong? find out what"
    Item "S" "Stats"      "tokens read/written and what they'd cost on a paid API"
    if ($extras) { Item "9" "Strix" "scan one of YOUR projects for security issues" }
    Write-Host ""
    Item "0" "Exit" ""
    Write-Host ""
    if (-not $core) { Write-Host "   New here? Press 1. When it's done, use Start.bat." -ForegroundColor Yellow }
    else { Write-Host "   Ready. Use Start.bat to launch $ModelName." -ForegroundColor Green }
    Write-Host ""

    $c = (Read-Host "   Choice").Trim()
    switch ($c) {
        "1" { Run-Script "install-core.ps1" }
        "2" { if (-not $core) { Write-Host "   Install the Core first (1)." -ForegroundColor Yellow; Start-Sleep 2 } else { Run-Script "install-tools.ps1" } }
        "3" { if (-not $core) { Write-Host "   Install the Core first (1)." -ForegroundColor Yellow; Start-Sleep 2 } else { Run-Script "install-extras.ps1" } }
        "4" {
            if (-not $HasConfig) { Write-Host "   Nothing installed yet - press 1." -ForegroundColor Yellow; Start-Sleep 2; break }
            & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "install-core.ps1")
            if ($tools)  { & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "install-tools.ps1") }
            if ($extras) { & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "install-extras.ps1") }
            Write-Host ""; Read-Host "  Press Enter to go back to the menu" | Out-Null
        }
        "5" {
            if (-not $core) { Write-Host "   Install the Core first (1)." -ForegroundColor Yellow; Start-Sleep 2; break }
            Write-Host "   [1] full: every engine build x model size x helpers (~45-60 min)   [2] only the helpers (~15 min)" -ForegroundColor Cyan
            $t = (Read-Host "   Choice").Trim()
            if ($t -eq "2") { Run-Script "tune.ps1" @("-DraftsOnly") } elseif ($t -eq "1") { Run-Script "tune.ps1" }
        }
        "6" { if (-not $HasConfig) { Write-Host "   Install the Core first (1)." -ForegroundColor Yellow; Start-Sleep 2 } else { Run-Script "folders.ps1" } }
        "7" { Run-Script "detect.ps1" @("-Force"); }
        "8" { Run-Script "doctor.ps1" }
        "9" { if ($extras) { Run-Script "strix.ps1" } }
        "s" { Run-Script "stats.ps1" }
        { $_ -in "0", "q", "Q", "" } { if ($c -ne "") { return } }
    }
}
