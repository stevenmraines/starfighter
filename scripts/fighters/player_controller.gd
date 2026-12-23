extends CharacterBody3D

signal direction_changed(direction_vector : Vector2)
signal throttle_changed(percentage_of_max_throttle : float)
signal laser_overheat_changed(percentage_of_max_laser_overheat : float)
signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, default_target : Node3D, firer : Node3D)
signal targeting_button_pressed
signal targeting_button_released
signal target_cleared
#signal targets_cycled
signal damage_taken(health : float, damage : float)

@export var health := 100.0
@export_enum("X-Wing", "TIE Fighter") var ship_type := "X-Wing"

@export_category("Controls")
# TODO Rename a bunch of these vars to match these subgroups, and generally just clean up and rename a lot of these vars, shorten things up, etc.
@export_subgroup("Free Look Sensitivity", "free_look_sensitivity_")
@export var mouse_free_look_yaw_speed := 2.0
@export var mouse_free_look_pitch_speed := 2.0
@export var joypad_free_look_yaw_speed := 2.0
@export var joypad_free_look_pitch_speed := 2.0
@export_subgroup("Free Look Limits", "free_look_")
@export var free_look_pitch_min_deg := -60.0
@export var free_look_pitch_max_deg := 90.0
@export var free_look_yaw_min_deg := -135.0
@export var free_look_yaw_max_deg := 135.0

@export_category("Movement")
@export var collision_damage := 10.0
@export var max_throttle := 1000.0
@export_subgroup("Throttle", "throttle")
@export var throttle_increment := 10.0
@export var throttle_speed : Curve
@export_range(0.0, 100.0, 5.0) var throttle_boost_activation_percentage := 90.0
@export_subgroup("Roll", "roll")
@export var roll_speed := 100.0
@export var roll_snap_increment := 15.0
@export var roll_snap_duration := 0.2
@export var mouse_yaw_speed := 3.0
@export var joypad_yaw_speed := 3.0
@export_subgroup("Yaw", "yaw")
@export var yaw_decay_speed := 0.95
@export var mouse_pitch_speed := 50.0
@export var joypad_pitch_speed := 250.0
@export_subgroup("Pitch", "pitch")
@export var pitch_decay_speed := 100.0
@export var ascend_descend_speed := 500.0
@export var level_out_duration := 1.0
@export var velocity_decay_speed := 50.0
@export_subgroup("Follow Target Parent", "follow_target_parent_")
@export var follow_target_parent_yaw_rot_deg := 15.0
@export var follow_target_parent_pitch_rot_deg := 15.0
@export var follow_target_parent_roll_rot_deg := 15.0
@export var follow_target_parent_throttle_distance := 1.0
@export var follow_target_parent_recenter_duration := 0.15

@export_category("Weapons")
@export_subgroup("Lasers", "laser_")
@export var laser_bolt_scene : PackedScene
@export var laser_fire_rate := 0.5
@export var laser_overheat_amount := 4.0
@export var laser_cooldown_rate := 2.0
@export_range(1.0, 10000.0) var targeting_range := 1000.0

@onready var x_wing_fp_mesh := $Meshes/XWing/FirstPersonMesh
@onready var x_wing_tp_mesh := $Meshes/XWing/ThirdPerson
@onready var tie_fighter_fp_mesh := $Meshes/TieFighter/FirstPersonMesh
@onready var tie_fighter_tp_mesh := $Meshes/TieFighter/ThirdPersonMesh
@onready var pcam_noise_manager := $PCamNoiseManager
@onready var pcam_parent := $PCamParent
@onready var pcam := $PCamParent/PCam
@onready var distant_third_person_pcam := $DistantThirdPersonPCamParent/DistantThirdPersonPCam
@onready var close_third_person_pcam := $CloseThirdPersonPCamParent/CloseThirdPersonPCam
@onready var pcam_follow_target_parent := $PCamFollowTargetParent
@onready var pcam_follow_target := $PCamFollowTargetParent/PCamFollowTarget
@onready var x_wing_laser_1 := $LaserSpawnPoints/XWing/Laser1
@onready var x_wing_laser_2 := $LaserSpawnPoints/XWing/Laser2
@onready var x_wing_laser_3 := $LaserSpawnPoints/XWing/Laser3
@onready var x_wing_laser_4 := $LaserSpawnPoints/XWing/Laser4
@onready var tie_fighter_laser_1 := $LaserSpawnPoints/TieFighter/Laser1
@onready var tie_fighter_laser_2 := $LaserSpawnPoints/TieFighter/Laser2
@onready var laser_cross_point := $LaserCrossPoint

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

