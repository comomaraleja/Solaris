class_name KayKitAnimations
## Le pone las animaciones del pack KayKit Adventurers a un personaje del mismo pack.
##
## Los personajes (Rogue, Mage, Knight...) comparten el esqueleto Rig_Medium con los
## archivos de animaciones, así que las animaciones se pueden reutilizar tal cual.
## Quedan disponibles como "general/Idle_A", "movement/Running_A", etc.

const LIBRARIES := {
	"general": preload("res://Placeholders/KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_General.glb"),
	"movement": preload("res://Placeholders/KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_MovementBasic.glb"),
}

## Animaciones que se repiten en loop (en los archivos originales ninguna viene así).
const LOOPING := ["general/Idle_A", "general/Idle_B", "movement/Running_A", "movement/Running_B",
		"movement/Walking_A", "movement/Walking_B", "movement/Walking_C", "movement/Jump_Idle"]


## Crea un AnimationPlayer como hijo de `model` (la raíz del .glb del personaje) y lo devuelve.
static func attach(model: Node3D) -> AnimationPlayer:
	var animation_player := AnimationPlayer.new()
	model.add_child(animation_player)
	for library_name in LIBRARIES:
		var source: Node = LIBRARIES[library_name].instantiate()
		var library: AnimationLibrary = source.get_node("AnimationPlayer").get_animation_library("")
		source.free()
		animation_player.add_animation_library(library_name, library)
	for animation_name in LOOPING:
		animation_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	return animation_player
