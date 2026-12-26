extends Node3D
class_name Level

signal restart_button_up
signal return_button_up

# TODO Some kind of global songs dictionary like Dictionary[String, AudioStream] would be good, wouldn't have to define these here and in settings.gd
@export var hoth_battle_theme : AudioStream
@export var ace_combat_theme : AudioStream
@export var top_gun_theme : AudioStream
@export var start_with_debug_overlay_visible := false
@export var invert_x := false
@export var invert_y := true
@export var laser_overheat_gradient : GradientTexture1D

@onready var camera := $Camera3D
@onready var terrain := $Terrain
@onready var enemy_manager := $Managers/EnemyManager
@onready var entities := $Entities
@onready var player_ship_wrapper := $Entities/Player
@onready var laser_bolts_container := $LaserBoltsContainer
@onready var collision_fx_container := $CollisionFXContainer
@onready var targeting_raycast := $TargetingRaycast
@onready var refresh_targets_timer := $Timers/RefreshTargetsTimer
@onready var ui := $UI/Main
@onready var settings := $UI/Main/Settings
@onready var debug_overlay := $UI/Main/Debug
@onready var battle_music_player := $Audio/BattleMusicPlayer
@onready var death_music_player := $Audio/DeathMusicPlayer
@onready var death_sfx_player := $Audio/DeathSFXPlayer
@onready var target_candidate_shader := load("res://shaders/spatial/target_candidate.gdshader")
@onready var targeted_shader := load("res://shaders/spatial/targeted.gdshader")

var player : PlayerShipController
var targets := []
var target : Node3D
var throttle_boost_activation_percentage : float
var mouse_movement := Vector2.ZERO
var joypad_movement := Vector2.ZERO
var joypad_index := -1

const TARGETABLE_GROUP = "Targetable"


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player = player_ship_wrapper.player_ship
	throttle_boost_activation_percentage = player.throttle_boost_activation_percentage
	settings.enemy_behavior_state_changed.connect(_on_settings_enemy_behavior_state_changed)
	settings.debug_overlay_toggled.connect(_on_settings_debug_overlay_toggled)
	settings.inversion_toggled.connect(_on_settings_inversion_toggled)
	settings.joypad_deadzones_changed.connect(_on_settings_joypad_deadzones_changed)
	settings.get_node("%RestartButton").button_up.connect(_on_main_restart_button_up)
	settings.get_node("%ReturnButton").button_up.connect(_on_main_return_button_up)
	settings.music_changed.connect(_on_settings_music_changed)
	
	_refresh_targets()
	
	var targetables = get_tree().get_nodes_in_group(TARGETABLE_GROUP)
	
	for node in $Entities.get_children():
		if "laser_fired" in node and node != player_ship_wrapper:
			node.laser_fired.connect(_on_enemy_laser_fired)
		
		if "destroyed" in node:
			node.destroyed.connect(_on_fighter_destroyed)
		
		if "set_player" in node:
			node.set_player(player)
		
		if node is TieFighter:
			node.set_allies(targetables.filter(func(t): return t != node and t != player))
	
	if ! terrain.visible:
		for node in terrain.get_children():
			if node is MeshInstance3D:
				node.get_node("StaticBody3D").process_mode = Node.PROCESS_MODE_DISABLED
			else:
				node.use_collision = false
	else:
		await get_tree().process_frame
		_bake_csg_collision_shapes()
	
	if start_with_debug_overlay_visible:
		_on_settings_debug_overlay_toggled(true)
		settings.debug_overlay_button.button_pressed = true
	
	player.invert_x = invert_x
	player.invert_y = invert_y
	settings.invert_x_button.button_pressed = invert_x
	settings.invert_y_button.button_pressed = invert_y
	debug_overlay.get_node("%InvertX").button_pressed = invert_x
	debug_overlay.get_node("%InvertY").button_pressed = invert_y
	
	var joypads = Input.get_connected_joypads()
	for i in range(joypads.size()):
		joypad_index = i
		if Input.has_joy_light(joypad_index):
			var sampled_color = laser_overheat_gradient.gradient.sample(0)
			Input.set_joy_light(joypad_index, sampled_color)


func _input(event):
	if event is InputEventMouseMotion:
		mouse_movement = event.relative


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Target Ahead"):
		_on_cockpit_targeting_button_released()
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("Settings Menu"):
		if ! ui.settings.visible:
			process_mode = Node.PROCESS_MODE_DISABLED
			ui.show_settings_menu(true)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
	
	if event.is_action_released("Mute"):
		var bus_id = AudioServer.get_bus_index("Master")
		AudioServer.set_bus_mute(bus_id, ! AudioServer.is_bus_mute(bus_id))
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if Input.is_action_pressed("Target Ahead"):
		_on_cockpit_targeting_button_pressed()


func _physics_process(_delta):
	ui.update_enemy_direction_icons(get_tree().get_nodes_in_group(TARGETABLE_GROUP), camera)


