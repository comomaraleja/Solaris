@tool
class_name ContentAnchor
extends Marker3D
## Marca un lugar del mundo con un id estable (`anchor.<zona>.<slug>`).
##
## Se coloca en el editor como cualquier nodo: casas de NPCs, puntos de quest, spawns.
## La doc y DevLink usan el id para llevar al jugador ahí (`goto`).
## Ver docs/ARQUITECTURA.md, sección "Espacio: anchors y zonas".

## Identificador único en todo el proyecto, por ejemplo `anchor.bosque.maga`.
@export var id: StringName
## poi (lugar de interés), spawn, quest_marker o zone_center.
@export var kind: StringName = &"poi"

const GROUP := &"content_anchor"


func _enter_tree() -> void:
	add_to_group(GROUP)


## Posición en el mundo (sirve también fuera del árbol).
func world_position() -> Vector3:
	return WorldUtils.global_transform_of(self).origin
