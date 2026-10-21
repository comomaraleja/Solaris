extends Node
## Hace que un modelo se vuelva transparente cuando la cámara está muy cerca,
## para que las copas de los árboles no tapen la vista.
##
## Usa el "distance fade" de los materiales de Godot: cada píxel del modelo se dibuja
## o no según su distancia a la cámara. Con el modo "dither" (tramado) el modelo se
## va agujereando con un patrón fino en vez de volverse semitransparente, que es más
## barato y no tiene problemas de orden de dibujado.
##
## Uso: agregalo como hijo de un objeto que tenga su modelo en un nodo hermano llamado "Model".
##
## Ojo: los materiales de un mismo .gltf son compartidos, así que el efecto se aplica
## a todos los árboles que usan ese modelo (que es lo que queremos).

## Más cerca que esto (en unidades), el modelo es invisible.
@export var fade_start := 2.5
## Más lejos que esto, el modelo se ve completo. Entre ambos valores se va desvaneciendo.
@export var fade_end := 5.0


func _ready() -> void:
	var model: Node3D = get_parent().get_node("Model")
	for mesh_instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		# Cada superficie de la malla tiene su material (por ejemplo, tronco y hojas).
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as BaseMaterial3D
			if material:
				material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				material.distance_fade_min_distance = fade_start
				material.distance_fade_max_distance = fade_end
