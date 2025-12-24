Set-ExecutionPolicy Bypass -Scope Process -Force

Write-Host "Building APPX package without signing..."
npx electron-builder --config store-builder.yml --win appx

$sdkVersions = @(
    "10.0.22000.0",
    "10.0.20348.0",
    "10.0.19041.0",
    "10.0.18362.0",
    "10.0.17763.0"
)

$signTool = $null

foreach ($version in $sdkVersions) {
    $path = "C:\Program Files (x86)\Windows Kits\10\bin\$version\x64\signtool.exe"
    if (Test-Path $path) {
        $signTool = $path
        break
    }
}

if ($signTool -eq $null) {
    Write-Host "signtool.exe not found. Please install the Windows SDK."
    exit 1
}

$appxPath = "dist\SolarSage AI 1.0.0.appx"

if (Test-Path $appxPath) {
    Write-Host "Found APPX at: $appxPath"
    
    Write-Host "Signing APPX package with Windows SDK tools..."
    Write-Host "Using signtool from: $signTool"
    
    $certPath = (Resolve-Path "tools\test_cert.pfx").Path
    Write-Host "Using certificate: $certPath"
    
    & $signTool sign /debug /fd SHA256 /f $certPath /p "Solar2025!" $appxPath
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Successfully signed APPX package"
    } else {
        Write-Host "Failed to sign APPX package. Exit code: $LASTEXITCODE"
        exit $LASTEXITCODE
    }
} else {
    Write-Host "APPX package not found at: $appxPath"
    exit 1
}