# Controls
var invert_x := false
var invert_y := false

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

var fp_mesh : Node3D
var tp_mesh : Node3D
var current_pcam_index := 0
var pcam_parent_initial_orientation : Basis
var pcam_follow_target_starting_z := 0.0
var follow_target_parent_initial_orientation : Basis
var follow_target_parent_yaw_recenter_tween : Tween
var follow_target_parent_pitch_recenter_tween : Tween
var follow_target_parent_roll_recenter_tween : Tween
var follow_target_parent_throttle_recenter_tween : Tween

const PCAM_INDEX := 0
const CLOSE_THIRD_PERSON_PCAM_INDEX := 1
const DISTANT_THIRD_PERSON_PCAM_INDEX := 2


func _ready() -> void:
	if ship_type == "X-Wing":
		fp_mesh = x_wing_fp_mesh
		tp_mesh = x_wing_tp_mesh
		tie_fighter_fp_mesh.visible = false
		tie_fighter_tp_mesh.visible = false
		laser_indices = {
			0: x_wing_laser_1,
			1: x_wing_laser_2,
			2: x_wing_laser_3,
			3: x_wing_laser_4,
		}
	else:
		fp_mesh = tie_fighter_fp_mesh
		tp_mesh = tie_fighter_tp_mesh
		x_wing_fp_mesh.visible = false
		x_wing_tp_mesh.visible = false
		laser_indices = {
			0: tie_fighter_laser_1,
			1: tie_fighter_laser_2,
		}
	fp_mesh.visible = true
	tp_mesh.visible = false
	_spawn_in_laser_bolts()
	pcam_parent_initial_orientation = pcam_parent.basis
	follow_target_parent_initial_orientation \
		= pcam_follow_target_parent.basis
	pcam_follow_target_starting_z = pcam_follow_target.position.z


