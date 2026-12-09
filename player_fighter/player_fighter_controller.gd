extends Node3D

signal throttle_changed(percentage_of_max_throttle : float)
signal laser_overheat_changed(percentage_of_max_laser_overheat : float)
signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, target : Node3D, firer : Node3D)

@export_category("Movement")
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
@export var level_out_duration := 1.0
# TODO Implement this
#@export var ascend_descend_decay_speed := 100.0
@export var invert_x := true
@export var invert_y := true

@export_category("Weapons")
@export var laser_bolt_scene : PackedScene
@export var laser_fire_rate := 0.5
@export var laser_overheat_amount := 4.0
@export var laser_cooldown_rate := 2.0

@onready var laser_tl := $LaserTL
@onready var laser_tr := $LaserTR
@onready var laser_bl := $LaserBL
@onready var laser_br := $LaserBR
@onready var laser_cross_point := $LaserCrossPoint
@onready var laser_fire_rate_timer := $LaserFireRateTimer
@onready var laser_overheat_timer := $LaserOverheatTimer

# Movement
var mouse_movement := Vector2.ZERO
var joypad_movement := Vector2.ZERO
var throttle := 0.0
var initial_pitch := 0.0
var initial_roll := 0.0

# Weapons
var laser_bolts := []
var current_laser_index := 0
var laser_indices := {}
var laser_heat := 0.0


func _ready() -> void:
	laser_indices = {
		0: laser_tl,
		1: laser_tr,
		2: laser_bl,
		3: laser_br,
	}
	_spawn_in_laser_bolts()


func _input(event : InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_movement = event.relative


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Close Game"):
		get_tree().quit()
	
	if event.is_action_released("Boost Laser Cooldown") \
			and laser_heat > 0 \
			and laser_overheat_timer.time_left == 0:
		laser_heat = max(0, laser_heat - laser_cooldown_rate)
		laser_overheat_changed.emit(laser_heat)
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Level Out"):
		var tween = get_tree().create_tween()
		tween.tween_property(self, "rotation:x", initial_pitch, level_out_duration)
		tween.tween_property(self, "rotation:z", initial_roll, level_out_duration)


func _physics_process(delta: float) -> void:
	############################################################################
	# HANDLE LASER COOLDOWN
	############################################################################
	if laser_overheat_timer.time_left == 0 and laser_heat > 0:
		laser_heat = max(0, laser_heat - delta * laser_cooldown_rate)
		laser_overheat_changed.emit(laser_heat)
	
	############################################################################
	# HANDLE LASER FIRE
	############################################################################
	if Input.is_action_pressed("Fire Primary Weapon") and _can_fire_laser():
		_fire_laser()
	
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
	var roll_direction = Input.get_axis("Roll Port", "Roll Starboard")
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
	var vertical_direction = Input.get_axis("Descend", "Ascend")
	global_position += global_basis.y * delta * ascend_descend_speed * vertical_direction
	
	############################################################################
	# HANDLE FORWARD MOVEMENT
	############################################################################
	global_position += -global_basis.z * throttle * delta
	
	global_transform.basis = global_basis.orthonormalized()


func _spawn_in_laser_bolts() -> void:
	for i in range(4):
		var laser_bolt = laser_bolt_scene.instantiate()
		laser_bolts.append(laser_bolt)
		laser_bolt.visible = false


func _can_fire_laser() -> bool:
	return laser_fire_rate_timer.time_left == 0 \
		and laser_overheat_timer.time_left == 0


# FIXME This doesn't seem to work while throttle is above 0 for some reason
func _fire_laser() -> void:
	laser_fire_rate_timer.start()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()
	
	var laser_bolt = laser_bolts.pop_back() as LaserBolt
	current_laser_index += 1
	
	if current_laser_index >= laser_indices.size():
		current_laser_index = 0
	
	laser_fired.emit(laser_bolt, laser_indices[current_laser_index], laser_cross_point, self)
	
	laser_heat = min(100, laser_heat + laser_overheat_amount)
	laser_overheat_changed.emit(laser_heat)
	
	if laser_heat >= 100:
		laser_overheat_timer.start()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()
