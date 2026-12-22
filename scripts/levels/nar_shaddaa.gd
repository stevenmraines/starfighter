extends Level

@onready var virago := $Entities/Virago
@onready var boss_info := $UI/BossInfo


func _on_virago_damage_taken(_t : Node3D, health : int, _max_health : int, _damage : int) -> void:
	boss_info.health = health


func _on_cockpit_damage_taken(health, _damage):
	super(health, _damage)
	if health == 0:
		boss_info.visible = false
