# ============================================================
#  Starforge - CHAOS CORE cockpit (full-screen live view). Opens by itself when Start.bat is ready; [C] reopens it.
#  Builds its own small Python environment on first launch (textual, psutil, httpx).
# ============================================================
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$Host.UI.RawUI.WindowTitle = "CHAOS CORE"
if (-not $HasConfig) { Fail "Starforge isn't installed yet." @("Install.bat > 1 (Core).") }
$uv = Get-Uv
if (-not $uv) { Fail "uv (Python manager) not found." @("Install.bat > 1 (Core).") }
$py = Join-Path $ConsoleVenv "Scripts\python.exe"
if (-not (Test-Venv $ConsoleVenv "textual") -or -not (Get-VenvPython $ConsoleVenv)) {
    Write-Host "First launch: preparing the cockpit (one minute)..." -ForegroundColor Cyan
    if (-not (Test-Path $py)) { & $uv venv --python 3.11 $ConsoleVenv }
    & $uv pip install --python $py textual psutil httpx
    if ($LASTEXITCODE -ne 0) { Fail "Couldn't install the cockpit's packages." @("Check your internet and try again.") }
}
$env:PYTHONIOENCODING = "utf-8"
Add-Content (Join-Path $LogDir "starforge.log") "$(Get-Date -Format s) cockpit window starting"
# errors (Python tracebacks) go to data\logs\cockpit-error.log; the screen stays the cockpit's
$errFile = Join-Path $LogDir "cockpit-error.log"
$cargs = @((Join-Path $AppDir "console\starforge_console.py"), "--name", $ModelName, "--gpu", $GpuName, "--backend", $Backend,
           "--log", (Join-Path $LogDir "llama-server.log"), "--url", "http://127.0.0.1:$LlamaPort", "--webui", "http://127.0.0.1:$WebUIPort") + @($args)
$cargs = @($cargs | ForEach-Object { $v = "$_"; if ($v -match '\s') { '"' + $v + '"' } else { $v } })
$vp = Get-VenvPython $ConsoleVenv
$env:PYTHONPATH = $vp.PythonPath
$p = Start-Process -FilePath $vp.Exe -ArgumentList $cargs -NoNewWindow -Wait -PassThru -RedirectStandardError $errFile
if ($p.ExitCode -ne 0) {
    Add-Content (Join-Path $LogDir "starforge.log") "$(Get-Date -Format s) cockpit exited with code $($p.ExitCode)"
    Write-Host ""
    Get-Content $errFile -Tail 25 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }
    Write-Host "`nThe cockpit stopped with an error (saved in data\logs\cockpit-error.log). Press Enter to close." -ForegroundColor Yellow
    Read-Host | Out-Null
}
