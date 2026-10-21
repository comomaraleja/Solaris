extends CanvasLayer
## Interfaz en pantalla (autoload "HUD"): el aviso "Presioná E" y los mensajes/diálogos.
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


func _ready() -> void:
	# Cuando el temporizador termina, se oculta el mensaje.
	message_timer.timeout.connect(message_panel.hide)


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
