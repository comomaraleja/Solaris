# Guía de contenido

> Recetas para agregar y probar cosas en el juego. Para entender por qué está armado así: [ARQUITECTURA.md](ARQUITECTURA.md). Para levantar el entorno: [README](../README.md).

Antes de empezar, leé la [convención de ids](ARQUITECTURA.md#convención-de-ids): todo lleva un id `<tipo>.<slug>`, que nunca cambia una vez mergeado.

## Agregar un ítem

1. En `content/items/`, clic derecho > **Nuevo recurso** > `ItemData`.
2. Completá `id` (`item.<slug>`), `display_name` y `pickup_phrase` ("el libro", "un hongo": el artículo depende del ítem).
3. Guardalo como `content/items/<slug>.tres` (mismo nombre que el slug).

Para que se pueda agarrar en el mundo: duplicá una escena de `scenes/interactables/pickups/`, cambiá el modelo y asignale el ítem en el Inspector.

## Agregar un NPC con su diálogo

1. `NpcData` en `content/npcs/`: `id` (`npc.<slug>`), nombre y `home` (el id de un anchor donde vive).
2. El texto va en `content/dialogue/<slug>.dialogue` (pestaña **Dialogue** de Godot). El id sale del nombre de archivo. Poné ese id en el campo `dialogue` del `NpcData`.
3. Tomá `content/dialogue/maga.dialogue` de ejemplo. Los diálogos eligen el texto según variables que le pasa el script del NPC (`all_delivered`, `first_visit`, `missing_text`).

El botón "Test dialogue" del editor no funciona con esas variables: probalo en el juego (ver [Probar con el Codex](#probar-con-el-codex-o-la-terminal)).

## Agregar una quest

1. `QuestData` en `content/quests/`: `id` (`quest.<slug>`), `giver` y `zone`.
2. Cada paso es un `QuestStep`: `step_id`, `description` (opcional, la ve la doc y el panel de debug), `anchor` (dónde pasa), y sus requisitos y efectos (`requires_flags`, `requires_items`, `set_flags`, `give`, `take`).
3. Ejemplo: `content/quests/ingredientes_hechizo.tres`.

## Agregar un anchor o una zona

1. **Anchor:** en la escena, agregá un nodo `ContentAnchor` (es un `Marker3D`). Completá `id` (`anchor.<zona>.<slug>`) y `kind` (`poi`, `spawn`, `quest_marker` o `zone_center`).
2. **Zona:** nodo `ContentZone` (un `Area3D`) con un `CollisionShape3D` hijo de forma **BoxShape3D**, y su `id` (`zone.<slug>`). Tiene que existir el `ZoneData` en `content/zones/`.
3. Poné la **base** de la caja a la altura del piso: `goto zone.*` lleva al centro de la base (salvo que haya un anchor `zone_center`).
4. Los ids son únicos en todo el proyecto. Si instanciás una escena con un anchor más de una vez, cambiá el `id` en cada instancia.
5. Exportá y chequeá que aparezca (siguiente sección).

## Hacer un objeto interactuable

1. Agregale un nodo hijo **Interactable** (`Area3D`) con un `CollisionShape3D`: esa forma define qué tan cerca tiene que estar el jugador.
2. En el Inspector completá **Prompt** (lo que sigue a "Presioná E para …").
3. En el script del objeto:
   ```gdscript
   func _ready():
       $Interactable.interacted.connect(_on_interacted)

   func _on_interacted(by):
       print("¡Me usaron!")
   ```

## Exportar y verificar tus datos

```bash
godot --headless --path . --script tools/export.gd
```

Escribe `build/content.json` y `build/world_manifest.json`. Si hay ids repetidos o algo no carga, termina con error y lo explica (prefijo `export:`). Después, en el Codex, `npm run export` (dentro de `docs-site/`) copia esos datos a la web. Guardá antes en el editor: el export lee del disco.

## Probar con el Codex o la terminal

Con el juego corriendo en debug (F5) y el [entorno levantado](../README.md#doc-web-y-debug-solaris-codex):

```bash
node tools/devlink_cli.mjs goto anchor.casa.mesa           # ir a un lugar
node tools/devlink_cli.mjs goto quest.ingredientes_hechizo # ir al primer paso de una quest
node tools/devlink_cli.mjs inspect                         # inventario, flags, quests, zona
```

En el Codex hacés lo mismo con los botones "Ir in-game". **F3** dentro del juego muestra los ids de los anchors y la zona actual. Si algo falla: [problemas comunes](DEVLINK.md#problemas-comunes).
