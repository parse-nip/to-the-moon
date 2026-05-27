extends BuildPart
class_name AltitudeTriggerPart

@export var trigger_altitude_m := 120.0
@export var active_above := true

@onready var signal_out: Node2D = $SignalOut


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.DOWN


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.UP


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func has_signal_port_out() -> bool:
	return true


func get_signal_port_out_world() -> Vector2:
	return signal_out.global_position if signal_out != null else global_position


func is_signal_active() -> bool:
	if mode != PartMode.LIVE:
		return false
	var altitude := _altitude_m()
	return altitude >= trigger_altitude_m if active_above else altitude <= trigger_altitude_m


func _altitude_m() -> float:
	var sea_y := 0.0
	for node in get_tree().get_nodes_in_group("plains_stage"):
		if node is PlainsStage:
			sea_y = (node as PlainsStage).get_sea_level_y()
			break
	return maxf(0.0, (sea_y - global_position.y) / 10.0)
