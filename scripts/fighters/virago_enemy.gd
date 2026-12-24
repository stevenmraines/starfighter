@tool
extends CharacterBody3D
class_name Virago

signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, target_pos : Vector3, firer : Node3D)
signal destroyed(fighter : Node3D)
signal damage_taken(target : Node3D, current : int, max : int, damage : int)

@export var wings_closed := false:
	set(value):
		wings_closed = value
		
		if ! mesh:
			return
		
		mesh.wings_closed = wings_closed

@export var player_ship_wrapper : Node3D
@export var max_health := 300
@export var laser_scene : PackedScene
# Jotting down these values since they feel pretty well dialed in right now:
# base_laser_dmg: 7
# rear_targeting_aim_assist: 0.95
# rear_targeting_reaction_delay: 0.2
# speed: 0.016
# speed_dist_modifier: 1000
@export var base_laser_dmg := 5.0
@export var rear_targeting_aim_assist := 0.5
@export var rear_targeting_reaction_delay := 0.5
@export var speed := 30.0
@export var speed_dist_modifier := 1000.0
@export var speed_dist_modifier_min_dist := 1000.0
@export var path_follow : PathFollow3D
@export var position_smoothness: float = 8.0
@export var rotation_smoothness: float = 8.0

@onready var mesh := $Mesh
@onready var collision_shape := $CollisionShape3D
@onready var laser_rear_lo := $LaserPositions/RearLaserLO
@onready var laser_rear_li := $LaserPositions/RearLaserLI
@onready var laser_rear_ri := $LaserPositions/RearLaserRI
@onready var laser_rear_ro := $LaserPositions/RearLaserRO
@onready var rear_targeting_shapecast := $RearTargetingShapecast
@onready var explosion_fx_emitter := $ExplosionFXEmitter
@onready var explosion_sfx_player := $SFXPlayers/ExplosionSFXPlayer
@onready var laser_bolt_sfx_player := $SFXPlayers/LaserBoltSFXPlayer
@onready var laser_burst_timer := $Timers/LaserBurstTimer
@onready var laser_fire_rate_timer := $Timers/LaserFireRateTimer

var player : PlayerShipController
var health := max_health
var laser_bolts := []
var current_laser_index := 0
var laser_indices := {}
var shots_fired_in_laser_burst := 0
var player_sighted_in_rear := false
var last_delta := 0.0

const OPEN_WINGS_DUR := 1.2
const OPEN_CAPSULE_POS := Vector3(0,0,-4)
const OPEN_CAPSULE_RADIUS := 50
const OPEN_CAPSULE_HEIGHT := 120

const CLOSE_WINGS_DUR := 1.5
const CLOSED_CAPSULE_POS := Vector3.ZERO
const CLOSED_CAPSULE_RADIUS := 24
const CLOSED_CAPSULE_HEIGHT := 50

const SHOTS_IN_LASER_BURST := 4


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	
	player = player_ship_wrapper.player_ship
	
	health = max_health
	
	laser_indices = {
		0: laser_rear_lo,
		1: laser_rear_li,
		2: laser_rear_ri,
		3: laser_rear_ro,
	}
	
	_spawn_in_laser_bolts()
	
	if ! mesh:
		await mesh.tree_entered
	
	mesh.wings_closed = wings_closed
	var timer = get_tree().create_timer(3.5)
	await timer.timeout
	open_wings()


func _physics_process(delta):
	if Engine.is_editor_hint():
		return
	
	if _can_fire_laser():
		_fire_laser()
	
	#print(health)
	
	var dist_to_player = (player.global_position - global_position).length()
	var dist_modifier = speed_dist_modifier * (1 / dist_to_player)
		# TODO Figure this out
		#if dist_to_player >= speed_dist_modifier_min_dist else 1.0
	path_follow.progress_ratio += delta * speed * dist_modifier
	global_position = global_position.lerp(path_follow.global_position, 1.0 - exp(-position_smoothness * delta))
	
	var new_basis = path_follow.global_basis
	# PathFollow3D.use_model_front appears to make forward +Z,
	# and I'm using -Z, so we need to rotate 180 degrees
	new_basis = new_basis.rotated(new_basis.y, PI).get_rotation_quaternion()
	global_basis = global_basis.get_rotation_quaternion().slerp(new_basis, 1.0 - exp(-rotation_smoothness * delta))
	
	if ! player_sighted_in_rear and rear_targeting_shapecast.is_colliding():
		for i in range(rear_targeting_shapecast.get_collision_count()):
			var collider = rear_targeting_shapecast.get_collider(i)
			if collider == player:
				await get_tree().create_timer(rear_targeting_reaction_delay).timeout
				player_sighted_in_rear = true
				break
	
	last_delta = delta


func _spawn_in_laser_bolts() -> void:
	for i in range(4):
		var laser_bolt = laser_scene.instantiate()
		laser_bolts.append(laser_bolt)
		laser_bolt.is_player_bolt = false
		laser_bolt.visible = false
		laser_bolt.base_damage = base_laser_dmg
		laser_bolt.speed *= 1.5


