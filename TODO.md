# TODO: Fix PyInstaller Build and Electron Integration

## 1. Patch app/main.js for Windows .exe paths
- [x] Update backend path to use .exe extension for Windows
- [x] Update cwd for prod to point to solarsage-backend folder
- [x] Remove chmodSync block (not needed for Windows)

## 2. PyInstaller Build
- [ ] Run PyInstaller build command from repo root
- [ ] Clean previous build and dist folders
- [ ] Build onefile executable with onnxruntime and cv2 collection

## 3. Stage Backend
- [ ] Create backend-bin folder
- [ ] Copy solarsage-backend.exe to backend-bin
- [ ] Copy model.onnx to backend-bin
- [ ] Copy labels.json to backend-bin

## 4. Smoke Test Backend
- [ ] Run backend executable
- [ ] Test /health endpoint with curl or Invoke-WebRequest

## 5. Electron Build
- [ ] Install dependencies with npm ci
- [ ] Build NSIS installer with electron-builder --win nsis
- [ ] Build MSIX package with electron-builder --win msix

## 6. Final Verification
- [ ] Run Setup.exe installer
- [ ] Confirm UI loads
- [ ] Confirm /health endpoint responds
- [ ] Test MSIX signed and uploaded to Microsoft Partner Center
