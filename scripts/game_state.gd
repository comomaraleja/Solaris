extends Node
## Estado global de la partida (autoload "GameState"). Por ahora, el inventario.

signal item_added(id: String)

var items: Array[String] = []


func add_item(id: String) -> void:
	if not has_item(id):
		items.append(id)
		item_added.emit(id)


func has_item(id: String) -> bool:
	return id in items
