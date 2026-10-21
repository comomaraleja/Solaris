class_name Interactable
extends Area3D
## Zona invisible que convierte a su padre en algo con lo que se puede interactuar.
##
## Uso: agregá un nodo Interactable como hijo de cualquier objeto, dale un
## CollisionShape3D (define qué tan cerca hay que estar) y conectá la señal
## `interacted` desde el script del objeto.

## Se emite cuando el jugador aprieta E estando dentro de la zona.
signal interacted(by: Node3D)

## Capa de física 3 ("interactable"), definida en Project Settings.
const LAYER := 1 << 2

## Texto que completa "Presioná E para ...".
@export var prompt := "interactuar"
## Si es false, la zona se ignora (por ejemplo, un objeto ya usado).
@export var enabled := true


func _ready() -> void:
	# La zona no detecta nada por sí sola: es el Interactor del jugador quien la encuentra.
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true


func interact(by: Node3D) -> void:
	if enabled:
		interacted.emit(by)
