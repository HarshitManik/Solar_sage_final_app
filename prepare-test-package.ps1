# prepare-test-package.ps1
$ErrorActionPreference = "Stop"

# Find SDK tools
$sdkPath = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots").KitsRoot10
$sdkBin = (Get-ChildItem -Path "$sdkPath\bin\*\x64" | Sort-Object -Property FullName -Descending | Select-Object -First 1).FullName
$env:Path += ";$sdkBin"

# Ask for certificate password
Write-Host "Importing developer certificate..."
if (Test-Path "tools\dev-cert.pfx") {
    $securePassword = Read-Host -Prompt "Enter the dev-cert.pfx password" -AsSecureString
    try {
        Write-Host "Installing certificate to Local Machine stores..."
        Import-PfxCertificate -FilePath "tools\dev-cert.pfx" -CertStoreLocation "Cert:\LocalMachine\Root" -Password $securePassword
        Import-PfxCertificate -FilePath "tools\dev-cert.pfx" -CertStoreLocation "Cert:\LocalMachine\TrustedPeople" -Password $securePassword
        Write-Host "Certificate imported successfully"
    } catch {
        Write-Host "ERROR: Failed to import certificate. Make sure you have the correct password."
        Write-Host "Error details: $_"
        exit 1
    }
} else {
    Write-Host "ERROR: tools\dev-cert.pfx not found. Make sure the certificate exists."
    exit 1
}

# Sign the package
$pkg = Get-ChildItem -Path "dist" -Recurse -Include *.appx, *.msix, *.msixbundle | Sort-Object LastWriteTime -Desc | Select-Object -First 1
if (!$pkg) { throw "No package found in dist folder" }

Write-Host "Signing package for testing: $($pkg.Name)"
$BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
$unsecurePassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)
& signtool.exe sign /f "tools\dev-cert.pfx" /p $unsecurePassword /fd SHA256 $pkg.FullName

Write-Host "`nPackage ready for testing"