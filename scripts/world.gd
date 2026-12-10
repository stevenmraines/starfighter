extends Node3D

@onready var terrain := $Terrain
@onready var player_fighter := $Cockpit
@onready var laser_bolts_container := $LaserBoltsContainer
@onready var collision_fx_container := $CollisionFXContainer
@onready var ui := $UI/Main
@onready var target_shader := load("res://shaders/targeted.gdshader")

var targets := []
var current_target : Node3D
var throttle_boost_activation_percentage : float


func _ready() -> void:
	player_fighter.connect("throttle_changed", _update_ui_throttle)
	throttle_boost_activation_percentage = player_fighter.throttle_boost_activation_percentage
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	targets = get_tree().get_nodes_in_group("Targets")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Free Mouse"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	if event.is_action_released("Mute"):
		var bus_id = AudioServer.get_bus_index("Master")
		AudioServer.set_bus_mute(bus_id, ! AudioServer.is_bus_mute(bus_id))


func _update_ui_throttle(percentage_of_max_throttle : float) -> void:
	ui.set_throttle(percentage_of_max_throttle)
	if percentage_of_max_throttle >= throttle_boost_activation_percentage \
			and ! ui.is_speed_boost_vfx_shown():
		ui.show_speed_boost_vfx()
	if percentage_of_max_throttle < throttle_boost_activation_percentage \
			and ui.is_speed_boost_vfx_shown():
		ui.show_speed_boost_vfx(false)


func _on_cockpit_laser_fired(laser_bolt: LaserBolt, origin: Node3D, default_target: Node3D, firer: Node3D) -> void:
	laser_bolts_container.add_child(laser_bolt)
	laser_bolt.global_position = origin.global_position
	laser_bolt.hit.connect(_on_laser_bolt_hit)
	var target = current_target if current_target else default_target
	laser_bolt.fire(target, firer)


func _on_cockpit_laser_overheat_changed(percentage_of_max_laser_overheat: float) -> void:
	ui.set_laser_overheat(percentage_of_max_laser_overheat)


func _on_laser_bolt_hit(_collider : Object, collision_point : Vector3, collision_fx_scene : PackedScene) -> void:
	var collision_fx_emitter = collision_fx_scene.instantiate()
	collision_fx_container.add_child(collision_fx_emitter)
	collision_fx_emitter.global_position = collision_point
	collision_fx_emitter.emitting = true
	await collision_fx_emitter.finished
	collision_fx_emitter.queue_free()


func _on_cockpit_target_ahead_selected(target : Node3D):
	if current_target:
		_on_cockpit_target_cleared()
	current_target = target
	var target_shader_material = ShaderMaterial.new()
	target_shader_material.shader = target_shader
	current_target.material.next_pass = target_shader_material


func _on_cockpit_target_cleared():
	if current_target:
		current_target.material.next_pass = null
	current_target = null
