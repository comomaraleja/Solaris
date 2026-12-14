extends CharacterBody3D
## Jugador en tercera persona: movimiento con WASD/flechas, salto, cámara con el mouse
## y animaciones.
##
## Estructura esperada de la escena (ver player.tscn):
##   Player (este script)
##   ├─ CollisionShape3D  → la cápsula física
##   ├─ Visual            → se gira hacia donde camina el personaje
##   │  └─ <modelo>       → cualquier personaje de KayKit (Rogue, Knight, Mage...)
##   ├─ CameraPivot       → gira a los costados con el mouse
##   │  └─ SpringArm3D    → gira arriba/abajo y evita que la cámara atraviese paredes
##   │     └─ Camera3D
##   └─ Interactor        → detecta objetos con los que se puede interactuar

# --- Parámetros ajustables desde el Inspector ---
# @export hace que la variable aparezca en el Inspector de Godot,
# así se puede ajustar sin tocar el código.

## Velocidad al moverse, en unidades por segundo.
@export var speed := 5.0
## Velocidad hacia arriba al saltar. Más alto = salto más alto.
@export var jump_velocity := 5.0
## Qué tan rápido gira el modelo hacia la dirección en la que camina.
@export var turn_speed := 12.0
## Cuántos radianes gira la cámara por cada píxel que se mueve el mouse.
@export var mouse_sensitivity := 0.003
## Límite de la cámara mirando hacia abajo.
@export var min_pitch := deg_to_rad(-60.0)
## Límite de la cámara mirando hacia arriba.
@export var max_pitch := deg_to_rad(20.0)
## Segundos de mezcla al pasar de una animación a otra.
@export var animation_blend := 0.15

# --- Nombres de las animaciones ---
# Vienen de KayKitAnimations: "general/..." y "movement/..." son las dos
# bibliotecas de animaciones del pack. Cambiar acá cambia qué animación se usa.
const ANIM_IDLE := "general/Idle_A"
const ANIM_RUN := "movement/Running_A"
const ANIM_JUMP_START := "movement/Jump_Start"
const ANIM_IN_AIR := "movement/Jump_Idle"
const ANIM_LAND := "movement/Jump_Land"
const ANIM_INTERACT := "general/Interact"
## Animaciones de una sola vez que no se cortan para volver al idle.
const ONE_SHOTS := [ANIM_LAND, ANIM_INTERACT]

# --- Estado interno ---

# La gravedad configurada en el proyecto (9.8 por defecto), así todos los objetos caen igual.
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
# Si el mouse controla la cámara. Esc lo desactiva, un clic lo vuelve a activar.
var mouse_look := true
# Se crea en _ready() con las animaciones del pack.
var animation_player: AnimationPlayer
# Si en el frame anterior estaba en el piso. Sirve para detectar el aterrizaje.
var _was_on_floor := true

# --- Referencias a nodos hijos ---
# $Nombre busca un nodo hijo. @onready espera a que la escena esté lista para buscarlo
# (antes de eso los hijos todavía no existen).
@onready var visual: Node3D = $Visual
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


# _ready() se ejecuta una sola vez, cuando el jugador aparece en la escena.
func _ready() -> void:
	# World y las zonas buscan al jugador por este grupo.
	add_to_group(&"player")
	# Evita que la cámara choque con la cápsula del propio jugador.
	spring_arm.add_excluded_object(get_rid())
	_set_mouse_look(true)
	# El modelo es el primer hijo de Visual, así se puede cambiar de personaje sin tocar el script.
	animation_player = KayKitAnimations.attach(visual.get_child(0))
	# Cuando el Interactor activa algo (al apretar E), hacemos el gesto de interactuar.
	$Interactor.interacted.connect(_on_interacted)


# Godot llama a _notification() con avisos del sistema (foco de la ventana, cierre, etc.).
func _notification(what: int) -> void:
	# En macOS la captura puede fallar si la ventana aún no tenía foco al arrancar.
	# Por eso volvemos a capturar el mouse cada vez que la ventana recibe el foco.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and mouse_look:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# _unhandled_input() recibe cada evento de teclado/mouse que nadie más usó (por ejemplo, la UI).
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_look:
		# event.relative = cuántos píxeles se movió el mouse desde el último evento.
		# Horizontal → gira el pivot a los costados (eje Y).
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		# Vertical → inclina el brazo arriba/abajo (eje X), sin pasar los límites.
		spring_arm.rotation.x = clamp(spring_arm.rotation.x - event.relative.y * mouse_sensitivity, min_pitch, max_pitch)
	elif event.is_action_pressed("ui_cancel"):
		# Esc: soltar el mouse (por ejemplo, para usar otra ventana).
		_set_mouse_look(false)
	elif event is InputEventMouseButton and event.pressed:
		# Cualquier clic: volver a controlar la cámara.
		_set_mouse_look(true)


