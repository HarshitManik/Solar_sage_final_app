$ErrorActionPreference = "Stop"

# Check for admin rights and self-elevate if needed
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "⚠️ This script needs to run as administrator to install the certificate."
    Write-Host "Restarting script with admin privileges..."
    Start-Process powershell -Verb RunAs -ArgumentList "-File `"$PSCommandPath`"" -Wait
    exit
}

# Certificate setup
$certName = "CN=SolarSageDevTest"
$pfxPath = ".\tools\dev-cert.pfx"
$pfxPass = "Solar2025!"

function New-DevCert {
    Write-Host "Setting up developer certificate..."
    
    # Remove existing certificates with same subject
    Get-ChildItem Cert:\CurrentUser\My | 
        Where-Object { $_.Subject -eq $certName } | 
        ForEach-Object { Remove-Item $_.PSPath -Force }
    
    # Create new certificate
    $cert = New-SelfSignedCertificate `
        -Type CodeSigningCert `
        -Subject $certName `
        -KeyUsage DigitalSignature `
        -FriendlyName "SolarSage Developer Cert" `
        -CertStoreLocation "Cert:\CurrentUser\My" `
        -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3", "2.5.29.19={text}") `
        -HashAlgorithm SHA256 `
        -KeyLength 2048 `
        -KeyExportPolicy Exportable `
        -KeySpec Signature

    # Export to PFX
    $pwd = ConvertTo-SecureString -String $pfxPass -Force -AsPlainText
    Export-PfxCertificate -Cert $cert -FilePath $pfxPath -Password $pwd | Out-Null
    Write-Host "Certificate exported to: $pfxPath"
    
    # Import to both user and system root stores
    Import-PfxCertificate -FilePath $pfxPath -CertStoreLocation Cert:\CurrentUser\Root -Password $pwd | Out-Null
    Import-PfxCertificate -FilePath $pfxPath -CertStoreLocation Cert:\LocalMachine\Root -Password $pwd | Out-Null
    Write-Host "Certificate imported to both user and system Trusted Root stores"
    
    # Set environment variables for electron-builder
    $env:CSC_LINK = (Resolve-Path $pfxPath)
    $env:CSC_KEY_PASSWORD = $pfxPass
}

# Ensure assets
Write-Host "Setting up build assets..."
New-Item -Force -ItemType Directory .\build | Out-Null
New-Item -Force -ItemType Directory .\build\appx | Out-Null
if(-not (Test-Path .\build\Square150x150Logo.png)){ Copy-Item .\build\app.ico .\build\Square150x150Logo.png -ErrorAction SilentlyContinue }
if(-not (Test-Path .\build\Square44x44Logo.png)){ Copy-Item .\build\app.ico .\build\Square44x44Logo.png -ErrorAction SilentlyContinue }

# Kill processes
Write-Host "Cleaning up processes..."
foreach($p in "solarsage-backend","electron","node"){ 
    Stop-Process -Name $p -Force -ErrorAction SilentlyContinue
}

# Find and sign package
Write-Host "Locating package..."
$pkg = Get-ChildItem .\dist -Filter "*.appx" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if(-not $pkg){ 
    Write-Host "❌ No .appx found in dist directory"
    exit 1
}

Write-Host "Signing package: $($pkg.Name)"
# Ensure Windows SDK signtool is available
$WindowsKitsDir = Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots" -Name "KitsRoot10" -ErrorAction SilentlyContinue
if (-not $WindowsKitsDir) {
    Write-Host "❌ Windows SDK not found. Please install Windows SDK."
    exit 1
}

$SignTool = Get-ChildItem -Path "$($WindowsKitsDir.KitsRoot10)\bin\*\x64\signtool.exe" | Sort-Object -Property FullName -Descending | Select-Object -First 1
if (-not $SignTool) {
    Write-Host "❌ signtool.exe not found. Please install Windows SDK."
    exit 1
}

# Create new certificate
Write-Host "Creating/updating developer certificate..."
New-DevCert

# Sign the package
Write-Host "Signing package..."
$prevErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = "Continue"

try {
    # Try to remove existing signature first (ignore errors)
    Write-Host "Checking for existing signature..."
    $verifyResult = & $SignTool verify /pa $pkg.FullName 2>&1
    if ($verifyResult -notmatch "No signature found") {
        Write-Host "Removing existing signature..."
        & $SignTool remove /s $pkg.FullName 2>&1 | Out-Null
    }

    # Sign with detailed output
    Write-Host "Signing package with SHA256..."
    $signResult = & $SignTool sign /debug /v /fd SHA256 /a /f $pfxPath /p $pfxPass $pkg.FullName 2>&1
    Write-Host "SignTool output:"
    $signResult | ForEach-Object { Write-Host $_ }

    if ($LASTEXITCODE -ne 0) {
        throw "Package signing failed with exit code $LASTEXITCODE"
    }
} catch {
    Write-Host "❌ Error during signing: $_"
    exit 1
} finally {
    $ErrorActionPreference = $prevErrorActionPreference
}

# Verify signature with detailed output
Write-Host "Verifying package signature..."
$verifyResult = & $SignTool verify /pa /v $pkg.FullName 2>&1
Write-Host "Verification output:"
$verifyResult | ForEach-Object { Write-Host $_ }

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Package signature verification failed with exit code $LASTEXITCODE"
    exit 1
}

Write-Host "✅ Package signed and verified successfully"

Write-Host "Installing package..."
$family = "SolarSageAI.SolarSageAI"
Write-Host "Removing existing package for current user..."
Get-AppxPackage -Name $family | Remove-AppxPackage -ErrorAction SilentlyContinue

Write-Host "Installing: $($pkg.Name)"
Add-AppxPackage -Path $pkg.FullName -ForceApplicationShutdown

# Launch and test
Write-Host "Testing application..."
Start-Sleep -Seconds 2
explorer.exe "shell:AppsFolder\${family}!SolarSageAI"

Start-Sleep -Seconds 3
try {
    $response = Invoke-WebRequest -Uri "http://127.0.0.1:8010/health" -UseBasicParsing
    Write-Host "✅ Backend health check passed: $($response.StatusCode)"
} catch {
    Write-Host "❌ Backend health check failed: $_"
    exit 1
}