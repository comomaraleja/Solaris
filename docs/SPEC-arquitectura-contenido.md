# Spec: arquitectura de contenido, documentación y DevLink

> Estado: v0.3 · Última actualización: 2026-12-13
> Ámbito: juego 3D en Godot (universo cerrado, terreno predeterminado, quests, objetos, personajes, restauración, narrativa) desarrollado por un equipo con varios roles.
> Lo que falta para que el proyecto actual coincida con esta spec está en [MIGRACION-estado-actual.md](MIGRACION-estado-actual.md).

---

## 0. Cómo usar este documento

- Las fases de la sección 12 tienen checklists (`- [ ]`). Se marcan a medida que se completan, en el mismo PR que hace el trabajo.
- Cada fase tiene un criterio de **"Hecho cuando"**. Una fase no se cierra hasta cumplirlo.
- Las decisiones pendientes están en la sección 13. Cuando se toma una, se mueve al registro de la sección 14 con fecha y motivo.
- Si algo de esta spec deja de ser cierto, se corrige la spec en el mismo PR que lo cambia.

---

## 1. Objetivo y alcance

### Objetivos

1. **Fuente única de verdad.** El proyecto de Godot es la fuente; la documentación coincide con el juego en cada commit y en cada branch.
2. **Documentación externa al juego:** buscar cualquier entidad (ítem, personaje, quest, zona) y ver sus datos, sus vínculos, dónde aparece en el mapa y qué issues la tocan.
3. **Issues vinculados al mundo:** conectar issues de GitHub con entidades, zonas y puntos del mapa.
4. **Navegación web → juego:** desde la doc, un click lleva al juego (o al editor) a un lugar y con un estado determinado.
5. **Reproducibilidad:** cualquier estado del juego se puede capturar, compartir, recargar y testear.

### No objetivos

- Un server de contenido autoritativo consultado en runtime.
- Edición de contenido desde dentro del juego.
- Edición de contenido desde la web: la doc es de solo lectura y enlaza al editor de Godot (9.4) y al archivo en GitHub.
- DevLink disponible en builds de release.

---

## 2. Principios

1. **Git es la fuente de verdad.** Contenido y código viven en el mismo repo y cambian en el mismo commit.
2. **El proyecto de Godot es la única fuente.** No hay formato paralelo ni parser externo de contenido.
   - **Datos** (ítems, personajes, quests, escenarios) → `Resource` tipados (`.tres`), editados en el Inspector.
   - **Espacio** (dónde está cada cosa en el terreno) → escenas, autoradas en el editor.
3. **IDs estables unen todo.** El mismo ID aparece en el recurso, en la escena, en el issue, en la URL de la doc y en los comandos al juego.
4. **Todo lo demás son vistas generadas:** la doc, los índices y los manifests se derivan del proyecto y no se editan a mano.
5. **DevLink es un canal de control, no una fuente.** Solo está activo en builds de debug, y la doc funciona sin el juego abierto.

---

## 3. Arquitectura general

```mermaid
flowchart LR
  subgraph Fuente["Fuente de verdad (proyecto Godot, en git)"]
    C["Contenido<br/>Resources .tres"]
    E["Escenas<br/>ContentAnchor / ContentZone"]
  end
  X["Export (Godot headless)<br/>content.json · world_manifest.json"]
  V["Validar · indexar (Node)"]
  P["Doc web (Next + shadcn)"]
  I["GitHub issues<br/>labels por ID"]
  J["Juego en debug<br/>autoload Content + DevLink"]
  C --> X
  E --> X
  X --> V
  V --> P
  I --> P
  C --> J
  E --> J
  J -->|reporte de bug| I
  P <-->|WebSocket localhost| J
```

- **Godot es el único que lee formatos de Godot.** El paso de export corre el propio motor en modo headless y escribe JSON; el resto de la cadena (validación, índices, doc) trabaja sobre ese JSON.
- **El juego expone un server WebSocket** (DevLink) en `127.0.0.1`: la web manda comandos y el juego emite eventos por el mismo canal.

---

## 4. Convención de IDs

### Formato

`<tipo>.<slug>`: el tipo es ASCII en minúsculas; el slug admite letras minúsculas Unicode (tildes, `ñ`, `ü`), dígitos y `_` como separador de palabras. Los anchors agregan la zona: `anchor.<zona>.<slug>`.

Regex de validación (se aplica en el paso de validación con el flag `u`):

```
^[a-z]+(\.[\p{Ll}\p{N}_]+)+$
```

