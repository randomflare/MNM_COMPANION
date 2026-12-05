# ---------------------------------------------------------------
# MnM Companion - installer
# Installs for the current Windows user only (no administrator rights needed):
#   %LOCALAPPDATA%\Programs\MnM Companion
# Adds Start menu and desktop shortcuts, an entry in Settings > Apps,
# and (if you choose) starts the companion with Windows.
# ---------------------------------------------------------------
param([switch]$Silent, [string]$ImportFrom = '')

$ErrorActionPreference = 'Stop'
$Version = '1.8.0'
$Here    = Split-Path -Parent $MyInvocation.MyCommand.Path
$Src     = Join-Path $Here 'app'
$Dest    = Join-Path $env:LOCALAPPDATA 'Programs\MnM Companion'
$StartMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'MnM Companion'
$Desktop = [Environment]::GetFolderPath('Desktop')
$UninstKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\MnMCompanion'
$RunKey  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$Ps      = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

function Ask([string]$q, [bool]$default = $true) {
  if ($Silent) { return $default }
  $hint = if ($default) { '[Y/n]' } else { '[y/N]' }
  $a = Read-Host "  $q $hint"
  if ([string]::IsNullOrWhiteSpace($a)) { return $default }
  return $a.Trim().ToLower().StartsWith('y')
}
function Shortcut([string]$path, [string]$arguments, [string]$desc, [int]$style = 7) {
  $sh = New-Object -ComObject WScript.Shell
  $lnk = $sh.CreateShortcut($path)
  $lnk.TargetPath = $Ps
  $lnk.Arguments = $arguments
  $lnk.WorkingDirectory = $Dest
  $lnk.IconLocation = (Join-Path $Dest 'icon.ico') + ',0'
  $lnk.Description = $desc
  $lnk.WindowStyle = $style   # 7 = minimised, so no console window flashes up
  $lnk.Save()
}

Write-Host ''
Write-Host "  MnM Companion $Version - setup" -ForegroundColor Yellow
Write-Host '  A second-monitor dashboard for Monsters & Memories.'
Write-Host "  Installs to: $Dest"
Write-Host ''
if (-not (Test-Path (Join-Path $Src 'server.ps1'))) { Write-Host "  The 'app' folder is missing. Unzip the whole download first, then run Setup again." -ForegroundColor Red; if (-not $Silent) { Read-Host '  Press Enter to close' }; exit 1 }

