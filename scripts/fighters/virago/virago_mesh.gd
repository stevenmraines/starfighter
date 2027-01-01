@tool
extends EnemyFighterMesh

@export var close_wings_anim : Animation
@export var open_wings_anim : Animation

@onready var body_1 := %Body_001_Metal_0
@onready var body_2 := %Body_001_PolishedMetalDark_0
@onready var window := %Body_001_DarkWindow_0
@onready var red_engine_glow := %Body_001_RedEngineGlow_0
@onready var upper_wings_1 := %UpperWings_001_Dark_0
@onready var upper_wings_2 := %UpperWings_001_Metal_0
@onready var lower_wings_1 := %LowerWings_001_Dark_0
@onready var lower_wings_2 := %LowerWings_001_Metal_0
@onready var interior_1 := %Interior_001_Metal_0
@onready var interior_2 := %Interior_001_MetalDark_0
@onready var interior_3 := %Interior_001_PolishedMetalBlack_0
@onready var interior_rubber := %Interior_001_Rubber_0
@onready var interior_screen := %Interior_001_BlankScreen_0
@onready var interior_leather := %Interior_001_Leather_0
@onready var left_cannon_parent := %LeftCannon_001
@onready var left_cannon := %LeftCannon_001_Metal_0
@onready var right_cannon_parent := %RightCannon_001
@onready var right_cannon := %RightCannon_001_Metal_0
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


func get_mesh_instances() -> Array[MeshInstance3D]:
	return [
		body_1,
		body_2,
		window,
		red_engine_glow,
		upper_wings_1,
		upper_wings_2,
		lower_wings_1,
		lower_wings_2,
		interior_1,
		interior_2,
		interior_3,
		interior_rubber,
		interior_screen,
		interior_leather,
		left_cannon,
		right_cannon,
	]


func close_wings() -> void:
	anim_player.play("close_wings")


func open_wings() -> void:
	anim_player.play("open_wings")


func can_fire_backwards() -> bool:
	return is_equal_approx(rad_to_deg(absf(left_cannon_parent.rotation.z)), 180) \
		and is_equal_approx(rad_to_deg(absf(right_cannon_parent.rotation.z)), 180)
