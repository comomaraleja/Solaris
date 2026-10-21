extends CanvasLayer
## Interfaz en pantalla (autoload "HUD"): el inventario, el aviso "Presioná E"
## y los mensajes/diálogos.
##
## Es un autoload (Project Settings > Globals): Godot lo crea al arrancar el juego
## y queda disponible desde cualquier script como `HUD`, por ejemplo:
##     HUD.show_message("Hola")
##
## Un CanvasLayer dibuja sus hijos encima del mundo 3D, fijos en la pantalla.

@onready var prompt_panel: PanelContainer = $Bottom/Prompt
@onready var prompt_label: Label = $Bottom/Prompt/Label
@onready var message_panel: PanelContainer = $Bottom/Message
@onready var message_label: Label = $Bottom/Message/Label
@onready var message_timer: Timer = $MessageTimer
@onready var inventory_title: Label = $Inventory/VBox/Title
@onready var inventory_items: Label = $Inventory/VBox/Items


func _ready() -> void:
	# Cuando el temporizador termina, se oculta el mensaje.
	message_timer.timeout.connect(message_panel.hide)
	# Cada vez que cambia el inventario, redibujamos la lista.
	# (GameState es otro autoload y se crea antes que el HUD, así que ya existe acá.)
	GameState.inventory_changed.connect(func(_id, _count): _refresh_inventory())
	_refresh_inventory()


## Muestra el aviso de interacción (el recuadro blanco).
func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_panel.show()


## Oculta el aviso de interacción.
func hide_prompt() -> void:
	prompt_panel.hide()


## Muestra un mensaje durante `duration` segundos.
## Si ya había uno, lo reemplaza y el tiempo empieza de nuevo.
func show_message(text: String, duration := 5.0) -> void:
	message_label.text = text
	message_panel.show()
	message_timer.start(duration)


# Arma el texto del panel de inventario a partir de GameState.
func _refresh_inventory() -> void:
	inventory_title.text = "Inventario (%d)" % GameState.get_total()
	var lines: Array[String] = []
	for id in GameState.inventory:
		lines.append("%s  ×%d" % [GameState.get_item_name(id), GameState.get_count(id)])
	# "\n".join(...) une las líneas con saltos de línea. Si no hay ninguna, muestra "Vacío".
	inventory_items.text = "\n".join(lines) if lines else "Vacío"
