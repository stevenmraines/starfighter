extends CharacterBody3D

@export var health := 100.0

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


func _process(_delta):
	pass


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
		cockpit_collision_shape.disabled = true
		left_wing_collision_shape.disabled = true
		right_wing_collision_shape.disabled = true
		visible = false
		explosion_fx_emitter.emitting = true
		explosion_sfx_player.play()
		await explosion_fx_emitter.finished
		queue_free()
