# Solaris Codex (`docs-site/`)

> El nombre de la app está en `lib/brand.ts` y en `build.productName` de `package.json` (sin tildes). La carpeta sigue llamándose `docs-site/` por la arquitectura.

Documentación web del universo del juego: buscar cualquier entidad, ver sus datos, quién la referencia y dónde está en el mapa, y —con el juego abierto en debug— ver el estado de la partida en vivo y llevar al jugador a un lugar con un click.

Es **solo lectura**: no edita contenido (para eso está el Inspector de Godot). Diseño en [ARQUITECTURA.md](../docs/ARQUITECTURA.md#codex-doc-web); para levantarla rápido, el [README principal](../README.md#doc-web-y-debug-solaris-codex); el protocolo con el juego, en [DEVLINK.md](../docs/DEVLINK.md).

**Stack:** Next.js 16 (export estático) + React 19 + Tailwind 4 + shadcn/ui (`base-nova`) · empaquetable con Electron.

## Cómo correrla

Requisitos: Node 22+ y Godot 4.7 (para generar los datos).

```bash
cd docs-site
npm install
npm run export     # corre el export de Godot (headless) y copia los JSON a public/data/
npm run dev        # http://localhost:3000
```

- `npm run export` busca Godot en `GODOT_BIN`, luego en el `PATH`, luego en `/Applications/Godot.app`. Si ya exportaste, `npm run data` solo copia `../build/*.json`.
- `dev` y `build` copian los datos solos (sin correr Godot): si cambiaste contenido o escenas, volvé a correr `npm run export`.
- Con el juego abierto en debug (F5 en Godot) la página se conecta sola a `ws://127.0.0.1:8765` (cambialo con `NEXT_PUBLIC_DEVLINK_URL`). El badge de arriba a la derecha muestra el estado; avisa **"desfasado"** si el commit del juego no coincide con el de los datos exportados.

### Como app de escritorio (Electron)

La app empaquetada es exactamente la misma salida estática (`out/`), servida por un protocolo `app://`.

```bash
npm run electron:start   # compila y abre la app
npm run electron:dev     # abre la app apuntando a `npm run dev` (hot reload)
npm run electron:pack    # genera dist/<plataforma>/ (sin instalador)
npm run electron:dist    # genera instaladores (dmg / nsis / AppImage)
```

- La app trae **una copia de los datos** del momento del build. Para que lea otros, definí `SOLARIS_DATA_DIR` (por ejemplo `SOLARIS_DATA_DIR=../build`), que usa esa carpeta en lugar de los empaquetados.
- Las apps salen **sin firmar** (no hay certificado de desarrollador configurado): en macOS la primera vez hay que abrirla con clic derecho → Abrir. Para distribuir, configurar la firma ([electron.build/code-signing](https://electron.build/code-signing)).
- No usar tildes en `build.productName` de `package.json`: en macOS la app empaquetada se cierra al arrancar (los helpers de Electron no se encuentran).

## Qué tiene

| Ruta | Contenido |
|---|---|
| `/` | Juego en vivo (zona, posición, inventario, flags), estado de cada quest con su paso actual y botón "Ir", y el explorador de entidades por tipo. |
| `/entity/?id=<id>` | Ficha de cualquier id (entidad, anchor o zona): datos, pasos de quest con avance en vivo, ubicación, **referenciado por / referencia a**, "Ir in-game", "Ver en el mapa" y "Ver fuente" (GitHub, en el commit del export). |
| `/map/?focus=<id>` | Vista cenital de zonas y anchors; el jugador aparece en vivo. Click en un punto → sus datos e "Ir in-game". |
| ⌘K / Ctrl+K | Buscador global por id o nombre, insensible a tildes (`maga` encuentra `Maga`, `pena` encuentra `peña`). |

Las entidades se eligen con `?id=` (no con rutas `/e/<id>`) porque el export estático no puede generar rutas para ids que cambian con el contenido, y así sirve igual en Electron.

## Cómo está armada

```
app/                 páginas (todas cliente): /, /entity, /map
components/          providers (datos + DevLink), shell, buscador, panel en vivo, pasos de quest
components/ui/       shadcn/ui
lib/devlink.ts       cliente WebSocket (sin React): reconexión, req↔respuesta, eventos
lib/data.ts          carga de los JSON y grafo de referencias (backlinks)
lib/search.ts        normalización de texto (sin tildes)
scripts/sync-data.mjs     export de Godot + copia a public/data/
scripts/devlink-smoke.mts prueba del cliente contra el juego real
electron/main.cjs    proceso principal de Electron
```

- `lib/devlink.ts` no depende de React ni del navegador más allá de `WebSocket`: se puede probar desde Node con `npm run devlink:smoke` (con el juego abierto).
- Los backlinks se calculan en el cliente recorriendo los campos de `content.json`; cuando exista el validador (`tools/validate/`) pasarán a leerse de `index.json`.
- Next 16 trae cambios respecto de versiones anteriores y no admite `cacheComponents` con `output: 'export'`: ver `AGENTS.md` y la guía en `node_modules/next/dist/docs/` antes de tocar la config.

## Pendiente

- Vistas que faltan (ver [ROADMAP](../docs/ROADMAP.md)): `/quests/<id>` (grafo), `/scenarios/<id>`, `/health` (reporte de validación), visor 3D de modelos e issues de GitHub por label.
- Mapa renderizado (hoy es un esquema con las cajas de las zonas).
- Firma de la app, ícono propio y auto-actualización.
- `npm audit` reporta vulnerabilidades moderadas en `tar`/`glob`/`minimatch`, que vienen de `electron-builder` (herramienta de build, no viaja dentro de la app).