Además, todo ID debe estar en **forma NFC** (`id === id.normalize('NFC')`): un mismo `ñ` puede codificarse como un carácter o como `n` + tilde combinante, y sin esta regla dos IDs que se ven iguales no coinciden. Pasa sobre todo cuando el texto viene de macOS o del portapapeles.

| Tipo | Ejemplo | Dónde se define |
|---|---|---|
| `npc` | `npc.herrera` | `content/npcs/*.tres` (`NpcData`) |
| `item` | `item.engranaje_bronce` | `content/items/*.tres` (`ItemData`) |
| `quest` | `quest.restaurar_molino` | `content/quests/*.tres` (`QuestData`) |
| `zone` | `zone.valle` | `content/zones/*.tres` (`ZoneData`) + `ContentZone` en escena |
| `anchor` | `anchor.valle.molino` | `ContentAnchor` en escena |
| `scenario` | `scenario.molino_paso3` | `content/scenarios/*.tres` (`ScenarioData`) |
| `dialogue` | `dialogue.herrera` | `content/dialogue/herrera.dialogue` (el id sale del nombre del archivo) |

La lista es extensible: un tipo nuevo requiere su clase `Resource` y su entrada en esta tabla.

### Reglas

- [ ] Un ID es **inmutable** una vez mergeado a `main`. Cambiar el nombre visible no cambia el ID.
- [ ] Para retirar una entidad se marca `deprecated = true`; no se borra mientras haya issues o referencias que la apunten.
- [ ] Los IDs son únicos en todo el proyecto (el validador lo verifica).
- [ ] El nombre del archivo coincide con el slug (`content/items/engranaje_bronce.tres`); si no coincide, el validador avisa (warning).
- [ ] Los labels de GitHub usan `tipo:slug` (ver 8.3); la conversión a ID es mecánica. Los labels admiten Unicode, con un máximo de 50 caracteres.
- [ ] En la web, las URLs llevan el ID codificado (`/e/npc.pe%C3%B1a`); la búsqueda ignora tildes (`pena` encuentra `peña`).

---

## 5. Estructura del repo

```
/                          # raíz = proyecto Godot
├── project.godot
├── content/               # instancias de Resources (res://content)
│   ├── items/
│   ├── npcs/
│   ├── quests/
│   ├── zones/
│   ├── scenarios/
│   └── dialogue/          # .dialogue (Dialogue Manager)
├── scenes/
├── scripts/
│   ├── content/           # clases Resource (ItemData, NpcData, QuestData…) + autoload Content
│   └── devlink/           # autoload DevLink (solo debug)
├── assets/
│   └── models/            # modelos 3D; los definitivos van acá
│       └── placeholders/  # provisorios (CC0), hasta que haya arte propio (D8)
├── addons/
│   └── devlink_editor/    # EditorPlugin "abrir en editor"
├── tools/
│   ├── export.gd          # headless: contenido + escenas → build/*.json
│   ├── render_map.gd      # render cenital del mapa (requiere GPU)
│   └── validate/          # Node/TS: validación, integridad, índices, alcanzabilidad  (.gdignore)
├── build/                 # generado, en .gitignore                                    (.gdignore)
│   ├── content.json
│   ├── world_manifest.json
│   ├── index.json
│   └── map/
└── docs-site/             # la doc web (Next + shadcn)                                  (.gdignore)
```

**Importante:** las carpetas que no son del juego (`docs-site/`, `tools/validate/`, `build/`) llevan un archivo `.gdignore` vacío. Sin él, Godot intenta importar todo lo que hay adentro, incluido `node_modules`.

---

## 6. Contenido (datos)

### 6.1 Resources tipados

- Cada entidad es un archivo `.tres` con su propia clase `Resource` en `scripts/content/`. **La clase es el schema:** los campos `@export` definen qué se puede cargar, con tipos, autocompletado y validación en el Inspector.
- Todas heredan de una base común:

```gdscript
# scripts/content/content_entity.gd
class_name ContentEntity extends Resource

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var deprecated := false
```

- **Las referencias entre recursos son tipadas** (`@export var giver: NpcData`): Godot las guarda por UID, así que mover o renombrar un archivo desde el panel de archivos del editor no las rompe.
- **Las referencias a anchors y zonas son por ID** (`StringName`), porque viven en escenas y no en recursos. El validador comprueba que existan.
- Las cantidades se expresan con un sub-recurso `ItemStack` (`item: ItemData`, `amount: int`).

**Ítem**