func _input(event : InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_movement = event.relative


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Toggle Free Look"):
		if ! _is_free_look_active():
			pcam.look_at_mode = PhantomCamera3D.LookAtMode.NONE
		else:
			pcam.look_at_mode = PhantomCamera3D.LookAtMode.MIMIC
			pcam_parent.basis = pcam_parent_initial_orientation
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Boost Laser Cooldown") \
			and laser_heat > 0 \
			and laser_overheat_timer.time_left == 0:
		laser_heat = max(0, laser_heat - laser_cooldown_rate)
		laser_overheat_changed.emit(laser_heat)
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Level Out") and ! _is_free_look_active():
		# FIXME Kill this tween if we touch the controls, like we're doing with the roll tween
		var tween = get_tree().create_tween()
		tween.set_parallel()
		tween.tween_property(self, "rotation:x", initial_pitch, level_out_duration)
		tween.tween_property(self, "rotation:z", initial_roll, level_out_duration)
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Target Ahead"):
		targeting_button_released.emit()
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Clear Target"):
		target_cleared.emit()
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Switch Camera"):
		_switch_camera()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	############################################################################
	# HANDLE FREE LOOK
	############################################################################
	if _is_free_look_active():
		joypad_movement = Input.get_vector("Yaw Port", "Yaw Starboard", "Pitch Down", "Pitch Up")
		var is_mouse_in_use = mouse_movement != Vector2.ZERO
		var free_yaw_direction = -mouse_movement.x if is_mouse_in_use else -joypad_movement.x
		var free_pitch_direction = -mouse_movement.y if is_mouse_in_use else joypad_movement.y
		var free_yaw_speed = mouse_free_look_yaw_speed if is_mouse_in_use else joypad_free_look_yaw_speed
		var free_pitch_speed = mouse_free_look_pitch_speed if is_mouse_in_use else joypad_free_look_pitch_speed
		var free_yaw_rotation = rad_to_deg(free_yaw_direction * delta * free_yaw_speed)
		var free_pitch_rotation = rad_to_deg(free_pitch_direction * delta * free_pitch_speed)
		var new_yaw_rotation = rad_to_deg(pcam_parent.rotation.y) + free_yaw_rotation
		var new_pitch_rotation = rad_to_deg(pcam.rotation.x) + free_pitch_rotation
		if new_yaw_rotation > free_look_yaw_min_deg and new_yaw_rotation < free_look_yaw_max_deg:
			pcam_parent.rotate_y(deg_to_rad(free_yaw_rotation))
		if new_pitch_rotation > free_look_pitch_min_deg and new_pitch_rotation < free_look_pitch_max_deg:
			pcam.rotate_x(deg_to_rad(free_pitch_rotation))
		mouse_movement = Vector2.ZERO
	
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
	var is_boosted = (throttle / max_throttle) * 100 >= throttle_boost_activation_percentage
	
	if throttling_up and throttle < max_throttle and (throttle / max_throttle) * 100 >= 70 and throttle_up_sfx_timer.time_left == 0:
		throttle_up_sfx_player.play()
		throttle_up_sfx_timer.start()
	
	if throttling_down and throttle > 0 and (throttle / max_throttle) * 100 < 30 and throttle_down_sfx_timer.time_left == 0:
		throttle_down_sfx_player.play()
		throttle_down_sfx_timer.start()
	
	# FIXME Really, the speed boost effect should be tied to your actual speed, not just what the throttle is set to
	if throttling_up and is_boosted and ! boost_sfx_player.playing:
		# FIXME This seems buggy, doesn't always play when you'd expect
		boost_sfx_player.play()
	
	if throttling_down and ! is_boosted and boost_sfx_player.playing:
		Util.fade_out_volume(boost_sfx_player, Tween.TRANS_LINEAR, Tween.EASE_OUT, 1.5)
	
	if throttle != 0:
		if follow_target_parent_throttle_recenter_tween \
				and follow_target_parent_throttle_recenter_tween.is_valid():
			follow_target_parent_throttle_recenter_tween.kill()
			follow_target_parent_throttle_recenter_tween = null
		
		var new_z_pos = pcam_follow_target_starting_z + clampf( \
			(throttle / 100) * delta, \
			0.0, \
			follow_target_parent_throttle_distance \
		)
		
		pcam_follow_target.position.z = new_z_pos
	elif not (follow_target_parent_throttle_recenter_tween \
			and follow_target_parent_throttle_recenter_tween.is_valid()):
		follow_target_parent_throttle_recenter_tween = create_tween()
		
		follow_target_parent_throttle_recenter_tween.tween_property( \
			pcam_follow_target, \
			"position:z", \
			pcam_follow_target_starting_z, \
			follow_target_parent_recenter_duration \
		)
	
	pcam_noise_manager.change_speed(throttle, is_boosted)
	
	############################################################################
	# HANDLE ROLL
	############################################################################
	var roll_direction = 0.0 if _is_free_look_active() else \
		Input.get_axis("Roll Port", "Roll Starboard")
	var roll_axis = -global_basis.z.normalized()
	var roll_rotation = delta * roll_speed * roll_direction
	global_transform.basis = global_basis.rotated(roll_axis, roll_rotation)
	
	if roll_rotation != 0:
		if follow_target_parent_roll_recenter_tween \
				and follow_target_parent_roll_recenter_tween.is_valid():
			follow_target_parent_roll_recenter_tween.kill()
			follow_target_parent_roll_recenter_tween = null
		
		var current_roll_deg := rad_to_deg(pcam_follow_target_parent.rotation.z)
		var new_roll_deg := clampf(
			current_roll_deg + rad_to_deg(roll_rotation),
			-follow_target_parent_roll_rot_deg,
			follow_target_parent_roll_rot_deg
		)
		
		pcam_follow_target_parent.rotation.z = deg_to_rad(new_roll_deg)
	elif not (follow_target_parent_roll_recenter_tween \
			and follow_target_parent_roll_recenter_tween.is_valid()):
		follow_target_parent_roll_recenter_tween = create_tween()
		
		follow_target_parent_roll_recenter_tween.tween_property( \
			pcam_follow_target_parent, \
			"rotation:z", \
			0.0, \
			follow_target_parent_recenter_duration \
		)
	
	# TODO Uncomment all of this when I get it working
	#if roll_direction != 0:
		## We're still rolling
		## FIXME Do we need a timer for this? Wouldn't a tween make more sense? Wait, why did I do a tween AND a timer??
		#if roll_snap_timer.time_left > 0:
			#roll_snap_timer.stop()
			#if roll_tween and roll_tween.is_running():
				#roll_tween.kill()
		#global_transform.basis = global_basis.rotated(roll_axis, roll_rotation)
		#previous_roll_direction = roll_direction
	#elif previous_roll_direction != 0 and roll_snap_timer.time_left == 0:
		## We've finished rolling, time to snap
		#var up_diff = rad_to_deg(acos(global_basis.y.dot(Vector3.UP)))
		#var mod = fmod(up_diff, roll_snap_increment)
		#if mod != 0:
			## FIXME This is still a bit buggy sometimes, seems like it happens when the pitch is not leveled out
			#var right_diff = rad_to_deg(acos(global_basis.x.dot(Vector3.UP)))
			#var to_left = right_diff < 90.0
			#var num_of_roll_snap_increments = roundi(up_diff / roll_snap_increment)
			#var roll_angle = roll_snap_increment * num_of_roll_snap_increments
			##print("up_diff: %f, to_left: %s, num_snap_inc: %d, angle: %f" % [up_diff, "true" if to_left else "false", num_of_roll_snap_increments, roll_angle])
			#roll_angle *= 1 if to_left else -1
			#roll_tween = get_tree().create_tween()
			#roll_tween.tween_property(self, "rotation:z", deg_to_rad(roll_angle), roll_snap_duration) \
				## TODO This would look good on pitch and yaw as well maybe
				#.set_trans(Tween.TRANS_SPRING) \
				#.set_ease(Tween.EASE_OUT)
			#roll_snap_timer.start(roll_snap_duration)
			#previous_roll_direction = 0
	
	############################################################################
	# HANDLE PITCH AND YAW
	############################################################################
	var direction_vector = Input.get_vector("Yaw Port", "Yaw Starboard", "Pitch Up", "Pitch Down")
	# FIXME Just turning this off until I figure out how to do this without disabling joypad input
	var mouse_in_use = false and (mouse_movement.x != 0 or mouse_movement.y != 0)
	
	# FIXME This breaks pressing Q and E for yaw once you move the mouse, because it just starts ignoring Input.get_vector in favor of mouse_movement
	if mouse_in_use:
		direction_vector.x = clampf(mouse_movement.x, -1.0, 1.0)
		direction_vector.y = clampf(mouse_movement.y, -1.0, 1.0)
	
	if invert_x:
		direction_vector.x *= -1
	if invert_y:
		direction_vector.y *= -1
	
	if _is_free_look_active():
		direction_vector = Vector2.ZERO
	
	direction_changed.emit(direction_vector)
	
	var pitch_axis = global_basis.x
	var pitch_speed = mouse_pitch_speed if mouse_in_use else joypad_pitch_speed
	# Positive rotation is up
	var pitch_rotation = delta * -direction_vector.y * (1 / pitch_speed)
	global_basis = global_basis.rotated(pitch_axis, pitch_rotation)
	
	if pitch_rotation != 0:
		if follow_target_parent_pitch_recenter_tween \
				and follow_target_parent_pitch_recenter_tween.is_valid():
			follow_target_parent_pitch_recenter_tween.kill()
			follow_target_parent_pitch_recenter_tween = null
		
		var current_pitch_deg := rad_to_deg(pcam_follow_target_parent.rotation.x)
		var new_pitch_deg := clampf(
			current_pitch_deg + rad_to_deg(pitch_rotation),
			-follow_target_parent_pitch_rot_deg,
			follow_target_parent_pitch_rot_deg
		)
		
		pcam_follow_target_parent.rotation.x = deg_to_rad(new_pitch_deg)
	elif not (follow_target_parent_pitch_recenter_tween \
			and follow_target_parent_pitch_recenter_tween.is_valid()):
		follow_target_parent_pitch_recenter_tween = create_tween()
		
		follow_target_parent_pitch_recenter_tween.tween_property( \
			pcam_follow_target_parent, \
			"rotation:x", \
			0.0, \
			follow_target_parent_recenter_duration \
		)
	
	# TODO Add yaw_decay_speed, or do this some other way
	mouse_movement.x *= 1 / pitch_decay_speed
	mouse_movement.y *= 1 / pitch_decay_speed
	
	var yaw_axis = global_basis.y
	var yaw_speed = mouse_yaw_speed if mouse_in_use else joypad_yaw_speed
	# Positive rotation is counter-clockwise
	var yaw_rotation = delta * yaw_speed * -direction_vector.x
	global_basis = global_basis.rotated(yaw_axis, yaw_rotation)
	
	if yaw_rotation != 0:
		if follow_target_parent_yaw_recenter_tween \
				and follow_target_parent_yaw_recenter_tween.is_valid():
			follow_target_parent_yaw_recenter_tween.kill()
			follow_target_parent_yaw_recenter_tween = null
		
		var current_deg := rad_to_deg(pcam_follow_target_parent.rotation.y)
		var new_deg := clampf(
			current_deg + rad_to_deg(yaw_rotation),
			-follow_target_parent_yaw_rot_deg,
			follow_target_parent_yaw_rot_deg
		)
		
		pcam_follow_target_parent.rotation.y = deg_to_rad(new_deg)
	elif not (follow_target_parent_yaw_recenter_tween \
			and follow_target_parent_yaw_recenter_tween.is_valid()):
		follow_target_parent_yaw_recenter_tween = create_tween()
		
		follow_target_parent_yaw_recenter_tween.tween_property( \
			pcam_follow_target_parent, \
			"rotation:y", \
			0.0, \
			follow_target_parent_recenter_duration \
		)
	
	#var pitch_axis = global_basis.x
	#var pitch_direction = -1 * mouse_movement.y if ! invert_y else mouse_movement.y
	#var pitch_speed = mouse_pitch_speed
	#var joypad_pitch_axis = Input.get_axis("Pitch Down", "Pitch Up")
	#if joypad_pitch_axis != 0:
		#pitch_direction = -1 * joypad_pitch_axis if invert_y else joypad_pitch_axis
		#pitch_speed = joypad_pitch_speed
	#var pitch_rotation = delta * pitch_direction * (1 / pitch_speed)
	#global_transform.basis = global_basis.rotated(pitch_axis, pitch_rotation)
	#
	#var yaw_axis = global_basis.y
	#if Input.is_action_pressed("Yaw Port"):
		## FIXME Invert x is broken
		#yaw_direction = -1 * -1 if ! invert_x else 1
	#if Input.is_action_pressed("Yaw Starboard"):
		#yaw_direction = 1 * -1 if ! invert_x else 1
	#if absf(yaw_direction) >= 0.05:
		#var yaw_rotation = delta * joypad_yaw_speed * yaw_direction
		#global_transform.basis = global_basis.rotated(yaw_axis, yaw_rotation)
		#yaw_direction *= yaw_decay_speed
	#else:
		#yaw_direction = 0
	#
	## Make pitch speed gradually return to 0 when input stops
	#mouse_movement.y *= 1 / pitch_decay_speed
	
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
	if Input.is_action_pressed("Target Ahead"):
		targeting_button_pressed.emit()
	
	############################################################################
	# APPLY VELOCITY AND CHECK FOR COLLISIONS
	############################################################################
	global_basis = global_basis.orthonormalized()
	
	velocity = lerp(velocity, Vector3.ZERO, delta * velocity_decay_speed)
	
	var collisions = move_and_collide(velocity * delta)
	
	if collisions:
		for i in range(collisions.get_collision_count()):
			# TODO Scale this according to collision speed
			var collision_speed = velocity.length() * delta
			var adj_collision_dmg = collision_damage * collision_speed
			_apply_damage_to_health(adj_collision_dmg)
			pcam_noise_manager.hit(adj_collision_dmg)
			var normal = collisions.get_normal(i)
			var collision_rotation = deg_to_rad(90) * delta * collision_speed
			velocity = velocity.bounce(normal)
			# FIXME Figure out a more sophisticated way to get this rotation
			if velocity.normalized() != Vector3.ZERO:
				global_transform.basis = global_basis.rotated(velocity.normalized(), collision_rotation)


func _switch_camera() -> void:
	current_pcam_index = 0 if current_pcam_index == 2 else current_pcam_index + 1
	fp_mesh.visible = current_pcam_index == PCAM_INDEX
	tp_mesh.visible = current_pcam_index != PCAM_INDEX
	
	# PhantomCamera whines with a bunch of warnings if
	# you set priority to whatever value it already has
	match current_pcam_index:
		PCAM_INDEX:
			pcam.priority = 1
			if close_third_person_pcam.priority != 0:
				close_third_person_pcam.priority = 0
			if distant_third_person_pcam.priority != 0:
				distant_third_person_pcam.priority = 0
		CLOSE_THIRD_PERSON_PCAM_INDEX:
			close_third_person_pcam.priority = 1
			if pcam.priority != 0:
				pcam.priority = 0
			if distant_third_person_pcam.priority != 0:
				distant_third_person_pcam.priority = 0
		_:
			distant_third_person_pcam.priority = 1
			if pcam.priority != 0:
				pcam.priority = 0
			if close_third_person_pcam.priority != 0:
				close_third_person_pcam.priority = 0


func _spawn_in_laser_bolts() -> void:
	for i in range(4):
		var laser_bolt = laser_bolt_scene.instantiate()
		laser_bolts.append(laser_bolt)
		# FIXME This is gonna be a problem now that we can play as a Tie fighter, depending on what it's used for
		laser_bolt.is_player_bolt = ship_type == "X-Wing"
		laser_bolt.visible = false
		await laser_bolt.ready
		# TODO Figure this out
		laser_bolt.get_node("MeshInstance3D").mesh.radius = 0.2 if ship_type == "TIE Fighter" else 0.8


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
		laser_cross_point, \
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


func _apply_damage_to_health(damage : float) -> void:
	health = max(0, health - damage)
	damage_taken.emit(health, damage)


func take_weapon_damage(weapon : Object, _collider : Object, _shape : CollisionShape3D, _normal : Vector3, _collision_point : Vector3) -> void:
	_apply_damage_to_health(weapon.base_damage)
	pcam_noise_manager.hit(weapon.base_damage)


func _is_free_look_active() -> bool:
	return pcam.look_at_mode == PhantomCamera3D.LookAtMode.NONE
