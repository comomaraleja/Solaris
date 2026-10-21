extends Node3D
## Puerta que se abre y se cierra con E. Gira sobre la bisagra (nodo Hinge).

## Ángulo de apertura. Positivo abre hacia -Z (hacia adentro de la casa).
@export var open_angle := 100.0
@export var open_time := 0.5

var is_open := false
var _tween: Tween

@onready var hinge: Node3D = $Hinge
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)


func _on_interacted(_by: Node3D) -> void:
	is_open = not is_open
	interactable.prompt = "cerrar la puerta" if is_open else "abrir la puerta"
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(hinge, "rotation_degrees:y", open_angle if is_open else 0.0, open_time)
