@tool
extends CharacterBody3D

signal destroyed(fighter : Node3D)

@export var wings_closed := false:
	set(value):
		wings_closed = value
		
		if ! mesh:
			return
		
		mesh.wings_closed = wings_closed

@export var player : Node3D
@export var health := 300
@export var speed := 30.0
@export var speed_dist_modifier := 1.0
@export var path_follow : PathFollow3D

@onready var mesh := $Mesh
@onready var collision_shape := $CollisionShape3D
@onready var explosion_fx_emitter := $ExplosionFXEmitter
@onready var explosion_sfx_player := $SFXPlayers/ExplosionSFXPlayer

const OPEN_WINGS_DUR := 1.2
const OPEN_CAPSULE_POS := Vector3(0,0,-4)
const OPEN_CAPSULE_RADIUS := 40
const OPEN_CAPSULE_HEIGHT := 100

const CLOSE_WINGS_DUR := 1.5
const CLOSED_CAPSULE_POS := Vector3.ZERO
const CLOSED_CAPSULE_RADIUS := 24
const CLOSED_CAPSULE_HEIGHT := 50


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	
	if ! mesh:
		await mesh.tree_entered
	
	mesh.wings_closed = wings_closed
	var timer = get_tree().create_timer(3.5)
	await timer.timeout
	open_wings()


func _physics_process(delta):
	if Engine.is_editor_hint():
		return
	
	print(health)
	
	var dist_to_player = (player.global_position - global_position).length()
	var dist_modifier = speed_dist_modifier * (1 / dist_to_player) * 100
	path_follow.progress_ratio += delta * speed * dist_modifier
	position = path_follow.global_position
	
	var new_basis = path_follow.global_basis
	# PathFollow3D.use_model_front makes forward +Z, and I'm using -Z
	new_basis.z *= -1
	global_basis = new_basis.orthonormalized()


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
