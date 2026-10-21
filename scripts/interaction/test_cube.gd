extends StaticBody3D
## Prueba del sistema de interacción: imprime en consola al apretar E.
##
## Es el ejemplo más chico posible de un objeto interactuable:
## un nodo Interactable hijo + conectar su señal `interacted` a una función.


func _ready() -> void:
	# connect() une la señal con nuestra función: cada vez que el Interactable
	# emita `interacted`, Godot va a llamar a _on_interacted.
	$Interactable.interacted.connect(_on_interacted)


# Recibe como parámetro lo mismo que emite la señal: quién interactuó.
func _on_interacted(by: Node3D) -> void:
	# print() escribe en el panel "Output" de Godot (abajo del editor).
	print("¡Interactuaste con el cubo de prueba! (", by.name, ")")
