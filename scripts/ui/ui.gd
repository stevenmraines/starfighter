extends Control

signal restart_button_up
signal settings_menu_hidden

@export var direction_indicator_icon_min := 36.0
@export var direction_indicator_icon_max := 72.0
@export var speed_boost_vfx_fade_in_duration := 0.2
@export var speed_boost_vfx_fade_out_duration := 1.0
@export var enemy_icon : CompressedTexture2D
@export var enemy_icon_size := Vector2(30,30)
@export var enemy_icon_color := Color.RED
@export var enemy_icon_y_position_offset := -30.0

@onready var speed_boost_vfx := %SpeedBoostVFX
@onready var throttle_progress_bar := %ThrottleProgressBar
@onready var health_progress_bar := %HealthProgressBar
@onready var laser_overheat_progress_bar := %LaserOverheatProgressBar
@onready var direction_indicator_control := %DirectionIndicatorControl
@onready var direction_indicator_icon := %DirectionIndicatorIcon
@onready var target_name_label := %TargetNameLabel
@onready var enemy_direction_icons := $EnemyDirectionIcons
@onready var death_screen := $DeathScreen
@onready var restart_button := $DeathScreen/%RestartButton
@onready var quit_button := $DeathScreen/%QuitButton
@onready var settings := $Settings
@onready var canvas_item_recolor_shader := load("res://shaders/canvas/canvas_item_recolor.gdshader")


func _ready() -> void:
	death_screen.visible = false
	settings.visible = false
	restart_button.button_up.connect(func(): restart_button_up.emit())
	quit_button.button_up.connect(func(): get_tree().quit())


func _unhandled_input(event):
	if event.is_action_released("Settings Menu"):
		if settings.visible:
			settings_menu_hidden.emit()
			get_viewport().set_input_as_handled()


func set_throttle(percentage_of_max_throttle : float) -> void:
	throttle_progress_bar.value = percentage_of_max_throttle


func set_health(percentage_of_max_health : float) -> void:
	health_progress_bar.value = percentage_of_max_health


func set_laser_overheat(percentage_of_max_laser_overheat : float) -> void:
	laser_overheat_progress_bar.value = percentage_of_max_laser_overheat


func set_direction_indicator(direction : Vector2) -> void:
	direction.y *= -1 # Because y is flipped on UI stuff
	var angle = atan2(direction.y, direction.x)
	direction_indicator_control.rotation = angle
	var domain = direction_indicator_icon_max - direction_indicator_icon_min
	direction_indicator_icon.position.x = direction.length() * domain + direction_indicator_icon_min


func show_speed_boost_vfx(show_vfx := true) -> void:
	var line_color = Color.WHITE if show_vfx else Color.TRANSPARENT
	var duration = speed_boost_vfx_fade_in_duration if show_vfx else speed_boost_vfx_fade_out_duration
	speed_boost_vfx.material.set_shader_parameter("animate", show_vfx)
	get_tree().create_tween() \
		.set_ease(Tween.EASE_IN if show_vfx else Tween.EASE_OUT) \
		.tween_property(speed_boost_vfx.material, "shader_parameter/line_color", line_color, duration)


func is_speed_boost_vfx_shown() -> bool:
	return speed_boost_vfx.material.get_shader_parameter("line_color").a > 0


func set_selected_target(target : Node3D) -> void:
	target_name_label.text = target.name


func clear_selected_target() -> void:
	target_name_label.text = ""


func update_enemy_direction_icons(enemies : Array[Node], camera : Camera3D) -> void:
	for node in enemy_direction_icons.get_children():
		node.queue_free()
	
	var screen_size := get_viewport_rect().size
	var screen_center := screen_size / 2.0
	var half_icon := enemy_icon_size / 2.0
	var usable_half_size := screen_center - half_icon
	var inner_rect := Rect2(half_icon, screen_size - enemy_icon_size)
	
	for enemy in enemies:
		var icon_center : Vector2
		var enemy_screen_position = camera.unproject_position(enemy.global_position)
		var on_screen = not camera.is_position_behind(enemy.global_position) \
			and inner_rect.has_point(enemy_screen_position)
		
		if on_screen:
			icon_center = enemy_screen_position
			icon_center.y += enemy_icon_y_position_offset
		else:
			var local_pos = camera.global_transform.affine_inverse() * enemy.global_position
			var dir = Vector2(local_pos.x, -local_pos.y)
			
			# Enemy is dead ahead or dead behind
			if dir.length_squared() < 0.0001:
				dir = Vector2.DOWN
			
			var scale_x := INF if absf(dir.x) < 0.0001 else usable_half_size.x / absf(dir.x)
			var scale_y := INF if absf(dir.y) < 0.0001 else usable_half_size.y / absf(dir.y)
			icon_center = screen_center + dir * minf(scale_x, scale_y)
		
		var icon = TextureRect.new()
		enemy_direction_icons.add_child(icon)
		icon.texture = enemy_icon
		icon.size = enemy_icon_size
		icon.position = icon_center - half_icon
		var shader_material = ShaderMaterial.new()
		shader_material.shader = canvas_item_recolor_shader
		icon.material = shader_material
		shader_material.set_shader_parameter("color", enemy_icon_color)
		
		# FIXME Clean up old enemy state stuff
		#if get_tree().debug_collisions_hint:
			#var label = Label.new()
			#enemy_direction_icons.add_child(label)
			#label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			#label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			#label.add_theme_font_size_override("font_size", 24)
			#label.text = GlobalEnums.BehaviorStateText[enemy.state]
			#await label.resized
			#label.position = icon_center + Vector2(-label.size.x / 2, -label.size.y - 4 - half_icon.y)


func show_death_screen(show_screen := true) -> void:
	death_screen.visible = show_screen


func show_settings_menu(show_settings := true) -> void:
	speed_boost_vfx.material.set_shader_parameter("animate", ! show_settings)
	settings.visible = show_settings
	# FIXME Use get_tree().paused
	settings.process_mode = Node.PROCESS_MODE_INHERIT if show_settings \
		else Node.PROCESS_MODE_DISABLED
