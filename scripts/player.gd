extends CharacterBody3D

@export var speed := 5.0
@export var jump_velocity := 5.0
@export var turn_speed := 12.0
@export var mouse_sensitivity := 0.003
@export var min_pitch := deg_to_rad(-60.0)
@export var max_pitch := deg_to_rad(20.0)
## Segundos de mezcla al pasar de una animación a otra.
@export var animation_blend := 0.15

const ANIM_IDLE := "general/Idle_A"
const ANIM_RUN := "movement/Running_A"
const ANIM_JUMP_START := "movement/Jump_Start"
const ANIM_IN_AIR := "movement/Jump_Idle"
const ANIM_LAND := "movement/Jump_Land"
const ANIM_INTERACT := "general/Interact"
## Animaciones de una sola vez que no se cortan para volver al idle.
const ONE_SHOTS := [ANIM_LAND, ANIM_INTERACT]

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var mouse_look := true
var animation_player: AnimationPlayer
var _was_on_floor := true

@onready var visual: Node3D = $Visual
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	# Evita que la cámara choque con la cápsula del propio jugador.
	spring_arm.add_excluded_object(get_rid())
	_set_mouse_look(true)
	# El modelo es el primer hijo de Visual, así se puede cambiar de personaje sin tocar el script.
	animation_player = KayKitAnimations.attach(visual.get_child(0))
	$Interactor.interacted.connect(_on_interacted)


func _notification(what: int) -> void:
	# En macOS la captura puede fallar si la ventana aún no tenía foco al arrancar.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and mouse_look:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_look:
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		spring_arm.rotation.x = clamp(spring_arm.rotation.x - event.relative.y * mouse_sensitivity, min_pitch, max_pitch)
	elif event.is_action_pressed("ui_cancel"):
		_set_mouse_look(false)
	elif event is InputEventMouseButton and event.pressed:
		_set_mouse_look(true)


func _set_mouse_look(enabled: bool) -> void:
	mouse_look = enabled
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var jumped := Input.is_action_just_pressed("jump") and is_on_floor()
	if jumped:
		velocity.y = jump_velocity

	# El movimiento es relativo a hacia dónde mira la cámara.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (camera_pivot.global_basis * Vector3(input_dir.x, 0, input_dir.y))
	direction.y = 0
	direction = direction.normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		# El modelo de KayKit mira hacia +Z.
		var target_yaw := atan2(direction.x, direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, turn_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
	_update_animation(jumped, direction != Vector3.ZERO)


func _update_animation(jumped: bool, moving: bool) -> void:
	var current := animation_player.current_animation
	if jumped:
		_play(ANIM_JUMP_START)
	elif not is_on_floor():
		# Jump_Start termina solo y deja current_animation vacío: ahí pasa a "en el aire".
		if current != ANIM_JUMP_START:
			_play(ANIM_IN_AIR)
	elif moving:
		_play(ANIM_RUN)
	elif not _was_on_floor:
		_play(ANIM_LAND)
	elif current not in ONE_SHOTS:
		_play(ANIM_IDLE)
	_was_on_floor = is_on_floor()


func _play(animation_name: String) -> void:
	if animation_player.current_animation != animation_name:
		animation_player.play(animation_name, animation_blend)


func _on_interacted(_target: Interactable) -> void:
	if is_on_floor() and velocity.x == 0 and velocity.z == 0:
		_play(ANIM_INTERACT)