func _can_fire_laser() -> bool:
	return mesh.can_fire_backwards() \
		and player_sighted_in_rear \
		and laser_fire_rate_timer.time_left == 0 \
		and laser_burst_timer.time_left == 0 \
		and health > 0


func _fire_laser() -> void:
	laser_fire_rate_timer.start()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()
	
	var laser_bolt = laser_bolts.pop_back() as LaserBolt
	current_laser_index += 1
	
	if current_laser_index >= laser_indices.size():
		current_laser_index = 0
	
	var laser_range = rear_targeting_shapecast.shape.size.z
	var laser_spawn_point = laser_indices[current_laser_index].global_position
	var laser_end_point = laser_spawn_point + global_basis.z * laser_range
	
	var intercept = get_intercept_point(
		laser_spawn_point,
		velocity,
		player.global_position,
		player.velocity,
		laser_bolt.speed
	)
	
	var target = lerp(laser_end_point, intercept, rear_targeting_aim_assist)
	
	laser_fired.emit( \
		laser_bolt, \
		laser_indices[current_laser_index], \
		target, \
		self \
	)
	
	laser_bolt_sfx_player.play()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()
	
	shots_fired_in_laser_burst += 1
	
	if shots_fired_in_laser_burst == SHOTS_IN_LASER_BURST:
		laser_burst_timer.start()


func get_intercept_point(shooter_pos: Vector3, shooter_vel: Vector3,
		target_pos: Vector3, target_vel: Vector3, bolt_speed: float) -> Vector3:
	var rel_pos = target_pos - shooter_pos
	var rel_vel = target_vel - shooter_vel

	# Solve |rel_pos + rel_vel * t| = bolt_speed * t
	var a = rel_vel.dot(rel_vel) - bolt_speed * bolt_speed
	var b = 2.0 * rel_pos.dot(rel_vel)
	var c = rel_pos.dot(rel_pos)

	var t = 0.0
	if abs(a) < 0.0001:
		if abs(b) > 0.0001:
			t = -c / b
	else:
		var disc = b * b - 4.0 * a * c
		if disc >= 0.0:
			var sq = sqrt(disc)
			var t1 = (-b - sq) / (2.0 * a)
			var t2 = (-b + sq) / (2.0 * a)
			if t1 > 0.0 and t2 > 0.0:
				t = min(t1, t2)
			else:
				t = max(t1, t2)

	t = max(t, 0.0)
	# Aim direction in the shooter's frame, expressed as a world point
	return shooter_pos + rel_pos + rel_vel * t


func close_wings() -> void:
	mesh.close_wings()
	
	get_tree().create_tween() \
		.tween_property( \
			collision_shape, \
			"position", \
			CLOSED_CAPSULE_POS, \
			CLOSE_WINGS_DUR \
		)
	
	get_tree().create_tween() \
		.tween_property( \
			collision_shape.shape, \
			"radius", \
			CLOSED_CAPSULE_RADIUS, \
			CLOSE_WINGS_DUR \
		)
	
	get_tree().create_tween() \
		.tween_property( \
			collision_shape.shape, \
			"height", \
			CLOSED_CAPSULE_HEIGHT, \
			CLOSE_WINGS_DUR \
		)


func open_wings() -> void:
	mesh.open_wings()
	
	get_tree().create_tween() \
		.tween_property( \
			collision_shape, \
			"position", \
			OPEN_CAPSULE_POS, \
			OPEN_WINGS_DUR \
		)
	
	get_tree().create_tween() \
		.tween_property( \
			collision_shape.shape, \
			"radius", \
			OPEN_CAPSULE_RADIUS, \
			OPEN_WINGS_DUR \
		)
	
	get_tree().create_tween() \
		.tween_property( \
			collision_shape.shape, \
			"height", \
			OPEN_CAPSULE_HEIGHT, \
			OPEN_WINGS_DUR \
		)


func apply_material(_mat : ShaderMaterial) -> void:
	pass
	#cockpit_mesh.get_surface_override_material(0).next_pass = mat


func clear_material() -> void:
	pass
	#cockpit_mesh.get_surface_override_material(0).next_pass = null


func take_weapon_damage(weapon : Object, _collider : Object, _shape : CollisionShape3D, _normal : Vector3, _collision_point : Vector3) -> void:
	_apply_damage_to_health(weapon.base_damage)


func take_collision_damage() -> void:
	pass


func _apply_damage_to_health(damage : float) -> void:
	if health == 0:
		# We're already dead
		return
	
	health = max(0, health - damage)
	
	damage_taken.emit(self, health, max_health, damage)
	
	if health == 0:
		_die()


func _die() -> void:
	destroyed.emit(self)
	collision_shape.disabled = true
	visible = false
	explosion_fx_emitter.emitting = true
	explosion_sfx_player.play()
	await explosion_fx_emitter.finished
	queue_free()


func _on_laser_burst_timer_timeout():
	shots_fired_in_laser_burst = 0
	player_sighted_in_rear = false
