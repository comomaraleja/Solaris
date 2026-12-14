# DevLink y export: guía de uso

> Cómo funciona el canal entre el juego y la doc web, cómo probarlo hoy (sin web) y qué contrato tiene que respetar la web cuando exista.
> El diseño y el porqué están en [SPEC-arquitectura-contenido.md](SPEC-arquitectura-contenido.md) (secciones 7 y 9); este documento describe **lo que está implementado**.

## Qué es

- **DevLink**: el juego, corriendo en modo debug, abre un servidor WebSocket en `ws://127.0.0.1:8765`. Un cliente (la web, o `tools/devlink_cli.mjs`) manda comandos (`goto`, `inspect`...) y el juego emite eventos (`hello`, `zone_entered`...).
- **Export**: `tools/export.gd` corre Godot headless y escribe `build/content.json` y `build/world_manifest.json`. Es lo que va a leer la web (y el validador) para saber qué entidades y lugares existen.
- Los dos se unen por **id**: el mismo `anchor.bosque.maga` está en la escena, en `world_manifest.json` y en el comando `goto`.

```
 Proyecto Godot ──export──▶ build/*.json ──▶ web (qué existe, dónde está)
        │                                         │
        └──── juego en debug ◀── WebSocket ───────┘   (ir a un lugar, ver el estado)
```

## La web

El Codex (la doc web) vive en [`docs-site/`](../docs-site/README.md) (Next + shadcn, empaquetable con Electron). Usa este mismo protocolo desde `docs-site/lib/devlink.ts`: conecta sola, reconecta si el juego se cierra y compara el `commit` del `hello` con el de los datos exportados.

## Probarlo en 2 minutos

Requisitos: Godot 4.7, Node 22+ (para el cliente CLI).

1. Abrí el proyecto en Godot y jugá con **F5** (o `godot --path .`). En la consola de salida tiene que aparecer `DevLink: escuchando en ws://127.0.0.1:8765`.
2. Desde otra terminal, en la raíz del proyecto:

   ```bash
   node tools/devlink_cli.mjs ping
   node tools/devlink_cli.mjs inspect                    # estado: flags, inventario, quests, posición, zona
   node tools/devlink_cli.mjs goto anchor.casa.mesa      # teletransporta al jugador
   node tools/devlink_cli.mjs goto zone.casa
   node tools/devlink_cli.mjs goto npc.maga              # usa el `home` del NPC
   node tools/devlink_cli.mjs goto quest.ingredientes_hechizo
   node tools/devlink_cli.mjs watch                      # imprime eventos (zone_entered...) hasta Ctrl+C
   ```

3. Dentro del juego, **F3** muestra el overlay de debug: el id de cada anchor flotando en el mundo y, en la esquina, la zona actual, el anchor más cercano y la posición.

El CLI termina con código 1 si el juego responde `error` o no está abierto.

### Argumentos de línea de comandos

Los que van después de `--` los lee el juego (`OS.get_cmdline_user_args()`):

| Argumento | Efecto |
|---|---|
| `--goto=<id>` | Arranca el juego ya posicionado en ese anchor/zona/NPC/quest. Es lo que usará el launcher `solaris://` cuando exista. |
| `--devlink-port=<n>` | Usa otro puerto (por defecto 8765). El CLI lo lee de la variable `DEVLINK_PORT`. |

```bash
godot --path . -- --goto=anchor.casa.mesa
```

## Protocolo

Mensajes JSON de una línea. Cada comando puede llevar un `req` (número o string); la respuesta lo devuelve igual, para correlacionar. Los eventos que el juego emite por su cuenta llevan `req: null`.

Forma de todo mensaje del juego: `{"event": "...", "req": ..., "data": {...}}`.
Forma de todo comando de la web: `{"cmd": "...", "req": ..., ...campos}`.

### Web → juego

