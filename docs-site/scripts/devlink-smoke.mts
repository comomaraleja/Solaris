// Prueba del cliente contra el juego real (con el juego abierto en debug):
//   npx tsx scripts/devlink-smoke.mts
import { DevLinkClient } from "../lib/devlink";

const client = new DevLinkClient(`ws://127.0.0.1:${process.env.DEVLINK_PORT ?? 8765}`);
const events: string[] = [];
client.on("hello", (h) => console.log("hello", h));
client.on("state", () => events.push("state"));
client.on("zone_entered", (d) => events.push(`zone_entered ${d.id}`));
client.on("zone_exited", (d) => events.push(`zone_exited ${d.id}`));

const opened = new Promise<void>((r) => client.on("hello", () => r()));
client.connect();
await opened;

console.log("pong:", (await client.ping()).event);
const s = await client.inspect();
console.log("zona:", s.player.zone, "· quests:", Object.keys(s.quest_status));
const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));
console.log("goto:", await client.goto("anchor.casa.mesa"));
await wait(400); // las zonas se actualizan con la física: hay que dejar pasar frames
console.log("goto:", await client.goto("anchor.bosque.spawn"));
await wait(400);
await client.goto("item.hongo").then(
  () => { throw new Error("debería haber fallado"); },
  (e) => console.log("error esperado:", e.message),
);
console.log("eventos:", events);
client.close();
process.exit(0);
