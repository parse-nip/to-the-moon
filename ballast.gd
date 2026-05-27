extends BuildPart
class_name BallastPart

const BALLAST_MASS := 48.0


func _ready() -> void:
	mass = BALLAST_MASS
	_base_mass = BALLAST_MASS
	super._ready()
