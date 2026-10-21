extends Node3D
## Puerta que se abre y se cierra con E. Gira sobre la bisagra (nodo Hinge).
##
## Estructura (ver door.tscn):
##   Door (este script)
##   ├─ Hinge (AnimatableBody3D) → el punto de giro, en el borde de la puerta
##   │  ├─ Model                 → el modelo 3D
##   │  └─ CollisionShape3D      → la parte sólida, gira junto con el modelo
##   └─ Interactable             → la zona donde aparece "Presioná E"
##
## Hinge es un AnimatableBody3D: un cuerpo sólido que se mueve por código
## y empuja al jugador si se lo cruza (un StaticBody3D no debería moverse).

## Ángulo de apertura. Positivo abre hacia -Z (hacia adentro de la casa).
@export var open_angle := 100.0
## Segundos que tarda en abrirse o cerrarse.
@export var open_time := 0.5

var is_open := false
# La animación en curso, guardada para poder cortarla si se aprieta E a mitad de camino.
var _tween: Tween

@onready var hinge: Node3D = $Hinge
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	# Cuando el jugador aprieta E en la zona, se llama a _on_interacted.
	interactable.interacted.connect(_on_interacted)


func _on_interacted(_by: Node3D) -> void:
	is_open = not is_open
	# Cambiamos el texto del aviso según el nuevo estado.
	interactable.prompt = "cerrar la puerta" if is_open else "abrir la puerta"

	# Si la puerta todavía se estaba moviendo, cortamos esa animación
	# para que no compita con la nueva.
	if _tween:
		_tween.kill()

	# Un Tween anima una propiedad de un valor a otro en un tiempo dado.
	# TRANS_CUBIC + EASE_OUT: arranca rápido y frena suave al final, como una puerta real.
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Gira la bisagra (rotation_degrees, solo el eje Y) hasta el ángulo abierto o hasta 0.
	_tween.tween_property(hinge, "rotation_degrees:y", open_angle if is_open else 0.0, open_time)
