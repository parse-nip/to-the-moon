extends BuildPart
class_name ResourceTankPart

@export var resource_kind := "fuel"
@export var capacity_liters := 35.0
@export var stored_liters := 35.0

@onready var pipe_out: Node2D = $PipeOut


func has_pipe_port_out() -> bool:
	return true


func get_pipe_port_out_world() -> Vector2:
	return pipe_out.global_position if pipe_out != null else global_position


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.RIGHT


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func resource_amount(kind: String) -> float:
	if kind != resource_kind:
		return 0.0
	return stored_liters


func take_resource(kind: String, liters: float) -> float:
	if kind != resource_kind or liters <= 0.0:
		return 0.0
	var taken := minf(stored_liters, liters)
	stored_liters -= taken
	return taken


func fill_resource(kind: String, liters: float) -> float:
	if kind != resource_kind or liters <= 0.0:
		return 0.0
	var room := capacity_liters - stored_liters
	var added := minf(room, liters)
	stored_liters += added
	return added
