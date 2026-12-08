extends Node3D
class_name LaserBolt

@export var speed := 1000.0

@onready var ttl_timer := $TTLTimer

var target : Node3D
var target_position : Vector3
var fired := false


func fire(t : Node3D) -> void:
	target = t
	target_position = target.global_position
	look_at(target_position)
	fired = true
	ttl_timer.start()
	visible = true


func _physics_process(delta: float) -> void:
	if ! fired:
		return
	
	if (target_position - global_position).length() <= 3.0:
		queue_free()
		return
	
	global_position += -global_basis.z * delta * speed
	global_transform.basis = global_basis.orthonormalized()


func _on_ttl_timer_timeout() -> void:
	queue_free()