# 1. Stop a running copy so its files can be replaced (and note where an older, unzipped copy lives)
$OldDirs = @()
try {
  $procs = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction Stop | Where-Object { $_.CommandLine -match 'server\.ps1' })
  foreach ($p in $procs) { if ($p.CommandLine -match '-File\s+"?([^"]+server\.ps1)') { $OldDirs += (Split-Path -Parent $Matches[1]) } }
} catch { $procs = @() }
try { $null = Invoke-WebRequest 'http://localhost:8765/api/quit' -UseBasicParsing -TimeoutSec 3; Start-Sleep -Seconds 2 } catch {}
foreach ($p in $procs) { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
if ($procs.Count) { Write-Host '  Stopped the running companion.'; Start-Sleep -Seconds 1 }

# 2. Copy the program (your settings, screen boxes and combat logs are never overwritten)
New-Item -ItemType Directory -Force -Path $Dest | Out-Null
foreach ($f in Get-ChildItem $Src -File) { Copy-Item $f.FullName -Destination $Dest -Force }
Copy-Item (Join-Path $Here 'Uninstall.ps1') -Destination $Dest -Force
Copy-Item (Join-Path $Here 'README.txt') -Destination $Dest -Force
Get-ChildItem $Dest -File | Unblock-File -ErrorAction SilentlyContinue   # files from a downloaded zip are marked as 'from the internet'
Write-Host '  Program files copied.' -ForegroundColor Green

# 3. Bring over settings from an older, unzipped copy (profiles, screen boxes, combat logs)
if (-not (Test-Path (Join-Path $Dest 'profiles.json'))) {
  $cands = @()
  if ($ImportFrom) { $cands += $ImportFrom }
  $cands += $OldDirs
  $cands += $Here, (Split-Path -Parent $Here)
  $cands += (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'MnM Companion backup')
  $cands += @(Get-ChildItem -Path $Here, (Split-Path -Parent $Here) -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
  $old = $cands | Where-Object { $_ -and (Test-Path (Join-Path $_ 'profiles.json')) -and ((Resolve-Path $_).Path -ne (Resolve-Path $Dest).Path) } | Select-Object -First 1
  if (-not $old -and -not $Silent) {
    $p = Read-Host '  Used the companion before from an unzipped folder? Paste that folder''s path to keep your settings (or press Enter to skip)'
    if ($p -and (Test-Path (Join-Path $p.Trim('"') 'profiles.json'))) { $old = $p.Trim('"') }
  }
  if ($old -and (Ask "Import your settings from $old ?" $true)) {
    foreach ($n in 'profiles.json', 'ocr.json') { $f = Join-Path $old $n; if (Test-Path $f) { Copy-Item $f -Destination $Dest -Force } }
    $logs = Join-Path $old 'CombatLogs'; if (Test-Path $logs) { Copy-Item $logs -Destination $Dest -Recurse -Force }
    Write-Host '  Settings imported.' -ForegroundColor Green
  }
}

# 4. Shortcuts
$launch = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$Dest\server.ps1`""
$stop   = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command `"try { Invoke-WebRequest 'http://localhost:8765/api/quit' -UseBasicParsing -TimeoutSec 3 | Out-Null } catch {}`""
New-Item -ItemType Directory -Force -Path $StartMenu | Out-Null
Shortcut (Join-Path $StartMenu 'MnM Companion.lnk') $launch 'Open the MnM Companion dashboard'
Shortcut (Join-Path $StartMenu 'Stop MnM Companion.lnk') $stop 'Stop the MnM Companion background helper'
Shortcut (Join-Path $StartMenu 'Uninstall MnM Companion.lnk') "-NoProfile -ExecutionPolicy Bypass -File `"$Dest\Uninstall.ps1`"" 'Remove MnM Companion' 1
if (Ask 'Add a desktop shortcut?' $true) { Shortcut (Join-Path $Desktop 'MnM Companion.lnk') $launch 'Open the MnM Companion dashboard' }
Write-Host '  Shortcuts added.' -ForegroundColor Green

# 5. Start with Windows (optional): starts the helper quietly, without opening the window
if (Ask 'Start the companion quietly when Windows starts? (you can still open the window from the shortcut)' $false) {
  Set-ItemProperty -Path $RunKey -Name 'MnM Companion' -Value "`"$Ps`" -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$Dest\server.ps1`" -NoBrowser"
} else { Remove-ItemProperty -Path $RunKey -Name 'MnM Companion' -ErrorAction SilentlyContinue }

# 6. Settings > Apps entry, so it can be removed like any other app
New-Item -Path $UninstKey -Force | Out-Null
$size = [int]((Get-ChildItem $Dest -Recurse -File | Measure-Object Length -Sum).Sum / 1KB)
$props = @{
  DisplayName = 'MnM Companion'; DisplayVersion = $Version; Publisher = 'MnM Companion'
  DisplayIcon = (Join-Path $Dest 'icon.ico'); InstallLocation = $Dest
  UninstallString = "`"$Ps`" -NoProfile -ExecutionPolicy Bypass -File `"$Dest\Uninstall.ps1`""
  URLInfoAbout = 'http://localhost:8765/'
}
foreach ($k in $props.Keys) { Set-ItemProperty -Path $UninstKey -Name $k -Value $props[$k] }
Set-ItemProperty -Path $UninstKey -Name 'NoModify' -Value 1 -Type DWord
Set-ItemProperty -Path $UninstKey -Name 'NoRepair' -Value 1 -Type DWord
Set-ItemProperty -Path $UninstKey -Name 'EstimatedSize' -Value $size -Type DWord

Write-Host ''
Write-Host '  MnM Companion is installed.' -ForegroundColor Green
Write-Host '  Open it any time from the Start menu or the desktop shortcut.'
Write-Host '  First time? See README.txt (also in the install folder) for the 5-minute setup.'
Write-Host ''
if (Ask 'Open MnM Companion now?' $true) { Start-Process $Ps -ArgumentList $launch -WindowStyle Hidden -WorkingDirectory $Dest }
if (-not $Silent) { Start-Sleep -Seconds 2 }
