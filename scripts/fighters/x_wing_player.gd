extends PlayerShipController

@onready var x_wing_fp_mesh := $Meshes/FirstPersonMesh
@onready var x_wing_tp_mesh := $Meshes/ThirdPersonMesh
@onready var laser_1 := $LaserSpawnPoints/Laser1
@onready var laser_2 := $LaserSpawnPoints/Laser2
@onready var laser_3 := $LaserSpawnPoints/Laser3
@onready var laser_4 := $LaserSpawnPoints/Laser4
@onready var engine_lights := $EngineLights
@onready var engine_light_tl := $EngineLights/LightTL
@onready var engine_light_tr := $EngineLights/LightTR
@onready var engine_light_bl := $EngineLights/LightBL
@onready var engine_light_br := $EngineLights/LightBR

var is_rebel_ship := true
var engine_light_max_energy : float


# TODO Just making a note here to implement in the future: after looking at a clip from Force Awakens it looks like the X-Wing can shoot at least 13-14 bolts/second
func _ready() -> void:
	model = GlobalEnums.ShipModel.X_WING
	faction = GlobalEnums.Faction.REBELS
	
	fp_mesh = x_wing_fp_mesh
	tp_mesh = x_wing_tp_mesh
	
	laser_indices = {
		0: laser_1,
		1: laser_2,
		2: laser_3,
		3: laser_4,
	}
	
	engine_light_max_energy = engine_light_tl.light_energy
	
	super()


func _on_throttle_set(value):
	super(value)
	var ratio_of_max = throttle / max_throttle
	engine_light_tl.light_energy = ratio_of_max * engine_light_max_energy
	engine_light_tr.light_energy = ratio_of_max * engine_light_max_energy
	engine_light_bl.light_energy = ratio_of_max * engine_light_max_energy
	engine_light_br.light_energy = ratio_of_max * engine_light_max_energy


func _switch_camera() -> void:
	super()
	engine_lights.visible = ! fp_mesh.visible
