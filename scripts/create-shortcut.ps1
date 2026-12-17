param(
  [switch]$Desktop
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$batPath = Join-Path $root 'Clipo.bat'
$icoPath = Join-Path $root 'assets\clipo.ico'

if (-not (Test-Path $batPath)) {
  throw "Launcher not found: $batPath"
}
if (-not (Test-Path $icoPath)) {
  throw "Icon not found: $icoPath"
}

$targetDir = if ($Desktop) {
  [Environment]::GetFolderPath('Desktop')
} else {
  $root
}
$lnkPath = Join-Path $targetDir 'Clipo.lnk'

$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($lnkPath)
$shortcut.TargetPath = $batPath
$shortcut.WorkingDirectory = $root
$shortcut.IconLocation = "$icoPath,0"
$shortcut.WindowStyle = 7 # Minimized launcher window
$shortcut.Description = 'Launch Clipo Local Video Clipper'
$shortcut.Save()

Write-Output "Created shortcut: $lnkPath"
