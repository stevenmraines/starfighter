extends Node3D

signal throttle_changed(percentage_of_max_throttle : float)

@export var max_throttle := 1000.0
@export var throttle_increment := 10.0
@export var throttle_speed : Curve
@export var roll_speed := 100.0
@export var roll_increment := 15.0
@export var yaw_speed := 3.0
@export var mouse_pitch_speed := 50.0
@export var joypad_pitch_speed := 250.0
@export var pitch_decay_speed := 100.0
@export var ascend_descend_speed := 500.0
# TODO Implement this
#@export var ascend_descend_decay_speed := 100.0
@export var invert_x := true
@export var invert_y := true

var mouse_movement := Vector2.ZERO
var joypad_movement := Vector2.ZERO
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
	var roll_axis = -global_basis.z.normalized()
	var roll_rotation = delta * roll_speed * roll_direction
	
	if roll_direction != 0:
		global_transform.basis = global_basis.rotated(roll_axis, roll_rotation)
	else:
		pass
		# TODO Make roll angle gradually settle relative to some roll_increment when input stops
		#print(global_basis.y)
	
	############################################################################
	# HANDLE PITCH AND YAW
	############################################################################
	var pitch_axis = basis.x.normalized()
	var pitch_direction = -1 * mouse_movement.y if ! invert_y else mouse_movement.y
	var pitch_speed = mouse_pitch_speed
	var joypad_pitch_axis = Input.get_axis("Pitch Down", "Pitch Up")
	if joypad_pitch_axis != 0:
		pitch_direction = -1 * joypad_pitch_axis if invert_y else joypad_pitch_axis
		pitch_speed = joypad_pitch_speed
	var pitch_rotation = delta * pitch_direction * (1 / pitch_speed)
	global_transform.basis = global_basis.rotated(pitch_axis, pitch_rotation)
	
	var yaw_axis = basis.y.normalized()
	var yaw_direction = Input.get_axis("Yaw Port", "Yaw Starboard")
	if ! invert_x:
		yaw_direction = yaw_direction * -1
	var yaw_rotation = delta * yaw_speed * yaw_direction
	global_transform.basis = global_basis.rotated(yaw_axis, yaw_rotation)
	
	# Make pitch speed gradually return to 0 when input stops
	mouse_movement.y *= 1 / pitch_decay_speed
	
	############################################################################
	# HANDLE VERTICAL ASCEND/DESCEND
	############################################################################
	# FIXME Use get_axis with roll code
	var vertical_direction = Input.get_axis("Descend", "Ascend")
	global_position += global_basis.y * delta * ascend_descend_speed * vertical_direction
	
	############################################################################
	# HANDLE FORWARD MOVEMENT
	############################################################################
	global_position += -global_basis.z * throttle * delta
	
	global_transform.basis = global_basis.orthonormalized()
