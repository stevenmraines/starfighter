@tool
extends Node3D

@onready var anim_player := $AnimationPlayer


func get_meshes() -> Array[MeshInstance3D]:
	# TODO
	return []


func close_wings() -> void:
	anim_player.play("close_wings")


func open_wings() -> void:
	anim_player.play("open_wings")
