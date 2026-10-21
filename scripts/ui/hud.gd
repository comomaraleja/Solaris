extends CanvasLayer
## Interfaz en pantalla (autoload "HUD"): el aviso "Presioná E" y los mensajes/diálogos.

@onready var prompt_panel: PanelContainer = $Bottom/Prompt
@onready var prompt_label: Label = $Bottom/Prompt/Label
@onready var message_panel: PanelContainer = $Bottom/Message
@onready var message_label: Label = $Bottom/Message/Label
@onready var message_timer: Timer = $MessageTimer


func _ready() -> void:
	message_timer.timeout.connect(message_panel.hide)


func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_panel.show()


func hide_prompt() -> void:
	prompt_panel.hide()


## Muestra un mensaje durante `duration` segundos.
func show_message(text: String, duration := 5.0) -> void:
	message_label.text = text
	message_panel.show()
	message_timer.start(duration)
