extends BuildPart
class_name LandingLegPart


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.UP


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.DOWN


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func provides_landing_absorption() -> bool:
	return mode == PartMode.LIVE
