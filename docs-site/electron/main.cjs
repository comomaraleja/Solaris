// Electron: empaqueta la misma salida estática de Next (out/) que se sirve en localhost.
//
//   npm run electron:start   compila la web y abre la app
//   npm run electron:dev     abre la app apuntando a `npm run dev` (http://localhost:3000)
//   npm run electron:pack    genera la app en dist/ (sin instalador)
//   npm run electron:dist    genera los instaladores
//
// Variables de entorno:
//   ELECTRON_START_URL   cargar esa URL en vez de la web empaquetada (modo dev)
//   SOLARIS_DATA_DIR     carpeta con content.json y world_manifest.json; si está, la app lee
//                        los datos de ahí en vez de los que se empaquetaron (ej: ../build)

const { app, BrowserWindow, net, protocol, shell } = require("electron");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const OUT = path.join(__dirname, "..", "out");
const DATA_DIR = process.env.SOLARIS_DATA_DIR ? path.resolve(process.env.SOLARIS_DATA_DIR) : null;

// `app://` se comporta como un sitio normal (rutas absolutas, fetch, WebSocket); con file:// no.
protocol.registerSchemesAsPrivileged([
  { scheme: "app", privileges: { standard: true, secure: true, supportFetchAPI: true } },
]);

function resolveFile(urlPath) {
  let p = decodeURIComponent(urlPath);
  if (DATA_DIR && p.startsWith("/data/")) return path.join(DATA_DIR, p.slice("/data/".length));
  if (p.endsWith("/")) p += "index.html";
  else if (!path.extname(p)) p += "/index.html";
  const file = path.normalize(path.join(OUT, p));
  return file.startsWith(OUT + path.sep) ? file : null; // no salir de out/
}

function createWindow() {
  const win = new BrowserWindow({
    width: 1280,
    height: 860,
    title: require("../package.json").build.productName,
    backgroundColor: "#0a0a0a",
    webPreferences: { contextIsolation: true, sandbox: true },
  });
  // Los links externos (por ejemplo "Ver fuente") se abren en el navegador, no en la app.
  win.webContents.setWindowOpenHandler(({ url }) => {
    shell.openExternal(url);
    return { action: "deny" };
  });
  win.loadURL(process.env.ELECTRON_START_URL || "app://solaris/");
}

app.whenReady().then(() => {
  protocol.handle("app", (request) => {
    const file = resolveFile(new URL(request.url).pathname);
    if (!file) return new Response("Prohibido", { status: 403 });
    return net.fetch(pathToFileURL(file).toString());
  });
  createWindow();
  app.on("activate", () => {
    if (BrowserWindow.getAllWindows().length === 0) createWindow();
  });
});

app.on("window-all-closed", () => {
  if (process.platform !== "darwin") app.quit();
});
