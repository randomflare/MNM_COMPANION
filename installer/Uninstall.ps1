# ---------------------------------------------------------------
# MnM Companion - uninstaller
# Removes the program, its shortcuts, the start-with-Windows entry and the Settings > Apps entry.
# Your settings and combat logs are kept in Documents\MnM Companion backup unless you say otherwise.
# ---------------------------------------------------------------
$ErrorActionPreference = 'Continue'
$Dest      = Join-Path $env:LOCALAPPDATA 'Programs\MnM Companion'
$StartMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'MnM Companion'
$DeskLnk   = Join-Path ([Environment]::GetFolderPath('Desktop')) 'MnM Companion.lnk'
$Backup    = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'MnM Companion backup'

Write-Host ''
Write-Host '  Uninstall MnM Companion' -ForegroundColor Yellow
$a = Read-Host '  Remove MnM Companion from this PC? [y/N]'
if (-not $a.Trim().ToLower().StartsWith('y')) { exit 0 }

try { $null = Invoke-WebRequest 'http://localhost:8765/api/quit' -UseBasicParsing -TimeoutSec 3; Start-Sleep -Seconds 2 } catch {}

$keep = Read-Host '  Keep a copy of your settings and combat logs in Documents\MnM Companion backup? [Y/n]'
if (-not $keep.Trim().ToLower().StartsWith('n')) {
  New-Item -ItemType Directory -Force -Path $Backup | Out-Null
  foreach ($n in 'profiles.json', 'ocr.json') { $f = Join-Path $Dest $n; if (Test-Path $f) { Copy-Item $f -Destination $Backup -Force } }
  $logs = Join-Path $Dest 'CombatLogs'; if (Test-Path $logs) { Copy-Item $logs -Destination $Backup -Recurse -Force }
  Write-Host "  Saved to $Backup (Setup can import it if you reinstall)."
}

Remove-Item $StartMenu -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $DeskLnk -Force -ErrorAction SilentlyContinue
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'MnM Companion' -ErrorAction SilentlyContinue
Remove-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\MnMCompanion' -Recurse -Force -ErrorAction SilentlyContinue
Set-Location $env:TEMP
Remove-Item $Dest -Recurse -Force -ErrorAction SilentlyContinue

Write-Host '  MnM Companion has been removed.' -ForegroundColor Green
Start-Sleep -Seconds 3
