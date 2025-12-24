$certPath = (Resolve-Path "tools\test_cert.pfx").Path
$appxPath = (Resolve-Path "dist\SolarSage AI 1.0.0.appx").Path

Write-Host "Installing certificate..."
$pfx = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2
$pfx.Import($certPath, "Solar2025!", [System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::PersistKeySet)

$store = New-Object System.Security.Cryptography.X509Certificates.X509Store("TrustedPeople", "LocalMachine")
$store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)
$store.Add($pfx)
$store.Close()

Write-Host "Installing APPX package..."
Add-AppxPackage -Path $appxPath