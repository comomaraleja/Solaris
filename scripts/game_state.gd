extends Node
## Estado global de la partida (autoload "GameState"): inventario, flags y progreso de quests.
##
## Es un autoload (Project Settings > Globals): existe durante todo el juego,
## aunque cambie la escena, y se accede desde cualquier script como `GameState`.
## Es el lugar para guardar lo que tiene que "recordarse" entre objetos distintos:
## los pickups suman ítems acá y el NPC pregunta acá cuántos tenés.

## Se emite cada vez que cambia la cantidad de un ítem. La interfaz la usa para actualizarse.
signal inventory_changed(id: StringName, count: int)
## Se emite al activar un flag.
signal flag_set(flag: StringName)
## Se emite al completar el paso de una quest.
signal quest_step_completed(quest_id: StringName, step_id: StringName)

# El inventario: un diccionario de id de ítem → cantidad. Por ejemplo {&"item.hongo": 2}.
# Los ítems se definen en content/items/ (ver Content).
var inventory := {}

# Los flags activados (un conjunto: flag → true). Los define el contenido (QuestStep.set_flags).
var flags := {}

# Progreso de quests: id de quest → id del último paso completado.
# Un paso solo se completa si los anteriores ya lo están, así que alcanza con guardar el último.
var quests := {}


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


func set_flag(flag: StringName) -> void:
	if not flags.has(flag):
		flags[flag] = true
		flag_set.emit(flag)


func has_flag(flag: StringName) -> bool:
	return flags.has(flag)


## Si el paso ya está completo (o alguno posterior).
func is_step_done(quest: QuestData, step_id: StringName) -> bool:
	return _step_index(quest, step_id) <= _last_done_index(quest)


## Completa todos los pasos que se puedan, en orden: cada uno requiere que los flags e ítems
## que pide estén, y al completarse aplica sus efectos (flags, `give` y `take`).
## Devuelve los ids de los pasos que se completaron en esta llamada.
func advance_quest(quest: QuestData) -> Array[StringName]:
	var done: Array[StringName] = []
	var index := _last_done_index(quest) + 1
	while index < quest.steps.size() and _requirements_met(quest.steps[index]):
		var step := quest.steps[index]
		_apply_effects(step)
		quests[quest.id] = step.step_id
		done.append(step.step_id)
		quest_step_completed.emit(quest.id, step.step_id)
		index += 1
	return done


## Una foto serializable del estado (flags, inventario y quests). Es lo que devuelve DevLink
## con `inspect`; tiene la misma forma que un escenario capturado (ver la spec, sección 11.1).
func snapshot() -> Dictionary:
	var flag_list: Array = flags.keys().map(func(f): return String(f))
	flag_list.sort()  # Ordenado como String: así el resultado es estable.
	var inv := {}
	for id in inventory:
		inv[String(id)] = inventory[id]
	var quest_progress := {}
	for id in quests:
		quest_progress[String(id)] = String(quests[id])
	return {"flags": flag_list, "inventory": inv, "quests": quest_progress}


## Estado de cada quest del contenido, para mostrar en la UI de debug. Por quest:
## `status` ("not_started", "in_progress" o "done"), `done_steps` (cuántos pasos van),
## `total_steps` y `current`: el paso que toca hacer ahora (`step_id`, `description`, `anchor`),
## o null si la quest está completa.
func quest_status() -> Dictionary:
	var result := {}
	for entity in Content.all():
		var quest := entity as QuestData
		if quest == null:
			continue
		var done := _last_done_index(quest) + 1
		var current = null
		if done < quest.steps.size():
			var step := quest.steps[done]
			current = {"step_id": String(step.step_id), "description": step.description, "anchor": String(step.anchor)}
		result[String(quest.id)] = {
			"status": "done" if done >= quest.steps.size() else ("in_progress" if done > 0 else "not_started"),
			"done_steps": done, "total_steps": quest.steps.size(), "current": current,
		}
	return result


func _requirements_met(step: QuestStep) -> bool:
	for flag in step.requires_flags:
		if not has_flag(flag):
			return false
	for stack in step.requires_items:
		if not has_item(stack.item.id, stack.amount):
			return false
	return true


func _apply_effects(step: QuestStep) -> void:
	for stack in step.take:
		inventory[stack.item.id] = maxi(get_count(stack.item.id) - stack.amount, 0)
		inventory_changed.emit(stack.item.id, inventory[stack.item.id])
	for stack in step.give:
		add_item(stack.item.id, stack.amount)
	for flag in step.set_flags:
		set_flag(flag)


# Posición del último paso completado en quest.steps (-1 si ninguno).
func _last_done_index(quest: QuestData) -> int:
	return _step_index(quest, quests.get(quest.id, &""))


func _step_index(quest: QuestData, step_id: StringName) -> int:
	for i in quest.steps.size():
		if quest.steps[i].step_id == step_id:
			return i
	return -1
