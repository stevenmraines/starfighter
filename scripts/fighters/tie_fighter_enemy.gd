extends CharacterBody3D
class_name TieFighter

signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, target_pos : Vector3, firer : Node3D)
signal destroyed(fighter : Node3D)

@export var color : Color
@export var state := GlobalEnums.BehaviorState.CHASE
@export var health := 100.0
@export var speed := 500.0
@export var collision_damage := 10.0
@export var target_moved_threshold := 10.0
## This isn't used here, but in enemy_manager.gd
@export var target_fly_by_radius := 50.0
## If the dot product between the forward axis and the vector to the target is
## greater than or equal to this amount, the TIE will try to fire the laser
@export var target_reticle_threshold := 0.7
## Enemies will fly straight at the target until coming within this distance,
## at which point they'll use their target_fly_by_radius to swerve around the target
@export var target_begin_fly_by_dist := 1500.0
@export var max_wander_distance := 10000.0
@export var evade_timer_wait_time_max := 1.5
@export var evade_timer_wait_time_min := 0.5
@export var laser_bolt_scene : PackedScene

@onready var mesh := $TIE
# TODO Figure these out again
#@onready var left_wing_mesh := $Mesh/LeftWing
#@onready var right_wing_mesh := $Mesh/RightWing
@onready var cockpit_collision_shape := $CockpitCollisionShape
@onready var left_wing_collision_shape := $LeftWingCollisionShape
@onready var right_wing_collision_shape := $RightWingCollisionShape
@onready var left_laser_spawn_point := $LeftLaserSpawnPoint
@onready var right_laser_spawn_point := $RightLaserSpawnPoint
@onready var laser_default_target := $LaserDefaultTarget
@onready var explosion_sfx_player := $SFXPlayers/ExplosionSFXPlayer
@onready var laser_bolt_sfx_player := $SFXPlayers/LaserBoltSFXPlayer
@onready var explosion_fx_emitter := $ExplosionFXEmitter
@onready var target_position_update_timer := $Timers/TargetPositionUpdateTimer
@onready var laser_fire_rate_timer := $Timers/LaserFireRateTimer
@onready var evade_timer := $Timers/EvadeTimer
@onready var animation_player := $AnimationPlayer

var cockpit_meshes : Array[MeshInstance3D]
var player : Node3D
var target : Node3D:
	set(value):
		target = value
		if target:
			target_last_pos = target.global_position
var target_last_pos := Vector3.ZERO
var target_dist_moved := 0.0
var target_fly_by_debug_mesh : MeshInstance3D
var target_fly_by_dest : Vector3
var laser_bolts := []
var current_laser_index := 0
var laser_indices := {}
var last_shape_hit : CollisionShape3D
var in_death_spin := false


func _ready() -> void:
	if get_tree().debug_collisions_hint:
		if ! color:
			color = Color(randf(), randf(), randf(), 1)
		
		for mesh_instance in mesh.get_mesh_instances():
			var mat = StandardMaterial3D.new()
			mat.albedo_color = color
			mesh_instance.set_surface_override_material(0, mat)
	
	laser_indices = {
		0: left_laser_spawn_point,
		1: right_laser_spawn_point,
	}
	
	_spawn_in_laser_bolts()


func _physics_process(delta):
	if state == GlobalEnums.BehaviorState.IDLE:
		_handle_idle(delta)
	
	if state == GlobalEnums.BehaviorState.CHASE:
		# Setting direction of movement happens in NPCManager
		_handle_attack(delta)
	
	if state == GlobalEnums.BehaviorState.EVADE:
		_handle_evade(delta)
	
	velocity = -global_basis.z * speed * (2.0 if in_death_spin else 1.0)
	var collisions = move_and_collide(velocity * delta)
	
	# FIXME collisions with structures are no longer working for some reason, TIEs run into a building and they just stop
	if collisions:
		_handle_collisions(delta, collisions)
	
	if target:
		target_last_pos = target.global_position
		target_dist_moved = (target.global_position - target_last_pos).length()


func _handle_idle(_delta : float) -> void:
	if ! in_death_spin:
		var distance_wandered = (global_position - Vector3.ZERO).length()
	
		if distance_wandered >= max_wander_distance \
				and (-global_basis.z).dot(global_position) > 0:
			global_basis = global_basis.rotated(global_basis.y.normalized(), PI)


func _handle_attack(_delta : float) -> void:
	if target and _can_fire_laser():
		# If we're facing the target, then try to fire at them
		var to_target = (target.global_position - global_position).normalized()
		var dot = -global_basis.z.dot(to_target)
		if dot >= target_reticle_threshold:
			_fire_laser()


func _handle_evade(_delta : float) -> void:
	if evade_timer.time_left == 0:
		var wait_time = evade_timer_wait_time_min \
			+ randf() * evade_timer_wait_time_max
		evade_timer.start(wait_time)


