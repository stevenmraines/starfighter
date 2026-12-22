extends Control

@export var boss_name := "Virago":
	set(value):
		boss_name = value
		if boss_name_label:
			boss_name_label.text = value

@export var health := 100.0:
	set(value):
		health = value
		if boss_health_bar:
			boss_health_bar.value = health

@export var max_health := 100.0:
	set(value):
		max_health = value
		if boss_health_bar:
			boss_health_bar.max_value = max_health

@onready var boss_name_label := %BossNameLabel
@onready var boss_health_bar := %BossHealthBar


func _ready() -> void:
	boss_name_label.text = boss_name
	boss_health_bar.max_value = max_health
	boss_health_bar.value = health