```gdscript
class_name ItemData extends ContentEntity

@export var model: PackedScene      # el .glb/.gltf del ítem
@export var stackable := true
@export var tags: Array[StringName] = []
```

**Personaje**

```gdscript
class_name NpcData extends ContentEntity

@export var home: StringName        # id de anchor
@export var dialogue: StringName    # id de dialogue
@export var stats: Dictionary = {}  # a definir por diseño de juego
```

**Quest**

Las quests se modelan como pasos con **requisitos** y **efectos** explícitos. Esto es lo que habilita el análisis de alcanzabilidad (sección 7).

```gdscript
class_name QuestData extends ContentEntity

@export var giver: NpcData
@export var zone: ZoneData
@export var steps: Array[QuestStep] = []
@export var rewards: Array[ItemStack] = []
```

```gdscript
class_name QuestStep extends Resource   # sub-recurso, vive dentro del .tres de la quest

@export var step_id: StringName
@export_multiline var description := ""              # opcional: estado en este paso, para la doc y la UI de debug
@export var anchor: StringName                       # id de anchor
@export var requires_flags: Array[StringName] = []
@export var requires_items: Array[ItemStack] = []
@export var set_flags: Array[StringName] = []
@export var give: Array[ItemStack] = []
@export var take: Array[ItemStack] = []
```

### 6.2 Registro en runtime

- Un autoload `Content` carga `res://content/` al arrancar y expone un registro por ID: `Content.get_entity(&"item.engranaje_bronce")`.
- Para listar la carpeta se usa `ResourceLoader.list_directory()`, que también funciona en builds exportados (donde los `.tres` se convierten a `.res`).
- En GDScript se trabaja con las clases nativas; no hay paso de importación ni archivos intermedios.

### 6.3 Narrativa

No se inventa formato propio: se usa Dialogue Manager (archivos `.dialogue` de texto plano; decisión D2 en la sección 14). El archivo es texto, así que la doc también puede parsearlo y mostrarlo.

- El id sale del nombre del archivo: `content/dialogue/maga.dialogue` es `dialogue.maga`. El `NpcData.dialogue` apunta a él.
- `Content.get_dialogue(id)` devuelve el `DialogueResource`; el juego pide la línea con `DialogueManager.get_next_dialogue_line(recurso, "start", [estado])`.
- **El diálogo decide qué decir; el código solo le pasa el estado** como variables (`extra_game_states`). Por ejemplo, el NPC de la maga calcula `all_delivered`, `first_visit` y `missing_text`, y el archivo `.dialogue` elige el texto con `if / elif / else`. Así el texto y sus ramas los edita narrativa sin tocar GDScript.
- **Limitación asumida:** como las variables las inyecta el código, el botón "Test dialogue" del editor de Dialogue Manager no funciona con estos archivos (falla con `"all_delivered" not found`). Se prueban en el juego, que para eso tiene DevLink (`goto npc.maga`). Se renuncia al previsualizador del addon a favor de este patrón.
- El export incluye cada diálogo, con su texto, en `content.json` (`dialogues`).

---

## 7. Espacio (escenas)

### 7.1 Nodos propios

```gdscript
@tool
class_name ContentAnchor extends Marker3D
@export var id: StringName
@export var kind: StringName = &"poi"  # poi, spawn, quest_marker, zone_center
```

```gdscript
@tool
class_name ContentZone extends Area3D
@export var id: StringName
```

- Diseño de niveles coloca `ContentAnchor` en los lugares relevantes: casas de NPCs, puntos de quest, spawns.
- Las zonas son `ContentZone` con su forma de colisión. Cuando el jugador entra a una, se emite un evento por DevLink (sección 9).
- Los IDs de anchors y zonas son únicos en todo el proyecto, aunque estén en escenas distintas.

### 7.2 Export (contenido y mundo)

Comandos:

```
godot --headless --path . --import        # solo en un checkout limpio (CI): genera .godot/
godot --headless --path . --script tools/export.gd
```

`tools/export.gd` extiende `SceneTree` y escribe dos archivos en `build/`:

**`content.json`**: recorre `res://content/`, carga cada recurso y lo serializa con sus propiedades `@export`. Las referencias a otros recursos se escriben como el ID del destino.

```json
{
  "commit": "abc1234",
  "entities": {
    "quest.restaurar_molino": {
      "type": "quest",
      "file": "res://content/quests/restaurar_molino.tres",
      "display_name": "Restaurar el molino",
      "giver": "npc.herrera",
      "steps": [
        { "step_id": "hablar_herrera", "anchor": "anchor.valle.casa_herrera", "set_flags": ["molino_conocido"] }
      ]
    }
  }
}
```

