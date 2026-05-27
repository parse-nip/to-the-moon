extends WheelPart
class_name PoweredWheelPart

@export var power_demand_watts := 30.0
@export var motor_torque := 18000.0
@export var drive_force := 5200.0

@onready var power_in: Node2D = $PowerIn

var _powered := false


func has_power_port_in() -> bool:
	return true


func get_power_port_in_world() -> Vector2:
	return power_in.global_position if power_in != null else global_position


func get_power_demand() -> float:
	return power_demand_watts


func set_powered(powered: bool) -> void:
	_powered = powered and mode == PartMode.LIVE


func is_powered() -> bool:
	return _powered and mode == PartMode.LIVE


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if integrate_as_edge_mount(state):
		return
	if mode != PartMode.LIVE or not _powered:
		return
	var owner := machine as Machine
	if owner == null or not owner.allows_player_interaction() or not owner.has_active_seat():
		return
	var axis := Input.get_axis("move_left", "move_right")
	if absf(axis) < 0.05:
		return
	state.apply_torque(axis * motor_torque)
	state.apply_central_force(state.transform.x * axis * drive_force)
