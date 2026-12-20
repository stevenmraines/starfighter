extends CharacterBody3D

signal destroyed(fighter : Node3D)

@export var health := 300
@export var speed := 30.0
@export var path_follow : PathFollow3D

@onready var collision_shape := $CollisionShape3D
@onready var explosion_fx_emitter := $ExplosionFXEmitter
@onready var explosion_sfx_player := $SFXPlayers/ExplosionSFXPlayer


func _physics_process(delta):
	path_follow.progress_ratio += speed * delta
	print(health)


func _on_pos_tween_timer_timeout():
	var new_basis = path_follow.global_basis
	# PathFollow3D.use_model_front makes forward +Z, and I'm using -Z
	new_basis.z *= -1
	
	get_tree().create_tween() \
		.tween_property(self, "global_basis", new_basis.orthonormalized(), 0.5) \
		.set_trans(Tween.TRANS_LINEAR)
	
	get_tree().create_tween() \
		.tween_property(self, "position", path_follow.global_position, 0.5) \
		.set_trans(Tween.TRANS_LINEAR)


func apply_material(mat : ShaderMaterial) -> void:
	pass
	#cockpit_mesh.get_surface_override_material(0).next_pass = mat


func clear_material() -> void:
	pass
	#cockpit_mesh.get_surface_override_material(0).next_pass = null


func take_weapon_damage(weapon : Object, _collider : Object, shape : CollisionShape3D, _normal : Vector3, _collision_point : Vector3) -> void:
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
