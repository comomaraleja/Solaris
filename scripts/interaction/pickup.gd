extends Node3D
## Objeto que se agrega al inventario (GameState) al apretar E y desaparece.
##
## Para hacer un ítem nuevo: creá su ItemData en content/items/ (clic derecho > Nuevo recurso),
## duplicá una escena de scenes/interactables/pickups/, cambiá el modelo y asignale el ítem en el Inspector.
##
## Estructura:
##   Pickup (este script)
##   ├─ Model        → el modelo 3D (es lo que gira y flota)
##   └─ Interactable → la zona donde aparece "Presioná E para agarrar..."

## El ítem que da (content/items/). Su id es lo que se guarda en el inventario.
@export var item: ItemData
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
	$Interactable.prompt = "agarrar %s" % item.pickup_phrase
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
	GameState.add_item(item.id, amount)
	HUD.show_message("Conseguiste %s." % item.pickup_phrase, 2.5)
	# queue_free() borra este nodo (y sus hijos) al final del frame: el ítem desaparece del mundo.
	queue_free()
