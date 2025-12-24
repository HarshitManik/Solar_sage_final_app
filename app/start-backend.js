const { spawn } = require("child_process");
const path = require("path");
const fs = require("fs");

const isDev = process.env.NODE_ENV !== "production";
const backendPath = isDev
  ? path.join(__dirname, "../dist/solarsage-backend/solarsage-backend")
  : path.join(process.resourcesPath, "solarsage-backend", "solarsage-backend");

console.log("👉 Backend path:", backendPath);
console.log("👉 Exists:", fs.existsSync(backendPath));

if (!isDev) {
  try {
    fs.chmodSync(backendPath, "755");
  } catch (e) {
    console.error("chmod failed:", e);
  }
}

const backend = spawn(backendPath, [], {
  cwd: isDev ? undefined : path.join(process.resourcesPath, "solarsage-backend"),
});

backend.stdout.on("data", (data) => {
  console.log("Backend:", data.toString());
});

backend.stderr.on("data", (data) => {
  console.error("Backend ERROR:", data.toString());
});

backend.on("exit", (code, signal) => {
  console.log(`Backend exited (code=${code}, signal=${signal})`);
});
