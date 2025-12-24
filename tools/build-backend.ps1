$ErrorActionPreference="Stop"

# Clean old artifacts and processes
Write-Host "🧹 Cleaning old artifacts..."
Remove-Item -Force -Recurse -ErrorAction SilentlyContinue dist,build,*.spec
Stop-Process -Name solarsage-backend -Force -ErrorAction SilentlyContinue

# Install requirements
Write-Host "📦 Installing Python requirements..."
python -m pip install -r requirements.txt

# Verify model files
Write-Host "🔍 Checking model files..."
$modelPath = "service\model.onnx"
$labelsPath = "service\labels.json"

if (-not (Test-Path $modelPath)) {
    Write-Host "❌ Error: model.onnx not found at $modelPath"
    exit 1
}
if (-not (Test-Path $labelsPath)) {
    Write-Host "❌ Error: labels.json not found at $labelsPath"
    exit 1
}

$modelPathFull = Resolve-Path $modelPath
$labelsPathFull = Resolve-Path $labelsPath

Write-Host "📁 Model path: $modelPathFull"
Write-Host "📁 Labels path: $labelsPathFull"

# Build PyInstaller command
$pyiArgs = @(
    "--onefile",
    "--name", "solarsage-backend",
    "--hidden-import", "uvicorn.logging",
    "--hidden-import", "uvicorn.main",
    "--collect-submodules", "uvicorn",
    "--collect-submodules", "starlette",
    "--collect-submodules", "fastapi",
    "--add-data", "${modelPath};service",
    "--add-data", "${labelsPath};service",
    "--exclude-module", "tensorflow",
    "--exclude-module", "keras",
    "--collect-submodules", "tzdata",
    "service\app.py"
)

# Run PyInstaller
Write-Host "Running PyInstaller with arguments: $pyiArgs"
$result = pyinstaller @pyiArgs
if ($LASTEXITCODE -ne 0) {
    Write-Host "? PyInstaller failed with exit code $LASTEXITCODE"
    exit $LASTEXITCODE
}

# Verify output exists
$newExe = "dist\solarsage-backend.exe"
if (-Not (Test-Path $newExe)) {
    Write-Host "? PyInstaller failed to create $newExe"
    exit 1
}

# Setup backend-bin directory
$targetDir = "backend-bin"
$targetExe = Join-Path $targetDir "solarsage-backend.exe"
New-Item -Force -ItemType Directory $targetDir | Out-Null

function Copy-WithRetries {
  param([string]$src,[string]$dst,[int]$retries=20,[int]$delayMs=500)
  for($i=1;$i -le $retries;$i++){
    try{
      if(Test-Path $dst){ $fs=[System.IO.File]::Open($dst,'Open','ReadWrite','None');$fs.Close() }
      Copy-Item -Force $src $dst -ErrorAction Stop
      Write-Host "Copied $src -> $dst"; return
    } catch { Start-Sleep -Milliseconds $delayMs; if($i -eq $retries){ throw $_ } }
  }
}
Copy-WithRetries -src $newExe -dst $targetExe
