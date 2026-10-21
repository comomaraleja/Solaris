class_name Interactor
extends Area3D
## Va como hijo del jugador. Detecta las zonas Interactable que lo tocan,
## elige la más cercana, muestra "Presioná E" y la activa al apretar E.

## Se emite justo después de activar un Interactable.
signal interacted(target: Interactable)

var target: Interactable


func _ready() -> void:
	collision_layer = 0
	collision_mask = Interactable.LAYER
	monitoring = true
	monitorable = false


func _physics_process(_delta: float) -> void:
	target = _find_closest()
	if target:
		HUD.show_prompt("Presioná E para %s" % target.prompt)
	else:
		HUD.hide_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and target:
		target.interact(get_parent())
		interacted.emit(target)
		get_viewport().set_input_as_handled()


func _find_closest() -> Interactable:
	var closest: Interactable = null
	var closest_distance := INF
	for area in get_overlapping_areas():
		if area is Interactable and area.enabled:
			var distance := global_position.distance_squared_to(area.global_position)
			if distance < closest_distance:
				closest = area
				closest_distance = distance
	return closest
