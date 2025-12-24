if ($env:CSC_KEY_PASSWORD -eq $null) {
    $env:CSC_KEY_PASSWORD = "Solar2025!"
}

$certPath = (Resolve-Path "tools\test_cert.pfx").Path
$appxPath = "dist\SolarSage AI 1.0.0.appx"
$sdkPath = "C:\Program Files (x86)\Windows Kits\10\bin\10.0.22000\x64"
$signTool = Join-Path $sdkPath "signtool.exe"

Write-Host "Building APPX package..."
npx electron-builder --config store-builder.yml --win appx --config.win.signingHashAlgorithms=["sha256"]

if (Test-Path $appxPath) {
    Write-Host "Signing APPX package with Windows SDK tools..."
    & $signTool sign /fd SHA256 /a /f $certPath /p $env:CSC_KEY_PASSWORD /tr http://timestamp.digicert.com /td sha256 $appxPath
} else {
    Write-Host "APPX package not found at $appxPath"
}