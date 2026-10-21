extends StaticBody3D
## NPC que pide una lista de ítems, te dice cuáles te faltan y agradece cuando tenés todo.
##
## Estructura (ver npc.tscn):
##   NPC (este script, StaticBody3D: sólido, no se mueve)
##   ├─ CollisionShape3D → la cápsula para que no lo atravieses
##   ├─ Visual           → se gira hacia el jugador al hablar
##   │  └─ Mage          → el modelo
##   └─ Interactable     → la zona donde aparece "Presioná E para hablar"

## Los ítems que pide: id → cantidad. Los ids tienen que coincidir con los item_id de los pickups.
@export var wanted_items := {"libro": 1, "hongo": 2, "pepita": 2}
## Lo que dice la primera vez que le hablás.
@export_multiline var quest_text := "¡Hola! Necesito ingredientes para un hechizo. Dejé mi libro sobre la mesa de la casa, y por el bosque hay hongos y pepitas de oro. ¿Me los traés?"
## Lo que dice si volvés sin tener todo. %s se reemplaza por la lista de lo que falta.
@export_multiline var missing_text := "Todavía me falta: %s."
## Lo que dice cuando ya tenés todo.
@export_multiline var thanks_text := "¡Tenés todo! Muchísimas gracias, ya puedo hacer mi hechizo."

var animation_player: AnimationPlayer
# Si ya le hablaste alguna vez (para no repetir la presentación).
var _talked := false

@onready var visual: Node3D = $Visual
@onready var model: Node3D = $Visual/Mage


func _ready() -> void:
	$Interactable.interacted.connect(_on_interacted)
	# Le pone al modelo las animaciones del pack (ver kaykit_animations.gd).
	animation_player = KayKitAnimations.attach(model)
	# Cuando termina cualquier animación (por ejemplo, el gesto al hablar), vuelve al idle.
	# `func(_name): ...` es una función anónima (lambda) escrita en el lugar.
	animation_player.animation_finished.connect(func(_name): animation_player.play("general/Idle_A"))
	animation_player.play("general/Idle_A")


func _on_interacted(by: Node3D) -> void:
	# Girar hacia quien le habla. El modelo de KayKit mira hacia +Z.
	# Usamos global_rotation porque el NPC puede estar rotado en el mapa,
	# y la dirección al jugador está en coordenadas del mundo.
	var to_player := by.global_position - global_position
	visual.global_rotation.y = atan2(to_player.x, to_player.z)
	animation_player.play("general/Interact")
	HUD.show_message(_get_dialogue(), 7.0)


# Elige qué decir según cuánto conseguiste.
func _get_dialogue() -> String:
	var missing := _get_missing()
	if missing.is_empty():
		return thanks_text
	if not _talked:
		_talked = true
		return quest_text
	# join une la lista con comas: "Hongo ×1, Pepita de oro ×2".
	return missing_text % ", ".join(missing)


# Devuelve lo que falta como textos, por ejemplo ["Hongo ×1", "Pepita de oro ×2"].
func _get_missing() -> Array[String]:
	var missing: Array[String] = []
	for id in wanted_items:
		var remaining: int = wanted_items[id] - GameState.get_count(id)
		if remaining > 0:
			missing.append("%s ×%d" % [GameState.get_item_name(id), remaining])
	return missing
