# Set working directory to script location
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location -Path (Split-Path -Parent $scriptPath)

Write-Host "Working directory: $(Get-Location)"

Write-Host "Removing existing installation..."
Get-AppxPackage InewativeTech.SolarSageAI -AllUsers | Remove-AppxPackage

Write-Host "Installing certificate..."
$certPath = Join-Path (Get-Location) "tools\test_cert.pfx"
Write-Host "Certificate path: $certPath"

if (-not (Test-Path $certPath)) {
    Write-Host "Error: Certificate not found at $certPath"
    exit 1
}

$pfx = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2
$pfx.Import($certPath, "Solar2025!", [System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::PersistKeySet)

$store = New-Object System.Security.Cryptography.X509Certificates.X509Store("TrustedPeople", "LocalMachine")
$store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)
$store.Add($pfx)
$store.Close()

Write-Host "Installing APPX package..."
$appxPath = Join-Path (Get-Location) "dist\SolarSage AI 1.0.0.appx"
Write-Host "APPX path: $appxPath"

if (-not (Test-Path $appxPath)) {
    Write-Host "Error: APPX package not found at $appxPath"
    exit 1
}

Add-AppxPackage -Path $appxPath -ForceApplicationShutdown

Write-Host "Installation complete. Launching application..."
Start-Process "solarsage-ai:"

Write-Host "Press any key to close..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")