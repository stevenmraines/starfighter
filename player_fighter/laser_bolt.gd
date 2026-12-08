extends Node3D
class_name LaserBolt

@export var speed := 1000.0

@onready var ttl_timer := $TTLTimer

var target : Node3D
var fired := false


func fire(t : Node3D) -> void:
	target = t
	#global_transform.basis = Basis.looking_at(target.position).orthonormalized()
	look_at(target.global_position)
	fired = true
	ttl_timer.start()
	visible = true


func _physics_process(delta: float) -> void:
	if ! fired:
		return
	
	if (target.global_position - global_position).length() <= 3.0:
		print("pos reached")
		queue_free()
		return
	
	global_position += -global_basis.z * delta * speed
	global_transform.basis = global_basis.orthonormalized()


func _on_ttl_timer_timeout() -> void:
	print("ttl expired")
	queue_free()
