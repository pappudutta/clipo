$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$healthUrl = 'http://127.0.0.1:5000/api/health'
$appUrl = 'http://localhost:5000'

function Test-ClipoHealth {
  try {
    $res = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2 -ErrorAction Stop
    return [bool]$res.ok
  } catch {
    return $false
  }
}

function Find-AppBrowser {
  $candidates = @(
    (Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'),
    (Join-Path $env:LocalAppData 'Google\Chrome\Application\chrome.exe'),
    (Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe')
  )
  foreach ($path in $candidates) {
    if ($path -and (Test-Path $path)) { return $path }
  }
  foreach ($name in @('chrome.exe', 'msedge.exe')) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
  }
  return $null
}

# Ensure dependencies and production frontend build exist
if (-not (Test-Path (Join-Path $root 'backend\node_modules'))) {
  Write-Host 'Installing backend dependencies...'
  npm install --prefix backend
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if (-not (Test-Path (Join-Path $root 'frontend\dist\index.html'))) {
  if (-not (Test-Path (Join-Path $root 'frontend\node_modules'))) {
    Write-Host 'Installing frontend dependencies...'
    npm install --prefix frontend
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  }
  Write-Host 'Building Clipo frontend...'
  npm run build
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

# Start the local server minimized if it is not already running
if (-not (Test-ClipoHealth)) {
  Start-Process -FilePath 'cmd.exe' `
    -ArgumentList '/c', 'title Clipo Server && node backend\src\server.js || pause' `
    -WorkingDirectory $root `
    -WindowStyle Minimized

  $ready = $false
  for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Milliseconds 500
    if (Test-ClipoHealth) {
      $ready = $true
      break
    }
  }

  if (-not $ready) {
    Write-Host 'Clipo server did not respond in time on port 5000. Check the Clipo Server window for details.'
    Read-Host 'Press Enter to close'
    exit 1
  }
}

# Ensure a Clipo.lnk shortcut with the Clipo icon exists in the repo folder
$localShortcut = Join-Path $root 'Clipo.lnk'
$createShortcutScript = Join-Path $PSScriptRoot 'create-shortcut.ps1'
if ((-not (Test-Path $localShortcut)) -and (Test-Path $createShortcutScript)) {
  & $createShortcutScript | Out-Null
}

# Open Clipo in a standalone browser app window (falls back to default browser)
$browser = Find-AppBrowser
if ($browser) {
  Start-Process -FilePath $browser -ArgumentList "--app=$appUrl"
} else {
  Start-Process $appUrl
}
