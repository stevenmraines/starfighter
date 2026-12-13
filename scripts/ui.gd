extends Control

@export var speed_boost_vfx_fade_in_duration := 0.2
@export var speed_boost_vfx_fade_out_duration := 1.0
@export var enemy_icon : CompressedTexture2D

@onready var speed_boost_vfx := %SpeedBoostVFX
@onready var throttle_progress_bar := %ThrottleProgressBar
@onready var laser_overheat_progress_bar := %LaserOverheatProgressBar
@onready var target_name_label := %TargetNameLabel
@onready var enemy_direction_icons := $EnemyDirectionIcons


func set_throttle(percentage_of_max_throttle : float) -> void:
	throttle_progress_bar.value = percentage_of_max_throttle


func set_laser_overheat(percentage_of_max_laser_overheat : float) -> void:
	laser_overheat_progress_bar.value = percentage_of_max_laser_overheat


func show_speed_boost_vfx(show := true) -> void:
	var line_color = Color.WHITE if show else Color.TRANSPARENT
	var duration = speed_boost_vfx_fade_in_duration if show else speed_boost_vfx_fade_out_duration
	get_tree().create_tween() \
		.set_ease(Tween.EASE_IN if show else Tween.EASE_OUT) \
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
	
	for i in range(enemies.size()):
		var enemy = enemies[i]
		var enemy_screen_position = camera.unproject_position(enemy.global_position)
		var screen_size = get_viewport_rect().size
		
		if camera.is_position_behind(enemy.global_position):
			continue
		else:
			enemy_screen_position.x = clamp(enemy_screen_position.x, 0, screen_size.x) - 25
			enemy_screen_position.y = clamp(enemy_screen_position.y, 0, screen_size.y) - 50
		
		var icon = TextureRect.new()
		enemy_direction_icons.add_child(icon)
		icon.texture = enemy_icon
		icon.size = Vector2(30,30)
		icon.position = enemy_screen_position
