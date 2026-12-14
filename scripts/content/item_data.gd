class_name ItemData
extends ContentEntity
## Un tipo de ítem (id `item.<slug>`). Los ítems del inventario se identifican por este id.

## Cómo se nombra al agarrarlo, con artículo: "el libro", "un hongo".
## En español el artículo depende del ítem, por eso no se arma solo a partir del nombre.
@export var pickup_phrase := ""
## El modelo 3D del ítem (lo usa la doc).
@export var model: PackedScene
@export var stackable := true
@export var tags: Array[StringName] = []
