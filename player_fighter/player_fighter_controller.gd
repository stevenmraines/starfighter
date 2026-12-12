extends CharacterBody3D

signal throttle_changed(percentage_of_max_throttle : float)
signal laser_overheat_changed(percentage_of_max_laser_overheat : float)
signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, target : Node3D, firer : Node3D)
signal target_selected(target : Node3D)
signal target_cleared(target : Node3D)
signal targets_cycled

@export_category("Movement")
@export var max_throttle := 1000.0
@export var throttle_increment := 10.0
@export var throttle_speed : Curve
@export_range(0.0, 100.0, 5.0) var throttle_boost_activation_percentage := 90.0
@export var roll_speed := 100.0
@export var roll_snap_increment := 15.0
@export var roll_snap_duration := 0.2
@export var yaw_speed := 3.0
@export var yaw_decay_speed := 0.95
@export var mouse_pitch_speed := 50.0
@export var joypad_pitch_speed := 250.0
@export var pitch_decay_speed := 100.0
@export var ascend_descend_speed := 500.0
@export var level_out_duration := 1.0
@export var velocity_decay_speed := 50.0
@export var invert_x := true
@export var invert_y := true

@export_category("Weapons")
@export var laser_bolt_scene : PackedScene
@export var laser_fire_rate := 0.5
@export var laser_overheat_amount := 4.0
@export var laser_cooldown_rate := 2.0
@export_range(0.0, 1.0, 0.01) var targeting_dot_product_threshold := 0.95

@onready var laser_tl := $LaserTL
@onready var laser_tr := $LaserTR
@onready var laser_bl := $LaserBL
@onready var laser_br := $LaserBR
@onready var laser_cross_point := $LaserCrossPoint
@onready var target_select_shapecast := $TargetSelectShapecast
@onready var target_candidate_highlight_shader := load("res://shaders/target_candidate.gdshader")
@onready var target_shader := load("res://shaders/targeted.gdshader")

# Timers
@onready var laser_fire_rate_timer := $Timers/LaserFireRateTimer
@onready var laser_overheat_timer := $Timers/LaserOverheatTimer
@onready var throttle_up_sfx_timer := $Timers/ThrottleUpSFXTimer
@onready var throttle_down_sfx_timer := $Timers/ThrottleDownSFXTimer
@onready var roll_snap_timer := $Timers/RollSnapTimer

# Audio
@onready var laser_bolt_sfx_player := $SFXPlayers/LaserBoltSFXPlayer
@onready var throttle_up_sfx_player := $SFXPlayers/ThrottleUpSFXPlayer
@onready var throttle_down_sfx_player := $SFXPlayers/ThrottleDownSFXPlayer
@onready var laser_overheat_sfx_player := $SFXPlayers/LaserOverheatSFXPlayer
@onready var laser_cooldown_begin_sfx_player := $SFXPlayers/LaserCooldownBeginSFXPlayer
@onready var boost_sfx_player := $SFXPlayers/BoostSFXPlayer
@onready var ascend_sfx_player := $SFXPlayers/AscendSFXPlayer
@onready var descend_sfx_player := $SFXPlayers/DescendSFXPlayer

# Movement
var mouse_movement := Vector2.ZERO
var joypad_movement := Vector2.ZERO
var throttle := 0.0
var initial_pitch := 0.0
var initial_roll := 0.0
var previous_roll_direction := 0.0
var roll_tween : Tween
var yaw_direction := 0.0

