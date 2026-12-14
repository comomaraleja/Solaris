#!/usr/bin/env node
// Cliente mínimo de DevLink para probar el canal sin la web (Node 22+).
//
//   node tools/devlink_cli.mjs ping
//   node tools/devlink_cli.mjs inspect
//   node tools/devlink_cli.mjs goto anchor.bosque.maga
//   node tools/devlink_cli.mjs watch            # imprime los eventos hasta Ctrl+C
//
// Puerto: variable DEVLINK_PORT (por defecto 8765).

const port = process.env.DEVLINK_PORT ?? 8765;
const [cmd, id] = process.argv.slice(2);
const commands = ["ping", "inspect", "goto", "watch"];
if (!commands.includes(cmd) || (cmd === "goto" && !id)) {
  console.error("Uso: devlink_cli.mjs ping | inspect | goto <id> | watch");
  process.exit(2);
}

const ws = new WebSocket(`ws://127.0.0.1:${port}`);
const timeout = cmd === "watch" ? null : setTimeout(() => fail("sin respuesta (¿el juego está abierto en debug?)"), 5000);

function fail(msg) {
  console.error(`devlink: ${msg}`);
  process.exit(1);
}

ws.onerror = () => fail(`no pude conectar a ws://127.0.0.1:${port} (¿el juego está abierto en debug?)`);
ws.onmessage = (e) => {
  const msg = JSON.parse(e.data);
  console.log(JSON.stringify(msg));
  if (msg.event === "hello" && cmd !== "watch") {
    ws.send(JSON.stringify(cmd === "goto" ? { cmd, id, req: 1 } : { cmd, req: 1 }));
  } else if (msg.req === 1) {
    clearTimeout(timeout);
    ws.close();
    process.exit(msg.event === "error" ? 1 : 0);
  }
};
