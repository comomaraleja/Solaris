# Log de decisiones y hallazgos técnicos

> Memoria del proyecto, escrita sobre todo para que un LLM (o alguien que llega tarde) no rehaga discusiones ni repita errores ya resueltos.
> Más reciente arriba dentro de cada sección. Formato: **qué** · **Por qué** · **Cómo aplicarlo**.
> Visión general: [ARQUITECTURA.md](ARQUITECTURA.md). Pendientes: [ROADMAP.md](ROADMAP.md).

## Decisiones

### 2026-12-14 · Sin CI por ahora; el validador es un comando local
La CI estaba pensada para el deploy de la doc (descartado por D6) y para bloquear merges. Lo único que sigue teniendo valor es el validador (referencias rotas, alcanzabilidad), que queda como `npm run validate`.
**Cómo aplicarlo:** no crear `.github/workflows` ni pensar en hosting de la doc. Si se agrega CI, que solo ejecute el comando local.

### 2026-12-14 · D2: narrativa con Dialogue Manager
Los textos de los NPCs están en `content/dialogue/<slug>.dialogue`; id = nombre de archivo (`dialogue.<slug>`).
**Por qué:** texto plano que encaja con GDScript y que la doc puede parsear.
**Cómo aplicarlo:** el código del NPC calcula el estado y lo pasa como variables (`extra_game_states`, ver `npc.gd`); el `.dialogue` elige el texto. No poner textos en GDScript.

### 2026-12-14 · Variables inyectadas, no autocontenidas
Probamos un diálogo autocontenido (helpers en `GameState`) para que "Test dialogue" del editor funcionara; se prefirió la versión con variables inyectadas.
**Por qué:** más idiomática y simple; el preview del addon es prescindible porque para eso existe DevLink.
**Cómo aplicarlo:** no "arreglar" el error `"all_delivered" not found` del preview; está documentado en el encabezado de `maga.dialogue`. Probar diálogos en el juego con `goto`.

### 2026-12-14 · D6: el Codex es una dev tool self-hosted
Solo modo dev (localhost o Electron). Sin hosting ni previews por PR. Se revisita si crece.

### 2026-12-14 · D7 pospuesta: framework de tests
gdUnit4 vs GUT. Hace falta un sondeo previo. No agregar un framework sin resolverla.

### 2026-12-14 · D8: modelos en `assets/models/`
Los provisorios, en `assets/models/placeholders/`. Se quitó el pack "Free 3D Modular" (le faltaba una textura y generaba ~230 errores de import).

### 2026-12-14 · Codex: export estático de Next + Electron
Entidades por query string (`/entity/?id=`), no por ruta. Electron sirve `out/` por el protocolo `app://`.
**Por qué:** el export estático no puede generar rutas para ids que cambian; una sola salida sirve en localhost y en escritorio.
**Cómo aplicarlo:** no usar rutas dinámicas ni features que requieran servidor Node (`cacheComponents` y `partialPrefetching` tienen que estar apagados).

### 2026-12-14 · Nombre: Solaris Codex
Reemplazó el placeholder "Pokédex" (rechazado). Se centraliza en `docs-site/lib/brand.ts`.
**Cómo aplicarlo:** el `productName` de electron-builder va en ASCII (ver hallazgos).

### 2026-12-14 · `inspect` incluye `quest_status`
Con el paso actual y su `description`, para que la UI muestre qué toca sin recalcular las reglas de quests.

### 2026-12-13 · Zonas y anchors sin autoloads
`ContentZone` emite señales y `World` se engancha; los anchors se encuentran por grupo.
**Por qué:** `tools/export.gd` carga esas clases antes de que existan los autoloads.
**Cómo aplicarlo:** ninguna clase que cargue una herramienta (`--script`) debe nombrar un autoload.

### 2026-12-13 · `goto` acepta `npc.*` y `quest.*`
Resuelve por `home` y por el anchor del primer paso con anchor (o la zona de la quest).

### 2026-12-13 · Progreso de quests en `GameState`
`quests[id] = último paso completado`. No en los nodos.
**Por qué:** permite `inspect` y, después, capturar y aplicar escenarios.

### 2026-12-13 · El export solo recorre escenas raíz
**Por qué:** evita duplicar anchors de sub-escenas y da su posición global real (transformaciones acumuladas a mano en `WorldUtils.global_transform_of`).

