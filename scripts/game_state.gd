extends Node
## Estado global de la partida (autoload "GameState"). Por ahora, el inventario.
##
## Es un autoload (Project Settings > Globals): existe durante todo el juego,
## aunque cambie la escena, y se accede desde cualquier script como `GameState`.
## Es el lugar para guardar lo que tiene que "recordarse" entre objetos distintos:
## los pickups suman ítems acá y el NPC pregunta acá cuántos tenés.

## Se emite cada vez que cambia la cantidad de un ítem. La interfaz la usa para actualizarse.
signal inventory_changed(id: StringName, count: int)

# El inventario: un diccionario de id de ítem → cantidad. Por ejemplo {&"item.hongo": 2}.
# Los ítems se definen en content/items/ (ver Content).
var inventory := {}


func add_item(id: StringName, amount := 1) -> void:
	# get(id, 0) devuelve la cantidad actual, o 0 si todavía no hay ninguno.
	inventory[id] = inventory.get(id, 0) + amount
	inventory_changed.emit(id, inventory[id])


func get_count(id: StringName) -> int:
	return inventory.get(id, 0)


func has_item(id: StringName, amount := 1) -> bool:
	return get_count(id) >= amount


## Total de ítems sumando todos los tipos.
func get_total() -> int:
	var total := 0
	for count in inventory.values():
		total += count
	return total


## Nombre para mostrar de un ítem (si no existe en content/items/, devuelve el id).
func get_item_name(id: StringName) -> String:
	var item := Content.get_entity(id) as ItemData
	return item.display_name if item else String(id)
