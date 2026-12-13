class_name WorldUtils
extends RefCounted
## Utilidades de espacio que funcionan con el nodo dentro o fuera del árbol.
## (El export headless instancia las escenas sin agregarlas al árbol, y ahí
## `global_transform` no sirve: hay que acumular las transformaciones a mano.)


## Transformación global de un nodo, acumulando la de sus padres Node3D.
static func global_transform_of(node: Node3D) -> Transform3D:
	var xform := node.transform
	var parent := node.get_parent()
	while parent is Node3D:
		xform = (parent as Node3D).transform * xform
		parent = parent.get_parent()
	return xform
