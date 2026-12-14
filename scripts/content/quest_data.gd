class_name QuestData
extends ContentEntity
## Una quest (id `quest.<slug>`): quién la da, dónde ocurre y sus pasos.

@export var giver: NpcData
@export var zone: ZoneData
@export var steps: Array[QuestStep] = []
@export var rewards: Array[ItemStack] = []


## Los ítems que hay que tener para completar todos los pasos (por cada ítem, la cantidad máxima pedida).
func required_items() -> Array[ItemStack]:
	var by_id := {}
	for step in steps:
		for stack in step.requires_items:
			var current: ItemStack = by_id.get(stack.item.id)
			if current == null or stack.amount > current.amount:
				by_id[stack.item.id] = stack
	var result: Array[ItemStack] = []
	result.assign(by_id.values())
	return result