func _bake_csg_collision_shapes() -> void:
	for node in terrain.get_children():
		if node is not CSGBox3D:
			continue
		var shape = node.bake_collision_shape()
		var collision_shape = CollisionShape3D.new()
		collision_shape.shape = shape
		var static_body = StaticBody3D.new()
		node.add_child(static_body)
		static_body.add_child(collision_shape)


func _refresh_targets() -> void:
	targets.clear()
	var target_candidates = get_tree().get_nodes_in_group(TARGETABLE_GROUP)
	var viewport_size = get_viewport().get_visible_rect().size
	
	for i in range(target_candidates.size()):
		var candidate = target_candidates[i]
		var behind = camera.is_position_behind(candidate.global_position)
		var candidate_screen_space_position \
			= camera.unproject_position(candidate.global_position)
		var screen_point = Vector2(viewport_size.x / 2, viewport_size.y / 2)
		var screen_center_position = camera.project_position(screen_point, 0)
		var screen_to_candidate_distance = \
			(candidate.global_position - screen_center_position).length()
		var x_position = absf(candidate_screen_space_position.x)
		var y_position = absf(candidate_screen_space_position.y)
		
		if behind or x_position > viewport_size.x or y_position > viewport_size.y \
				or screen_to_candidate_distance > player.targeting_range:
			continue
		
		targets.append(candidate)


func _set_target_candidates_shaders(highlighted : bool) -> void:
	var next_pass = null
	
	for candidate in targets:
		if candidate == target:
			continue
		
		if highlighted:
			var shader_material = ShaderMaterial.new()
			shader_material.shader = target_candidate_shader
			next_pass = shader_material
		
		if "apply_material" in candidate:
			candidate.apply_material(next_pass)
		else:
			candidate.material.next_pass = next_pass


func _choose_target_from_candidates() -> void:
	var candidate_with_best_dot : Node3D = null
	var best_dot := 0.0
	var viewport_size = get_viewport().get_visible_rect().size
	var screen_center = Vector2(viewport_size.x / 2, viewport_size.y / 2)
	var targeting_range = player.targeting_range
	
	for candidate in targets:
		var screen_center_world = camera.project_position(screen_center, 0)
		var targeting_range_endpoint = camera.project_position(screen_center, targeting_range)
		var screen_normal = camera.project_ray_normal(screen_center)
		var to_candidate = (candidate.global_position - screen_center_world).normalized()
		var candidate_dot = to_candidate.dot(screen_normal)
		
		# Check if the object is actually visible and not obscured by another object
		targeting_raycast.position = screen_center_world
		targeting_raycast.target_position = targeting_raycast.to_local(targeting_range_endpoint)
		targeting_raycast.force_raycast_update()
		
		if ! targeting_raycast.is_colliding() \
				or targeting_raycast.get_collider() != candidate:
			continue
		
		if candidate_dot > best_dot:
			best_dot = candidate_dot
			candidate_with_best_dot = candidate
	
	if candidate_with_best_dot:
		target = candidate_with_best_dot
		enemy_manager.enemy_targeted = target


func _update_ui_throttle(percentage_of_max_throttle : float) -> void:
	ui.set_throttle(percentage_of_max_throttle)
	if percentage_of_max_throttle >= throttle_boost_activation_percentage \
			and ! ui.is_speed_boost_vfx_shown():
		ui.show_speed_boost_vfx()
	if percentage_of_max_throttle < throttle_boost_activation_percentage \
			and ui.is_speed_boost_vfx_shown():
		ui.show_speed_boost_vfx(false)


func _on_cockpit_laser_fired(laser_bolt: LaserBolt, origin: Node3D, default_target: Vector3, firer: Node3D) -> void:
	laser_bolts_container.add_child(laser_bolt)
	laser_bolt.global_position = origin.global_position
	laser_bolt.hit.connect(_on_laser_bolt_hit)
	laser_bolt.fire(origin, target.global_position if target else default_target, firer)


func _on_cockpit_laser_overheat_changed(percentage_of_max_laser_overheat: float) -> void:
	if Input.has_joy_light(joypad_index):
		var sampled_color = laser_overheat_gradient.gradient.sample(percentage_of_max_laser_overheat / 100)
		Input.set_joy_light(joypad_index, sampled_color)
	ui.set_laser_overheat(percentage_of_max_laser_overheat)


func _on_laser_bolt_hit(laser_bolt : LaserBolt, collider : Object, shape : CollisionShape3D, normal : Vector3, collision_point : Vector3, collision_fx_scene : PackedScene) -> void:
	if "take_weapon_damage" in collider:
		collider.take_weapon_damage(laser_bolt, collider, shape, normal, collision_point)
	var collision_fx_emitter = collision_fx_scene.instantiate()
	collision_fx_container.add_child(collision_fx_emitter)
	collision_fx_emitter.global_position = collision_point
	collision_fx_emitter.emitting = true
	await collision_fx_emitter.finished
	collision_fx_emitter.queue_free()


