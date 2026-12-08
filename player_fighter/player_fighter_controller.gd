extends Node3D

signal throttle_changed(percentage_of_max_throttle : float)

@export var max_throttle := 1000.0
@export var throttle_increment := 10.0
@export var throttle_speed : Curve

@export var roll_speed := 100.0
@export var yaw_speed := 3.0

@export var pitch_speed := 20.0
@export var pitch_decay_speed := 100.0
@export var invert_x := true
@export var invert_y := true

var mouse_movement := Vector2.ZERO
var throttle := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event : InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_movement = event.relative


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Close Game"):
		get_tree().quit()


func _physics_process(delta: float) -> void:
	############################################################################
	# THROTTLE UP/DOWN
	############################################################################
	var new_throttle = throttle
	
	if Input.is_action_pressed("Throttle Up"):
		new_throttle += delta * throttle_increment \
			* throttle_speed.sample(new_throttle / max_throttle)
	
	if Input.is_action_pressed("Throttle Down"):
		new_throttle -= delta * throttle_increment \
			* throttle_speed.sample(new_throttle / max_throttle)
	
	new_throttle = clampf(new_throttle, 0, max_throttle)
	
	if throttle != new_throttle:
		throttle_changed.emit((new_throttle / max_throttle) * 100)
	
	throttle = new_throttle
	
	############################################################################
	# HANDLE ROLL
	############################################################################
	var roll_direction = -1 if Input.is_action_pressed("Roll Port") else 0 \
		+ 1 if Input.is_action_pressed("Roll Starboard") else 0
	
	if roll_direction != 0:
		global_transform.basis = global_basis.rotated( \
			-global_basis.z, \
			delta * roll_speed * roll_direction \
		)
	
	# TODO Make roll angle gradually settle relative to some roll_increment when input stops
	
	############################################################################
	# HANDLE PITCH AND YAW
	############################################################################
	if ! invert_x:
		mouse_movement.x = -mouse_movement.x
	
	if ! invert_y:
		mouse_movement.y = -mouse_movement.y
	
	var pitch_axis = basis.x.normalized()
	var pitch_direction = mouse_movement.y
	var pitch_rotation = delta * pitch_direction * (1 / pitch_speed)
	global_transform.basis = global_basis.rotated(pitch_axis, pitch_rotation)
	
	var yaw_axis = basis.y.normalized()
	var yaw_direction = 1 if Input.is_action_pressed("Yaw Port") else 0 \
		+ -1 if Input.is_action_pressed("Yaw Starboard") else 0
	var yaw_rotation = delta * yaw_speed * yaw_direction
	global_transform.basis = global_basis.rotated(yaw_axis, yaw_rotation)
	
	# Make pitch speed gradually return to 0 when input stops
	mouse_movement *= 1 / pitch_decay_speed
	
	############################################################################
	# HANDLE FORWARD MOVEMENT
	############################################################################
	global_position += -global_basis.z * throttle * delta
	
	global_transform.basis = global_basis.orthonormalized()
