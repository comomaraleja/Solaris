class_name QuestStep
extends Resource
## Un paso de una quest, con requisitos y efectos explícitos.
## Viven dentro del .tres de la quest. Con esto se puede analizar si la quest es alcanzable.

## Id del paso, único dentro de la quest.
@export var step_id: StringName
## Descripción opcional del estado en este paso (por ejemplo "Hablar con la maga").
## No afecta al juego: la usan la doc y la UI de debug.
@export_multiline var description := ""
## Id del anchor donde ocurre (opcional hasta que existan los anchors).
@export var anchor: StringName
@export_group("Requiere")
@export var requires_flags: Array[StringName] = []
@export var requires_items: Array[ItemStack] = []
@export_group("Efectos")
@export var set_flags: Array[StringName] = []
@export var give: Array[ItemStack] = []
@export var take: Array[ItemStack] = []
