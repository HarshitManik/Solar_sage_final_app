$ErrorActionPreference="Stop"
node -v
python --version
pyinstaller --version
npx electron-builder --version
if (-not (Test-Path backend-bin)) {
    Write-Error "backend-bin directory not found!"
    exit 1
}
if (-not (Test-Path backend-bin/solarsage-backend.exe)) {
    Write-Error "backend-bin/solarsage-backend.exe not found!"
    exit 1
}