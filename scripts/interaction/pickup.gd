extends Node3D
## Objeto que se agrega al inventario (GameState) al apretar E y desaparece.

@export var item_id := "item"
## Nombre que se muestra al jugador, por ejemplo "el libro".
@export var display_name := "el objeto"


func _ready() -> void:
	$Interactable.prompt = "agarrar %s" % display_name
	$Interactable.interacted.connect(_on_interacted)


func _on_interacted(_by: Node3D) -> void:
	GameState.add_item(item_id)
	HUD.show_message("Conseguiste %s." % display_name, 3.0)
	queue_free()
