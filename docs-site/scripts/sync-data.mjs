// Lleva los JSON que exporta Godot (../build/) a public/data/, donde la web los lee.
//
//   npm run data      copia lo que ya esté exportado
//   npm run export    corre primero el export de Godot (headless) y después copia
//
// Godot: variable GODOT_BIN, o `godot` del PATH, o la app de macOS.
import { spawnSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const web = join(dirname(fileURLToPath(import.meta.url)), "..");
const project = join(web, "..");
const files = ["content.json", "world_manifest.json"];

if (process.argv.includes("--export")) {
  const candidates = [process.env.GODOT_BIN, "godot", "/Applications/Godot.app/Contents/MacOS/Godot"].filter(Boolean);
  const godot = candidates.find((c) => spawnSync(c, ["--version"], { stdio: "ignore" }).status === 0);
  if (!godot) {
    console.error("sync-data: no encontré Godot. Definí GODOT_BIN con la ruta al ejecutable.");
    process.exit(1);
  }
  const run = spawnSync(godot, ["--headless", "--path", project, "--script", "tools/export.gd"], { stdio: "inherit" });
  if (run.status !== 0) {
    console.error("sync-data: el export de Godot falló (ver arriba).");
    process.exit(run.status ?? 1);
  }
}

const out = join(web, "public", "data");
mkdirSync(out, { recursive: true });
const missing = files.filter((f) => !existsSync(join(project, "build", f)));
if (missing.length) {
  console.error(`sync-data: falta build/${missing.join(", build/")}. Corré \`npm run export\`.`);
  process.exit(1);
}
for (const f of files) copyFileSync(join(project, "build", f), join(out, f));
console.log(`sync-data: ${files.join(", ")} → public/data/`);
