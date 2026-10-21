extends Node3D
## Objeto que se agrega al inventario (GameState) al apretar E y desaparece.
##
## Para hacer un ítem nuevo: duplicá book.tscn, cambiá el modelo y ajustá
## item_id y display_name en el Inspector.

## Identificador interno del ítem. Otros scripts lo usan para preguntar si lo tenés
## (por ejemplo, el NPC usa GameState.has_item("libro")).
@export var item_id := "item"
## Nombre que se muestra al jugador, por ejemplo "el libro".
@export var display_name := "el objeto"


func _ready() -> void:
	# El aviso se arma con el nombre: "Presioná E para agarrar el libro".
	$Interactable.prompt = "agarrar %s" % display_name
	$Interactable.interacted.connect(_on_interacted)


func _on_interacted(_by: Node3D) -> void:
	GameState.add_item(item_id)
	HUD.show_message("Conseguiste %s." % display_name, 3.0)
	# queue_free() borra este nodo (y sus hijos) al final del frame: el ítem desaparece del mundo.
	queue_free()
