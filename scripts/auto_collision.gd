extends Node3D
## Al arrancar, genera colisión estática a partir de todas las mallas que hay debajo de este nodo.
## Útil para modelos importados que no traen colisión (paredes, pisos, muebles).
##
## En house.tscn está en el nodo "Structure": todo lo que pongas adentro
## (paredes, piso, techo, mesa) se vuelve sólido sin dibujar las colisiones a mano.
##
## Ojo: la colisión se crea al ejecutar el juego, así que en el editor no se ve.

func _ready() -> void:
	# find_children busca todos los nodos MeshInstance3D debajo de este, a cualquier profundidad.
	# Argumentos: patrón de nombre ("*" = cualquiera), tipo, recursivo, solo nodos "propios".
	# El último va en false para incluir los nodos de adentro de los modelos instanciados.
	for mesh_instance: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		# Crea un StaticBody3D hijo con una forma que copia exactamente los triángulos de la malla.
		# Es precisa pero cara: ideal para cosas que no se mueven, mala para objetos móviles.
		mesh_instance.create_trimesh_collision()
