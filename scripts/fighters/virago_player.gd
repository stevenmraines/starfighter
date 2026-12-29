extends PlayerShipController

@onready var virago_fp_mesh := $Meshes/FirstPersonMesh
@onready var virago_tp_mesh := $Meshes/ThirdPersonMesh
@onready var laser_1 := $LaserSpawnPoints/Laser1
@onready var laser_2 := $LaserSpawnPoints/Laser2
@onready var laser_3 := $LaserSpawnPoints/Laser3
@onready var laser_4 := $LaserSpawnPoints/Laser4
@onready var engine_lights := $EngineLights
@onready var engine_light_l := $EngineLights/LightL
@onready var engine_light_r := $EngineLights/LightR
@onready var engine_light_t := $EngineLights/LightT
@onready var engine_light_b := $EngineLights/LightB

var engine_light_max_energy : float


func _ready() -> void:
	model = GlobalEnums.ShipModel.VIRAGO
	faction = GlobalEnums.Faction.BLACK_SUN
	
	fp_mesh = virago_fp_mesh
	tp_mesh = virago_tp_mesh
	
	tp_mesh.wings_closed = true
	
	laser_indices = {
		0: laser_1,
		1: laser_2,
		2: laser_3,
		3: laser_4,
	}
	
	engine_light_max_energy = engine_light_l.light_energy
	
	super()


func _on_throttle_set(value):
	super(value)
	var ratio_of_max = throttle / max_throttle
	engine_light_l.light_energy = ratio_of_max * engine_light_max_energy
	engine_light_r.light_energy = ratio_of_max * engine_light_max_energy
	engine_light_t.light_energy = ratio_of_max * engine_light_max_energy
	engine_light_b.light_energy = ratio_of_max * engine_light_max_energy


func _switch_camera() -> void:
	super()
	engine_lights.visible = ! fp_mesh.visible
