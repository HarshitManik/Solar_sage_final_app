# Fix icons script
$ErrorActionPreference = "Stop"

Write-Host "🔍 Checking icon files..."

# Ensure assets directory exists
$assetsPath = Join-Path $PSScriptRoot "..\packaging\appx\assets"
if (-not (Test-Path $assetsPath)) {
    New-Item -ItemType Directory -Path $assetsPath -Force
}

# Verify and copy icons
$iconSizes = @(
    @{size="16x16"; file="16x16.png"},
    @{size="32x32"; file="32x32.png"},
    @{size="44x44"; file="Square44x44Logo.png"},
    @{size="48x48"; file="48x48.png"},
    @{size="150x150"; file="Square150x150Logo.png"},
    @{size="256x256"; file="256x256.png"},
    @{size="310x150"; file="Wide310x150Logo.png"}
)

# Copy high-res icon to all sizes
$sourceIcon = Join-Path $assetsPath "256x256.png"
if (Test-Path $sourceIcon) {
    foreach ($icon in $iconSizes) {
        $destPath = Join-Path $assetsPath $icon.file
        Copy-Item -Path $sourceIcon -Destination $destPath -Force
        Write-Host "✅ Updated $($icon.file)"
    }
}

# Create ico file
$icoFile = Join-Path $PSScriptRoot "..\packaging\appx\app.ico"
Copy-Item -Path $sourceIcon -Destination $icoFile -Force
Write-Host "✅ Updated app.ico"

Write-Host "✅ Icon fix complete!"