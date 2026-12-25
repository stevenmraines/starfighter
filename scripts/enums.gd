class_name GlobalEnums

enum Faction {
	REBELS,
	EMPIRE,
	BLACK_SUN,
}

enum ShipModel {
	X_WING,
	TIE_FIGHTER,
	VIRAGO,
}

static var ShipModelText := {
	ShipModel.X_WING: "X-Wing",
	ShipModel.TIE_FIGHTER: "TIE Fighter",
	ShipModel.VIRAGO: "The Virago",
}

enum BehaviorState {
	IDLE,
	CHASE,
	ATTACK_AND_CHASE,
	EVADE,
}
