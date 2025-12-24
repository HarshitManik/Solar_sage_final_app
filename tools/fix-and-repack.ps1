# fix-and-repack.ps1
$ErrorActionPreference = "Stop"

Write-Host "Backing up manifest..."
Copy-Item "packaging\appx\AppxManifest.xml" "packaging\appx\AppxManifest.xml.bak" -Force

Write-Host "`nChecking manifest values..."
$manifest = [xml](Get-Content "packaging\appx\AppxManifest.xml")
$identity = $manifest.Package.Identity
$properties = $manifest.Package.Properties
$deviceFamily = $manifest.Package.Dependencies.TargetDeviceFamily

Write-Host "Identity Name: $($identity.Name)"
Write-Host "Publisher: $($identity.Publisher)"
Write-Host "DisplayName: $($properties.DisplayName)"
Write-Host "Target Device Family: $($deviceFamily.Name) (Min: $($deviceFamily.MinVersion), Max: $($deviceFamily.MaxVersionTested))"

Write-Host "`nRebuilding APPX package..."
npm run build:electron
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Build failed. Check build:electron output."
    exit 1
}

Write-Host "`nSigning package..."
$sdkPath = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots").KitsRoot10
$signtool = Get-ChildItem -Path "$sdkPath\bin\*\x64\signtool.exe" | Sort-Object -Property FullName -Descending | Select-Object -First 1
$makeappx = Get-ChildItem -Path "$sdkPath\bin\*\x64\makeappx.exe" | Sort-Object -Property FullName -Descending | Select-Object -First 1

Write-Host "Skipping signing - will be signed in Partner Center..."

Write-Host "`nValidating package..."
& $makeappx validate /p "dist\SolarSage AI 1.0.0.appx"
$makeappxResult = $LASTEXITCODE
Write-Host "`nVerifying signature..."
& $signtool verify /pa "dist\SolarSage AI 1.0.0.appx"
$signVerifyResult = $LASTEXITCODE

$checklist = @"
SolarSage AI - Store Submission Checklist

Package Details:
- Path: dist\SolarSage AI 1.0.0.appx
- Identity Name: $($identity.Name)
- Publisher: $($identity.Publisher)
- Display Name: $($properties.DisplayName)
- Publisher Display Name: $($properties.PublisherDisplayName)

Target Platform:
- Device Family: $($deviceFamily.Name)
- Min Version: $($deviceFamily.MinVersion)
- Max Tested: $($deviceFamily.MaxVersionTested)

Validation Results:
- MakeAppx Validate: $(if ($makeappxResult -eq 0) { "PASSED" } else { "FAILED" })
- Signature Verify: $(if ($signVerifyResult -eq 0) { "PASSED" } else { "FAILED" })

Important Notes:
- Uncheck Xbox/HoloLens in Partner Center. Desktop only.
- Capabilities: internetClient, runFullTrust
- Backend runs locally to protect user data

Next Steps:
1. Upload to Partner Center > Packages
2. Select Windows.Desktop only
3. Provide runFullTrust justification
"@

$checklist | Set-Content "submission_checklist.txt"
Write-Host "`nCreated: submission_checklist.txt"

if ($makeappxResult -eq 0 -and $signVerifyResult -eq 0) {
    Write-Host "`nPackage ready for submission!"
} else {
    Write-Host "`n[ERROR] Package validation failed. Check errors above."
    exit 1
}