# Migración: del estado actual del proyecto a la spec

> Compara el repo (`Solaris/`, rama `setup-infra`) con [SPEC-arquitectura-contenido.md](SPEC-arquitectura-contenido.md) v0.2.
> Fecha: 2026-11-20. Cada ítem se tacha (`- [x]`) en el PR que lo resuelve.

---

## 1. Repo y estructura

- [x] **La spec y este documento estaban fuera del repo.** Movidos a `docs/`.
- [x] **README desactualizado:** decía Godot 4.5.1; el proyecto ya está en 4.7 (commit `59d44d8`).
- [x] **Crear carpetas de la spec:** `content/` (con `items/`, `npcs/`, `quests/`, `zones/`, `scenarios/`, `dialogue/`), `scripts/content/`, `scripts/devlink/`, `tools/`, `docs-site/`.
- [x] **`.gdignore`** (vacío) en `docs-site/`, `tools/validate/` y `build/`. Hoy no existe ninguno en el repo.
- [x] **`.gitignore`:** agregar `build/`, `node_modules/` y la salida de Next (`.next/`).
- [ ] **CI:** no hay `.github/`. Crear el workflow de PR con los pasos de la sección 8 de la spec (empezando por el paso 1: `godot --headless --import` + export).
- [ ] **README:** documentar la estructura nueva y el flujo para agregar contenido (reemplaza la sección "Inventario", que hoy explica `ITEM_NAMES`).
- [ ] Decidir **D8** (modelos en `Placeholders/` vs `assets/models/`).

## 2. Contenido: de datos hardcodeados a Resources

Hoy el contenido vive en scripts y en propiedades de escenas.

- [x] **Ítems:** `GameState.ITEM_NAMES` (`libro`, `hongo`, `pepita`) → tres `ItemData` en `content/items/`.
  - Los IDs actuales no tienen prefijo: pasan a `item.libro`, `item.hongo`, `item.pepita`.
  - Hoy conviven dos nombres por ítem: `ITEM_NAMES` ("Libro") y `display_name` del pickup ("el libro", "un hongo"). Los dos entran en `ItemData` (por ejemplo `display_name` y una frase para el aviso de recoger), porque en español el artículo depende del ítem.
- [x] **Pickups** (`book.tscn`, `mushroom.tscn`, `gold_nugget.tscn`): reemplazar `item_id: String` y `display_name` por `@export var item: ItemData`.
- [ ] **NPC** (`npc.gd`) — hecho: `NpcData`, `QuestData` y los ítems pedidos (`required_items()`); falta mover los textos a diálogo (D2): hoy `wanted_items` (`{"libro": 1, "hongo": 2, "pepita": 2}`) y los tres textos (`quest_text`, `missing_text`, `thanks_text`) son exports del nodo, y la lógica de la quest está dentro del script del NPC.
  - Crear `NpcData` para el personaje y `QuestData` con sus pasos y `ItemStack`.
  - Los textos pasan a diálogo (D2) y `npc.gd` consulta la quest en vez de contener la lógica.
  - Tampoco se movió todavía `_talked` (sección 3).
  - **La spec ya contempla cantidades** (`ItemStack`), porque esta quest pide 2 hongos y 2 pepitas.
- [x] **Autoload `Content`** que cargue `res://content/` y exponga `get_entity(id)`, y registrarlo en `project.godot`.
- [x] **Clases `Resource`:** `ContentEntity`, `ItemData`, `NpcData`, `QuestData`, `QuestStep`, `ItemStack`, `ZoneData`, `ScenarioData`.
- [ ] Decidir **D2** (Dialogue Manager) antes de migrar los textos del NPC.

## 3. Estado de juego y mundo

`GameState` solo guarda el inventario. Para DevLink y escenarios falta:

- [ ] **Flags y progreso de quests** en `GameState` (hoy el avance de la quest se infiere del inventario y de `_talked`).
- [ ] **`_talked` en `npc.gd`** es estado local del nodo: no se puede capturar ni restaurar. Moverlo al progreso de quest en `GameState`.
- [ ] **`GameState.snapshot()`** (para `inspect` y para capturar escenarios) y la operación inversa para aplicar un escenario.
- [ ] **Pickups ya recogidos:** hoy `queue_free()` borra el nodo y no queda registro. Para restaurar un escenario hay que saber qué pickups se recogieron, y para eso cada pickup necesita un ID estable (anchor o ID propio).
- [ ] **Autoload `World`** con `teleport_to(id)` y `has_anchor(id)`. `player.gd` no tiene hoy una API de teletransporte.
- [ ] **Autoload `Scenarios`** (`apply`, `capture`), fase 6.
- [ ] **`BuildInfo`** (commit y versión) inyectado por el build, para el handshake.

## 4. Espacio

- [ ] **`ContentAnchor` y `ContentZone`:** no existen.
- [ ] **Decidir qué objetos de `main.tscn` y `house.tscn` reciben anchor:** al menos el NPC, la casa, la puerta, la mesa del libro y un spawn del jugador. Los pickups (hongos, pepitas) se ubican por su propio ID, ver sección 3.
- [ ] **Zonas:** definir las primeras `ContentZone` (por ejemplo el bosque y la casa) y emitir `zone_entered` a DevLink.
- [ ] **`tools/export.gd`** y primer render del mapa.

## 5. DevLink

- [ ] **Autoload `DevLink`** en `scripts/devlink/` y registro en `project.godot` (hoy los autoloads son solo `GameState` y `HUD`).
- [ ] **Acciones de input de debug:** hoy solo existen `move_*`, `jump` e `interact`. Agregar `F8` (reportar bug) y la tecla del overlay de IDs.
- [ ] **Overlay de debug** con `Label3D` sobre los anchors.
- [ ] **Cliente en la web** (hook de React) y botones "ir in-game".
- [ ] **`EditorPlugin` "abrir en editor"** en `addons/devlink_editor/` (los plugins de editor tienen que vivir en `addons/`).
- [ ] **Esquema de URL `solaris://`** y launcher.

## 6. Validación y doc

- [ ] `tools/validate/` (Node/TS): formato de ID, NFC, unicidad, integridad referencial, índices, alcanzabilidad.
- [ ] `docs-site/` con Next + shadcn.
- [ ] Convención de labels de GitHub (`npc:`, `zone:`, `quest:`, `anchor:`) creada en el repo.
- [ ] Verificar que `core.precomposeunicode` esté en `true` en las máquinas del equipo (en esta ya lo está), para que los nombres de archivo con tilde o `ñ` no cambien de normalización entre sistemas.

---

## Orden sugerido

Para llegar cuanto antes al canal web ↔ juego y al build step:

1. **Sección 1** (estructura, `.gdignore`, `.gitignore`).
2. **Fase 1 mínima:** clases `Resource` y `Content`, migrando ítems y la quest actual (sección 2).
3. **`tools/export.gd`** con `content.json` (el build step ya lee el proyecto).
4. **`DevLink` con `ping`, `hello` e `inspect`** (requiere `GameState.snapshot()`), más el hook de React.
5. Anchors, zonas, `World` y `goto`.
