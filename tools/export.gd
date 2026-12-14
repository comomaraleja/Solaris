extends SceneTree
## Export del contenido y del mundo a JSON, para la doc y el validador (spec, sección 7.2).
##
##     godot --headless --path . --script tools/export.gd
##
## Escribe en build/:
##   content.json         las entidades de res://content/ (campos @export) y los diálogos (.dialogue, con su texto)
##   world_manifest.json  anchors y zonas de las escenas, con su posición en el mundo
##
## Termina con código distinto de cero si algo no carga o hay ids repetidos.

const OUT_DIR := "res://build"

var _errors: Array[String] = []


# _initialize (y no _init): recién ahí existen los autoloads que usan los scripts del juego.
func _initialize() -> void:
	var commit := BuildInfo.commit()
	var content := _export_content()
	var world := _export_world()
	content["commit"] = commit
	world["commit"] = commit
	_write("content.json", content)
	_write("world_manifest.json", world)
	for e in _errors:
		printerr("export: ", e)
	print("export: %d entidades, %d anchors, %d zonas, %d errores (commit %s)" % [
		content["entities"].size(), world["anchors"].size(), world["zones"].size(), _errors.size(), commit])
	quit(1 if not _errors.is_empty() else 0)


# --- contenido ---

func _export_content() -> Dictionary:
	var entities := {}
	for path in _files("res://content", ["tres", "res"]):
		var entity := load(path) as ContentEntity
		if entity == null:
			continue  # No es contenido, o no cargó (Godot ya imprimió el motivo si falló).
		if entity.id == &"":
			_errors.append("%s no tiene id" % path)
			continue
		if entities.has(String(entity.id)):
			_errors.append("id duplicado '%s' en %s" % [entity.id, path])
			continue
		var data := _serialize_properties(entity)
		data["type"] = String(entity.id).split(".")[0]
		data["file"] = path
		entities[String(entity.id)] = data
	return {"entities": entities, "dialogues": _export_dialogues()}


# Los .dialogue (Dialogue Manager) son texto plano: se exportan con su contenido para que la doc
# los muestre. El id sale del nombre del archivo: maga.dialogue → dialogue.maga.
func _export_dialogues() -> Dictionary:
	var dialogues := {}
	for path in _files("res://content/dialogue", ["dialogue"]):
		dialogues["dialogue.%s" % path.get_file().get_basename()] = {
			"file": path, "text": FileAccess.get_file_as_string(path),
		}
	return dialogues


# Las propiedades @export (las de script) de un Resource, listas para JSON.
func _serialize_properties(res: Resource) -> Dictionary:
	var data := {}
	for prop in res.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and prop["usage"] & PROPERTY_USAGE_STORAGE:
			data[prop["name"]] = _to_json(res.get(prop["name"]))
	return data


func _to_json(value: Variant) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return value
		TYPE_STRING_NAME:
			return String(value)
		TYPE_VECTOR3:
			return [value.x, value.y, value.z]
		TYPE_ARRAY:
			return value.map(_to_json)
		TYPE_DICTIONARY:
			var out := {}
			for k in value:
				out[str(k)] = _to_json(value[k])
			return out
		TYPE_OBJECT:
			if value is ContentEntity:
				return String(value.id)  # Las referencias entre entidades se escriben como id.
			if value is PackedScene:
				return value.resource_path
			if value is Resource and value.get_script() != null:
				return _serialize_properties(value)  # Sub-recursos: ItemStack, QuestStep.
	return str(value)


# --- mundo ---

func _export_world() -> Dictionary:
	var anchors := {}
	var zones := {}
	for path in _root_scenes():
		var packed := load(path) as PackedScene
		var root := packed.instantiate() if packed else null
		if root == null:
			_errors.append("no pude instanciar %s" % path)
			continue
		_collect(root, root, path, anchors, zones)
		root.free()
	# Cada anchor sabe en qué zona está (la más chica que lo contiene).
	for id in anchors:
		var pos := Vector3(anchors[id]["position"][0], anchors[id]["position"][1], anchors[id]["position"][2])
		var best := ""
		var best_volume := INF
		for zone_id in zones:
			var box: AABB = zones[zone_id]["_box"]
			if box.has_point(pos) and box.get_volume() < best_volume:
				best = zone_id
				best_volume = box.get_volume()
		anchors[id]["zone"] = best
	for id in zones:
		var box: AABB = zones[id]["_box"]
		zones[id]["aabb"] = [_vec(box.position), _vec(box.size)]  # [posición mínima, tamaño]
		zones[id].erase("_box")
	return {"anchors": anchors, "zones": zones}


func _collect(node: Node, root: Node, scene: String, anchors: Dictionary, zones: Dictionary) -> void:
	if node is ContentAnchor:
		var id := String(node.id)
		if id == "":
			_errors.append("anchor sin id: %s en %s" % [root.get_path_to(node), scene])
		elif anchors.has(id):
			_errors.append("anchor duplicado '%s' (%s y %s)" % [id, anchors[id]["scene"], scene])
		else:
			anchors[id] = {
				"scene": scene, "node_path": str(root.get_path_to(node)),
				"position": _vec(node.world_position()), "kind": String(node.kind),
			}
	elif node is ContentZone:
		var id := String(node.id)
		var box: AABB = node.world_aabb()
		if id == "":
			_errors.append("zona sin id: %s en %s" % [root.get_path_to(node), scene])
		elif zones.has(id):
			_errors.append("zona duplicada '%s' (%s y %s)" % [id, zones[id]["scene"], scene])
		elif box.size == Vector3.ZERO:
			_errors.append("la zona '%s' no tiene un BoxShape3D" % id)
		else:
			zones[id] = {"scene": scene, "node_path": str(root.get_path_to(node)), "_box": box}
	for child in node.get_children():
		_collect(child, root, scene, anchors, zones)


# Las escenas que ninguna otra instancia: solo esas se recorren, así los anchors de una
# sub-escena (la casa dentro de main) se exportan una vez, con la posición donde quedan en el mundo.
func _root_scenes() -> Array[String]:
	var all := _files("res://scenes", ["tscn"])
	var children := {}
	for path in all:
		for dep in ResourceLoader.get_dependencies(path):
			var dep_path := dep.get_slice("::", 2)
			if dep_path.get_extension() == "tscn":
				children[dep_path] = true
	var roots: Array[String] = []
	for path in all:
		if not children.has(path):
			roots.append(path)
	return roots


# --- utilidades ---

# Todos los archivos con esas extensiones bajo una carpeta, ordenados.
func _files(dir: String, extensions: Array) -> Array[String]:
	var result: Array[String] = []
	for entry in ResourceLoader.list_directory(dir):
		var path := dir.path_join(entry)
		if entry.ends_with("/"):
			result.append_array(_files(path, extensions))
		elif entry.get_extension() in extensions:
			result.append(path)
	result.sort()
	return result


func _vec(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


func _write(file: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var f := FileAccess.open(OUT_DIR.path_join(file), FileAccess.WRITE)
	if f == null:
		_errors.append("no pude escribir %s/%s" % [OUT_DIR, file])
		return
	f.store_string(JSON.stringify(data, "  ", true) + "\n")
