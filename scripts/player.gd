extends CharacterBody3D

@export var speed := 5.0
@export var jump_velocity := 5.0
@export var turn_speed := 12.0
@export var mouse_sensitivity := 0.003
@export var min_pitch := deg_to_rad(-60.0)
@export var max_pitch := deg_to_rad(20.0)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var mouse_look := true

@onready var visual: Node3D = $Visual
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	# Evita que la cámara choque con la cápsula del propio jugador.
	spring_arm.add_excluded_object(get_rid())
	_set_mouse_look(true)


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

	if Input.is_action_just_pressed("jump") and is_on_floor():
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
