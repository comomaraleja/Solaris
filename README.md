# Solaris

Juego 3D en tercera persona hecho con **Godot 4.7** y **GDScript**.

Por ahora es un prototipo: un mundo de prueba con un personaje que se mueve, un sistema de interacción genérico y una misión de recolección (un NPC te pide ítems repartidos por el mapa y dentro de una casa).

## Cómo abrir el proyecto

1. Instalá **Godot 4.7** (cualquier 4.7.x; versión estándar, no la .NET): https://godotengine.org/download
2. Cloná el repo:
   ```bash
   git clone https://github.com/comomaraleja/Solaris.git
   ```
3. Abrí Godot, elegí **Importar** y seleccioná el archivo `project.godot` de la carpeta clonada.
4. La primera vez Godot importa todos los assets; puede tardar un rato.
5. Apretá **F5** para jugar (corre la escena principal, `scenes/main.tscn`).

## Controles

| Acción | Tecla |
|---|---|
| Moverse | WASD o flechas |
| Saltar | Espacio |
| Mover la cámara | Mouse |
| Interactuar | E |
| Soltar el mouse | Esc (un clic lo vuelve a capturar) |
| Overlay de debug (ids de anchors, zona actual) | F3 (solo en debug) |

## Estructura

```
scenes/
  main.tscn             Escena principal (el mundo)
  player.tscn           Jugador: cuerpo, modelo, cámara e Interactor
  house.tscn            Casa con puerta, mesa y el libro
  interactables/        Objetos con los que se interactúa (NPC, puerta, cubo de prueba)
    pickups/            Ítems que se pueden agarrar
  props/                Árboles y rocas con colisión
  ui/hud.tscn           Interfaz: inventario, aviso "Presioná E" y diálogos
content/                Ítems, NPCs, quests y zonas (Resources .tres)
scripts/
  content/              Clases de contenido (ItemData, QuestData...) y el autoload Content
  world/                ContentAnchor, ContentZone y el autoload World (dónde está cada cosa)
  devlink/              Canal con la doc web (solo debug): DevLink, overlay F3, BuildInfo
  player.gd             Movimiento, cámara y animaciones del jugador
  game_state.gd         Estado global (autoload): inventario, flags y progreso de quests
  kaykit_animations.gd  Carga las animaciones del pack KayKit en un personaje
  auto_collision.gd     Genera colisión a partir de los modelos
  camera_fade.gd        Desvanece los árboles cuando la cámara está cerca
  interaction/          Sistema de interacción y objetos interactuables
  ui/hud.gd             Lógica de la interfaz
tools/
  export.gd             Exporta contenido y mundo a build/*.json (para la doc)
  devlink_cli.mjs       Cliente de línea de comandos para probar DevLink
docs/                   Spec de arquitectura, estado de la migración y guía de DevLink
docs-site/              Doc web (Next + shadcn, empaquetable con Electron)
assets/models/           Modelos 3D; los provisorios están en placeholders/ (ver Créditos)
```

Los scripts tienen comentarios que explican cómo funcionan.

### Sistema de interacción

Para que cualquier objeto sea interactuable:

1. Agregale un nodo hijo **Interactable** (Area3D) con un `CollisionShape3D`: esa forma define qué tan cerca tiene que estar el jugador.
2. En el Inspector, completá **Prompt** (el texto que sigue a "Presioná E para ...").
3. En el script del objeto, conectá la señal:
   ```gdscript
   func _ready():
       $Interactable.interacted.connect(_on_interacted)

   func _on_interacted(by):
       print("¡Me usaron!")
   ```

El **Interactor** del jugador detecta el objeto más cercano, muestra el aviso y lo activa con E.

### Estado de la partida

`GameState` es un autoload accesible desde cualquier script. Guarda el inventario, los flags y el progreso de las quests. Los ítems se identifican por su id (`item.<slug>`):

```gdscript
GameState.add_item(&"item.hongo")       # suma 1
GameState.get_count(&"item.hongo")      # cuántos hay
GameState.has_item(&"item.hongo", 2)    # ¿hay al menos 2?
GameState.has_flag(&"hechizo_listo")    # flags que activan los pasos de las quests
GameState.advance_quest(quest)          # completa los pasos que se puedan (devuelve cuáles)
GameState.snapshot()                    # todo lo anterior como Dictionary, para DevLink
```

