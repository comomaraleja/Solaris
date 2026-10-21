extends Node3D
## Objeto que se agrega al inventario (GameState) al apretar E y desaparece.
##
## Para hacer un ítem nuevo: duplicá una escena de scenes/interactables/pickups/,
## cambiá el modelo y ajustá item_id y display_name en el Inspector.
## Si es un tipo de ítem nuevo, sumalo también a GameState.ITEM_NAMES.
##
## Estructura:
##   Pickup (este script)
##   ├─ Model        → el modelo 3D (es lo que gira y flota)
##   └─ Interactable → la zona donde aparece "Presioná E para agarrar..."

## Identificador interno del ítem. Tiene que coincidir con una clave de
## GameState.ITEM_NAMES y con lo que pide el NPC.
@export var item_id := "item"
## Nombre que se muestra al agarrarlo, por ejemplo "el libro" o "un hongo".
@export var display_name := "el objeto"
## Cuántas unidades suma al inventario.
@export var amount := 1
## Si el modelo gira y flota para llamar la atención (útil para ítems tirados en el pasto).
@export var animate := true
## Vueltas por segundo al girar.
@export var spin_speed := 0.3
## Altura (en unidades) que sube y baja al flotar.
@export var bob_height := 0.15

# Tiempo acumulado, para calcular el subir y bajar.
var _time := 0.0

@onready var model: Node3D = $Model
# La altura original del modelo: flota alrededor de este punto.
@onready var _base_y := model.position.y


func _ready() -> void:
	# El aviso se arma con el nombre: "Presioná E para agarrar un hongo".
	$Interactable.prompt = "agarrar %s" % display_name
	$Interactable.interacted.connect(_on_interacted)
	# Cada pickup arranca en un punto distinto de la animación, así no flotan todos sincronizados.
	_time = randf() * TAU


# _process corre una vez por cuadro dibujado: ideal para efectos visuales.
func _process(delta: float) -> void:
	if not animate:
		return
	_time += delta
	model.rotate_y(spin_speed * TAU * delta)  # TAU = una vuelta completa en radianes (2π).
	# sin() oscila entre -1 y 1: el modelo sube y baja suavemente.
	model.position.y = _base_y + sin(_time * 2.0) * bob_height


func _on_interacted(_by: Node3D) -> void:
	GameState.add_item(item_id, amount)
	HUD.show_message("Conseguiste %s." % display_name, 2.5)
	# queue_free() borra este nodo (y sus hijos) al final del frame: el ítem desaparece del mundo.
	queue_free()
