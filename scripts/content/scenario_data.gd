class_name ScenarioData
extends ContentEntity
## Un estado de juego guardado (id `scenario.<slug>`): posición, flags, inventario y progreso de quests.

## Id del anchor donde aparece el jugador.
@export var anchor: StringName
@export var flags: Array[StringName] = []
@export var inventory: Array[ItemStack] = []
## id de quest → id del último paso completado.
@export var quests: Dictionary = {}
