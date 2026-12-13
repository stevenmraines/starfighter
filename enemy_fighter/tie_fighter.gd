extends CharacterBody3D

signal destroyed(fighter : Node3D)

@export var health := 100.0
@export var speed := 500.0
@export var max_wander_distance := 10000.0

@onready var mesh := $Mesh
@onready var cockpit_mesh := $Mesh/Cockpit
@onready var left_wing_mesh := $Mesh/LeftWing
@onready var right_wing_mesh := $Mesh/RightWing
@onready var cockpit_collision_shape := $CockpitCollisionShape
@onready var left_wing_collision_shape := $LeftWingCollisionShape
@onready var right_wing_collision_shape := $RightWingCollisionShape
@onready var explosion_sfx_player := $SFXPlayers/ExplosionSFXPlayer
@onready var explosion_fx_emitter := $ExplosionFXEmitter


func _ready() -> void:
	pass


func _physics_process(delta):
	var distance_wandered = (global_position - Vector3.ZERO).length()
	
	if distance_wandered >= max_wander_distance:
		global_basis.x = -global_basis.x
		global_basis.y = -global_basis.y
		global_basis.z = -global_basis.z
	
	velocity = -global_basis.z * delta * speed
	
	var collisions = move_and_collide(velocity * delta)
	
	if collisions:
		for i in range(collisions.get_collision_count()):
			var normal = collisions.get_normal(i)
			var collision_speed = velocity.length()
			var collision_rotation = deg_to_rad(90) * delta * collision_speed
			velocity = velocity.bounce(normal)
			# FIXME Figure out a more sophisticated way to get this rotation
			global_transform.basis = global_basis.rotated(velocity.normalized(), collision_rotation)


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
