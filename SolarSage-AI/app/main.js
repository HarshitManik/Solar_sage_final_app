const { app, BrowserWindow } = require("electron");
const { spawn } = require("child_process");
const path = require("path");
const fs = require("fs");

let backendProcess = null;

function startBackend() {
  const isDev = !app.isPackaged;
  const backendPath = isDev
    ? path.join(__dirname, "../backend-bin/solarsage-backend")
    : path.join(process.resourcesPath, "backend-bin", "solarsage-backend");

  console.log("🚀 Launching backend from:", backendPath);
  console.log("📦 Backend exists:", fs.existsSync(backendPath));

  if (!isDev) {
    try {
      fs.chmodSync(backendPath, "755");
    } catch (err) {
      console.error("❌ chmod failed:", err);
    }
  }

  backendProcess = spawn(backendPath, [], {
    cwd: isDev ? undefined : path.join(process.resourcesPath, "backend-bin"),
    detached: false,
    shell: false,
    stdio: ["ignore", "pipe", "pipe"],
  });

  backendProcess.stdout.on("data", (data) => {
    console.log("Backend:", data.toString());
  });
  backendProcess.stderr.on("data", (data) => {
    console.error("Backend ERROR:", data.toString());
  });

  backendProcess.on("exit", (code, signal) => {
    console.log(`Backend exited: code ${code}, signal ${signal}`);
    backendProcess = null;
  });
}

function createWindow() {
  const iconPath = path.join(
    app.isPackaged
      ? path.join(process.resourcesPath, "build", "app.ico")
      : path.join(__dirname, "../build/app.ico")
  );

  const win = new BrowserWindow({
    width: 1000,
    height: 700,
    resizable: true,
    icon: iconPath,
    webPreferences: {
      preload: path.join(__dirname, "preload.js"),
    },
  });

  win.loadFile(path.join(__dirname, "ui/index.html"));

  // Optional: remove default menu
  win.removeMenu();

  win.once("ready-to-show", () => {
    win.show();
  });
}

app.whenReady().then(() => {
  startBackend();
  setTimeout(createWindow, 2000);
});

app.on("before-quit", () => {
  if (backendProcess) backendProcess.kill();
});

app.on("window-all-closed", () => {
  if (process.platform !== "darwin") app.quit();
});
