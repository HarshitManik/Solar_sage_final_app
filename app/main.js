const { app, BrowserWindow, dialog } = require("electron");
const { spawn } = require("child_process");
const path = require("path");
const fs = require("fs");
const axios = require("axios").default;

let backendProcess = null;
const BACKEND_PORT = 8010;

function resolveBackendPath() {
  const exe = process.platform === "win32" ? "solarsage-backend.exe" : "solarsage-backend";
  const candidates = [
    path.join(__dirname, "..", "backend-bin", exe),
    path.join(process.resourcesPath, "backend-bin", exe),
    path.join(process.resourcesPath, "..", "resources", "backend-bin", exe),
    path.join(path.dirname(process.execPath), "resources", "backend-bin", exe),
  ].map(p => path.normalize(p));
  return candidates.find(p => fs.existsSync(p)) || null;
}

async function waitForBackend(retries = 30) {
  for (let i = 0; i < retries; i++) {
    try {
      await axios.get(`http://127.0.0.1:${BACKEND_PORT}/health`);
      return true;
    } catch {
      await new Promise(r => setTimeout(r, 1000));
    }
  }
  return false;
}

function startBackend() {
  const bin = resolveBackendPath();
  if (!bin) {
    dialog.showErrorBox("Backend Error", "Backend executable not found near resourcesPath.");
    app.quit();
    return;
  }

  const workDir = path.dirname(bin);
  const logsDir = path.join(app.getPath("userData"), "logs");
  try { fs.mkdirSync(logsDir, { recursive: true }); } catch {}
  const out = fs.createWriteStream(path.join(logsDir, "backend.out.log"), { flags: "a" });
  const err = fs.createWriteStream(path.join(logsDir, "backend.err.log"), { flags: "a" });

  backendProcess = spawn(bin, [], {
    cwd: workDir,
    detached: false,
    shell: false,
    stdio: ["ignore", "pipe", "pipe"],
    env: { ...process.env, SOLARSAGE_PORT: String(BACKEND_PORT) }
  });

  backendProcess.stdout.pipe(out);
  backendProcess.stderr.pipe(err);

  backendProcess.on("exit", (code, signal) => {
    console.log(`Backend exited: code ${code}, signal ${signal}`);
    backendProcess = null;
  });
}

function createWindow() {
  const win = new BrowserWindow({
    width: 1000,
    height: 700,
    icon: path.join(__dirname, "..", "packaging/appx/app.ico"),
    webPreferences: { preload: path.join(__dirname, "preload.js") },
  });
  win.loadFile(path.join(__dirname, "ui/index.html"));
}

app.whenReady().then(async () => {
  startBackend();
  const backendReady = await waitForBackend();
  if (!backendReady) {
    dialog.showErrorBox("Backend Error", "Backend service failed to start. Please try restarting the application.");
    app.quit();
    return;
  }
  createWindow();
});

app.on("before-quit", () => {
  if (backendProcess) backendProcess.kill();
});
