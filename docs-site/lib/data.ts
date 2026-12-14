import type { Anchor, ContentJson, Dialogue, Entity, ManifestJson, Zone } from "./types";

export interface World {
  content: ContentJson;
  manifest: ManifestJson;
  /** id → ids que lo referencian, con el campo desde el que lo hacen. */
  backlinks: Map<string, { from: string; field: string }[]>;
  /** id de una entidad → ids a los que referencia. */
  links: Map<string, { to: string; field: string }[]>;
}

/** Los JSON los copia `npm run data` a public/data/ desde ../build/. */
export async function loadWorld(): Promise<World> {
  const [content, manifest] = await Promise.all([
    fetchJson<ContentJson>("/data/content.json"),
    fetchJson<ManifestJson>("/data/world_manifest.json"),
  ]);
  return { content, manifest, ...buildGraph(content, manifest) };
}

async function fetchJson<T>(url: string): Promise<T> {
  const res = await fetch(url, { cache: "no-store" });
  if (!res.ok) throw new Error(`No pude leer ${url} (${res.status}). Corré \`npm run data\`.`);
  return res.json();
}

// Recorre todos los campos de cada entidad y toma como vínculo cualquier string que sea el id de
// algo que existe (otra entidad, un anchor o una zona). Es el índice inverso de docs/ARQUITECTURA.md (Validación y CI),
// calculado en el cliente hasta que exista el validador.
function buildGraph(content: ContentJson, manifest: ManifestJson) {
  const known = (id: string) =>
    id in content.entities || id in content.dialogues || id in manifest.anchors || id in manifest.zones;
  const backlinks: World["backlinks"] = new Map();
  const links: World["links"] = new Map();

  const walk = (owner: string, value: unknown, path: string) => {
    if (typeof value === "string") {
      if (value !== owner && known(value)) {
        if (!links.has(owner)) links.set(owner, []);
        if (!backlinks.has(value)) backlinks.set(value, []);
        if (!links.get(owner)!.some((l) => l.to === value && l.field === path)) {
          links.get(owner)!.push({ to: value, field: path });
          backlinks.get(value)!.push({ from: owner, field: path });
        }
      }
    } else if (Array.isArray(value)) {
      value.forEach((v, i) => walk(owner, v, `${path}[${i}]`));
    } else if (value && typeof value === "object") {
      for (const [k, v] of Object.entries(value)) walk(owner, v, path ? `${path}.${k}` : k);
    }
  };

  for (const entity of Object.values(content.entities)) {
    for (const [field, value] of Object.entries(entity)) {
      if (field !== "id" && field !== "file") walk(entity.id, value, field);
    }
  }
  return { backlinks, links };
}

export type Resolved =
  | { kind: "entity"; entity: Entity }
  | { kind: "anchor"; id: string; anchor: Anchor }
  | { kind: "zone"; id: string; zone: Zone }
  | { kind: "dialogue"; id: string; dialogue: Dialogue }
  | null;

export function resolve(world: World, id: string): Resolved {
  if (id in world.content.entities) return { kind: "entity", entity: world.content.entities[id] };
  if (id in world.manifest.anchors) return { kind: "anchor", id, anchor: world.manifest.anchors[id] };
  if (id in world.manifest.zones) return { kind: "zone", id, zone: world.manifest.zones[id] };
  if (id in world.content.dialogues) return { kind: "dialogue", id, dialogue: world.content.dialogues[id] };
  return null;
}

/** ¿Tiene ubicación en el mundo? Es la misma regla que usa `World.resolve_position` en el juego. */
export function isLocatable(world: World, id: string): boolean {
  if (id in world.manifest.anchors || id in world.manifest.zones) return true;
  const e = world.content.entities[id];
  if (!e) return false;
  if (e.type === "npc") return typeof e.home === "string" && e.home !== "";
  if (e.type === "quest") {
    const steps = (e.steps as { anchor: string }[]) ?? [];
    return steps.some((s) => s.anchor) || !!e.zone;
  }
  return false;
}

export function entityTypes(world: World): string[] {
  return [...new Set(Object.values(world.content.entities).map((e) => e.type))].sort();
}

export const TYPE_LABELS: Record<string, string> = {
  item: "Ítems", npc: "Personajes", quest: "Quests", zone: "Zonas", scenario: "Escenarios", anchor: "Anchors", dialogue: "Diálogos",
};

export function typeOf(id: string): string {
  return id.split(".")[0];
}

const REPO = process.env.NEXT_PUBLIC_REPO_URL ?? "https://github.com/comomaraleja/Solaris";

/** Link al archivo de una entidad en GitHub, en el commit del export. */
export function sourceUrl(file: string, commit: string): string {
  return `${REPO}/blob/${commit && commit !== "unknown" ? commit : "main"}/${file.replace("res://", "")}`;
}
