class_name NpcData
extends ContentEntity
## Un personaje (id `npc.<slug>`).

## Id del anchor donde vive (ContentAnchor, todavía no existe).
@export var home: StringName
## Id del diálogo (ver D2 en la spec).
@export var dialogue: StringName
@export var stats: Dictionary = {}