**`world_manifest.json`**: recorre `res://scenes/`, instancia cada escena y busca los nodos `ContentAnchor` y `ContentZone`. Calcula la posición global de cada uno (agregando la escena al árbol o acumulando transforms, incluidas las sub-escenas).

```json
{
  "commit": "abc1234",
  "anchors": {
    "anchor.valle.molino": {
      "scene": "res://scenes/valle.tscn",
      "node_path": "Molino/Anchor",
      "position": [12.4, 3.1, -40.2],
      "zone": "zone.valle",
      "kind": "poi"
    }
  },
  "zones": {
    "zone.valle": { "scene": "res://scenes/valle.tscn", "aabb": [[0, 0, 0], [120, 30, 90]] }
  }
}
```

Si algún recurso o escena no carga (referencia rota, script con errores), el export termina con código distinto de cero.

### 7.3 Render del mapa

- `--headless` no tiene renderer, así que el render cenital (cámara ortogonal → PNG) se genera en una máquina con GPU con `tools/render_map.gd`.
- Se regenera solo cuando cambia el terreno, que es predeterminado, así que debería pasar pocas veces.
- Junto al PNG se guarda `map_meta.json` con los límites del mundo y la proyección, para que la web convierta coordenadas 3D en píxeles.

---

## 8. Build y CI

Se ejecuta en cada PR (GitHub Actions). Godot headless corre en la CI con el binario oficial o una imagen de Docker.

| # | Paso | Resultado | Bloquea el merge |
|---|---|---|---|
| 1 | Export con Godot headless (7.2) | `content.json`, `world_manifest.json` | sí, si falla |
| 2 | Validar IDs y campos (formato, NFC, unicidad, obligatorios) | errores por entidad | sí |
| 3 | Integridad referencial | lista de referencias rotas | sí |
| 4 | Índices inversos | `index.json` | — |
| 5 | Alcanzabilidad de quests | reporte | sí (errores) / no (warnings) |
| 6 | Build de la doc | el build termina bien (sin deploy de preview por ahora, ver D6) | sí, si falla |

El validador (pasos 2 a 5) es un programa de Node/TypeScript en `tools/validate/` que lee solo el JSON del paso 1.

### Integridad referencial (paso 3)

- Todo ID referenciado existe: `giver`, `anchor`, `home`, `dialogue`, ítems de `requires_items`/`give`/`take`, etc.
- Todo anchor referenciado en el contenido existe en `world_manifest.json`.
- No hay IDs duplicados entre recursos ni entre escenas.

### Índices inversos (paso 4)

Para cada entidad se calcula:
- quién la referencia (quests, NPCs, escenarios),
- dónde aparece en el mundo,
- qué issues la mencionan (si los issues se traen en el build).

Todo esto va a `index.json`, que alimenta los backlinks de la doc.

### Alcanzabilidad (paso 5)

Se simula desde el estado inicial del juego. Partiendo de flags e inventario vacíos (o de un escenario dado), se recorren en anchura los pasos cuyos requisitos se cumplen y se aplican sus efectos.

- **Error:**
  - paso inalcanzable,
  - ítem requerido que nunca se entrega,
  - deadlock (un `take` que consume algo que otro paso pendiente necesita y no se puede volver a conseguir).
- **Warning:**
  - ítem entregado que nunca se usa,
  - flag seteado que nadie lee.
- El mismo motor responde "¿en qué ruta de lo posible está este escenario?" partiendo del estado de un escenario dado.

---

## 9. DevLink

### 9.1 Runtime en el juego

- Autoload `DevLink`, activo solo si `OS.is_debug_build()`. En release queda inerte (`set_process(false)`) en lugar de liberarse, para que las llamadas `DevLink.emit_event(...)` desde el resto del juego no fallen.
- Godot no trae un HTTPServer. Se usa `TCPServer` + `WebSocketPeer.accept_stream()`, ligado a `127.0.0.1`.
- Es bidireccional: el juego también emite eventos hacia la web (`emit_event`).

La implementación está en `scripts/devlink/devlink.gd` (el protocolo y el uso, en [DEVLINK.md](DEVLINK.md)). En resumen:

- Servidor con `TCPServer` + `WebSocketPeer.accept_stream()` en `127.0.0.1:8765` (configurable con `-- --devlink-port=<n>`). Si el puerto está ocupado, avisa con un warning y queda inactivo.
- Al conectar un cliente le manda `hello` con `commit`, `dirty` y `version`.
- `emit_event(event, data)` manda un evento a todos los clientes conectados.
- Los comandos se despachan con un `match`; un comando desconocido responde `error`.
- No hace nada si no es un build de debug o si corre una herramienta (`--script`), para no ocupar el puerto durante el export.
- Piezas que usa: `BuildInfo` (commit y versión; funciones estáticas leyendo `git`), el autoload `World` (anchors, zonas, `teleport_to`) y `GameState.snapshot()`. `Scenarios` es de la fase 6.

### 9.2 Protocolo

Los mensajes son JSON. Cada comando puede llevar un campo `req` para correlacionar la respuesta.

**Web → juego**

| Comando | Payload | Efecto |
|---|---|---|
| `ping` | — | Responde `pong`. |
| `goto` | `id` (anchor, zona, NPC o quest) | Teletransporta al jugador. Responde `teleported`. |
| `scenario` | `id` (autorado) o `state` (capturado) | Aplica el estado del escenario (incluye posición). |
| `inspect` | — | Responde `state` con flags, inventario, quests y `player` (posición, zona, anchor cercano). |

**Juego → web**

| Evento | Payload | Cuándo |
|---|---|---|
| `hello` | `commit`, `dirty`, `version` | Al conectar. |
| `zone_entered` | `id` | El jugador entra a una `ContentZone`. |
| `teleported` | `id`, `position` | Respuesta a `goto`. |
| `state` | `flags`, `inventory`, `quests`, `player` | Respuesta a `inspect`. |
| `pong` | — | Respuesta a `ping`. |
| `error` | `msg` | Comando inválido, ID inexistente o sin ubicación. |

**Handshake de versión:** el build inyecta el hash del commit en el juego. Si no coincide con el de la doc, la web muestra un aviso, porque la doc y el juego están desfasados.

### 9.3 Juego cerrado: esquema de URL

- Esquema propio registrado en el sistema operativo: `solaris://goto/anchor.valle.molino`, `solaris://scenario/scenario.molino_paso3`.
- El esquema apunta a un launcher que funciona así:
  - si el puerto de DevLink responde → reenvía el comando por WebSocket;
  - si no → lanza el juego con `-- --goto=<id>` o `-- --scenario=<id>`, que se leen con `OS.get_cmdline_user_args()`.
- El registro depende del sistema operativo: registro en Windows, `Info.plist` en macOS, `.desktop` con `x-scheme-handler` en Linux.

### 9.4 Abrir en el editor

- `EditorPlugin` con su propio `TCPServer`, en otro puerto. Solo responde mientras el editor está abierto con el proyecto.
- Comandos:
  - `open_resource` (`id`): abre el `.tres` de la entidad en el Inspector, con `EditorInterface.edit_resource()` y `select_file()` para resaltarlo en el panel de archivos.
  - `open_scene` y `select_node` (`id` de anchor o zona): abren la escena y seleccionan el nodo, con `EditorInterface.open_scene_from_path()` y la selección del editor.
- En la doc aparece como el botón "abrir en editor", junto a "ir in-game". Es la vía para editar contenido: la web no modifica nada, lleva al editor.
- Alternativa sin editor abierto: un link "ver fuente" al archivo en GitHub (`https://github.com/comomaraleja/Solaris/blob/<commit>/<file>`), usando el campo `file` de `content.json`.

### 9.5 Navegador y seguridad

- Algunos navegadores (Chrome, por ejemplo) piden permiso de acceso a la red local cuando una página pública habla con `localhost`. Opciones: aceptarlo una vez, o correr la doc en local durante el desarrollo.
- Solo `127.0.0.1`, solo builds de debug. Cualquier página abierta en el navegador puede intentar conectarse a ese puerto, por eso el conjunto de comandos es acotado y no destructivo; si hiciera falta, se agrega un token compartido en el primer mensaje.
- Los comandos desconocidos responden `error` y los IDs se validan contra los registros `Content` y `World`.

---

## 10. Doc web (`docs-site/`)

### 10.1 Stack

- **Next.js + shadcn/ui**, con export estático (`output: 'export'`): la misma salida se sirve en localhost y se empaqueta en **Electron** (protocolo `app://`). Ver [docs-site/README.md](../docs-site/README.md).
- Grafos con React Flow o d3.
- Modelos con three.js o `<model-viewer>` leyendo los `.glb`/`.gltf` del repo (el export informa la ruta del campo `model`).
- Datos de entrada: `build/content.json`, `build/index.json`, `build/world_manifest.json` y `build/map/`.
- Cliente de DevLink: un hook de React que mantiene el WebSocket a `ws://127.0.0.1:8765`, correlaciona `req` y expone el estado de conexión.