| Comando | Campos | Respuesta |
|---|---|---|
| `ping` | — | `pong` |
| `goto` | `id` | `teleported` (`id`, `position`) o `error` |
| `inspect` | — | `state` |
| `scenario` | — | `error` (todavía no implementado, fase 6) |
| *(otro)* | — | `error` ("comando desconocido") |

`goto` acepta cualquiera de estos ids:

| Id | Adónde lleva |
|---|---|
| `anchor.*` | A ese anchor. |
| `zone.*` | A su anchor `zone_center` si tiene; si no, al centro de la base de la zona. |
| `npc.*` | Al anchor de su campo `home`. |
| `quest.*` | Al anchor de su primer paso que tenga uno; si no, a su zona. |
| `item.*` y otros | `error`: no tienen ubicación (los pickups todavía no tienen id propio). |

### Juego → web

| Evento | `data` | Cuándo |
|---|---|---|
| `hello` | `commit`, `dirty`, `version` | Al conectar. Si `commit` no coincide con el de `content.json`, la doc y el juego están desfasados. `dirty: true` = el juego corre con cambios sin commitear. |
| `zone_entered` | `id` | El jugador entra a una `ContentZone`. |
| `zone_exited` | `id` | El jugador sale de una `ContentZone`. |
| `teleported` | `id`, `position` | Respuesta a `goto`. |
| `state` | ver abajo | Respuesta a `inspect`. También lo manda el juego solo (con `req: null`) cuando cambia el inventario, un flag o el paso de una quest. |
| `pong` | — | Respuesta a `ping`. |
| `error` | `msg` | Comando inválido, id desconocido o sin ubicación. |

Respuesta de `inspect`:

```json
{
  "event": "state", "req": 1,
  "data": {
    "flags": ["hechizo_conocido"],
    "inventory": { "item.hongo": 2 },
    "quests": { "quest.ingredientes_hechizo": "hablar_maga" },
    "player": { "position": [0, 0.04, -20.75], "zone": "zone.casa", "anchor": "anchor.casa.mesa" },
    "quest_status": {
      "quest.ingredientes_hechizo": {
        "status": "in_progress", "done_steps": 1, "total_steps": 2,
        "current": { "step_id": "entregar_ingredientes", "description": "Juntar el libro, 2 hongos y 2 pepitas…", "anchor": "anchor.bosque.maga" }
      }
    }
  }
}
```

`quest_status` tiene una entrada por cada quest del contenido (no solo las empezadas). `status` es `not_started`, `in_progress` o `done`; `current` es el paso que toca hacer ahora (con la `description` del `QuestStep`) o `null` si la quest está completa. Las zonas se actualizan con la física, no al instante: tras un `goto`, el evento `zone_entered` llega uno o dos frames después.

`flags`, `inventory` y `quests` tienen la forma de un escenario (spec 11.1); `player` y `quest_status` son información extra para la UI (`zone` es `""` si no está en ninguna).

### Seguridad

- Solo escucha en `127.0.0.1` y solo en builds de debug (en release el autoload queda inerte y no abre el puerto). Tampoco abre el puerto cuando corre una herramienta (`--script tools/...`).
- Cualquier página abierta en el navegador puede intentar conectarse a ese puerto, por eso los comandos son pocos y no destructivos (mover al jugador, leer estado). Si se agregan comandos que cambien el estado del juego, sumar un token compartido en el primer mensaje (spec 9.5).
- Chrome puede pedir permiso de "acceso a la red local" la primera vez que una página pública habla con `localhost`.

## Export

```bash
godot --headless --path . --script tools/export.gd
```

- En un checkout limpio (por ejemplo en CI) correr antes `godot --headless --path . --import`, que genera `.godot/`.
- Escribe `build/content.json` y `build/world_manifest.json` (ordenados por clave, para que los diffs sean estables). `build/` está en el `.gitignore`.
- Termina con **código 1** si un recurso o escena no carga, si hay ids repetidos o si falta un id en un anchor/zona. Imprime los motivos con el prefijo `export:`.

