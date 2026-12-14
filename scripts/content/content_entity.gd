class_name ContentEntity
extends Resource
## Base de todo el contenido del juego (ítems, personajes, quests...).
##
## Cada entidad es un archivo .tres dentro de res://content/ y se edita en el Inspector.
## El `id` sigue la convención `<tipo>.<slug>` (ver docs/ARQUITECTURA.md, sección "Convención de IDs"),
## por ejemplo `item.hongo`. Una vez mergeado a main, un id no se cambia.

## Identificador único y estable, por ejemplo `item.engranaje_bronce`.
@export var id: StringName
## Nombre para mostrar.
@export var display_name := ""
@export_multiline var description := ""
## Marcar en lugar de borrar la entidad mientras haya referencias o issues que la apunten.
@export var deprecated := false
