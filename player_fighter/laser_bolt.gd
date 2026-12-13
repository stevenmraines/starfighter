extends Node3D
class_name LaserBolt

signal hit(laser_bolt : LaserBolt, collider : Object, collision_point : Vector3, collision_fx_scene : PackedScene)

@export var base_damage := 10.0
@export var speed := 1000.0
@export var collision_fx_scene : PackedScene

@onready var shapecast := $ShapeCast3D
@onready var ttl_timer := $TTLTimer

var target : Node3D
var target_position : Vector3
var fired := false
var firer : Node3D


func fire(t : Node3D, f : Node3D) -> void:
	target = t
	firer = f
	shapecast.add_exception(firer)
	target_position = target.global_position
	look_at(target_position)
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
			hit.emit(self, collider, hit_point, collision_fx_scene)
		queue_free()
		return
	
	global_position += -global_basis.z * delta * speed
	global_transform.basis = global_basis.orthonormalized()


func _on_ttl_timer_timeout() -> void:
	queue_free()