**`content.json`**: `{ commit, entities: { "<id>": {...} }, dialogues: { "dialogue.<slug>": { file, text } } }`. Cada entidad trae `type` (el prefijo del id), `file` (ruta `res://`) y todos sus campos `@export`. Las referencias a otras entidades se escriben como id; los modelos (`PackedScene`), como ruta; los sub-recursos (`ItemStack`, `QuestStep`), como objetos anidados.

**`world_manifest.json`**: `{ commit, anchors, zones }`.

- `anchors["<id>"]`: `scene`, `node_path`, `position` `[x, y, z]` (global), `kind`, `zone` (id de la zona más chica que lo contiene, o `""`).
- `zones["<id>"]`: `scene`, `node_path`, `aabb` `[[x, y, z] mínimo, [ancho, alto, largo]]`.
- Solo se recorren las escenas **raíz** (las que ninguna otra instancia). Los anchors de una sub-escena (la casa dentro de `main.tscn`) aparecen una vez, con su posición real en el mundo y `scene` apuntando a la escena raíz.

## Anchors y zonas: cómo agregar uno

1. En la escena, agregá un nodo `ContentAnchor` (es un `Marker3D`; está en el diálogo "Crear nodo"). Completá `id` (`anchor.<zona>.<slug>`) y `kind` (`poi`, `spawn`, `quest_marker` o `zone_center`).
2. Para una zona: nodo `ContentZone` (un `Area3D`) con un `CollisionShape3D` hijo de forma **BoxShape3D**, y su `id` (`zone.<slug>`). Tiene que existir el `ZoneData` correspondiente en `content/zones/`.
3. Ubicá la **base** de la caja a la altura del piso: a donde lleva `goto zone.*` (si no hay un anchor `zone_center`) es el centro de la base.
4. Corré el export y revisá que aparezca en `world_manifest.json`.

Reglas: los ids son únicos en todo el proyecto. Si una escena con un anchor se instancia más de una vez, cambiá el `id` en cada instancia (si no, el export falla por duplicado).

## Qué falta

| Pendiente | Dónde está planeado |
|---|---|
| Comando `scenario` y autoload `Scenarios` (aplicar/capturar estados) | Spec fase 6 |
| Ids estables para pickups (hace falta para restaurar qué se recogió) | Migración, sección 3 |
| F8: reporte de bug con el estado capturado | Spec 11.2 |
| Esquema `solaris://` y launcher (`--goto` ya existe) | Spec 9.3 |
| `EditorPlugin` "abrir en editor" | Spec 9.4 |
| Vistas restantes de la web (grafo de quests, `/health`, escenarios) | Spec 10.2 (ver [docs-site/README.md](../docs-site/README.md)) |
| Validador (`tools/validate/`) y CI | Spec sección 8 |
| Render del mapa (`tools/render_map.gd`) | Spec 7.3 |

## Problemas comunes

| Síntoma | Causa |
|---|---|
| `DevLink: no pude abrir 127.0.0.1:8765 (Already in use)` | Hay otro juego (o el editor corriendo el juego) usando el puerto. Cerralo o usá `--devlink-port`. |
| El CLI dice "no pude conectar" | El juego no está abierto, o es un build de release. |
| `goto` responde "no sé dónde queda" | El id no existe, o es un tipo sin ubicación (`item.*`). Revisá `world_manifest.json`. |
| `hello` trae `commit: "unknown"` | No hay `git` en el PATH del juego, o es un build exportado. |
| `Identifier not found: <Autoload>` al correr un script con `--script` | Los autoloads recién existen desde `_initialize()`; en `_init()` todavía no. Además, un script cargado por `--script` no puede nombrar un autoload si se compila antes: accedé con `root.get_node("Nombre")`. |
| Cambié un `.tres`/escena y el export no lo refleja | El export lee el disco: guardá en el editor y volvé a correrlo. |
