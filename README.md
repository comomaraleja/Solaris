# Solaris

Juego 3D en tercera persona hecho con **Godot 4.7** y **GDScript**. Por ahora es un prototipo: un mundo de prueba, un sistema de interacción genérico y una misión de recolección (una maga te pide ítems repartidos por el mapa y dentro de una casa).

El proyecto incluye **Solaris Codex**, una doc web que lee el contenido del juego (ítems, personajes, quests, mapa) y puede **llevar al juego abierto a cualquier lugar** con un click. Es la herramienta para revisar y probar lo que editás sin recorrer el mapa a pie.

## Poner el proyecto en marcha

1. Instalá **Godot 4.7** (cualquier 4.7.x, versión estándar, no la .NET): https://godotengine.org/download
2. Clonalo:
   ```bash
   git clone https://github.com/comomaraleja/Solaris.git
   ```
3. En Godot, **Importar** y elegí el `project.godot` de la carpeta clonada. La primera vez importa todos los assets; puede tardar.
4. **F5** para jugar.

### Controles

| Acción | Tecla |
|---|---|
| Moverse | WASD o flechas |
| Saltar | Espacio |
| Mover la cámara | Mouse |
| Interactuar | E |
| Soltar el mouse | Esc (un clic lo vuelve a capturar) |
| Overlay de debug (ids de anchors, zona actual) | F3 (solo en debug) |

## Doc web y debug (Solaris Codex)

Requisitos: **Node 22+**. Una vez:

```bash
cd docs-site && npm install
```

Cada vez que quieras usarlo:

1. Jugá con **F5** desde Godot (el juego tiene que correr en debug para que la doc pueda conectarse).
2. En otra terminal, desde `docs-site/`:
   ```bash
   npm run export && npm run dev     # abre http://localhost:3000
   ```
   `npm run export` vuelve a leer el contenido del proyecto: repetilo si editaste algo.
3. En el Codex buscá lo que sea con **⌘K** y usá **Ir in-game** para teletransportarte. El panel de estado muestra inventario, flags y en qué paso va cada quest.

Sin la web, desde la terminal (en la raíz del proyecto):

```bash
node tools/devlink_cli.mjs goto anchor.casa.mesa   # llevar al jugador a un lugar
node tools/devlink_cli.mjs inspect                 # inventario, flags, quests, zona
```

Si algo no conecta: [problemas comunes](docs/DEVLINK.md#problemas-comunes). Para usar la doc como app de escritorio: [docs-site/README.md](docs-site/README.md).

## ¿Qué toco yo?

| Si trabajás en… | Tocás | Cómo |
|---|---|---|
| Textos y diálogos | `content/dialogue/*.dialogue` | [Guía de contenido](docs/GUIA-DE-CONTENIDO.md#agregar-un-npc-con-su-diálogo) |
| Ítems, NPCs y quests | `content/**/*.tres` (Inspector de Godot) | [Guía de contenido](docs/GUIA-DE-CONTENIDO.md) |
| Lugares del mapa (anchors, zonas) | Escenas en `scenes/` | [Guía de contenido](docs/GUIA-DE-CONTENIDO.md#agregar-un-anchor-o-una-zona) |
| Código del juego | `scripts/` | [Arquitectura](docs/ARQUITECTURA.md) |

## Documentación

| Documento | Para qué sirve |
|---|---|
| [Guía de contenido](docs/GUIA-DE-CONTENIDO.md) | Recetas paso a paso: agregar un ítem, NPC, quest o lugar, y probarlo. Empezá por acá para editar contenido. |
| [Arquitectura](docs/ARQUITECTURA.md) | Cómo está armado el proyecto y por qué: contenido, ids, estado de la partida, mundo, export. Para entender el diseño antes de tocar código. |
| [DevLink](docs/DEVLINK.md) | Referencia técnica del canal entre el juego y la doc: protocolo, export, seguridad, problemas comunes. |
| [Codex (`docs-site/`)](docs-site/README.md) | Desarrollo de la doc web y de la app de escritorio. |
| [Roadmap](docs/ROADMAP.md) | Qué falta y en qué orden. |
| [Log](docs/LOG.md) | Decisiones y hallazgos técnicos, escritos sobre todo para LLMs y para quien llega tarde. |

## Trabajar en equipo

- **No subas `.godot/`**: es caché local (ya está en el `.gitignore`).
- **Sí subí los `.import` y `.uid`**: Godot los necesita para no romper referencias.
- Dos personas editando la misma escena (`.tscn`) a la vez generan conflictos difíciles. Avisá antes de tocar `main.tscn` o `player.tscn`.
- Antes de hacer pull, guardá y cerrá las escenas abiertas; después, volvé a abrirlas.
- Los ids (`item.hongo`, `anchor.casa.mesa`…) **no se cambian** una vez mergeados: ver [convención de ids](docs/ARQUITECTURA.md#convención-de-ids).

## Créditos

Todos los modelos de `assets/models/placeholders/` son **CC0** (dominio público):

- [KayKit Adventurers, Prototype Bits y Resource Bits](https://kaylousberg.com), de Kay Lousberg
- [Stylized Nature MegaKit](https://quaternius.com), de Quaternius

En el repo solo están los archivos que usa el juego (glTF). Los packs completos se descargan gratis desde los sitios de sus autores.
