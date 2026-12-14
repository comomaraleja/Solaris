# Roadmap

> Qué falta construir, en orden de prioridad. Qué existe y cómo funciona: [ARQUITECTURA.md](ARQUITECTURA.md). Por qué se decidió así: [LOG.md](LOG.md).
> Se tacha (`- [x]`) en el PR que lo resuelve. Última actualización: 2026-12-14.

## Siguiente

En este orden:

1. **Validador local (`tools/validate/`, `npm run validate`).** El export ya devuelve código de error; falta validar ids, integridad referencial y alcanzabilidad. Ver [Validación](ARQUITECTURA.md#validación). Sin CI por ahora.
2. **Ids estables para pickups y autoload `Scenarios`** (más el comando `scenario` de DevLink). Habilitan "probar este paso" y el reporte de bug con F8.
3. **Vistas restantes del Codex:** grafo de quests, `/health`, issues por label, mapa renderizado.
4. **Globo de diálogo** si hacen falta conversaciones largas o con opciones.
5. **D7, framework de tests** (gdUnit4 o GUT): hace falta un sondeo; se resuelve en su propia tarea.

## Decisión abierta

| ID | Pregunta | Opciones | Afecta |
|---|---|---|---|
| D7 | Framework de tests | gdUnit4 · GUT | Escenarios (fase 6) |

## Fases

### Fase 0: acuerdos
- [ ] Convención de IDs aprobada por el equipo
- [ ] D7 decidida
- [ ] Verificar `core.precomposeunicode = true` en las máquinas del equipo (en la de Vlad ya está), para que nombres de archivo con tilde o `ñ` no cambien de normalización entre sistemas
- [x] Estructura del repo, `.gdignore`, docs en `docs/`

### Fase 1: contenido
- [x] Clases `Resource` y autoload `Content`
- [x] Contenido de ejemplo (1 NPC, 3 ítems, 1 quest de 2 pasos, 2 zonas)
- [x] Diálogos con Dialogue Manager (D2)
- [ ] Globo de diálogo propio (hoy el texto sale por `HUD.show_message`, una línea por título)

### Fase 2: espacio y export
- [x] `ContentAnchor`, `ContentZone`, autoload `World`
- [x] `tools/export.gd` (`content.json`, `world_manifest.json`)
- [ ] Render del mapa (`tools/render_map.gd` + `map_meta.json`; requiere GPU)

### Fase 3: validación e índices
- [ ] Formato de ids, NFC, unicidad, campos obligatorios
- [ ] Integridad referencial (incluye que cada `NpcData.dialogue` exista como archivo)
- [ ] Índices inversos (`index.json`)
- [ ] Alcanzabilidad con errores y warnings
- [ ] Comando `npm run validate` que corre todo lo anterior

*Hecho cuando:* romper una referencia o dejar una quest inalcanzable hace fallar el comando con un mensaje claro.

### Fase 4: Codex (doc web)
- [x] Proyecto `docs-site/`, buscador sin tildes, ficha de entidad con backlinks, mapa
- [x] Estado en vivo y quests con su paso actual
- [x] Empaquetado con Electron
- [ ] Issues de GitHub por label en entidad y mapa
- [ ] Convención de labels (`npc:`, `zone:`, `quest:`, `anchor:`) creada en el repo
- [ ] Firma, ícono y auto-update de la app de Electron

### Fase 5: DevLink
- [x] Autoload, comandos `ping` / `goto` / `inspect`, eventos, overlay F3, cliente web y CLI
- [x] `state` empujado al cambiar inventario, flags o quests
- [ ] Aviso de desfase de versión en la web (el juego ya manda `commit` en `hello`)
- [ ] Esquema `solaris://` y launcher (`--goto` ya existe en el juego)
- [ ] `EditorPlugin` "abrir en editor" en `addons/devlink_editor/` y link "ver fuente" a GitHub

### Fase 6: escenarios
- [ ] Ids estables para pickups (hoy `queue_free()` no deja registro)
- [ ] Autoload `Scenarios` (`apply`, `capture`) y comando `scenario`
- [ ] "Probar este paso" en el grafo de quests
- [ ] Tests headless que cargan escenarios (D7)
- [ ] Reporte de bug con F8 → issue prellenado

*Hecho cuando:* un bug reportado desde el juego se reproduce con un click desde el issue.

### Fase 7: extras
- [ ] Grafo de quests interactivo con estado en vivo
- [ ] Visor 3D de modelos en la ficha de entidad
- [ ] Vista de diálogos parseados
- [ ] Alcanzabilidad "desde este escenario"

## Fuera de alcance por ahora

- **CI y deploy de la doc.** El Codex es dev-only (D6) y no hay workflow de PR. Si se agrega más adelante, alcanza con correr `npm run validate` en GitHub Actions.

## Limitaciones conocidas

- "Test dialogue" del editor de Dialogue Manager no funciona con los diálogos que usan variables inyectadas (se prueban en el juego). Ver [LOG](LOG.md).
- `goto item.*` no funciona: los ítems no tienen ubicación hasta que los pickups tengan id.
- `npm audit` marca vulnerabilidades moderadas en las herramientas de build de electron-builder (`tar`, `glob`, `minimatch`); no se incluyen en la app empaquetada.
