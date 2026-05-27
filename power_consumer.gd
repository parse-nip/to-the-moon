extends BuildPart
class_name PowerConsumerPart

@export var power_demand_watts := 20.0

@onready var power_in: Node2D = $PowerIn

var _powered := false


func has_power_port_in() -> bool:
	return true


func get_power_port_in_world() -> Vector2:
	return power_in.global_position if power_in != null else global_position


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.DOWN


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func get_power_demand() -> float:
	return power_demand_watts


func set_powered(powered: bool) -> void:
	_powered = powered and mode == PartMode.LIVE


func is_powered() -> bool:
	return _powered and mode == PartMode.LIVE


func _control_axis() -> float:
	var owner := machine as Machine
	if owner == null or not owner.allows_player_interaction():
		return 0.0
	if owner.has_method("has_active_seat") and not owner.has_active_seat():
		return 0.0
	return Input.get_axis("move_left", "move_right")


func _control_throttle() -> float:
	var owner := machine as Machine
	if owner == null or not owner.allows_player_interaction():
		return 0.0
	if owner.has_method("has_active_seat") and not owner.has_active_seat():
		return 0.0
	return 1.0 if Input.is_action_pressed("jump") else 0.0
