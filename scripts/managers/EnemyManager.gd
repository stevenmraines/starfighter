extends Node
class_name EnemyManager

@export var player_ship_wrapper : PlayerShipWrapper
@export var enemies : Array[CharacterBody3D]

var player : PlayerShipController
var enemy_targeted : CharacterBody3D:
	set(value):
		enemy_targeted = value
		# FIXME Can't seem to target the Virago
		print(enemy_targeted.name if enemy_targeted else "N/A")
var enemy_closest_to_reticle : CharacterBody3D


func _ready() -> void:
	await player_ship_wrapper.ready
	player = player_ship_wrapper.player_ship


func _process(_delta: float) -> void:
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
