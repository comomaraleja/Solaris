extends Node
## Registro del contenido (autoload "Content"): carga todo res://content/ al arrancar
## y permite buscar cada entidad por su id.
##
##     var hongo := Content.get_entity(&"item.hongo") as ItemData
##
## Tiene que ir primero en la lista de autoloads: GameState y el resto lo usan.

const ROOT := "res://content"

var _entities := {}  # id → ContentEntity


func _ready() -> void:
	_scan(ROOT)


## La entidad con ese id, o null si no existe.
func get_entity(id: StringName) -> ContentEntity:
	return _entities.get(id)


func has_id(id: StringName) -> bool:
	return _entities.has(id)


## El diálogo `dialogue.<slug>`: el archivo content/dialogue/<slug>.dialogue (Dialogue Manager),
## o null si no existe. Se carga por convención de nombre, no por el registro de entidades.
func get_dialogue(id: StringName) -> DialogueResource:
	var path := dialogue_path(id)
	return load(path) as DialogueResource if ResourceLoader.exists(path) else null


func dialogue_path(id: StringName) -> String:
	return "%s/dialogue/%s.dialogue" % [ROOT, String(id).trim_prefix("dialogue.")]


## Todas las entidades cargadas.
func all() -> Array:
	return _entities.values()


# Recorre la carpeta (y subcarpetas) cargando cada recurso.
# list_directory también funciona en builds exportados, donde los .tres se convierten a .res.
func _scan(dir: String) -> void:
	for entry in ResourceLoader.list_directory(dir):
		var path := dir.path_join(entry)
		if entry.ends_with("/"):
			_scan(path)
		elif entry.get_extension() in ["tres", "res"]:
			_register(path)


func _register(path: String) -> void:
	var entity := load(path) as ContentEntity
	if entity == null:
		return  # No es contenido (por ejemplo, un recurso suelto de otro tipo).
	if entity.id == &"":
		push_error("Content: %s no tiene id." % path)
	elif _entities.has(entity.id):
		push_error("Content: id duplicado '%s' en %s." % [entity.id, path])
	else:
		_entities[entity.id] = entity
