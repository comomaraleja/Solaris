extends StaticBody3D
## NPC que pide buscar un ítem y agradece cuando lo tenés.

const ANIMATIONS := preload("res://Placeholders/KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_General.glb")

## El ítem que el NPC está esperando (debe coincidir con el item_id del pickup).
@export var wanted_item := "libro"
@export_multiline var quest_text := "¡Hola! ¿Me ayudás? Andá a la casa y buscá el libro que dejé sobre la mesa."
@export_multiline var thanks_text := "¡Encontraste mi libro! Muchísimas gracias."

var animation_player: AnimationPlayer

@onready var visual: Node3D = $Visual
@onready var model: Node3D = $Visual/Mage


func _ready() -> void:
	$Interactable.interacted.connect(_on_interacted)
	_setup_animations()
	animation_player.play("Idle_A")


func _on_interacted(by: Node3D) -> void:
	# Girar hacia quien le habla. El modelo de KayKit mira hacia +Z.
	var to_player := by.global_position - global_position
	visual.global_rotation.y = atan2(to_player.x, to_player.z)
	animation_player.play("Interact")
	HUD.show_message(thanks_text if GameState.has_item(wanted_item) else quest_text)


## Toma las animaciones del archivo del pack (mismo esqueleto Rig_Medium) y se las pone al modelo.
func _setup_animations() -> void:
	var source := ANIMATIONS.instantiate()
	var library: AnimationLibrary = source.get_node("AnimationPlayer").get_animation_library("")
	source.free()
	library.get_animation("Idle_A").loop_mode = Animation.LOOP_LINEAR

	animation_player = AnimationPlayer.new()
	model.add_child(animation_player)
	animation_player.add_animation_library("", library)
	animation_player.animation_finished.connect(func(_name): animation_player.play("Idle_A"))
