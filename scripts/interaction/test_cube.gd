extends StaticBody3D
## Prueba del sistema de interacción: imprime en consola al apretar E.


func _ready() -> void:
	$Interactable.interacted.connect(_on_interacted)


func _on_interacted(by: Node3D) -> void:
	print("¡Interactuaste con el cubo de prueba! (", by.name, ")")
