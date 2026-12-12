extends Node


func fade_out_volume(stream_player : AudioStreamPlayer, trans := Tween.TRANS_LINEAR, easing := Tween.EASE_IN, duration := 0.5):
	get_tree().create_tween() \
		.tween_property(stream_player, "volume_db", -80, duration) \
		.set_ease(easing) \
		.set_trans(trans)


# TODO Remove this? Doesn't appear to be used. Not a bad idea to stop the sfx player though
func _on_TweenOut_tween_completed(object, _key):
	object.stop()


## target_position should just be the global_position of the thing you want it pointed at
func debug_raycast(position : Vector3, target_position : Vector3, width := 50, ttl := 5.0, parent : Node3D = null) -> void:
	if ! get_tree().debug_collisions_hint:
		ProjectSettings.set_setting("debug/shapes/collision/draw_2d_outlines", true)
	var raycast = RayCast3D.new()
	if ! parent:
		parent = get_tree().current_scene
	parent.add_child(raycast)
	raycast.global_position = position
	raycast.target_position = raycast.to_local(target_position)
	raycast.debug_shape_thickness = width
	raycast.force_raycast_update()
	get_tree().create_tween().tween_callback(raycast.queue_free).set_delay(ttl)
