extends PlayerShipController

@onready var virago_fp_mesh := $Meshes/FirstPersonMesh
@onready var virago_tp_mesh := $Meshes/ThirdPersonMesh
@onready var laser_1 := $LaserSpawnPoints/Laser1
@onready var laser_2 := $LaserSpawnPoints/Laser2
@onready var laser_3 := $LaserSpawnPoints/Laser3
@onready var laser_4 := $LaserSpawnPoints/Laser4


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
	
	super()
