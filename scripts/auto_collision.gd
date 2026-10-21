extends Node3D
## Al arrancar, genera colisión estática a partir de todas las mallas que hay debajo de este nodo.
## Útil para modelos importados que no traen colisión (paredes, pisos, muebles).


func _ready() -> void:
	for mesh_instance: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh_instance.create_trimesh_collision()
