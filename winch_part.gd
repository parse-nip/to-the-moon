extends "res://power_consumer.gd"
class_name WinchPart

@export var wind_speed_px := 26.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_powered():
		return
	var axis := _control_axis()
	if absf(axis) < 0.05:
		return
	var owner := machine as Machine
	if owner == null:
		return
	for node in get_tree().get_nodes_in_group("ropes"):
		var rope := node as Rope
		if rope != null and rope.machine == owner:
			rope.wind_rest_length(-absf(axis) * wind_speed_px * delta)
