extends Node
## Registro del espacio del juego (autoload "World"): dónde está cada anchor y cada zona,
## en qué zona está el jugador y cómo llevarlo a un lugar.
##
##     World.teleport_to(&"anchor.bosque.maga")
##     World.teleport_to(&"npc.maga")        # usa el `home` del NpcData
##
## Los anchors y zonas se registran solos (por grupo) al entrar al árbol; no hay nada
## que mantener a mano.

## El jugador entró a una zona (id `zone.<slug>`).
signal zone_entered(id: StringName)
## El jugador salió de una zona.
signal zone_exited(id: StringName)

## Zona en la que está el jugador (la última a la que entró de las que lo contienen).
var current_zone: StringName = &""

var _inside: Array[StringName] = []


func _ready() -> void:
	# Las zonas avisan por señal. Al arrancar, la escena principal ya entró al árbol (sus zonas
	# existen pero node_added ya pasó), así que enganchamos las que hay y las que lleguen después.
	for zone in zones():
		_hook_zone(zone)
	get_tree().node_added.connect(_on_node_added)


## El jugador (nodo del grupo "player"), o null si todavía no existe.
func get_player() -> Node3D:
	return get_tree().get_first_node_in_group(&"player") as Node3D


func anchors() -> Array[ContentAnchor]:
	var result: Array[ContentAnchor] = []
	for node in get_tree().get_nodes_in_group(ContentAnchor.GROUP):
		result.append(node)
	return result


func zones() -> Array[ContentZone]:
	var result: Array[ContentZone] = []
	for node in get_tree().get_nodes_in_group(ContentZone.GROUP):
		result.append(node)
	return result


func get_anchor(id: StringName) -> ContentAnchor:
	for anchor in anchors():
		if anchor.id == id:
			return anchor
	return null


func get_zone(id: StringName) -> ContentZone:
	for zone in zones():
		if zone.id == id:
			return zone
	return null


func has_anchor(id: StringName) -> bool:
	return get_anchor(id) != null


func has_zone(id: StringName) -> bool:
	return get_zone(id) != null


## El anchor más cercano a una posición, o null si no hay ninguno.
func nearest_anchor(pos: Vector3) -> ContentAnchor:
	var best: ContentAnchor = null
	var best_dist := INF
	for anchor in anchors():
		var dist := pos.distance_squared_to(anchor.world_position())
		if dist < best_dist:
			best = anchor
			best_dist = dist
	return best


## Dónde queda algo del mundo, o null si no se puede ubicar. Acepta:
## - un anchor (`anchor.*`): su posición;
## - una zona (`zone.*`): su anchor `zone_center`, o el centro de la base de la caja;
## - un NPC (`npc.*`): su `home`;
## - una quest (`quest.*`): el anchor de su primer paso que tenga uno, o su zona.
func resolve_position(id: StringName) -> Variant:
	var anchor := get_anchor(id)
	if anchor:
		return anchor.world_position()
	var zone := get_zone(id)
	if zone:
		return _zone_position(zone)
	var entity := Content.get_entity(id)
	if entity is NpcData and (entity as NpcData).home != &"":
		return resolve_position((entity as NpcData).home)
	if entity is QuestData:
		var quest := entity as QuestData
		for step in quest.steps:
			if step.anchor != &"":
				return resolve_position(step.anchor)
		if quest.zone:
			return resolve_position(quest.zone.id)
	return null


## Lleva al jugador a un anchor, zona, NPC o quest. Devuelve false si no sabe dónde queda.
func teleport_to(id: StringName) -> bool:
	var player := get_player()
	var pos: Variant = resolve_position(id)
	if player == null or pos == null:
		return false
	# Un poco por encima del piso: la gravedad lo apoya.
	player.global_position = (pos as Vector3) + Vector3(0, 0.2, 0)
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO
	return true


## Posición, zona y anchor más cercano del jugador (para `inspect`).
func snapshot() -> Dictionary:
	var player := get_player()
	if player == null:
		return {}
	var near := nearest_anchor(player.global_position)
	return {
		"position": _vec(player.global_position),
		"zone": String(current_zone),
		"anchor": String(near.id) if near else "",
	}


func _on_node_added(node: Node) -> void:
	if node is ContentZone:
		_hook_zone(node)


func _hook_zone(zone: ContentZone) -> void:
	if not zone.player_entered.is_connected(_on_player_entered_zone):
		zone.player_entered.connect(_on_player_entered_zone)
		zone.player_exited.connect(_on_player_exited_zone)


func _on_player_entered_zone(zone: ContentZone) -> void:
	_inside.erase(zone.id)
	_inside.append(zone.id)
	current_zone = zone.id
	zone_entered.emit(zone.id)


func _on_player_exited_zone(zone: ContentZone) -> void:
	_inside.erase(zone.id)
	current_zone = _inside.back() if not _inside.is_empty() else &""
	zone_exited.emit(zone.id)


func _zone_position(zone: ContentZone) -> Vector3:
	var box := zone.world_aabb()
	for anchor in anchors():
		if anchor.kind == &"zone_center" and box.has_point(anchor.world_position()):
			return anchor.world_position()
	var center := box.get_center()
	return Vector3(center.x, box.position.y, center.z)


static func _vec(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
