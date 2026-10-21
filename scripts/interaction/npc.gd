extends StaticBody3D
## NPC que pide buscar un ítem y agradece cuando lo tenés.
##
## Estructura (ver npc.tscn):
##   NPC (este script, StaticBody3D: sólido, no se mueve)
##   ├─ CollisionShape3D → la cápsula para que no lo atravieses
##   ├─ Visual           → se gira hacia el jugador al hablar
##   │  └─ Mage          → el modelo
##   └─ Interactable     → la zona donde aparece "Presioná E para hablar"

## El ítem que el NPC está esperando (debe coincidir con el item_id del pickup).
@export var wanted_item := "libro"
## Lo que dice mientras no tengas el ítem.
@export_multiline var quest_text := "¡Hola! ¿Me ayudás? Andá a la casa y buscá el libro que dejé sobre la mesa."
## Lo que dice cuando ya tenés el ítem.
@export_multiline var thanks_text := "¡Encontraste mi libro! Muchísimas gracias."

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
	# El diálogo depende de si ya conseguiste el ítem.
	HUD.show_message(thanks_text if GameState.has_item(wanted_item) else quest_text)