func _handle_collisions(delta : float, collisions : KinematicCollision3D) -> void:
	for i in range(collisions.get_collision_count()):
		# TODO Scale this according to collision speed
		_apply_damage_to_health(collision_damage)
		if is_dying_or_dead():
			break
		var normal = collisions.get_normal(i)
		var collision_speed = velocity.length()
		var collision_rotation = deg_to_rad(90) * delta * collision_speed
		velocity = velocity.bounce(normal)
		# FIXME Figure out a more sophisticated way to get this rotation
		global_transform.basis = global_basis.rotated(velocity.normalized(), collision_rotation)


func _update_debug_meshes():
	if target_fly_by_debug_mesh:
		target_fly_by_debug_mesh.queue_free()
	target_fly_by_debug_mesh = Draw3D.last_mesh_instance


func set_player(p : Node3D) -> void:
	player = p
	target = player


func apply_material(mat : Material) -> void:
	mesh.apply_material(mat)


func clear_material() -> void:
	mesh.clear_material()


func take_weapon_damage(weapon : Object, _collider : Object, shape : CollisionShape3D, _normal : Vector3, _collision_point : Vector3) -> void:
	if shape:
		last_shape_hit = shape
	_apply_damage_to_health(weapon.base_damage)


func take_collision_damage() -> void:
	pass


func _apply_damage_to_health(damage : float) -> void:
	if health == 0:
		# We're already dead
		return
	
	health = max(0, health - damage)
	
	if health == 0:
		state = GlobalEnums.BehaviorState.DYING
		
		if ! last_shape_hit:
			_die()
		else:
			var cockpit_hit = last_shape_hit.name == "CockpitCollisionShape"
			var left_wing_hit = last_shape_hit.name == "LeftWingCollisionShape"
			var right_wing_hit = last_shape_hit.name == "RightWingCollisionShape"
			
			if ! cockpit_hit:
				in_death_spin = true
				
				if left_wing_hit:
					#left_wing_mesh.visible = false
					left_wing_collision_shape.disabled = true
					animation_player.play("death_spin_left")
				elif right_wing_hit:
					#right_wing_mesh.visible = false
					right_wing_collision_shape.disabled = true
					animation_player.play("death_spin_right")
				
				var duration = randf_range(1.5, 3.0)
				
				get_tree().create_tween() \
					.tween_property(animation_player, "speed_scale", 3.0, duration) \
					.set_ease(Tween.EASE_IN) \
					.set_trans(Tween.TRANS_QUAD)
				
				await get_tree().create_timer(duration).timeout
				
				_die()
			else:
				_die()


func _die() -> void:
	# FIXME Seems like the TIE weirdly flies back towards the player after a death spiral when _die is called
	state = GlobalEnums.BehaviorState.DEAD
	destroyed.emit(self)
	cockpit_collision_shape.disabled = true
	left_wing_collision_shape.disabled = true
	right_wing_collision_shape.disabled = true
	visible = false
	explosion_fx_emitter.emitting = true
	explosion_sfx_player.play()
	await explosion_fx_emitter.finished
	if target_fly_by_debug_mesh:
		target_fly_by_debug_mesh.queue_free()
	queue_free()


func is_dying_or_dead() -> bool:
	return state == GlobalEnums.BehaviorState.DYING \
		or state == GlobalEnums.BehaviorState.DEAD


func _spawn_in_laser_bolts() -> void:
	for i in range(4):
		var laser_bolt = laser_bolt_scene.instantiate()
		laser_bolts.append(laser_bolt)
		laser_bolt.is_player_bolt = false
		laser_bolt.visible = false


func _can_fire_laser() -> bool:
	return laser_fire_rate_timer.time_left == 0 and ! is_dying_or_dead()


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
		target.global_position if target else laser_default_target.global_position, \
		self \
	)
	
	laser_bolt_sfx_player.play()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()


func _on_target_position_update_timer_timeout():
	if is_dying_or_dead():
		return
	
	var duration = target_position_update_timer.wait_time * 0.8
	
	if target_fly_by_dest and state == GlobalEnums.BehaviorState.CHASE:
		var dist_to_target = (target.global_position - global_position).length()
		var destination = target_fly_by_dest \
			if dist_to_target <= target_begin_fly_by_dist else target.global_position
		tween_look_at_3d(self, destination, duration)


func tween_look_at_3d(node: Node3D, target_pos: Vector3, duration: float) -> void:
	var target_transform := node.global_transform.looking_at(target_pos, Vector3.UP)
	var target_quat := target_transform.basis.get_rotation_quaternion()
	var tween := create_tween()
	tween.tween_property(node, "quaternion", target_quat, duration)


func change_state(new_state : GlobalEnums.BehaviorState) -> void:
	state = new_state
	if state != GlobalEnums.BehaviorState.EVADE:
		evade_timer.stop()


func _on_evade_timer_timeout() -> void:
	var b = global_basis
	var fw = -b.z
	var rt = b.x
	var lf = -b.x
	var up = b.y
	var dn = -b.y
	var dirs = [
		fw + rt,
		fw + lf,
		fw + up,
		fw + dn,
	]
	var i = randi() % 4
	tween_look_at_3d(self, global_position + dirs[i], 0.8)
