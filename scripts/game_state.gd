extends Node
## Estado global de la partida (autoload "GameState"). Por ahora, el inventario.
##
## Es un autoload (Project Settings > Globals): existe durante todo el juego,
## aunque cambie la escena, y se accede desde cualquier script como `GameState`.
## Es el lugar para guardar lo que tiene que "recordarse" entre objetos distintos:
## el pickup agrega el libro acá y el NPC pregunta acá si lo tenés.

## Se emite cada vez que se consigue un ítem nuevo (útil, por ejemplo, para actualizar
## una interfaz de inventario en el futuro).
signal item_added(id: String)

# Lista de los ítems conseguidos, por su item_id (por ejemplo, ["libro"]).
var items: Array[String] = []


func add_item(id: String) -> void:
	# Evita duplicados: cada ítem se guarda una sola vez.
	if not has_item(id):
		items.append(id)
		item_added.emit(id)


func has_item(id: String) -> bool:
	return id in items
