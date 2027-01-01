extends CharacterBody3D
class_name TieFighter

signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, target_pos : Vector3, firer : Node3D)
signal destroyed(fighter : Node3D)

@export var color : Color
@export var health := 100.0
@export var speed := 500.0
@export var collision_damage := 10.0
## If the dot product between the forward axis and the vector to the target is
## greater than or equal to this amount, the TIE will try to fire the laser
@export var target_reticle_threshold := 0.7
@export var target_moved_threshold := 10.0
@export var target_fly_by_dest_recalc_interval := 0.2
## This isn't used here, but in enemy_manager.gd
@export var target_fly_by_radius := 50.0
## Enemies will fly straight at the target until coming within this distance,
## at which point they'll use their target_fly_by_radius to swerve around the target
@export var target_begin_fly_by_dist := 1500.0
@export var max_wander_distance := 10000.0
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
var target_fly_by_dest_recalc_timer : Timer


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
	
	spawn_in_laser_bolts()
	
	target_fly_by_dest_recalc_timer = Timer.new()
	add_child(target_fly_by_dest_recalc_timer)
	target_fly_by_dest_recalc_timer.timeout.connect(_recalc_target_fly_by_dest)
	target_fly_by_dest_recalc_timer.start(target_fly_by_dest_recalc_interval)


func _physics_process(delta):
	var collisions = move_and_collide(velocity * delta)
	
	# FIXME collisions with structures are no longer working for some reason, TIEs run into a building and they just stop
	if collisions:
		_handle_collisions(delta, collisions)
	
	if target:
		target_dist_moved = (target.global_position - target_last_pos).length()
		target_last_pos = target.global_position


func _handle_collisions(delta : float, collisions : KinematicCollision3D) -> void:
	for i in range(collisions.get_collision_count()):
		# TODO Scale this according to collision speed
		_apply_damage_to_health(collision_damage)
		if health == 0:
			break
		var normal = collisions.get_normal(i)
		var collision_speed = velocity.length()
		var collision_rotation = deg_to_rad(90) * delta * collision_speed
		velocity = velocity.bounce(normal)
		# FIXME Figure out a more sophisticated way to get this rotation
		global_transform.basis = global_basis.rotated(velocity.normalized(), collision_rotation)


func _recalc_target_fly_by_dest() -> void:
	var calculate_dest = ! target_fly_by_dest or target_dist_moved \
			>= target_moved_threshold
		
	var dest_reached = target_fly_by_dest \
		and (target_fly_by_dest - global_position).length() <= 0.5
	
	if ! calculate_dest and ! dest_reached:
		return
	
	var dir = _get_fly_by_dir_relative_to_target()
	var adjacent_offset = target_last_pos + dir \
		* target_fly_by_radius
	
	Draw3D.line(target_last_pos, adjacent_offset, 0.5, color, -1)
	_update_debug_meshes()
	
	target_fly_by_dest = adjacent_offset


func _get_fly_by_dir_relative_to_target() -> Vector3:
	# TODO Factor in target velocity too
	var eb = global_basis
	var rt = eb.x
	var lf = -eb.x
	var up = eb.y
	var dn = -eb.y
	var tt = (target.global_position - global_position).normalized()
	var rt_dot = rt.dot(tt)
	var lf_dot = lf.dot(tt)
	var up_dot = up.dot(tt)
	var dn_dot = dn.dot(tt)
	
	var dot_to_axis = {
		rt_dot: rt,
		lf_dot: lf,
		up_dot: up,
		dn_dot: dn,
	}
	
	var closest_dot = null
	var closest_axis = null
	
	for dot in dot_to_axis.keys():
		var axis = dot_to_axis[dot]
		if ! closest_dot or dot > closest_dot:
			closest_dot = dot
			closest_axis = axis
	
	return closest_axis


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


func spawn_in_laser_bolts() -> void:
	for i in range(4):
		var laser_bolt = laser_bolt_scene.instantiate()
		laser_bolts.append(laser_bolt)
		laser_bolt.is_player_bolt = false
		laser_bolt.visible = false


func tween_look_at_3d(node: Node3D, target_pos: Vector3, duration: float) -> void:
	var target_transform := node.global_transform.looking_at(target_pos, Vector3.UP)
	var target_quat := target_transform.basis.get_rotation_quaternion()
	var tween := create_tween()
	tween.tween_property(node, "quaternion", target_quat, duration)
