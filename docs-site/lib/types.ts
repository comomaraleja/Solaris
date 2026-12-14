// Forma de los JSON que genera `tools/export.gd` (ver docs/DEVLINK.md, sección Export).

export type Vec3 = [number, number, number];

export interface ItemStack {
  item: string | null;
  amount: number;
}

export interface QuestStep {
  step_id: string;
  description: string;
  anchor: string;
  requires_flags: string[];
  requires_items: ItemStack[];
  set_flags: string[];
  give: ItemStack[];
  take: ItemStack[];
}

/** Una entidad de content.json. Además de estos campos trae los propios de su tipo. */
export interface Entity {
  id: string;
  type: string;
  file: string;
  display_name: string;
  description: string;
  deprecated: boolean;
  [field: string]: unknown;
}

/** Un diálogo (.dialogue de Dialogue Manager): el id sale del nombre del archivo. */
export interface Dialogue {
  file: string;
  text: string;
}

export interface ContentJson {
  commit: string;
  entities: Record<string, Entity>;
  dialogues: Record<string, Dialogue>;
}

export interface Anchor {
  scene: string;
  node_path: string;
  position: Vec3;
  kind: string;
  zone: string;
}

export interface Zone {
  scene: string;
  node_path: string;
  /** [posición mínima, tamaño] */
  aabb: [Vec3, Vec3];
}

export interface ManifestJson {
  commit: string;
  anchors: Record<string, Anchor>;
  zones: Record<string, Zone>;
}

// --- DevLink (ver docs/DEVLINK.md, sección Protocolo) ---

export interface QuestStatus {
  status: "not_started" | "in_progress" | "done";
  done_steps: number;
  total_steps: number;
  current: { step_id: string; description: string; anchor: string } | null;
}

export interface GameState {
  flags: string[];
  inventory: Record<string, number>;
  quests: Record<string, string>;
  quest_status: Record<string, QuestStatus>;
  player: { position: Vec3; zone: string; anchor: string };
}

export interface Hello {
  commit: string;
  dirty: boolean;
  version: string;
}
