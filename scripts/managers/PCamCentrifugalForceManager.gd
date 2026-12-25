extends Node
class_name PCamCentrifugalForceManager

@export var player : PlayerShipController
@export var pivot : Node3D
@export var follow_target : Node3D
@export_subgroup("Pivot Config", "pivot_")
@export var pivot_yaw_rot_deg := 4.0
@export var pivot_pitch_rot_deg := 3.0
@export var pivot_roll_rot_deg := 5.0
@export var pivot_throttle_distance := 0.6
@export var pivot_recenter_duration := 0.25

var follow_target_starting_z := 0.0


# FIXME This class doesn't seem to be working for the TIE fighter in third person
func _ready() -> void:
	follow_target_starting_z = follow_target.position.z


func change_pitch(rotation : float, delta : float) -> void:
	pivot.rotation.x = _next_angle(pivot.rotation.x, rotation, pivot_pitch_rot_deg, delta)


func change_yaw(rotation : float, delta : float) -> void:
	pivot.rotation.y = _next_angle(pivot.rotation.y, rotation, pivot_yaw_rot_deg, delta)


func change_roll(rotation : float, delta : float) -> void:
	pivot.rotation.z = _next_angle(pivot.rotation.z, rotation, pivot_roll_rot_deg, delta)


func change_speed(throttle : float, max_throttle : float, delta : float) -> void:
	var throttle_ratio := clampf(throttle / max_throttle, 0.0, 1.0)
	var target_z := follow_target_starting_z + throttle_ratio * pivot_throttle_distance
	var step := pivot_throttle_distance / pivot_recenter_duration * delta
	follow_target.position.z = move_toward(follow_target.position.z, target_z, step)


func _next_angle(current : float, rotation : float, limit_deg : float, delta : float) -> float:
	var limit := deg_to_rad(limit_deg)
	
	if rotation != 0.0:
		return clampf(current + rotation, -limit, limit)
	
	return move_toward(current, 0.0, limit / pivot_recenter_duration * delta)