# Weapons
var laser_bolts := []
var current_laser_index := 0
var laser_indices := {}
var laser_heat := 0.0
var target_candidates := []
var target : Node3D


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
		# FIXME Kill this tween if we touch the controls, like we're doing with the roll tween
		var tween = get_tree().create_tween()
		tween.set_parallel()
		tween.tween_property(self, "rotation:x", initial_pitch, level_out_duration)
		tween.tween_property(self, "rotation:z", initial_roll, level_out_duration)
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Clear Target"):
		if target:
			target.material.next_pass = null
		target_cleared.emit(target)
		target = null
		get_viewport().set_input_as_handled()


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
	var throttling_up = false
	var throttling_down = false
	
	if Input.is_action_pressed("Throttle Up"):
		new_throttle += delta * throttle_increment \
			* throttle_speed.sample(new_throttle / max_throttle)
		throttling_up = true
	
	if Input.is_action_pressed("Throttle Down"):
		new_throttle -= delta * throttle_increment \
			* throttle_speed.sample(new_throttle / max_throttle)
		throttling_down = true
	
	new_throttle = clampf(new_throttle, 0, max_throttle)
	
	if throttle != new_throttle:
		throttle_changed.emit((new_throttle / max_throttle) * 100)
	
	throttle = new_throttle
	
	if throttling_up and throttle < max_throttle and (throttle / max_throttle) * 100 >= 55 and throttle_up_sfx_timer.time_left == 0:
		throttle_up_sfx_player.play()
		throttle_up_sfx_timer.start()
	
	if throttling_down and throttle > 0 and (throttle / max_throttle) * 100 < 65 and throttle_down_sfx_timer.time_left == 0:
		throttle_down_sfx_player.play()
		throttle_down_sfx_timer.start()
	
	# FIXME Really, the speed boost effect should be tied to your actual speed, not just what the throttle is set to
	if throttling_up and (throttle / max_throttle) * 100 >= throttle_boost_activation_percentage \
			and ! boost_sfx_player.playing:
		# FIXME This seems buggy, doesn't always play when you'd expect
		boost_sfx_player.play()
	
	if throttling_down and (throttle / max_throttle) * 100 < throttle_boost_activation_percentage \
			and boost_sfx_player.playing:
		Util.fade_out_volume(boost_sfx_player, Tween.TRANS_LINEAR, Tween.EASE_OUT, 1.5)
	
	############################################################################
	# HANDLE ROLL
	############################################################################
	var roll_direction = Input.get_axis("Roll Port", "Roll Starboard")
	var roll_axis = -global_basis.z.normalized()
	var roll_rotation = delta * roll_speed * roll_direction
	
	if roll_direction != 0:
		# We're still rolling
		# FIXME Do we need a timer for this? Wouldn't a tween make more sense? Wait, why did I do a tween AND a timer??
		if roll_snap_timer.time_left > 0:
			roll_snap_timer.stop()
			if roll_tween and roll_tween.is_running():
				roll_tween.kill()
		global_transform.basis = global_basis.rotated(roll_axis, roll_rotation)
		previous_roll_direction = roll_direction
	elif previous_roll_direction != 0 and roll_snap_timer.time_left == 0:
		# We've finished rolling, time to snap
		var up_diff = rad_to_deg(acos(global_basis.y.dot(Vector3.UP)))
		var mod = fmod(up_diff, roll_snap_increment)
		if mod != 0:
			# FIXME This is still a bit buggy sometimes, seems like it happens when the pitch is not leveled out
			var right_diff = rad_to_deg(acos(global_basis.x.dot(Vector3.UP)))
			var to_left = right_diff < 90.0
			var num_of_roll_snap_increments = roundi(up_diff / roll_snap_increment)
			var roll_angle = roll_snap_increment * num_of_roll_snap_increments
			#print("up_diff: %f, to_left: %s, num_snap_inc: %d, angle: %f" % [up_diff, "true" if to_left else "false", num_of_roll_snap_increments, roll_angle])
			roll_angle *= 1 if to_left else -1
			roll_tween = get_tree().create_tween()
			roll_tween.tween_property(self, "rotation:z", deg_to_rad(roll_angle), roll_snap_duration) \
				# TODO This would look good on pitch and yaw as well maybe
				.set_trans(Tween.TRANS_SPRING) \
				.set_ease(Tween.EASE_OUT)
			roll_snap_timer.start(roll_snap_duration)
			previous_roll_direction = 0
	
	############################################################################
	# HANDLE PITCH AND YAW
	############################################################################
	var pitch_axis = global_basis.x
	var pitch_direction = -1 * mouse_movement.y if ! invert_y else mouse_movement.y
	var pitch_speed = mouse_pitch_speed
	var joypad_pitch_axis = Input.get_axis("Pitch Down", "Pitch Up")
	if joypad_pitch_axis != 0:
		pitch_direction = -1 * joypad_pitch_axis if invert_y else joypad_pitch_axis
		pitch_speed = joypad_pitch_speed
	var pitch_rotation = delta * pitch_direction * (1 / pitch_speed)
	global_transform.basis = global_basis.rotated(pitch_axis, pitch_rotation)
	
	var yaw_axis = global_basis.y
	if Input.is_action_pressed("Yaw Port"):
		# FIXME Invert x is broken
		yaw_direction = -1 * -1 if ! invert_x else 1
	if Input.is_action_pressed("Yaw Starboard"):
		yaw_direction = 1 * -1 if ! invert_x else 1
	if absf(yaw_direction) >= 0.05:
		var yaw_rotation = delta * yaw_speed * yaw_direction
		global_transform.basis = global_basis.rotated(yaw_axis, yaw_rotation)
		yaw_direction *= yaw_decay_speed
	else:
		yaw_direction = 0
	
	# Make pitch speed gradually return to 0 when input stops
	mouse_movement.y *= 1 / pitch_decay_speed
	
	############################################################################
	# HANDLE VERTICAL ASCEND/DESCEND
	############################################################################
	var vertical_direction = Input.get_axis("Descend", "Ascend")
	# TODO Maybe this should slowly tween you into a leveled out orientation?
	velocity += delta * global_basis.y * ascend_descend_speed * vertical_direction
	
	if vertical_direction > 0 and ! ascend_sfx_player.playing:
		ascend_sfx_player.play()
	
	if vertical_direction < 0 and ! descend_sfx_player.playing:
		descend_sfx_player.play()
	
	if vertical_direction == 0 and (ascend_sfx_player.playing or descend_sfx_player.playing):
		ascend_sfx_player.stop()
		descend_sfx_player.stop()
	
	############################################################################
	# HANDLE FORWARD MOVEMENT
	############################################################################
	velocity += -global_basis.z * throttle * delta
	
	############################################################################
	# HANDLE TARGETING
	############################################################################
	target_select_shapecast.force_shapecast_update()
	if target_select_shapecast.is_colliding():
		# Targeting will grab anything hit by the shapecast cone and then select
		# what it thinks is the "best" target by comparing the distance to the
		# player and the dot product between the reticle and the object being targeted.
		for i in range(target_candidates.size()):
			var candidate = target_candidates[i].collider
			if candidate != target:
				candidate.material.next_pass = null
		target_candidates.clear()
		
		# First we need to get all the target candidates and their data
		# FIXME Our shapecast is colliding at positions that makes it hard to predict what object will be selected, might be better to just grab every object visible to the camera with a raycast and not worry about distance
		for i in range(target_select_shapecast.get_collision_count()):
			var collider = target_select_shapecast.get_collider(i)
			var collider_distance = (collider.global_position - target_select_shapecast.global_position).length()
			var collision_point = target_select_shapecast.get_collision_point(i)
			var to_collider = (collision_point - target_select_shapecast.global_position).normalized()
			var shapecast_length = _get_target_select_shapecast_length()
			var to_shapecast_end = ((target_select_shapecast.global_position \
				+ -target_select_shapecast.global_basis.z * shapecast_length) - target_select_shapecast.global_position).normalized()
			var collider_dot = to_shapecast_end.dot(to_collider)
			
			var collider_data = {
				"collider": collider,
				"distance": collider_distance,
				"dot": collider_dot,
			}
			
			if ! target:
				target_candidates.append(collider_data)
				var shader_mat = ShaderMaterial.new()
				shader_mat.shader = target_candidate_highlight_shader
				collider.material.next_pass = shader_mat
		
		if Input.is_action_just_released("Target Ahead"):
			# Clear old target first, if it exists
			if target:
				target.material.next_pass = null
			
			target = _choose_target()
			
			if target:
				target_selected.emit(target)
				var target_shader_material = ShaderMaterial.new()
				target_shader_material.shader = target_shader
				target.material.next_pass = target_shader_material
	
	############################################################################
	# APPLY VELOCITY AND CHECK FOR COLLISIONS
	############################################################################
	global_transform.basis = global_basis.orthonormalized()
	
	velocity = lerp(velocity, Vector3.ZERO, delta * velocity_decay_speed)
	
	var collisions = move_and_collide(velocity * delta)
	
	if collisions:
		for i in range(collisions.get_collision_count()):
			var normal = collisions.get_normal(i)
			var collision_speed = velocity.length()
			var collision_rotation = deg_to_rad(90) * delta * collision_speed
			velocity = velocity.bounce(normal)
			# FIXME Figure out a more sophisticated way to get this rotation
			global_transform.basis = global_basis.rotated(velocity.normalized(), collision_rotation)


