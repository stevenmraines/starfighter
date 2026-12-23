extends PlayerShipController

@onready var tie_fighter_fp_mesh := $Meshes/FirstPersonMesh
@onready var tie_fighter_tp_mesh := $Meshes/ThirdPersonMesh
@onready var laser_1 := $LaserSpawnPoints/Laser1
@onready var laser_2 := $LaserSpawnPoints/Laser2


func _ready() -> void:
	model = GlobalEnums.ShipModel.TIE_FIGHTER
	faction = GlobalEnums.Faction.EMPIRE
	
	fp_mesh = tie_fighter_fp_mesh
	tp_mesh = tie_fighter_tp_mesh
	
	laser_indices = {
		0: laser_1,
		1: laser_2,
	}
	
	super()
