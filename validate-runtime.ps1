# ----- validate-runtime.ps1 -----
param(
  [string]$Dist = ".\dist",
  [int]$DepthMins = 2,
  [int]$Port = $env:SOLARSAGE_PORT -as [int]
)
if (-not $Port) { $Port = 8010 }

$ErrorActionPreference = "Stop"
New-Item -Type Directory -Path ".\dist\validation" -Force | Out-Null
$log = ".\dist\validation\runtime.log"
function Log($m){ $ts = (Get-Date).ToString("HH:mm:ss"); "$ts  $m" | Tee-Object -FilePath $log -Append }

# 1. Pick newest package
$pkg = Get-ChildItem -Path $Dist -Recurse -Include *.appx, *.msix, *.msixbundle | Sort-Object LastWriteTime -Desc | Select-Object -First 1
if (-not $pkg) { throw "No .appx/.msix found under $Dist" }
Log "Package: $($pkg.FullName)"

# 2. Remove any existing install of this package family
try {
  $manifest = & makeappx.exe unpack /p $pkg.FullName /d ".\dist\validation\_unpacked" /o 2>$null; $null
} catch {}
$manifestPath = Get-ChildItem ".\dist\validation\_unpacked" -Recurse -Filter AppxManifest.xml | Select-Object -First 1
if (-not $manifestPath) { throw "Cannot find AppxManifest.xml. Ensure package is valid." }
[xml]$xml = Get-Content $manifestPath.FullName
$identityName = $xml.Package.Identity.Name
$publisher = $xml.Package.Identity.Publisher
$appId = $xml.Package.Applications.Application.Id
Log "Identity: $identityName"
Log "AppId: $appId"

$existing = Get-AppxPackage | Where-Object { $_.Name -eq $identityName }
if ($existing) {
  Log "Removing existing package: $($existing.PackageFullName)"
  $existing | Remove-AppxPackage -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 4
}

# 3. Install package
Log "Installing package"
try {
  Add-AppxPackage -Path $pkg.FullName -ForceApplicationShutdown -ErrorAction Stop -AllowUnsigned
  Log "Install OK"
} catch {
  Log "Install failed: $($_.Exception.Message)"
  throw
}

# 4. Launch via shell:AppsFolder
$installed = Get-AppxPackage | Where-Object { $_.Name -eq $identityName } | Select-Object -First 1
if (-not $installed) { throw "Install appears missing" }
$pfm = $installed.PackageFamilyName
$aumid = "$pfm!$appId"
Log "Launching $aumid"
Start-Process "explorer.exe" "shell:AppsFolder\$aumid"
Start-Sleep -Seconds 5

# 5. Verify window and processes
$procs = Get-Process | Where-Object { $_.ProcessName -match "Solar|Electron|solarsage|app" }
$windowOk = ($procs | Where-Object { $_.MainWindowHandle -ne 0 }) -ne $null
Log "Window present: $windowOk"

# 6. Poll backend /health
$deadline = (Get-Date).AddMinutes($DepthMins)
$healthOk = $false
while((Get-Date) -lt $deadline) {
  try {
    $resp = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/health" -UseBasicParsing -TimeoutSec 2
    if ($resp.StatusCode -eq 200 -and $resp.Content -match "ok|healthy|ready") { $healthOk = $true; break }
  } catch {}
  Start-Sleep -Seconds 2
}
Log "Backend health: $healthOk on port $Port"

# 7. Basic stability wait
Start-Sleep -Seconds 5
$alive = $procs | Where-Object { $_ -and -not $_.HasExited }
Log "Processes alive: $($alive.Count)"

# 8. Summary
$pass = $windowOk -and $healthOk -and ($alive.Count -gt 0)
$summary = [PSCustomObject]@{
  Package = $pkg.Name
  PackagePath = $pkg.FullName
  Identity = $identityName
  AppId = $appId
  WindowPresent = $windowOk
  BackendHealth = $healthOk
  BackendPort = $Port
  ProcsAlive = $alive.Count
  Result = $(if($pass){"PASS"}else{"FAIL"})
  Log = (Resolve-Path $log).Path
}
$summary | ConvertTo-Json -Depth 4 | Tee-Object -FilePath ".\dist\validation\runtime_summary.json"
Write-Host "`n=== RUNTIME SUMMARY ==="
$summary | Format-List
if (-not $pass) { exit 1 }