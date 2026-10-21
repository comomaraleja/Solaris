class_name Interactor
extends Area3D
## Va como hijo del jugador. Detecta las zonas Interactable que lo tocan,
## elige la más cercana, muestra "Presioná E" y la activa al apretar E.
##
## Necesita un CollisionShape3D hijo (una esfera chica alcanza): cuando esa forma
## se superpone con la zona de un Interactable, ese objeto queda "al alcance".

## Se emite justo después de activar un Interactable.
signal interacted(target: Interactable)

# El objeto que se activaría si se aprieta E ahora (null si no hay ninguno cerca).
var target: Interactable


func _ready() -> void:
	# Lo opuesto al Interactable: este nodo no está en ninguna capa (nadie lo detecta),
	# pero detecta todo lo que esté en la capa de los Interactables.
	collision_layer = 0
	collision_mask = Interactable.LAYER
	monitoring = true
	monitorable = false


# Cada frame de física revisamos qué hay cerca y actualizamos el aviso en pantalla.
func _physics_process(_delta: float) -> void:
	target = _find_closest()
	if target:
		# %s se reemplaza por el texto del objeto, por ejemplo "abrir la puerta".
		HUD.show_prompt("Presioná E para %s" % target.prompt)
	else:
		HUD.hide_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and target:
		# get_parent() es el jugador: se lo pasamos al objeto por si necesita saber
		# quién interactuó (el NPC lo usa para girarse hacia él).
		target.interact(get_parent())
		interacted.emit(target)
		# Marcamos el evento como usado, así ningún otro nodo reacciona a la misma E.
		get_viewport().set_input_as_handled()


# Si hay varias zonas superpuestas (por ejemplo, la puerta y el NPC), elige la más cercana.
func _find_closest() -> Interactable:
	var closest: Interactable = null
	var closest_distance := INF  # INF = infinito: cualquier distancia real va a ser menor.
	# get_overlapping_areas() devuelve todas las Area3D que están tocando a este nodo.
	for area in get_overlapping_areas():
		if area is Interactable and area.enabled:
			# distance_squared_to evita calcular una raíz cuadrada; para comparar
			# distancias da el mismo resultado y es más rápido.
			var distance := global_position.distance_squared_to(area.global_position)
			if distance < closest_distance:
				closest = area
				closest_distance = distance
	return closest
