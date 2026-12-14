class_name DebugOverlay
extends CanvasLayer
## Overlay de debug (F3): muestra el id de cada ContentAnchor sobre el mundo y, en una esquina,
## la zona actual, el anchor más cercano y la posición. Sirve para reportar bugs y charlar sobre el mapa.

const ACTION := &"debug_overlay"

var _label: Label
var _tags: Array[Label3D] = []


func _ready() -> void:
	layer = 100
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F3
		InputMap.action_add_event(ACTION, key)
	_label = Label.new()
	_label.position = Vector2(12, 12)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION):
		visible = not visible
		_set_tags(visible)


func _process(_dt: float) -> void:
	if not visible:
		return
	var snap := World.snapshot()
	var pos: Array = snap.get("position", [0, 0, 0])
	_label.text = "zona: %s\nanchor: %s\npos: %s, %s, %s" % [
		snap.get("zone", "-") if snap.get("zone", "") != "" else "-",
		snap.get("anchor", "-"), pos[0], pos[1], pos[2]]


# Crea (o borra) una etiqueta Label3D sobre cada anchor.
func _set_tags(show_tags: bool) -> void:
	for tag in _tags:
		if is_instance_valid(tag):
			tag.queue_free()
	_tags.clear()
	if not show_tags:
		return
	for anchor in World.anchors():
		var tag := Label3D.new()
		tag.text = String(anchor.id)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.fixed_size = true
		tag.pixel_size = 0.0008
		tag.outline_size = 8
		tag.position = Vector3(0, 0.5, 0)
		anchor.add_child(tag)
		_tags.append(tag)
