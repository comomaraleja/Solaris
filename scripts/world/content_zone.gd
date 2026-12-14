@tool
class_name ContentZone
extends Area3D
## Región del mundo con un id estable (`zone.<slug>`). Cuando el jugador entra o sale,
## emite una señal; el autoload World las escucha (y de ahí, DevLink).
## No usa autoloads a propósito: `tools/export.gd` carga esta clase antes de que existan.
##
## Usa una forma de colisión BoxShape3D como hijo (CollisionShape3D). El id tiene
## que coincidir con un ZoneData de content/zones/.
## Ver docs/ARQUITECTURA.md, sección "Espacio: anchors y zonas".

## Identificador único en todo el proyecto, por ejemplo `zone.bosque`.
@export var id: StringName

## El jugador entró a la zona.
signal player_entered(zone: ContentZone)
## El jugador salió de la zona.
signal player_exited(zone: ContentZone)

const GROUP := &"content_zone"


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# Solo detectamos al jugador (capa 1, "world").
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Caja que ocupa la zona en el mundo, a partir del BoxShape3D hijo.
## Si no hay una caja, devuelve un AABB vacío.
func world_aabb() -> AABB:
	for child in get_children():
		var shape_node := child as CollisionShape3D
		if shape_node and shape_node.shape is BoxShape3D:
			var box := shape_node.shape as BoxShape3D
			var local := AABB(-box.size / 2.0, box.size)
			return WorldUtils.global_transform_of(shape_node) * local
	return AABB()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"player"):
		player_entered.emit(self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group(&"player"):
		player_exited.emit(self)
