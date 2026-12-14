# Migración: del estado actual del proyecto a la spec

> Compara el repo (`Solaris/`, rama `setup-infra`) con [SPEC-arquitectura-contenido.md](SPEC-arquitectura-contenido.md) v0.2.
> Creado: 2026-11-20 · Última actualización: 2026-12-13. Cada ítem se tacha (`- [x]`) en el PR que lo resuelve.

---

## 1. Repo y estructura

- [x] **La spec y este documento estaban fuera del repo.** Movidos a `docs/`.
- [x] **README desactualizado:** decía Godot 4.5.1; el proyecto ya está en 4.7 (commit `59d44d8`).
- [x] **Crear carpetas de la spec:** `content/` (con `items/`, `npcs/`, `quests/`, `zones/`, `scenarios/`, `dialogue/`), `scripts/content/`, `scripts/devlink/`, `tools/`, `docs-site/`.
- [x] **`.gdignore`** (vacío) en `docs-site/`, `tools/validate/` y `build/`. Hoy no existe ninguno en el repo.
- [x] **`.gitignore`:** agregar `build/`, `node_modules/` y la salida de Next (`.next/`).
- [ ] **CI:** no hay `.github/`. Crear el workflow de PR con los pasos de la sección 8 de la spec (empezando por el paso 1: `godot --headless --import` + export).
- [x] **README:** documentar la estructura nueva y el flujo para agregar contenido (reemplaza la sección "Inventario", que explicaba `ITEM_NAMES`). Agregadas también las secciones de mundo y de DevLink, y la guía [DEVLINK.md](DEVLINK.md).
- [x] **D8:** los modelos van en `assets/models/`; `Placeholders/` pasó a `assets/models/placeholders/` (rutas de escenas, contenido, scripts y `.gitignore` actualizadas).

## 2. Contenido: de datos hardcodeados a Resources

Hoy el contenido vive en scripts y en propiedades de escenas.

- [x] **Ítems:** `GameState.ITEM_NAMES` (`libro`, `hongo`, `pepita`) → tres `ItemData` en `content/items/`.
  - Los IDs actuales no tienen prefijo: pasan a `item.libro`, `item.hongo`, `item.pepita`.
  - Hoy conviven dos nombres por ítem: `ITEM_NAMES` ("Libro") y `display_name` del pickup ("el libro", "un hongo"). Los dos entran en `ItemData` (por ejemplo `display_name` y una frase para el aviso de recoger), porque en español el artículo depende del ítem.
- [x] **Pickups** (`book.tscn`, `mushroom.tscn`, `gold_nugget.tscn`): reemplazar `item_id: String` y `display_name` por `@export var item: ItemData`.
- [x] **NPC** (`npc.gd`): usa `NpcData` y `QuestData`, los ítems pedidos salen de `required_items()`, el avance vive en `GameState` y los textos están en `content/dialogue/maga.dialogue` (Dialogue Manager). El script solo calcula el estado de la quest y se lo pasa al diálogo (`all_delivered`, `first_visit`, `missing_text`).
  - **La spec ya contempla cantidades** (`ItemStack`), porque esta quest pide 2 hongos y 2 pepitas.
- [x] **Autoload `Content`** que cargue `res://content/` y exponga `get_entity(id)`, y registrarlo en `project.godot`.
- [x] **Clases `Resource`:** `ContentEntity`, `ItemData`, `NpcData`, `QuestData`, `QuestStep`, `ItemStack`, `ZoneData`, `ScenarioData`.
- [x] **D2 decidida:** Dialogue Manager.
- [x] **Dialogue Manager 4.2.0** instalado y habilitado (`addons/dialogue_manager/`, autoload `DialogueManager`). `Content.get_dialogue(id)` carga `content/dialogue/<slug>.dialogue`.
- [ ] **Globo de diálogo propio:** hoy el texto sale por `HUD.show_message` (una línea por título). Para conversaciones largas o con opciones hay que armar un globo de diálogo (el addon trae uno de ejemplo).
- [ ] **Validar que cada `NpcData.dialogue` exista** como archivo (paso 3 de la CI; el export ya incluye `dialogues` en `content.json`).

## 3. Estado de juego y mundo

