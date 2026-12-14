class_name KayKitAnimations
## Le pone las animaciones del pack KayKit Adventurers a un personaje del mismo pack.
##
## Los personajes (Rogue, Mage, Knight...) comparten el esqueleto Rig_Medium con los
## archivos de animaciones, así que las animaciones se pueden reutilizar tal cual.
## Quedan disponibles como "general/Idle_A", "movement/Running_A", etc.
##
## Uso: animation_player = KayKitAnimations.attach($Visual/Rogue)

# Este script no extiende ningún nodo: es solo un contenedor de una función estática,
# que se llama con el nombre de la clase sin crear nada (KayKitAnimations.attach(...)).

# Los archivos de animaciones del pack. preload los carga al compilar el script.
# La clave ("general", "movement") es el prefijo con el que después se nombra cada animación.
const LIBRARIES := {
	"general": preload("res://assets/models/placeholders/KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_General.glb"),
	"movement": preload("res://assets/models/placeholders/KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_MovementBasic.glb"),
}

## Animaciones que se repiten en loop (en los archivos originales ninguna viene así).
const LOOPING := ["general/Idle_A", "general/Idle_B", "movement/Running_A", "movement/Running_B",
		"movement/Walking_A", "movement/Walking_B", "movement/Walking_C", "movement/Jump_Idle"]


## Crea un AnimationPlayer como hijo de `model` (la raíz del .glb del personaje) y lo devuelve.
static func attach(model: Node3D) -> AnimationPlayer:
	var animation_player := AnimationPlayer.new()
	# Las animaciones apuntan a "Rig_Medium/Skeleton3D:<hueso>". Por defecto el AnimationPlayer
	# busca esas rutas desde su padre, así que lo ponemos como hijo directo del modelo.
	model.add_child(animation_player)

	for library_name in LIBRARIES:
		# Cada .glb de animaciones es una escena con un maniquí y su propio AnimationPlayer.
		# La instanciamos solo para sacarle la biblioteca de animaciones ("" = la biblioteca
		# por defecto) y después la borramos.
		var source: Node = LIBRARIES[library_name].instantiate()
		var library: AnimationLibrary = source.get_node("AnimationPlayer").get_animation_library("")
		source.free()
		animation_player.add_animation_library(library_name, library)

	# Las animaciones son recursos compartidos: cambiarles el loop acá
	# lo cambia para todos los personajes que las usan (que es lo que queremos).
	for animation_name in LOOPING:
		animation_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	return animation_player
