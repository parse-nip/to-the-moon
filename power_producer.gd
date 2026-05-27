extends BuildPart
class_name PowerProducerPart

@export var producer_kind := "battery"
@export var output_watts := 40.0
@export var stored_watt_seconds := 900.0

@onready var power_out: Node2D = $PowerOut


func has_power_port_out() -> bool:
	return true


func get_power_port_out_world() -> Vector2:
	return power_out.global_position if power_out != null else global_position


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


func get_power_output() -> float:
	if mode != PartMode.LIVE:
		return 0.0
	match producer_kind:
		"battery":
			return output_watts if stored_watt_seconds > 1.0 else 0.0
		"solar":
			return output_watts * _solar_factor()
		"hand_crank":
			return output_watts * _motion_factor()
		"generator":
			return output_watts
		_:
			return output_watts


func consume_power(watts: float, delta: float) -> void:
	if producer_kind != "battery":
		return
	stored_watt_seconds = maxf(0.0, stored_watt_seconds - maxf(0.0, watts) * delta)


func _solar_factor() -> float:
	return 0.25 + clampf((-global_position.y) / 900.0, 0.0, 0.75)


func _motion_factor() -> float:
	return clampf((absf(linear_velocity.x) + absf(angular_velocity) * 18.0) / 160.0, 0.15, 1.0)