- [x] **Flags y progreso de quests** en `GameState` (`set_flag`, `has_flag`, `advance_quest`, `is_step_done`). El avance se guarda como `quests[id] = último paso completado`.
- [x] **`_talked` en `npc.gd`:** eliminado; hablarle al NPC completa el primer paso de la quest en `GameState`.
- [x] **`GameState.snapshot()`** (flags, inventario y quests; DevLink le suma la posición del jugador en `inspect`).
- [ ] **Aplicar un escenario** (la operación inversa a `snapshot()`), fase 6.
- [ ] **Pickups ya recogidos:** hoy `queue_free()` borra el nodo y no queda registro. Para restaurar un escenario hay que saber qué pickups se recogieron, y para eso cada pickup necesita un ID estable (anchor o ID propio).
- [x] **Autoload `World`** con `teleport_to(id)`, `has_anchor(id)`, `current_zone` y señales de zona. Resuelve anchors, zonas, NPCs (`home`) y quests.
- [ ] **Autoload `Scenarios`** (`apply`, `capture`), fase 6.
- [x] **`BuildInfo`** (commit, `dirty` y versión). Es una clase con funciones estáticas, no un autoload: el commit se lee con `git`, y en un build exportado queda `unknown`.

## 4. Espacio

- [x] **`ContentAnchor` y `ContentZone`** en `scripts/world/`.
- [x] **Anchors en `main.tscn` y `house.tscn`:** `anchor.bosque.spawn`, `anchor.bosque.centro`, `anchor.bosque.maga`, `anchor.casa.centro`, `anchor.casa.entrada` (afuera de la puerta) y `anchor.casa.mesa` (donde está el libro). Los pickups (hongos, pepitas) se ubican por su propio ID, ver sección 3.
- [x] **Zonas:** `zone.bosque` y `zone.casa` (cajas) con evento `zone_entered` hacia DevLink.
- [x] **Contenido apuntando a anchors:** `maga.home` y los dos pasos de la quest usan `anchor.bosque.maga`.
- [x] **`tools/export.gd`** (`content.json` y `world_manifest.json`).
- [ ] **Primer render del mapa** (`tools/render_map.gd` + `map_meta.json`, requiere GPU).

## 5. DevLink

- [x] **Autoload `DevLink`** en `scripts/devlink/` y registro en `project.godot` (autoloads: `Content`, `World`, `GameState`, `HUD`, `DevLink`). Comandos `ping`, `goto`, `inspect`; eventos `hello`, `zone_entered`, `teleported`, `state`, `error`; handshake con `commit`.
- [x] **Overlay de debug** (F3) con `Label3D` sobre los anchors. La acción de input se registra por código solo en debug, no en `project.godot`.
- [x] **Cliente de prueba** `tools/devlink_cli.mjs` (no estaba en la spec; permite probar DevLink sin la web).
- [ ] **Acción de input `F8`** (reportar bug), fase 6.
- [x] **Cliente en la web** (`docs-site/lib/devlink.ts` + provider de React) y botones "Ir in-game". Ver [docs-site/README.md](../docs-site/README.md).
- [x] **`state` empujado por el juego** (cambios de inventario, flags y quests) y `quest_status` en `inspect`, con la `description` de cada paso (`QuestStep.description`).
- [ ] **`EditorPlugin` "abrir en editor"** en `addons/devlink_editor/` (los plugins de editor tienen que vivir en `addons/`).
- [ ] **Esquema de URL `solaris://`** y launcher. Ya existe `--goto=<id>` en el juego para que el launcher lo use.

## 6. Validación y doc

- [ ] `tools/validate/` (Node/TS): formato de ID, NFC, unicidad, integridad referencial, índices, alcanzabilidad.
- [x] `docs-site/` con Next + shadcn (MVP: inicio, ficha de entidad, mapa, buscador, estado en vivo), empaquetable con Electron.
- [ ] Convención de labels de GitHub (`npc:`, `zone:`, `quest:`, `anchor:`) creada en el repo.
- [ ] Verificar que `core.precomposeunicode` esté en `true` en las máquinas del equipo (en esta ya lo está), para que los nombres de archivo con tilde o `ñ` no cambien de normalización entre sistemas.

---

## Orden sugerido

Hecho: los puntos 1 a 5 del lado del juego (estructura, contenido, export, DevLink con `ping`/`hello`/`inspect`/`goto`, anchors, zonas y `World`). Lo que sigue, en orden:

1. **Completar `docs-site/`**: grafo de quests, `/health`, issues por label y mapa renderizado (ver su README).
2. **`tools/validate/`** y la **CI** (pasos 2 a 6 de la sección 8 de la spec): el export ya corre y devuelve código de error.
3. **IDs estables para pickups** y **`Scenarios`** (fase 6), que habilitan "probar este paso" y el reporte de bug con F8.
4. Globo de diálogo (Dialogue Manager) si se necesitan conversaciones largas o con opciones.
5. D7 (framework de tests): pospuesta, hace falta un sondeo. D6 y D8 resueltas.
