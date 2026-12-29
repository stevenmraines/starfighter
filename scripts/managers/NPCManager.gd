extends Node
class_name NPCManager

@export var enemies : Array[CharacterBody3D]
@export var give_orders_interval := 0.5
@export var player_ship_wrapper : PlayerShipWrapper
@export_range(-1, 1, 0.01) var in_reticle_threshold := 0.85

var player : PlayerShipController
var player_last_pos := Vector3.ZERO
var player_dist_moved := 0.0
var enemy_targeted : CharacterBody3D
# FIXME We don't just want the enemy closest to the reticle, but one that falls within some threshold
var enemy_closest_to_reticle : CharacterBody3D
var give_orders_timer : Timer
var last_mesh_instance_r : MeshInstance3D
var last_mesh_instance_ro : MeshInstance3D
var last_mesh_instance_g : MeshInstance3D
var last_mesh_instance_go : MeshInstance3D
var last_mesh_instance_b : MeshInstance3D
var last_mesh_instance_bo : MeshInstance3D


func _ready() -> void:
	await player_ship_wrapper.ready
	player = player_ship_wrapper.player_ship
	player_last_pos = player.global_position
	give_orders_timer = Timer.new()
	give_orders_timer.timeout.connect(_give_orders)
	add_child(give_orders_timer)
	give_orders_timer.start(give_orders_interval)


func _process(_delta: float) -> void:
	player_dist_moved = (player.global_position - player_last_pos).length()
	player_last_pos = player.global_position
	_update_enemy_closest_to_reticle()


func _update_enemy_closest_to_reticle() -> void:
	if ! player:
		return
	
	var player_dir = -player.global_basis.z
	var best_dot = -1.0
	enemy_closest_to_reticle = null
	
	for enemy in enemies.filter(func (e): return e and ! e.is_dying_or_dead()):
		var player_to_enemy_dir = \
			(enemy.global_position - player.global_position).normalized()
		var dot = player_to_enemy_dir.dot(player_dir)
		
		if dot > best_dot:
			best_dot = dot
			enemy_closest_to_reticle = enemy


func _give_orders() -> void:
	for enemy in enemies.filter(func (e): return e and ! e.is_dying_or_dead()):
		_recalc_target_fly_by_dest(enemy)
		
		var new_state := GlobalEnums.BehaviorState.IDLE
		
		if enemy == enemy_closest_to_reticle:
			var to_enemy = (enemy.global_position - player.global_position).normalized()
			var reticle_dot = -player.global_basis.z.dot(to_enemy)
			if reticle_dot >= in_reticle_threshold:
				new_state = GlobalEnums.BehaviorState.EVADE
			else:
				new_state = GlobalEnums.BehaviorState.CHASE
		else:
			new_state = GlobalEnums.BehaviorState.CHASE
		
		enemy.change_state(new_state)


func _recalc_target_fly_by_dest(enemy : CharacterBody3D) -> void:
	var calculate_dest = ! enemy.target_fly_by_dest or enemy.target_dist_moved \
			>= enemy.target_moved_threshold
		
	var dest_reached = enemy.target_fly_by_dest \
		and (enemy.target_fly_by_dest - enemy.global_position).length() <= 0.5
	
	if ! calculate_dest and ! dest_reached:
		return
	
	var dir = _get_fly_by_dir_relative_to_target(enemy)
	var adjacent_offset = enemy.target_last_pos + dir \
		* enemy.target_fly_by_radius
	
	Draw3D.line(enemy.target_last_pos, adjacent_offset, 0.5, enemy.color, -1)
	enemy._update_debug_meshes()
	
	enemy.target_fly_by_dest = adjacent_offset


func _get_fly_by_dir_relative_to_target(enemy : CharacterBody3D) -> Vector3:
	# TODO Factor in target velocity too
	var eb = enemy.global_basis
	var fw = -eb.z
	var rt = eb.x
	var lf = -eb.x
	var up = eb.y
	var dn = -eb.y
	var tt = (enemy.target.global_position - enemy.global_position).normalized()
	var rt_dot = rt.dot(tt)
	var lf_dot = lf.dot(tt)
	var up_dot = up.dot(tt)
	var dn_dot = dn.dot(tt)
	
	var dot_to_axis = {
		rt_dot: rt,
		lf_dot: lf,
		up_dot: up,
		dn_dot: dn,
	}
	
	var closest_dot = null
	var closest_axis = null
	
	for dot in dot_to_axis.keys():
		var axis = dot_to_axis[dot]
		if ! closest_dot or dot > closest_dot:
			closest_dot = dot
			closest_axis = axis
	
	return closest_axis