### 10.2 Vistas

| Ruta | Contenido |
|---|---|
| Buscador global (command palette) | Búsqueda por ID o nombre, para todas las entidades. |
| `/entity/?id=<id>` | Página de entidad (id por query string, no por ruta: el export estático no genera rutas de ids que cambian): datos, backlinks, ubicación en el mapa, issues abiertos, modelo 3D, botones de DevLink ("ir in-game", "abrir en editor") y "ver fuente" en GitHub. |
| `/map/?focus=<id>` | Mapa con pins de anchors, zonas e issues. Click en un pin → entidad o "ir in-game". |
| `/quests/<id>` | Grafo de pasos con requisitos y efectos. Cada paso tiene "probar este paso" (carga un escenario). |
| `/scenarios/<id>` | Estado del escenario y botón para cargarlo en el juego. |
| `/health` | Reporte de la CI: referencias rotas, warnings de alcanzabilidad. |

### 10.3 Integración con issues

- **Convención de labels:** `npc:herrera`, `zone:valle`, `quest:restaurar_molino`, `anchor:valle.molino`. Corresponden de forma mecánica a los IDs.
- **Alternativa:** menciones en el cuerpo del issue, por ejemplo `[quest.restaurar_molino]`.
- Los issues se traen por la API de GitHub en el build o mediante un proxy con token. Desde el cliente sin autenticar, el límite de requests es muy bajo.
- Los issues aparecen en la página de cada entidad y como pins en el mapa (usando el anchor del label).

---

## 11. Escenarios, reporte de bugs y roles

### 11.1 Escenarios

Un escenario es un snapshot de estado: posición, flags, inventario y progreso de quests.

- **Autorados:** `ScenarioData` (`.tres`) en `content/scenarios/`.

```gdscript
class_name ScenarioData extends ContentEntity

@export var anchor: StringName
@export var flags: Array[StringName] = []
@export var inventory: Array[ItemStack] = []
@export var quests: Dictionary = {}   # id de quest → último paso completado
```

- **Capturados:** JSON con la misma forma que la respuesta de `inspect`. No se guardan como recurso: viajan en el cuerpo de un issue y se aplican con el comando `scenario` (campo `state`).

Usos:

1. **Doc:** botón "probar este paso" en el grafo de quests y en `/scenarios/<id>`.
2. **Tests:** gdUnit4 o GUT (ver **D7**) corren headless. Cargan un escenario, simulan acciones y verifican el avance de la quest.
3. **Bugs:** captura del estado actual (11.2).

### 11.2 Reporte de bug desde el juego

1. Una tecla de debug (por ejemplo `F8`) serializa el estado actual como escenario capturado.
2. Se calcula el anchor más cercano y la zona actual.
3. Se arma una URL `https://github.com/comomaraleja/Solaris/issues/new?title=…&body=…&labels=…`, con el escenario en el cuerpo y labels `zone:` y `anchor:`.
4. Se abre con `OS.shell_open()`.
5. Si el escenario no entra en la URL (que tiene un límite de largo), se copia al portapapeles con `DisplayServer.clipboard_set()` y el cuerpo indica pegarlo.

Quien toma el issue hace click en la doc y aparece en el juego en el mismo lugar y con el mismo estado que quien lo reportó.

### 11.3 Overlay de debug

Con una tecla se muestran los IDs como `Label3D` sobre cada `ContentAnchor` y el ID de la zona actual en pantalla. Sirve para reportar y para conversar sobre el mapa.

### 11.4 Roles y flujos

| Rol | Toca | Cómo |
|---|---|---|
| Programación | `scripts/`, `tools/`, autoloads | Godot + editor de código |
| Diseño de niveles | `scenes/`, anchors, zonas | Editor de Godot |
| Narrativa / quests | `content/quests`, `content/npcs`, `content/dialogue` | Inspector de Godot (`.tres`) y archivos `.dialogue` |
| Arte 3D | modelos, campo `model` de los ítems | Blender → `.glb` |
| QA / análisis | issues, escenarios | Doc web + DevLink + reporte desde el juego |
| Gestión | issues, labels, esta spec | GitHub + doc web |

**Flujos de referencia**

