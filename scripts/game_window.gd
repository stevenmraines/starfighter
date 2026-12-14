extends Node3D

@export var world_scene : PackedScene

@onready var world := $World


func _ready() -> void:
	world.restart_button_up.connect(_on_world_restart_button_up)


func _on_world_restart_button_up() -> void:
	_renew_world()


func _renew_world() -> void:
	world.queue_free()
	var new_world = world_scene.instantiate()
	new_world.restart_button_up.connect(_on_world_restart_button_up)
	add_child(new_world)
	world = new_world
