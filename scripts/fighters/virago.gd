@tool
extends CharacterBody3D

signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, target_pos : Vector3, firer : Node3D)
signal destroyed(fighter : Node3D)

@export var wings_closed := false:
	set(value):
		wings_closed = value
		
		if ! mesh:
			return
		
		mesh.wings_closed = wings_closed

@export var player : Node3D
@export var health := 300
@export var laser_scene : PackedScene
@export var base_laser_dmg := 5.0
@export var rear_targeting_aim_assist := 0.5
@export var rear_targeting_reaction_delay := 0.5
@export var speed := 30.0
@export var speed_dist_modifier := 1.0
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

var laser_bolts := []
var current_laser_index := 0
var laser_indices := {}
var shots_fired_in_laser_burst := 0
var player_sighted_in_rear := false
var last_delta := 0.0

const OPEN_WINGS_DUR := 1.2
const OPEN_CAPSULE_POS := Vector3(0,0,-4)
const OPEN_CAPSULE_RADIUS := 40
const OPEN_CAPSULE_HEIGHT := 100

const CLOSE_WINGS_DUR := 1.5
const CLOSED_CAPSULE_POS := Vector3.ZERO
const CLOSED_CAPSULE_RADIUS := 24
const CLOSED_CAPSULE_HEIGHT := 50

const SHOTS_IN_LASER_BURST := 4


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	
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
	var dist_modifier = speed_dist_modifier * (1 / dist_to_player) * 100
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
		and laser_burst_timer.time_left == 0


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
	var lerp_to = player.global_position + -player.global_basis.z * player.velocity * last_delta
	var target = lerp(laser_end_point, lerp_to, rear_targeting_aim_assist)
	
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
