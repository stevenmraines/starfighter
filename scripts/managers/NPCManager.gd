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
	
	for enemy in enemies.filter(func (e): return e and e.health > 0):
		var player_to_enemy_dir = \
			(enemy.global_position - player.global_position).normalized()
		var dot = player_to_enemy_dir.dot(player_dir)
		
		if dot > best_dot:
			best_dot = dot
			enemy_closest_to_reticle = enemy


func _give_orders() -> void:
	for enemy in enemies.filter(func (e): return e and e.health > 0):
		pass
		# FIXME Clean up old enemy state stuff
		#var new_state := GlobalEnums.BehaviorState.IDLE
		#
		#if enemy == enemy_closest_to_reticle:
			#var to_enemy = (enemy.global_position - player.global_position).normalized()
			#var reticle_dot = -player.global_basis.z.dot(to_enemy)
			#if reticle_dot >= in_reticle_threshold:
				#new_state = GlobalEnums.BehaviorState.EVADE
			#else:
				#new_state = GlobalEnums.BehaviorState.CHASE
		#else:
			#new_state = GlobalEnums.BehaviorState.CHASE
		#
		#enemy.change_state(new_state)
