# Arquitectura

> Cómo está construido Solaris y por qué. Para **hacer** cosas (agregar un ítem, probar una quest) andá a la [guía de contenido](GUIA-DE-CONTENIDO.md); para ponerlo en marcha, al [README](../README.md).
> Lo que falta construir está en el [roadmap](ROADMAP.md); las decisiones y hallazgos técnicos, en el [log](LOG.md).

Cada sección dice su **Estado**: *implementado* (existe y está probado) o *diseñado* (es el plan, todavía no existe). Si algo de este documento deja de ser cierto, se corrige en el mismo PR que lo cambia.

## Contenidos

1. [Idea general](#idea-general)
2. [Convención de IDs](#convención-de-ids)
3. [Estructura del repo](#estructura-del-repo)
4. [Contenido](#contenido)
5. [Narrativa (diálogos)](#narrativa-diálogos)
6. [Estado de la partida](#estado-de-la-partida)
7. [Espacio: anchors y zonas](#espacio-anchors-y-zonas)
8. [Sistema de interacción](#sistema-de-interacción)
9. [Export](#export)
10. [DevLink](#devlink)
11. [Codex (doc web)](#codex-doc-web)
12. [Escenarios y reporte de bugs](#escenarios-y-reporte-de-bugs)
13. [Validación](#validación)
14. [Glosario](#glosario)

---

## Idea general

El juego es un universo cerrado (terreno predeterminado, quests, objetos, personajes) hecho por un equipo con varios roles. Queremos que **la documentación nunca se desfase del juego** y que cualquiera pueda, desde la doc, **saltar al juego** al lugar y estado que está mirando.

### Objetivos

1. **Fuente única de verdad.** El proyecto de Godot es la fuente; la doc coincide con el juego en cada commit y rama.
2. **Doc externa al juego:** buscar cualquier entidad (ítem, personaje, quest, zona) y ver sus datos, sus vínculos y dónde aparece en el mapa.
3. **Navegación web → juego:** un click en la doc lleva al juego a un lugar.
4. **Reproducibilidad:** cualquier estado del juego se puede capturar, compartir y recargar *(diseñado)*.
5. **Issues vinculados al mundo** *(diseñado)*.

### No objetivos

- Un servidor de contenido consultado en runtime.
- Editar contenido desde dentro del juego ni desde la web: la web es de **solo lectura** y enlaza al editor de Godot y a GitHub.
- DevLink en builds de release.

### Principios

1. **Git es la fuente de verdad.** Contenido y código viven en el mismo repo y cambian en el mismo commit.
2. **El proyecto de Godot es la única fuente**, sin formato paralelo ni parser externo:
   - **Datos** (ítems, personajes, quests) → `Resource` tipados (`.tres`), editados en el Inspector.
   - **Espacio** (dónde está cada cosa) → escenas, armadas en el editor.
   - **Texto** → archivos `.dialogue` de texto plano.
3. **Los IDs estables unen todo:** el mismo id está en el recurso, la escena, la URL de la doc y los comandos al juego.
4. **Todo lo demás son vistas generadas** (JSON, índices, la doc): se derivan del proyecto y no se editan a mano.
5. **DevLink es un canal de control, no una fuente.** Solo existe en debug, y la doc funciona sin el juego abierto.

### Vista general

```mermaid
flowchart LR
  subgraph Fuente["Fuente de verdad (proyecto Godot, en git)"]
    C["Contenido<br/>.tres · .dialogue"]
    E["Escenas<br/>ContentAnchor / ContentZone"]
  end
  X["Export (Godot headless)<br/>content.json · world_manifest.json"]
  V["Validar · indexar (Node)<br/><i>diseñado</i>"]
  P["Codex (Next + shadcn)"]
  I["GitHub issues<br/><i>diseñado</i>"]
  J["Juego en debug<br/>Content · World · DevLink"]
  C --> X
  E --> X
  X --> V
  V -.-> P
  X --> P
  I -.-> P
  C --> J
  E --> J
  J -.->|reporte de bug| I
  P <-->|WebSocket localhost| J
```

- **Godot es el único que lee formatos de Godot.** El export corre el propio motor en modo headless y escribe JSON; el resto de la cadena trabaja sobre ese JSON.
- **El juego aloja un servidor WebSocket** (DevLink) en `127.0.0.1`; la web se conecta como cliente y por el mismo canal manda comandos y recibe eventos.

---

## Convención de IDs

**Estado:** implementado (la verificación automática está en el [roadmap](ROADMAP.md): el validador).

Formato: `<tipo>.<slug>`. El tipo es ASCII en minúsculas; el slug admite letras minúsculas Unicode (tildes, `ñ`, `ü`), dígitos y `_`. Los anchors agregan la zona: `anchor.<zona>.<slug>`.

```
^[a-z]+(\.[\p{Ll}\p{N}_]+)+$      (con el flag `u`)
```

Además todo id debe estar en **forma NFC**: una `ñ` puede codificarse como un carácter o como `n` + tilde combinante, y sin esta regla dos ids que se ven iguales no coinciden (pasa sobre todo con texto que viene de macOS o del portapapeles).

| Tipo | Ejemplo | Dónde se define |
|---|---|---|
| `npc` | `npc.maga` | `content/npcs/*.tres` (`NpcData`) |
| `item` | `item.hongo` | `content/items/*.tres` (`ItemData`) |
| `quest` | `quest.ingredientes_hechizo` | `content/quests/*.tres` (`QuestData`) |
| `zone` | `zone.bosque` | `content/zones/*.tres` (`ZoneData`) + `ContentZone` en la escena |
| `anchor` | `anchor.bosque.maga` | `ContentAnchor` en la escena |
| `dialogue` | `dialogue.maga` | `content/dialogue/maga.dialogue` (el id sale del nombre del archivo) |
| `scenario` | `scenario.molino_paso3` | `content/scenarios/*.tres` (`ScenarioData`) *(diseñado)* |

Reglas:

- Un id es **inmutable** una vez mergeado a `main`. Cambiar el nombre visible no cambia el id.
- Para retirar una entidad se marca `deprecated = true`; no se borra mientras haya referencias o issues que la apunten.
- Los ids son únicos en todo el proyecto (el export ya falla por duplicados; el validador cubrirá el resto).
- El nombre del archivo coincide con el slug (`content/items/hongo.tres`).
- Los labels de GitHub usan `tipo:slug` (`npc:maga`, `zone:bosque`); la conversión a id es mecánica. *(diseñado)*
- En la web los ids van codificados en la URL y la búsqueda ignora tildes (`pena` encuentra `peña`).

Un tipo nuevo requiere su clase `Resource` y una fila en esta tabla.

---

## Estructura del repo

**Estado:** implementado salvo lo marcado.

```
/                          raíz = proyecto Godot (project.godot)
├── content/               datos del juego (res://content)
│   ├── items/  npcs/  quests/  zones/     recursos .tres
│   ├── dialogue/                          .dialogue (Dialogue Manager)
│   └── scenarios/                         (diseñado)
├── scenes/                mundo, jugador, casa, interactuables, props, HUD
├── scripts/
│   ├── content/           clases Resource (ItemData, NpcData…) + autoload Content
│   ├── world/             ContentAnchor, ContentZone, autoload World
│   ├── devlink/           autoload DevLink, overlay F3, BuildInfo (solo debug)
│   ├── interaction/       Interactable, Interactor, NPC, pickups, puerta
│   ├── ui/                HUD
│   └── game_state.gd      autoload GameState
├── assets/models/         modelos 3D; los provisorios en placeholders/ (CC0)
├── addons/dialogue_manager/
├── tools/
│   ├── export.gd          headless: contenido + escenas → build/*.json
│   ├── devlink_cli.mjs    cliente de línea de comandos para DevLink
│   ├── render_map.gd      render cenital del mapa (requiere GPU)   (diseñado)
│   └── validate/          validador Node/TS                        (diseñado, .gdignore)
├── build/                 generado, ignorado por git               (.gdignore)
├── docs/                  esta documentación
└── docs-site/             el Codex (Next + shadcn + Electron)      (.gdignore)
```

Las carpetas que no son del juego (`docs-site/`, `tools/validate/`, `build/`) llevan un `.gdignore` vacío; sin él Godot intenta importar todo lo que hay adentro, incluido `node_modules`.

---

## Contenido

**Estado:** implementado.

Cada entidad es un archivo `.tres` con su propia clase `Resource` en `scripts/content/`. **La clase es el schema:** los campos `@export` definen qué se puede cargar, con tipos y autocompletado en el Inspector. Todas heredan de `ContentEntity` (`id`, `display_name`, `description`, `deprecated`).

- Las **referencias entre recursos son tipadas** (`@export var giver: NpcData`). Godot las guarda por UID: mover o renombrar un archivo desde el editor no las rompe.
- Las **referencias a anchors y zonas son por id** (`StringName`), porque viven en escenas y no en recursos.
- Las cantidades usan el sub-recurso `ItemStack` (`item`, `amount`).

| Clase | Campos propios |
|---|---|
| `ItemData` | `pickup_phrase` ("el libro", "un hongo": en español el artículo depende del ítem), `model` (`PackedScene`), `stackable`, `tags` |
| `NpcData` | `home` (id de anchor), `dialogue` (id de diálogo), `stats` |
| `QuestData` | `giver` (`NpcData`), `zone` (`ZoneData`), `steps`, `rewards` |
| `QuestStep` | `step_id`, `description`, `anchor`, `requires_flags`, `requires_items`, `set_flags`, `give`, `take` |
| `ZoneData` | (solo los campos base; el área es el `ContentZone` de la escena) |
| `ScenarioData` | `anchor`, `flags`, `inventory`, `quests` *(sin uso todavía)* |

Las **quests son pasos con requisitos y efectos explícitos** (`requires_*` / `set_flags`, `give`, `take`). Esto es lo que permite el análisis de alcanzabilidad (ver [Validación](#validación)) y que la UI de debug muestre en qué paso estás. `QuestStep.description` es opcional y no afecta al juego: la usan la doc y la UI de debug.

**Registro en runtime:** el autoload `Content` carga `res://content/` al arrancar y expone `Content.get_entity(&"item.hongo")`, `Content.has_id()`, `Content.all()` y `Content.get_dialogue(id)`. Lista la carpeta con `ResourceLoader.list_directory()`, que también funciona en builds exportados.

---

## Narrativa (diálogos)

**Estado:** implementado (una línea por título; el globo de diálogo es del [roadmap](ROADMAP.md)).

No hay formato propio: se usa el addon **Dialogue Manager** (archivos `.dialogue` de texto plano). El archivo es texto, así que la doc también lo muestra.

- El id sale del nombre del archivo: `content/dialogue/maga.dialogue` es `dialogue.maga`. El `NpcData.dialogue` apunta a él.
- `Content.get_dialogue(id)` devuelve el `DialogueResource`. El NPC pide la línea con `DialogueManager.get_next_dialogue_line(recurso, "start", [estado])` y la muestra por `HUD.show_message`.
- **El diálogo decide qué decir; el código solo le pasa el estado** como variables (`extra_game_states`). El NPC de la maga calcula `all_delivered`, `first_visit` y `missing_text`, y el `.dialogue` elige el texto con `if / elif / else`. Así narrativa edita texto y ramas sin tocar GDScript.
- **Limitación asumida:** como las variables las inyecta el código, el botón "Test dialogue" del editor de Dialogue Manager no funciona con estos archivos (falla con `"all_delivered" not found`). Se prueban en el juego, para lo cual está DevLink. Se renuncia al previsualizador del addon a favor de este patrón (ver [LOG](LOG.md)).

---

## Estado de la partida

**Estado:** implementado.

`GameState` (autoload) guarda lo que tiene que "recordarse" entre objetos: inventario, flags y progreso de quests.

```gdscript
GameState.add_item(&"item.hongo")       # suma 1
GameState.get_count(&"item.hongo")      # cuántos hay
GameState.has_item(&"item.hongo", 2)    # ¿hay al menos 2?
GameState.has_flag(&"hechizo_listo")    # flags que activan los pasos
GameState.advance_quest(quest)          # completa los pasos que se puedan (devuelve cuáles)
GameState.quest_status()                # estado de cada quest, para la UI de debug
GameState.snapshot()                    # todo lo anterior serializable (DevLink: inspect)
```

El progreso de una quest se guarda como `quests[id] = último paso completado`: un paso solo se completa si los anteriores ya lo están. Vive acá y **no en los nodos** (el NPC no recuerda nada): así se puede capturar y restaurar. `advance_quest` completa en orden todos los pasos cuyos requisitos se cumplen y aplica sus efectos.

---

## Espacio: anchors y zonas

**Estado:** implementado.

Para que la doc y las herramientas puedan hablar de un lugar, se marca con un id:

- **`ContentAnchor`** (`Marker3D`): un punto del mapa, con `id` y `kind` (`poi`, `spawn`, `quest_marker`, `zone_center`).
- **`ContentZone`** (`Area3D` con un `BoxShape3D`): una región con `id`. Al entrar o salir el jugador emite una señal.

El autoload `World` los registra solos (anchors por grupo; zonas por señal) y ofrece `teleport_to(id)`, `resolve_position(id)`, `current_zone` y las señales `zone_entered` / `zone_exited`. `resolve_position` entiende anchors, zonas, NPCs (su `home`) y quests (el anchor de su primer paso, o su zona).

Los ids de anchors y zonas son únicos en todo el proyecto, aunque estén en escenas distintas. Los nodos **no usan autoloads** a propósito (ver [LOG](LOG.md)): las zonas emiten señales y `World` se engancha.

---

## Sistema de interacción

**Estado:** implementado.

Cualquier objeto es interactuable con un nodo hijo `Interactable` (un `Area3D` en la capa de física 3 "interactable") cuya forma define qué tan cerca hay que estar. El `Interactor` del jugador detecta el más cercano, muestra "Presioná E para …" y emite `interacted` al apretar E. Cómo armar uno: [guía de contenido](GUIA-DE-CONTENIDO.md#hacer-un-objeto-interactuable).

---

## Export

**Estado:** implementado.

`tools/export.gd` corre Godot headless y escribe en `build/`:

- **`content.json`**: cada entidad con sus campos `@export` (las referencias a otras entidades, como id) y cada diálogo con su texto.
- **`world_manifest.json`**: cada anchor y zona con su posición global. Solo recorre las escenas **raíz** (las que ninguna otra instancia), así los anchors de una sub-escena aparecen una vez, con su posición real.

Termina con código 1 si algo no carga o hay ids duplicados. Formato exacto y comandos: [DEVLINK.md](DEVLINK.md#export).

El render cenital del mapa (`tools/render_map.gd` → PNG + `map_meta.json`) necesita GPU, porque `--headless` no tiene renderer. *(Diseñado.)*

---

## DevLink

**Estado:** implementado (comando `scenario` pendiente).

Canal WebSocket local entre el juego y la doc. El autoload `DevLink` abre un servidor en `127.0.0.1:8765` solo si el build es de debug (en release queda inerte pero existe, para que `DevLink.emit_event(...)` no falle) y tampoco cuando corre una herramienta (`--script`).

- **Web → juego:** `ping`, `goto <id>`, `inspect` (y `scenario`, pendiente).
- **Juego → web:** `hello` (con el commit), `zone_entered`, `zone_exited`, `teleported`, `state` (respuesta a `inspect` y empujado al cambiar inventario/flags/quests), `pong`, `error`.
- **Handshake de versión:** el `hello` trae el commit del juego; si no coincide con el de los datos exportados, la web avisa "desfasado".
- **Seguridad:** solo `127.0.0.1`, solo debug, comandos acotados y no destructivos.

Protocolo completo, argumentos de línea de comandos (`--goto`, `--devlink-port`) y troubleshooting: [DEVLINK.md](DEVLINK.md).

**Diseñado, pendiente:** esquema de URL `solaris://goto/<id>` con un launcher que reenvíe al juego abierto o lo lance con `--goto`; y un `EditorPlugin` "abrir en editor" (en `addons/`, con su propio servidor en otro puerto) para saltar desde la doc al recurso o nodo en el editor de Godot.

---

## Codex (doc web)

**Estado:** MVP implementado.

`docs-site/`: Next.js 16 + shadcn/ui con **export estático**, de modo que la misma salida se sirve en localhost y se empaqueta en Electron. Es una dev tool self-hosted, solo para modo dev (sin hosting ni previews por PR).

| Vista | Contenido |
|---|---|
| `/` | Estado del juego en vivo, quests con su paso actual, explorador de entidades |
| `/entity/?id=<id>` | Ficha: datos, backlinks, ubicación, pasos de quest, botones "Ir in-game", "Ver en el mapa", "Ver fuente" |
| `/map/?focus=<id>` | Mapa cenital de zonas y anchors con el jugador en vivo |
| ⌘K | Buscador global por id o nombre, sin tildes |

Las entidades se eligen por query string (no `/e/<id>`) porque el export estático no puede generar rutas para ids que cambian. Los datos vienen de `build/*.json`; el cliente de DevLink (`lib/devlink.ts`) no depende de React. Detalles de desarrollo, Electron y estructura: [docs-site/README.md](../docs-site/README.md).

**Diseñado, pendiente:** grafo de quests (`/quests/<id>`), reporte de validación (`/health`), escenarios (`/scenarios/<id>`), issues por label en entidades y mapa, visor 3D de modelos, vista de diálogos parseados.

---

## Escenarios y reporte de bugs

**Estado:** diseñado (nada implementado todavía).

Un **escenario** es un snapshot de estado: posición, flags, inventario y progreso de quests.

- **Autorados:** `ScenarioData` (`.tres`) en `content/scenarios/`.
- **Capturados:** JSON con la forma de la respuesta de `inspect`; no se guardan como recurso, viajan en el cuerpo de un issue y se aplican con el comando `scenario`.

Usos: botón "probar este paso" en la doc; tests headless que cargan un escenario y verifican el avance de la quest; y reporte de bugs.

**Reporte de bug desde el juego:** una tecla (`F8`) serializa el estado como escenario capturado, calcula el anchor más cercano y la zona, arma una URL de `issues/new` con el escenario en el cuerpo y labels `zone:` / `anchor:`, y la abre con `OS.shell_open()` (si no entra en la URL, lo copia al portapapeles). Quien toma el issue hace click en la doc y aparece en el juego en el mismo lugar y estado.

**Requisito previo:** los pickups hoy se borran al recogerse sin dejar registro; para restaurar un escenario necesitan un id estable.

El **overlay de debug** (F3: ids sobre los anchors y la zona actual) ya está implementado.

---

## Validación

**Estado:** diseñado (el export ya devuelve código de error).

Un comando local (`npm run validate`, junto al export) que corre Godot headless y chequea el contenido antes de commitear. No hay CI por ahora (ver [LOG](LOG.md)): cuando el equipo o el proyecto lo justifiquen, el mismo comando se puede correr en un workflow de PR.

| # | Paso | Falla si |
|---|---|---|
| 1 | Export con Godot headless | un recurso o escena no carga, o hay ids repetidos |
| 2 | Ids y campos (formato, NFC, unicidad, obligatorios) | alguno es inválido |
| 3 | Integridad referencial (todo id referenciado existe: `giver`, `anchor`, `home`, `dialogue`, ítems de `requires_items`/`give`/`take`…) | hay una referencia rota |
| 4 | Índices inversos (`index.json`: quién referencia a quién, dónde aparece, qué issues lo mencionan) | nunca (solo genera datos) |
| 5 | Alcanzabilidad de quests | hay errores (los warnings no fallan) |

El validador (pasos 2 a 5) sería un programa de Node/TypeScript en `tools/validate/` que lee solo el JSON del paso 1.

**Alcanzabilidad:** se simula desde el estado inicial (flags e inventario vacíos, o los de un escenario) recorriendo en anchura los pasos cuyos requisitos se cumplen y aplicando sus efectos. *Error:* paso inalcanzable, ítem requerido que nunca se entrega, deadlock (un `take` que consume algo que otro paso pendiente necesita y no se puede reconseguir). *Warning:* ítem entregado que nunca se usa, flag seteado que nadie lee.

---

## Glosario

- **Anchor:** nodo `ContentAnchor`; marca un lugar del mundo con un id.
- **Zona:** nodo `ContentZone`; región del mundo con un id que emite eventos al entrar y salir.
- **Content:** autoload con el registro, por id, de todo `content/`.
- **Codex:** la doc web (`docs-site/`), "Solaris Codex".
- **DevLink:** canal WebSocket local entre la doc y el juego, solo en debug.
- **Escenario:** snapshot del estado del juego (posición, flags, inventario, quests).
- **Export:** paso de Godot headless que genera `content.json` y `world_manifest.json`.
- **Índice:** `index.json`, con las referencias inversas entre entidades *(diseñado)*.
- **Manifest del mundo:** `world_manifest.json`, generado desde las escenas.
