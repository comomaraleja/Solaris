extends StaticBody3D
## NPC que pide una lista de ítems, te dice cuáles te faltan y agradece cuando tenés todo.
##
## Lo que dice está en su diálogo (content/dialogue/, ver NpcData.dialogue); este script solo
## calcula el estado de la quest y se lo pasa. Los pasos se avanzan en GameState.
##
## Estructura (ver npc.tscn):
##   NPC (este script, StaticBody3D: sólido, no se mueve)
##   ├─ CollisionShape3D → la cápsula para que no lo atravieses
##   ├─ Visual           → se gira hacia el jugador al hablar
##   │  └─ Mage          → el modelo
##   └─ Interactable     → la zona donde aparece "Presioná E para hablar"

## La quest que da este NPC (content/quests/). Sus pasos definen qué ítems pide.
@export var quest: QuestData
## Título del diálogo desde donde arranca la conversación.
const DIALOGUE_START := "start"

var animation_player: AnimationPlayer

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
	HUD.show_message(await _get_dialogue(), 7.0)


# Elige qué decir según cuánto conseguiste.
# El avance vive en GameState (pasos de la quest), no en este nodo: así se puede
# capturar y restaurar. Hablarle completa el primer paso; entregarle todo, el segundo.
func _get_dialogue() -> String:
	var newly_done := GameState.advance_quest(quest)
	var missing := _get_missing()
	# Estas variables las lee el archivo .dialogue (ver content/dialogue/maga.dialogue).
	var state := {
		"all_delivered": missing.is_empty(),
		# Si se completó algún paso ahora, es la primera vez que le hablás.
		"first_visit": not newly_done.is_empty(),
		# join une la lista con comas: "Hongo ×1, Pepita de oro ×2".
		"missing_text": ", ".join(missing),
	}
	var dialogue := Content.get_dialogue(quest.giver.dialogue)
	if dialogue == null:
		push_error("NPC: no existe el diálogo '%s'." % quest.giver.dialogue)
		return "..."
	var line := await DialogueManager.get_next_dialogue_line(dialogue, DIALOGUE_START, [state])
	return line.text if line else "..."


# Devuelve lo que falta como textos, por ejemplo ["Hongo ×1", "Pepita de oro ×2"].
func _get_missing() -> Array[String]:
	var missing: Array[String] = []
	for stack in quest.required_items():
		var remaining := stack.amount - GameState.get_count(stack.item.id)
		if remaining > 0:
			missing.append("%s ×%d" % [stack.item.display_name, remaining])
	return missing
