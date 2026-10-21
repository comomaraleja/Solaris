extends StaticBody3D
## NPC que pide buscar un ítem y agradece cuando lo tenés.

## El ítem que el NPC está esperando (debe coincidir con el item_id del pickup).
@export var wanted_item := "libro"
@export_multiline var quest_text := "¡Hola! ¿Me ayudás? Andá a la casa y buscá el libro que dejé sobre la mesa."
@export_multiline var thanks_text := "¡Encontraste mi libro! Muchísimas gracias."

var animation_player: AnimationPlayer

@onready var visual: Node3D = $Visual
@onready var model: Node3D = $Visual/Mage


func _ready() -> void:
	$Interactable.interacted.connect(_on_interacted)
	animation_player = KayKitAnimations.attach(model)
	animation_player.animation_finished.connect(func(_name): animation_player.play("general/Idle_A"))
	animation_player.play("general/Idle_A")


func _on_interacted(by: Node3D) -> void:
	# Girar hacia quien le habla. El modelo de KayKit mira hacia +Z.
	var to_player := by.global_position - global_position
	visual.global_rotation.y = atan2(to_player.x, to_player.z)
	animation_player.play("general/Interact")
	HUD.show_message(thanks_text if GameState.has_item(wanted_item) else quest_text)
