# ============================================================
#  Starforge - which folders the AI may read and write (the "files" tool)
#  Two kinds:  single folders  |  project roots (every folder inside is added at each start)
#  Tip: drag a folder onto this window's prompt, or use the folder picker.
# ============================================================
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "Starforge - folders"

function Read-Block([string]$name) {
    $text = Get-Content $ConfigFile -Raw
    $m = [regex]::Match($text, "(?s)\`$$name\s*=\s*@\((.*?)\r?\n\)")
    if (-not $m.Success) { return @{ Text = $text; Match = $null; Lines = @() } }
    $lines = $m.Groups[1].Value -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") }
    return @{ Text = $text; Match = $m; Lines = @($lines) }
}
function Save-Block([string]$name, [string[]]$lines) {
    $b = Read-Block $name
    $body = (@($lines) | ForEach-Object { "    $_" }) -join "`r`n"
    $block = "`$$name = @(`r`n$body`r`n)"
    if ($b.Match) { $text = $b.Text.Substring(0, $b.Match.Index) + $block + $b.Text.Substring($b.Match.Index + $b.Match.Length) }
    else { $text = $b.Text.TrimEnd() + "`r`n`r`n$block`r`n" }
    Save-Text $ConfigFile $text -Bom
}
function To-Path([string]$line) {
    if ($line -match '^\(Join-Path \$Root "(.+)"\)$') { return (Join-Path $Root $Matches[1]) }
    return $line.Trim('"')
}
function Pick-Folder {
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = "Choose a folder the AI may read and write"
    $d.ShowNewFolderButton = $true
    $owner = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
    if ($d.ShowDialog($owner) -eq "OK") { return $d.SelectedPath }
    return $null
}
function Add-To([string]$name, [string]$path) {
    if (-not $path) { return }
    $path = $path.Trim().Trim('"').TrimEnd('\')
    if (-not (Test-Path $path -PathType Container)) { Write-Host "   Not a folder: $path" -ForegroundColor Red; Start-Sleep 2; return }
    if ($path.Length -le 3) { Write-Host "   Refusing a whole drive ($path): pick a project folder." -ForegroundColor Red; Start-Sleep 2; return }
    $b = Read-Block $name
    if (@($b.Lines | ForEach-Object { To-Path $_ }) -contains $path) { return }
    Save-Block $name (@($b.Lines) + "`"$path`"")
}

while ($true) {
    $a = Read-Block "AllowedFolders"; $r = Read-Block "ProjectRoots"
    $all = @(); foreach ($l in $a.Lines) { $all += ,@("AllowedFolders", $l) }; foreach ($l in $r.Lines) { $all += ,@("ProjectRoots", $l) }
    Clear-Host
    Show-Banner "folders the AI may read and write"
    Write-Host "   Single folders" -ForegroundColor Magenta
    $i = 1
    foreach ($e in $all) {
        if ($e[0] -eq "ProjectRoots" -and $i -eq $a.Lines.Count + 1) { Write-Host "`n   Project roots (every folder inside them)" -ForegroundColor Magenta }
        $p = To-Path $e[1]
        Write-Host ("   {0,2}. {1}" -f $i, $p) -ForegroundColor $(if (Test-Path $p) { "Green" } else { "Yellow" }) -NoNewline
        Write-Host $(if (Test-Path $p) { "" } else { "  (missing)" }) -ForegroundColor Yellow
        $i++
    }
    if (-not $r.Lines.Count) { Write-Host "`n   Project roots (every folder inside them)`n     (none)" -ForegroundColor DarkGray }
    Write-Host "`n   [A] add a folder   [P] add a project root   [R] remove   [0] back" -ForegroundColor Cyan
    Write-Host "   The AI can change files there: keep your projects in git. Restart Start.bat to apply." -ForegroundColor DarkGray
    $c = (Read-Host "`n   Choice (or paste a folder path)").Trim()
    switch -Regex ($c) {
        '^[Aa]$' { Add-To "AllowedFolders" (Pick-Folder) }
        '^[Pp]$' { Add-To "ProjectRoots" (Pick-Folder) }
        '^[Rr]$' {
            $n = Read-Host "   Number to remove"
            if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $all.Count) {
                $target = $all[[int]$n - 1]
                $b = Read-Block $target[0]
                Save-Block $target[0] @($b.Lines | Where-Object { $_ -ne $target[1] })
            }
        }
        '^(0|[Qq])?$' { return }
        '^[A-Za-z]:\\|^"' { Add-To "AllowedFolders" $c }
    }
}