### 2026-11-20 · Contenido como `Resource` (`.tres`), no YAML
**Por qué:** es lo nativo de Godot: la clase es el schema, hay Inspector y referencias por UID, sin parser externo.

### 2026-11-20 · Export por Godot headless a JSON
Godot es el único que entiende sus formatos; el resto de la cadena lee JSON.

### 2026-11-20 · El juego aloja el servidor WebSocket (DevLink)
La web es cliente. Un solo canal bidireccional, sin infraestructura extra.

### 2026-11-20 · D3: la web no edita contenido
Enlaza al editor de Godot y a GitHub. Editar exigiría generar `.tres` desde la web.

### 2026-11-20 · Slugs con minúsculas Unicode en NFC
**Por qué:** el universo del juego está en español (tildes, `ñ`). Sin NFC dos ids que se ven iguales pueden no coincidir.

### 2026-11-20 · D4 / D5
Doc con Next.js + shadcn/ui (elegido por el equipo); juego en GDScript.

### 2026-11-19 · Git como fuente de verdad
Datos y espacio dentro del proyecto de Godot, unidos por ids estables.

## Hallazgos técnicos (gotchas)

### Godot
- **Scripts `--script` (SceneTree) y autoloads.** Los autoloads no existen en `_init()`; existen desde `_initialize()` (y sus `_ready` corren después de ella). Un script, o cualquier clase que cargue, no puede nombrar un autoload si se compila antes de que existan → usar `root.get_node("Nombre")`. `tools/export.gd` hace todo el trabajo en `_initialize()`.
- **Orden de arranque.** Al iniciar el juego todos los nodos entran al árbol antes de cualquier `_ready`, así que `node_added` no ve las zonas existentes. `World` engancha las zonas ya presentes en su `_ready` **y** las futuras con `node_added` (bug original: `zone` siempre vacía).
- **DevLink y el export.** DevLink abría el puerto mientras corría el export; ahora queda inerte si `get_tree().get_script() != null` (corre una herramienta).
- **Orden de claves.** `snapshot()` devolvía flags sin ordenar porque eran `StringName`; mapear a `String` antes de ordenar. El export ordena claves para diffs estables.
- **`BuildInfo.version()`** devolvía `""`; el default es `"dev"`. Commit `unknown` si no hay `git` o es un build exportado.
- **Editar `.tscn` a mano:** los `sub_resource` van antes del primer `[node`.
- **Acción F3** se registra por código solo en debug (no está en `project.godot`).
- **`.gdignore`** en `docs-site/`, `tools/validate/`, `build/`: sin él Godot importa `node_modules`.
- **Import:** `godot --headless --import` debe dar 0 errores/warnings; usarlo como chequeo tras tocar assets.

### Codex / Next / Electron
- Next 16: `create-next-app` se niega a correr en un directorio no vacío (se movió `.gdignore` y se restauró). `output: 'export'`, `trailingSlash`, `images.unoptimized`; la regla de turbopack para CSS (`@tailwindcss/turbopack`) es necesaria.
- shadcn (`base-nova`): `--font-sans: var(--font-sans)` es circular → `var(--font-geist-sans)`. Usa el paquete `cn`.
- Lint `set-state-in-effect`: reestructurar en vez de silenciar. ESLint ignora `electron/**`. Scripts con `tsx` deben ser `.mts`.
- **Electron empaquetado crasheaba (SIGTRAP, exit 133) con tilde en `productName`** ("Solaris Pokédex"). Mantener ASCII. `appId`: `ai.solaris.codex`.
- Playwright no puede lanzar la app empaquetada (los fuses rechazan `--inspect`): se probó con `--remote-debugging-port` + CDP.
- `docs-site/AGENTS.md` lo mantiene `next dev` (aviso de Next 16 para agentes); se versiona.
- macOS: `sed -i` necesita `''`; para ediciones masivas se usó python.

### Chequeos que se corrieron (referencia para regresiones)
`godot --headless --path . --import` (0 errores) · `godot --headless --path . --script tools/export.gd` (7 entidades, 6 anchors, 2 zonas, 0 errores; exit 1 con id duplicado) · `node tools/devlink_cli.mjs ping|inspect|goto` · `docs-site`: `npm run lint`, `npx tsc --noEmit`, `npm run build`, `scripts/devlink-smoke.mts`.
