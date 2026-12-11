extends Control

@export var speed_boost_vfx_fade_in_duration := 0.2
@export var speed_boost_vfx_fade_out_duration := 1.0

@onready var speed_boost_vfx := %SpeedBoostVFX
@onready var throttle_progress_bar := %ThrottleProgressBar
@onready var laser_overheat_progress_bar := %LaserOverheatProgressBar
@onready var target_label := %TargetLabel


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
	target_label.text = target.name


func clear_selected_target() -> void:
	target_label.text = ""