# Activa o desactiva el control de la cámara con el mouse.
func _set_mouse_look(enabled: bool) -> void:
	mouse_look = enabled
	# CAPTURED oculta el cursor y lo encierra en la ventana; VISIBLE lo libera.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE


# _physics_process() se ejecuta 60 veces por segundo, sincronizado con la física.
# delta = segundos desde la llamada anterior (~0.0167).
func _physics_process(delta: float) -> void:
	# 1) Gravedad: si está en el aire, cada frame cae un poco más rápido.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# 2) Salto: solo en el frame en que se aprieta la tecla y si está apoyado en el piso.
	var jumped := Input.is_action_just_pressed("jump") and is_on_floor()
	if jumped:
		velocity.y = jump_velocity

	# 3) Leer las teclas de movimiento como un vector 2D.
	#    D=(1,0), A=(-1,0), W=(0,-1), S=(0,1). En Godot "adelante" es -Z, por eso W da -1.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	# 4) Convertir ese vector a una dirección en el mundo, según hacia dónde mira la cámara.
	#    Multiplicar por la rotación (basis) del pivot "gira" el vector igual que la cámara,
	#    así W siempre lleva hacia donde estás mirando.
	var direction := (camera_pivot.global_basis * Vector3(input_dir.x, 0, input_dir.y))
	direction.y = 0  # Solo movimiento horizontal.
	direction = direction.normalized()  # Largo 1: la velocidad la pone `speed`.

	if direction:
		# 5a) Hay input: moverse en esa dirección.
		#     Solo tocamos X y Z; Y la manejan la gravedad y el salto.
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		# Girar el modelo hacia donde camina. El modelo de KayKit mira hacia +Z,
		# por eso atan2(x, z) da el ángulo correcto.
		var target_yaw := atan2(direction.x, direction.z)
		# lerp_angle acerca el ángulo actual al objetivo de a poco (giro suave)
		# y siempre por el camino más corto.
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, turn_speed * delta)
	else:
		# 5b) Sin input: frenar. move_toward acerca el valor a 0 sin pasarse.
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	# 6) Mover al personaje según `velocity`. Si choca, se desliza por la superficie
	#    en vez de frenar en seco. También actualiza is_on_floor().
	move_and_slide()

	# 7) Elegir la animación según lo que pasó en este frame.
	_update_animation(jumped, direction != Vector3.ZERO)


# Decide qué animación corresponde. El orden de los if es la prioridad:
# saltar > estar en el aire > moverse > aterrizar > quedarse quieto.
func _update_animation(jumped: bool, moving: bool) -> void:
	var current := animation_player.current_animation
	if jumped:
		_play(ANIM_JUMP_START)
	elif not is_on_floor():
		# Jump_Start termina solo y deja current_animation vacío: ahí pasa a "en el aire".
		# Si se cae de un borde sin saltar, va directo a "en el aire".
		if current != ANIM_JUMP_START:
			_play(ANIM_IN_AIR)
	elif moving:
		_play(ANIM_RUN)
	elif not _was_on_floor:
		# Estaba en el aire el frame anterior y ahora en el piso: acaba de aterrizar.
		_play(ANIM_LAND)
	elif current not in ONE_SHOTS:
		# Quieto. Si se está reproduciendo una animación de una sola vez (aterrizar,
		# interactuar), la dejamos terminar; cuando termina, current queda vacío y entra acá.
		_play(ANIM_IDLE)
	_was_on_floor = is_on_floor()


# Reproduce una animación solo si no es la que ya está sonando
# (si no, la reiniciaría en cada frame y se quedaría congelada en el primer cuadro).
func _play(animation_name: String) -> void:
	if animation_player.current_animation != animation_name:
		# El segundo parámetro es el tiempo de mezcla con la animación anterior.
		animation_player.play(animation_name, animation_blend)


# Se llama cuando el Interactor activa algo (al apretar E cerca de un objeto).
func _on_interacted(_target: Interactable) -> void:
	# Solo hacemos el gesto si está quieto y en el piso; corriendo se vería raro.
	if is_on_floor() and velocity.x == 0 and velocity.z == 0:
		_play(ANIM_INTERACT)
