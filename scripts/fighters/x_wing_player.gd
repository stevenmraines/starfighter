extends PlayerShipController

@onready var x_wing_fp_mesh := $Meshes/FirstPersonMesh
@onready var x_wing_tp_mesh := $Meshes/ThirdPersonMesh
@onready var laser_1 := $LaserSpawnPoints/Laser1
@onready var laser_2 := $LaserSpawnPoints/Laser2
@onready var laser_3 := $LaserSpawnPoints/Laser3
@onready var laser_4 := $LaserSpawnPoints/Laser4

var is_rebel_ship := true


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
	
	super()
