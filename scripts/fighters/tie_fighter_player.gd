extends PlayerShipController

@onready var tie_fighter_fp_mesh := $Meshes/FirstPersonMesh
@onready var tie_fighter_tp_mesh := $Meshes/ThirdPersonMesh
@onready var laser_1 := $LaserSpawnPoints/Laser1
@onready var laser_2 := $LaserSpawnPoints/Laser2
@onready var engine_lights := $EngineLights
@onready var engine_light_l1 := $EngineLights/LightL1
@onready var engine_light_l2 := $EngineLights/LightL2
@onready var engine_light_r1 := $EngineLights/LightR1
@onready var engine_light_r2 := $EngineLights/LightR2

var engine_light_1_max_energy : float
var engine_light_2_max_energy : float


func _ready() -> void:
	model = GlobalEnums.ShipModel.TIE_FIGHTER
	faction = GlobalEnums.Faction.EMPIRE
	
	fp_mesh = tie_fighter_fp_mesh
	tp_mesh = tie_fighter_tp_mesh
	
	laser_indices = {
		0: laser_1,
		1: laser_2,
	}
	
	engine_light_1_max_energy = engine_light_l1.light_energy
	engine_light_2_max_energy = engine_light_l2.light_energy
	
	super()


func _on_throttle_set(value):
	super(value)
	var ratio_of_max = throttle / max_throttle
	engine_light_l1.light_energy = ratio_of_max * engine_light_1_max_energy
	engine_light_l2.light_energy = ratio_of_max * engine_light_2_max_energy
	engine_light_r1.light_energy = ratio_of_max * engine_light_1_max_energy
	engine_light_r2.light_energy = ratio_of_max * engine_light_2_max_energy


func _switch_camera() -> void:
	super()
	engine_lights.visible = ! fp_mesh.visible