func _spawn_in_laser_bolts() -> void:
	for i in range(4):
		var laser_bolt = laser_bolt_scene.instantiate()
		laser_bolts.append(laser_bolt)
		laser_bolt.visible = false


func _can_fire_laser() -> bool:
	return laser_fire_rate_timer.time_left == 0 \
		and laser_overheat_timer.time_left == 0


func _fire_laser() -> void:
	laser_fire_rate_timer.start()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()
	
	var laser_bolt = laser_bolts.pop_back() as LaserBolt
	current_laser_index += 1
	
	if current_laser_index >= laser_indices.size():
		current_laser_index = 0
	
	laser_fired.emit( \
		laser_bolt, \
		laser_indices[current_laser_index], \
		target if target else laser_cross_point, \
		self \
	)
	laser_bolt_sfx_player.play()
	laser_heat = min(100, laser_heat + laser_overheat_amount)
	laser_overheat_changed.emit(laser_heat)
	
	if laser_heat >= 100:
		laser_overheat_timer.start()
		laser_overheat_sfx_player.play()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()


func _on_laser_overheat_timer_timeout():
	laser_cooldown_begin_sfx_player.play()


func _get_target_select_shapecast_length() -> float:
	var shapecast_length = 0.0
	for i in range(target_select_shapecast.shape.points.size()):
		var point = target_select_shapecast.shape.points[i]
		var point_length = absf(point.z)
		if point_length > shapecast_length:
			shapecast_length = point_length
	return shapecast_length


func _choose_target() -> Node3D:
	var chosen_target : Node3D = null
	
	if target_candidates.size() == 0:
		return chosen_target
	
	var target_closest_to_player : Dictionary
	var target_closest_to_reticle : Dictionary
	
	for i in range(target_candidates.size()):
		var candidate = target_candidates[i]
		
		if ! target_closest_to_player or candidate.distance < target_closest_to_player.distance:
			target_closest_to_player = candidate
		
		if ! target_closest_to_reticle or candidate.dot > target_closest_to_reticle.dot:
			target_closest_to_reticle = candidate
	
	if target_closest_to_reticle.dot > targeting_dot_product_threshold:
		chosen_target = target_closest_to_reticle.collider
	else:
		chosen_target = target_closest_to_player.collider
	
	return chosen_target