- **Agregar un NPC:**
  1. Crear el `NpcData` en `content/npcs/` (clic derecho → Nuevo recurso).
  2. Colocar su `ContentAnchor` en la escena.
  3. Abrir el PR: la CI valida y construye la doc.
  4. Revisar la ficha `/entity/?id=npc.<slug>` en la doc local (`npm run dev`).
- **Reportar un bug:** `F8` en el juego → issue prellenado → quien lo toma hace click en "cargar escenario".
- **Revisar una quest:** abrir `/quests/<id>`, mirar el reporte de alcanzabilidad y probar cada paso con DevLink.

---

## 12. Plan por fases

### Fase 0 — Acuerdos

- [ ] Convención de IDs aprobada por el equipo (sección 4)
- [ ] D7 decidida (pospuesta: falta un sondeo; D2, D6 y D8 ya están decididas, ver sección 14)
- [x] Estructura del repo creada, con `.gdignore` donde corresponde
- [x] Esta spec en `docs/` del repo

**Hecho cuando:** el repo tiene la estructura y nadie tiene dudas sobre cómo nombrar algo.

### Fase 1 — Contenido

- [x] Clases `Resource`: `ContentEntity`, `ItemData`, `NpcData`, `QuestData`, `QuestStep`, `ItemStack`, `ZoneData`, `ScenarioData`
- [x] Autoload `Content` con registro por ID
- [x] Contenido de ejemplo: 1 NPC, 3 ítems, 1 quest de 2 pasos, 2 zonas

**Hecho cuando:** se edita un `.tres` en el Inspector y el dato se usa en el juego.

### Fase 2 — Espacio y export

- [x] `ContentAnchor` y `ContentZone`
- [x] Anchors de ejemplo colocados en al menos una escena
- [x] `tools/export.gd` → `content.json` y `world_manifest.json`
- [ ] Export corriendo en CI (paso 1)
- [ ] Primer render del mapa + `map_meta.json`

**Hecho cuando:** la CI produce un manifest con todos los anchors y sus posiciones, y un `content.json` con todas las entidades.

### Fase 3 — Validación e índices

- [ ] Validación de IDs y campos (paso 2)
- [ ] Integridad referencial (paso 3)
- [ ] Índices inversos → `index.json` (paso 4)
- [ ] Alcanzabilidad con errores y warnings (paso 5)
- [ ] Reporte visible en el PR

**Hecho cuando:** romper una referencia o hacer una quest inalcanzable bloquea el merge con un mensaje claro.

### Fase 4 — Doc web mínima

- [x] Proyecto `docs-site/` (Next + shadcn)
- [x] Buscador global (insensible a tildes)
- [x] Página de entidad con datos y backlinks
- [x] Mapa con pins de anchors
- [ ] Issues por label en entidad y mapa
- Deploy de preview por PR: descartado por ahora (D6; la doc es una dev tool self-hosted en modo dev)

**Hecho cuando:** se busca cualquier entidad y se ve qué es, quién la referencia, dónde está y qué issues tiene.

### Fase 5 — DevLink

- [x] Autoload `DevLink` (solo debug) con `emit_event`
- [x] Comandos `ping`, `goto`, `inspect`
- [x] Eventos `hello`, `zone_entered`
- [ ] Handshake de versión con aviso de desfase (el juego ya manda `commit` en `hello`; falta el aviso en la web)
- [x] Hook de React para el cliente WebSocket + botones "ir in-game" en la doc
- [x] Overlay de debug con IDs
- [ ] Esquema de URL + launcher (al menos en el SO principal del equipo)
- [ ] `EditorPlugin` "abrir en editor" (`open_resource`, `open_scene`, `select_node`) y link "ver fuente" a GitHub

**Hecho cuando:** un click en un pin del mapa lleva al juego abierto a ese lugar.

### Fase 6 — Escenarios

- [ ] Autoload `Scenarios` (`apply`, `capture`)
- [ ] Comando `scenario` en DevLink
- [ ] "Probar este paso" en el grafo de quests
- [ ] Tests headless que cargan escenarios (D7)
- [ ] Reporte de bug con `F8` → issue prellenado

**Hecho cuando:** un bug reportado desde el juego se reproduce con un click desde el issue.

### Fase 7 — Extras

- [ ] Grafo de quests interactivo con estado en vivo (vía `state`)
- [ ] Visor 3D de modelos en la página de entidad
- [ ] Vista de diálogos parseados
- [ ] Alcanzabilidad "desde este escenario" en la doc

---

## 13. Decisiones abiertas

