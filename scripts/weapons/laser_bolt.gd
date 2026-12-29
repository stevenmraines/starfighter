extends Node3D
class_name LaserBolt

signal hit(laser_bolt : LaserBolt, collider : Object, shape : CollisionShape3D, normal : Vector3, collision_point : Vector3, collision_fx_scene : PackedScene)

@export var base_damage := 10.0
@export var speed := 1000.0
@export var collision_fx_scene : PackedScene
@export var player_bolt_rad := 0.02
@export var enemy_bolt_rad := 0.1

@export var is_player_bolt := false:
	set(value):
		is_player_bolt = value
		if mesh_instance:
			mesh_instance.mesh.radius \
				= player_bolt_rad if is_player_bolt else enemy_bolt_rad

@onready var mesh_instance := $MeshInstance3D
@onready var particles := $GPUParticles3D
@onready var light := $OmniLight3D
@onready var shapecast := $ShapeCast3D
@onready var ttl_timer := $TTLTimer
@onready var green_laser_bolt_mat := load("res://materials/green_laser_bolt.tres")
@onready var red_laser_bolt_mat := load("res://materials/red_laser_bolt.tres")

var velocity := Vector3.ZERO
var target_position : Vector3
var fired := false
var firer : Node3D


func _ready() -> void:
	var mat : StandardMaterial3D = red_laser_bolt_mat if is_player_bolt \
		else green_laser_bolt_mat
	mesh_instance.set_surface_override_material(0, mat)
	light.light_color = mat.albedo_color
	# Make the bolts a little thicker because they can look thinner than the
	# player bolts since they're not being fired from right by the camera
	mesh_instance.mesh.radius = player_bolt_rad if is_player_bolt else enemy_bolt_rad
	# FIXME We're still getting lasers switching from red to green when the enemy fires
	particles.draw_pass_2.material = mat
	particles.lifetime = ttl_timer.wait_time


func fire(o : Node3D, t : Vector3, f : Node3D) -> void:
	target_position = t
	firer = f
	shapecast.add_exception(firer)
	
	# Make laser inherit the firer's velocity so
	# the player isn't outrunning their own laser bolts
	var dir = (target_position - global_position).normalized()
	var inherited = f.velocity if "velocity" in f else Vector3.ZERO
	velocity = dir * speed + inherited
	
	# TODO Figure out how to fix laser spawn position at high speed, because both this and the inherited velocity stuff ain't cutting it
	global_position = o.global_position
	look_at(global_position + velocity)
	fired = true
	ttl_timer.start()
	visible = true


func _physics_process(delta: float) -> void:
	if ! fired:
		return
	
	shapecast.force_shapecast_update()
	if shapecast.is_colliding():
		for i in range(shapecast.get_collision_count()):
			var collider = shapecast.get_collider(i)
			var hit_point = shapecast.get_collision_point(i)
			var shape_id = shapecast.get_collider_shape(i)
			var shape : CollisionShape3D
			if collider is CollisionObject3D:
				var owner_id = collider.shape_find_owner(shape_id)
				shape = collider.shape_owner_get_owner(owner_id)
			var normal = shapecast.get_collision_normal(i)
			hit.emit(self, collider, shape, normal, hit_point, collision_fx_scene)
		queue_free()
		return
	
	global_position += -global_basis.z * delta * speed
	global_transform.basis = global_basis.orthonormalized()


func _on_ttl_timer_timeout() -> void:
	queue_free()