func _on_cockpit_target_selected(selected_target):
	ui.set_selected_target(selected_target)


func _on_cockpit_target_cleared():
	if target:
		if "clear_material" in target:
			target.clear_material()
		else:
			target.material.next_pass = null
	target = null
	enemy_manager.enemy_targeted = null
	ui.clear_selected_target()


func _on_cockpit_targeting_button_pressed() -> void:
	if refresh_targets_timer.time_left == 0:
		refresh_targets_timer.start()


func _on_cockpit_targeting_button_released() -> void:
	refresh_targets_timer.stop()
	_set_target_candidates_shaders(false)


func _on_refresh_targets_timer_timeout() -> void:
	# Clear targeted shader from existing target
	if target:
		if "clear_material" in target:
			target.clear_material()
		else:
			target.material.next_pass = null
	
	# Clear highlight on existing target candidates (except for the target)
	_set_target_candidates_shaders(false)
	# Refresh list of on-screen target candidates
	_refresh_targets()
	# Give them our candidate shader
	_set_target_candidates_shaders(true)
	# Pick a new target
	_choose_target_from_candidates()
	
	# Apply targeted shader to target
	if target:
		ui.set_selected_target(target)
		var shader_material = ShaderMaterial.new()
		shader_material.shader = targeted_shader
		
		if "apply_material" in target:
			target.apply_material(shader_material)
		else:
			target.material.next_pass = shader_material


func _on_enemy_laser_fired(laser_bolt: LaserBolt, origin: Node3D, target_pos: Vector3, firer: Node3D) -> void:
	laser_bolts_container.add_child(laser_bolt)
	laser_bolt.global_position = origin.global_position
	laser_bolt.hit.connect(_on_laser_bolt_hit)
	laser_bolt.fire(origin, target_pos, firer)


func _on_fighter_destroyed(fighter : Node3D) -> void:
	if fighter == target:
		_on_cockpit_target_cleared()
	ui.update_enemy_direction_icons(get_tree().get_nodes_in_group(TARGETABLE_GROUP), camera)
	player.pcam_fp_noise_manager.kill(fighter)
	player.pcam_tpd_noise_manager.kill(fighter)
	player.pcam_tpc_noise_manager.kill(fighter)
	player.pcam_tpcin_noise_manager.kill(fighter)


func _on_cockpit_damage_taken(health, _damage):
	ui.set_health(health)
	if health == 0:
		ui.show_speed_boost_vfx(false)
		death_sfx_player.play()
		player.process_mode = Node.PROCESS_MODE_DISABLED
		var timer = get_tree().create_timer(1.2)
		await timer.timeout
		process_mode = Node.PROCESS_MODE_DISABLED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		battle_music_player.stop()
		death_music_player.play()
		ui.show_death_screen()


func _on_main_restart_button_up() -> void:
	restart_button_up.emit()


func _on_main_return_button_up() -> void:
	return_button_up.emit()


func _on_main_settings_menu_hidden():
	process_mode = Node.PROCESS_MODE_INHERIT
	ui.show_settings_menu(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_cockpit_direction_changed(direction_vector):
	ui.set_direction_indicator(direction_vector)


func _on_settings_enemy_behavior_state_changed(state_name : String) -> void:
	for node in get_tree().get_nodes_in_group(TARGETABLE_GROUP):
		if node is TieFighter:
			node.state = GlobalEnums.BehaviorState.ATTACK_AND_CHASE if state_name == "Hostile" \
				else GlobalEnums.BehaviorState.IDLE


func _on_settings_debug_overlay_toggled(toggled_on : bool) -> void:
	debug_overlay.visible = toggled_on
	player.x_wing_cockpit.visible = ! toggled_on


func _on_settings_inversion_toggled(x : bool, y : bool) -> void:
	invert_x = x
	invert_y = y
	player.invert_x = x
	player.invert_y = y
	debug_overlay.get_node("%InvertX").button_pressed = x
	debug_overlay.get_node("%InvertY").button_pressed = y


func _on_settings_joypad_deadzones_changed(left : float, right : float) -> void:
	InputMap.action_set_deadzone("Throttle Up", left)
	InputMap.action_set_deadzone("Throttle Down", left)
	InputMap.action_set_deadzone("Roll Port", left)
	InputMap.action_set_deadzone("Roll Starboard", left)
	InputMap.action_set_deadzone("Pitch Up", right)
	InputMap.action_set_deadzone("Pitch Down", right)
	InputMap.action_set_deadzone("Yaw Port", right)
	InputMap.action_set_deadzone("Yaw Starboard", right)


func _on_settings_music_changed(title : String) -> void:
	if title.contains("Hoth"):
		battle_music_player.stream = hoth_battle_theme
	elif title.contains("Ace"):
		battle_music_player.stream = ace_combat_theme
	else:
		battle_music_player.stream = top_gun_theme
	
	battle_music_player.play()
