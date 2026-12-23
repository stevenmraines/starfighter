@tool
extends Node3D

@export var close_wings_anim : Animation
@export var open_wings_anim : Animation

@onready var left_cannon := %LeftCannon_001
@onready var right_cannon := %RightCannon_001
@onready var anim_player := $AnimationPlayer

var wings_closed := false:
	set(value):
		wings_closed = value
		
		if ! anim_player:
			return
		
		_seek_anim_end(close_wings_anim if wings_closed else open_wings_anim)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	
	_seek_anim_end(close_wings_anim if wings_closed else open_wings_anim)


func _seek_anim_end(anim : Animation) -> void:
	anim_player.assigned_animation = anim.resource_name
	anim_player.seek(anim.length, true)


func get_meshes() -> Array[MeshInstance3D]:
	# TODO
	return []


func close_wings() -> void:
	anim_player.play("close_wings")


func open_wings() -> void:
	anim_player.play("open_wings")


func can_fire_backwards() -> bool:
	return is_equal_approx(rad_to_deg(absf(left_cannon.rotation.z)), 180) \
		and is_equal_approx(rad_to_deg(absf(right_cannon.rotation.z)), 180)
