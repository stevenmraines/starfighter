extends CharacterBody3D
class_name TieFighter

signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, default_target : Node3D, firer : Node3D)
signal destroyed(fighter : Node3D)

@export var state := States.HOSTILE
@export var health := 100.0
@export var speed := 500.0
@export var collision_damage := 10.0
@export var ally_min_distance := 50.0
@export var max_wander_distance := 10000.0
@export var laser_bolt_scene : PackedScene

@onready var mesh := $Mesh
@onready var cockpit_mesh := $Mesh/Cockpit
@onready var left_wing_mesh := $Mesh/LeftWing
@onready var right_wing_mesh := $Mesh/RightWing
@onready var cockpit_collision_shape := $CockpitCollisionShape
@onready var left_wing_collision_shape := $LeftWingCollisionShape
@onready var right_wing_collision_shape := $RightWingCollisionShape
@onready var laser_spawn_point := $LaserSpawnPoint
@onready var laser_default_target := $LaserDefaultTarget
@onready var explosion_sfx_player := $SFXPlayers/ExplosionSFXPlayer
@onready var laser_bolt_sfx_player := $SFXPlayers/LaserBoltSFXPlayer
@onready var explosion_fx_emitter := $ExplosionFXEmitter
@onready var target_position_update_timer := $Timers/TargetPositionUpdateTimer
@onready var laser_fire_rate_timer := $Timers/LaserFireRateTimer

var player : Node3D
var allies := []
var laser_bolts := []
var target : Node3D

enum States {
	HOSTILE,
	IDLE,
}


func _physics_process(delta):
	var distance_wandered = (global_position - Vector3.ZERO).length()
	
	if distance_wandered >= max_wander_distance:
		global_basis.x = -global_basis.x
		global_basis.y = -global_basis.y
		global_basis.z = -global_basis.z
	
	velocity = -global_basis.z * delta * speed
	
	if target and _can_fire_laser() and state == States.HOSTILE:
		var copy = self
		copy.look_at(target.global_position)
		if global_basis == copy.global_basis:
			_fire_laser()
	
	var collisions = move_and_collide(velocity * delta)
	
	if collisions:
		for i in range(collisions.get_collision_count()):
			# TODO Scale this according to collision speed
			take_damage(collision_damage)
			var normal = collisions.get_normal(i)
			var collision_speed = velocity.length()
			var collision_rotation = deg_to_rad(90) * delta * collision_speed
			velocity = velocity.bounce(normal)
			# FIXME Figure out a more sophisticated way to get this rotation
			global_transform.basis = global_basis.rotated(velocity.normalized(), collision_rotation)


func set_player(p : Node3D) -> void:
	player = p
	target = player


func set_allies(a : Array) -> void:
	allies = a


func apply_material(mat : ShaderMaterial) -> void:
	cockpit_mesh.get_surface_override_material(0).next_pass = mat
	left_wing_mesh.get_surface_override_material(0).next_pass = mat
	right_wing_mesh.get_surface_override_material(0).next_pass = mat


func clear_material() -> void:
	cockpit_mesh.get_surface_override_material(0).next_pass = null
	left_wing_mesh.get_surface_override_material(0).next_pass = null
	right_wing_mesh.get_surface_override_material(0).next_pass = null


func take_damage(damage : float) -> void:
	if health == 0:
		# We're already dead
		return
	
	health = max(0, health - damage)
	
	if health == 0:
		destroyed.emit(self)
		cockpit_collision_shape.disabled = true
		left_wing_collision_shape.disabled = true
		right_wing_collision_shape.disabled = true
		visible = false
		explosion_fx_emitter.emitting = true
		explosion_sfx_player.play()
		await explosion_fx_emitter.finished
		queue_free()


func _spawn_in_laser_bolts() -> void:
	for i in range(4):
		var laser_bolt = laser_bolt_scene.instantiate()
		laser_bolts.append(laser_bolt)
		laser_bolt.is_player_bolt = false
		laser_bolt.visible = false


func _can_fire_laser() -> bool:
	return laser_fire_rate_timer.time_left == 0 and health > 0


func _fire_laser() -> void:
	laser_fire_rate_timer.start()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()
	
	var laser_bolt = laser_bolts.pop_back() as LaserBolt
	
	laser_fired.emit( \
		laser_bolt, \
		laser_spawn_point, \
		target if target else laser_default_target, \
		self \
	)
	
	laser_bolt_sfx_player.play()
	
	if laser_bolts.size() == 0:
		_spawn_in_laser_bolts()


func _on_target_position_update_timer_timeout():
	if target and state == States.HOSTILE:
		var duration = target_position_update_timer.wait_time * 0.8
		tween_look_at_3d(self, target.global_position, duration)


func tween_look_at_3d(node: Node3D, target_pos: Vector3, duration: float) -> void:
	var target_transform := node.global_transform.looking_at(target_pos, Vector3.UP)
	var target_quat := target_transform.basis.get_rotation_quaternion()
	var tween := create_tween()
	tween.tween_property(node, "quaternion", target_quat, duration)
