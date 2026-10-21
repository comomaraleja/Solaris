extends Node
## Estado global de la partida (autoload "GameState"). Por ahora, el inventario.
##
## Es un autoload (Project Settings > Globals): existe durante todo el juego,
## aunque cambie la escena, y se accede desde cualquier script como `GameState`.
## Es el lugar para guardar lo que tiene que "recordarse" entre objetos distintos:
## los pickups suman ítems acá y el NPC pregunta acá cuántos tenés.

## Se emite cada vez que cambia la cantidad de un ítem. La interfaz la usa para actualizarse.
signal inventory_changed(id: String, count: int)

## Nombres para mostrar de cada ítem, por su id. Para agregar un ítem nuevo al juego,
## sumalo acá y creá su pickup con el mismo id.
const ITEM_NAMES := {
	"libro": "Libro",
	"hongo": "Hongo",
	"pepita": "Pepita de oro",
}

# El inventario: un diccionario de id → cantidad. Por ejemplo {"hongo": 2, "libro": 1}.
var inventory := {}


func add_item(id: String, amount := 1) -> void:
	# get(id, 0) devuelve la cantidad actual, o 0 si todavía no hay ninguno.
	inventory[id] = inventory.get(id, 0) + amount
	inventory_changed.emit(id, inventory[id])


func get_count(id: String) -> int:
	return inventory.get(id, 0)


func has_item(id: String, amount := 1) -> bool:
	return get_count(id) >= amount


## Total de ítems sumando todos los tipos.
func get_total() -> int:
	var total := 0
	for count in inventory.values():
		total += count
	return total


## Nombre para mostrar de un ítem (si no está en ITEM_NAMES, devuelve el id).
func get_item_name(id: String) -> String:
	return ITEM_NAMES.get(id, id)