| ID | Pregunta | Opciones | Depende de / afecta |
|---|---|---|---|
| D7 | Framework de tests | gdUnit4 · GUT. **Pospuesta:** hace falta un sondeo previo; se resuelve en otra tarea | Fase 6 |

---

## 14. Registro de decisiones

| Fecha | ID | Decisión | Motivo |
|---|---|---|---|
| 2026-11-19 | — | Git como fuente de verdad; datos y espacio dentro del proyecto de Godot, unidos por IDs | Ver secciones 2 y 3 |
| 2026-11-20 | — | Contenido como `Resource` (`.tres`) en vez de YAML con schema | Es lo nativo de Godot: la clase es el schema, hay Inspector y referencias por UID, y el proyecto es la única fuente sin parser ni importer externos |
| 2026-11-20 | — | El export de contenido y mundo lo hace Godot headless a JSON; el resto de la cadena lee ese JSON | Godot es el único que entiende sus formatos |
| 2026-11-20 | D4 | Doc con Next.js + shadcn/ui | Elegido por el equipo |
| 2026-11-20 | D5 | Juego en GDScript | Es lo que usa el proyecto |
| 2026-11-20 | — | Slugs de ID con minúsculas Unicode (tildes, `ñ`) en NFC | El universo del juego está en español |
| 2026-11-20 | D3 | La web no edita contenido; enlaza al editor de Godot y a GitHub | Editar exigiría generar `.tres` desde la web; el Inspector ya cubre esa función |
| 2026-11-20 | — | El juego aloja el server WebSocket (DevLink) y la web se conecta como cliente | Un solo canal bidireccional, sin infraestructura extra |
| 2026-12-13 | — | `ContentZone` y `ContentAnchor` no usan autoloads: las zonas emiten señales y `World` se engancha; los anchors se encuentran por grupo | `tools/export.gd` carga esas clases antes de que existan los autoloads; además desacopla los nodos del registro |
| 2026-12-13 | — | `goto` acepta también `npc.*` y `quest.*` (resuelve por `home` / anchor del primer paso) | La doc puede llevar al juego desde la página de cualquier entidad con ubicación |
| 2026-12-13 | — | El avance de las quests vive en `GameState` (último paso completado por quest), no en los nodos | Es lo que permite `inspect` y, más adelante, capturar y aplicar escenarios |
| 2026-12-14 | D2 | Narrativa con Dialogue Manager (archivos `.dialogue`) | Texto plano que encaja con GDScript y que la doc puede parsear |
| 2026-12-14 | D6 | La doc es una dev tool self-hosted, solo en modo dev (localhost o Electron); sin hosting ni previews por PR | Es una herramienta interna; si crece, se revisita |
| 2026-12-14 | D8 | Los modelos viven en `assets/models/`; los placeholders se movieron a `assets/models/placeholders/` | Un lugar para los modelos definitivos, sin mezclarlos con los provisorios |
| 2026-12-14 | — | La web es un export estático de Next, con las entidades por query string (`/entity/?id=`), empaquetada con Electron sirviendo `out/` por `app://` | Una sola salida sirve en localhost y en escritorio; no hace falta servidor Node ni rutas generadas por id |
| 2026-12-14 | — | `inspect` y los `state` empujados incluyen `quest_status` con el paso actual y su `description` | La UI de debug muestra qué toca hacer sin recalcular las reglas de las quests en la web |
| 2026-12-13 | — | El export solo recorre las escenas raíz (las que ninguna otra instancia) | Evita duplicar los anchors de las sub-escenas y da su posición real en el mundo |

---

## 15. Glosario

- **Anchor (`ContentAnchor`):** nodo `Marker3D` con un ID; marca un lugar del mundo.
- **Zona (`ContentZone`):** `Area3D` con un ID; región del mundo que emite eventos al entrar.
- **Escenario:** snapshot de estado del juego (posición, flags, inventario, quests); autorado como `ScenarioData` o capturado como JSON.
- **Content (autoload):** registro en runtime de todas las entidades de `content/`, por ID.
- **Export:** paso de Godot headless que genera `content.json` y `world_manifest.json`.
- **Manifest del mundo:** `world_manifest.json`, generado desde las escenas.
- **Índice:** `index.json`, con referencias inversas entre entidades.
- **DevLink:** canal WebSocket local entre la doc y el juego (o el editor), solo en debug.
- **Codex (doc web):** la documentación web del universo del juego, `docs-site/`. Nombre de la app: "Solaris Codex".
