extends "res://power_consumer.gd"
class_name LightSensorPart

@onready var glow: ColorRect = $Glow


func set_powered(powered: bool) -> void:
	super.set_powered(powered)
	if glow != null:
		glow.visible = is_powered()
