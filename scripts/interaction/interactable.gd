class_name Interactable
extends Area3D
## Zona invisible que convierte a su padre en algo con lo que se puede interactuar.
##
## Uso: agregá un nodo Interactable como hijo de cualquier objeto, dale un
## CollisionShape3D (define qué tan cerca hay que estar) y conectá la señal
## `interacted` desde el script del objeto.
##
## Ejemplo, en el script del objeto:
##     func _ready():
##         $Interactable.interacted.connect(_on_interacted)
##
##     func _on_interacted(by):
##         print("¡Me usaron!")

# `class_name` registra este script como un tipo nuevo. Gracias a eso se puede
# escribir `Interactable` en otros scripts (por ejemplo, `area is Interactable`)
# y aparece en la lista de nodos al hacer "Agregar nodo".

## Se emite cuando el jugador aprieta E estando dentro de la zona.
## `by` es quien interactuó (el jugador).
signal interacted(by: Node3D)

## Capa de física 3 ("interactable"), definida en Project Settings.
## Las capas son como canales: el Interactor del jugador solo "escucha" esta capa,
## así no confunde estas zonas con paredes, el piso, etc.
## `1 << 2` es el número binario 100 = la tercera capa (la cuenta empieza en 0).
const LAYER := 1 << 2

## Texto que completa "Presioná E para ...".
@export var prompt := "interactuar"
## Si es false, la zona se ignora (por ejemplo, un objeto ya usado).
@export var enabled := true


func _ready() -> void:
	# La zona no detecta nada por sí sola: es el Interactor del jugador quien la encuentra.
	collision_layer = LAYER  # En qué capa "está" esta zona.
	collision_mask = 0       # Qué capas detecta ella: ninguna.
	monitoring = false       # No busca a otros...
	monitorable = true       # ...pero otros sí la pueden encontrar a ella.


# La llama el Interactor cuando el jugador aprieta E.
# Este nodo no sabe qué hacer: solo avisa con la señal, y el objeto decide
# (la puerta se abre, el NPC habla, el ítem se agarra...).
func interact(by: Node3D) -> void:
	if enabled:
		interacted.emit(by)