El avance de una quest vive acá y no en los nodos (por ejemplo, el NPC no recuerda nada): así se puede capturar y restaurar.

### Contenido

Los ítems, personajes, quests y zonas son archivos `.tres` en `content/`, editables en el Inspector de Godot. El autoload `Content` los carga al arrancar: `Content.get_entity(&"item.hongo")`. La arquitectura completa está en [docs/SPEC-arquitectura-contenido.md](docs/SPEC-arquitectura-contenido.md) y lo que falta para llegar a ella, en [docs/MIGRACION-estado-actual.md](docs/MIGRACION-estado-actual.md).

Los textos de los personajes están en `content/dialogue/<slug>.dialogue` (addon **Dialogue Manager**, archivos de texto plano; hay un editor en la pestaña "Dialogue" de Godot). El id sale del nombre del archivo (`maga.dialogue` es `dialogue.maga`) y el `NpcData` lo referencia en su campo `dialogue`. Ver `content/dialogue/maga.dialogue` como ejemplo: el diálogo elige el texto según variables que le pasa el script del NPC.

Para agregar un tipo de ítem nuevo:

1. En `content/items/`, clic derecho > **Nuevo recurso** > `ItemData`, y completá `id` (`item.<slug>`), nombre y frase para el aviso ("el libro", "un hongo").
2. Duplicá una escena de `scenes/interactables/pickups/`, cambiá el modelo y asignale el ítem en el Inspector.

### Mundo: anchors y zonas

Para que la doc y las herramientas puedan hablar de un lugar, se marca con un id:

- **`ContentAnchor`** (nodo `Marker3D`): un punto del mapa, con `id` (`anchor.<zona>.<slug>`) y `kind`. Se coloca en el editor.
- **`ContentZone`** (nodo `Area3D` con un `BoxShape3D`): una región, con `id` (`zone.<slug>`). Al entrar el jugador se emite `World.zone_entered`.

`World` (autoload) los registra solos: `World.teleport_to(&"anchor.casa.mesa")`, `World.current_zone`. Cómo agregarlos está en [docs/DEVLINK.md](docs/DEVLINK.md#anchors-y-zonas-cómo-agregar-uno).

### Debug y doc web (DevLink)

En modo debug (F5 desde el editor) el juego abre un servidor WebSocket en `127.0.0.1:8765` para que una página web, o la terminal, pueda leer el estado y llevar al jugador a un lugar:

```bash
node tools/devlink_cli.mjs goto anchor.casa.mesa     # teletransporta al jugador
node tools/devlink_cli.mjs inspect                   # inventario, flags, quests, zona
godot --headless --path . --script tools/export.gd   # genera build/content.json y world_manifest.json
```

La web es **Solaris Codex**, en `docs-site/` (Next + shadcn; corre en localhost o como app de Electron):

```bash
cd docs-site && npm install
npm run export && npm run dev      # http://localhost:3000, con el juego abierto en debug
```

El protocolo, el export y los problemas comunes están en [docs/DEVLINK.md](docs/DEVLINK.md); la web, en [docs-site/README.md](docs-site/README.md). En builds de release DevLink no hace nada.

## Trabajar en equipo

- **No subas la carpeta `.godot/`**: es caché local que Godot regenera solo (ya está en el `.gitignore`).
- **Sí subí los archivos `.import` y `.uid`**: Godot los necesita para que las referencias entre archivos no se rompan.
- Las escenas (`.tscn`) son texto, pero si dos personas editan la misma escena a la vez los conflictos son difíciles de resolver. Conviene avisar antes de tocar `main.tscn` o `player.tscn`.
- Antes de hacer pull, guardá y cerrá las escenas abiertas en el editor; después de hacer pull, volvé a abrirlas.

## Créditos

Todos los modelos de `assets/models/placeholders/` son **CC0** (dominio público):

- [KayKit Adventurers, Prototype Bits y Resource Bits](https://kaylousberg.com) — Kay Lousberg
- [Stylized Nature MegaKit](https://quaternius.com) — Quaternius

En el repo solo están los archivos que usa el juego (versiones glTF). Los packs completos, con FBX/OBJ, se descargan gratis desde los sitios de sus autores.
