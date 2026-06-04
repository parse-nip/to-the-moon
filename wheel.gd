extends BuildPart
class_name WheelPart

const LIVE_ANGULAR_DAMP_WHEEL := 0.06
const MOUNT_GAP := 18.0


func get_mount_gap() -> float:
	return MOUNT_GAP


func requires_edge_mount() -> bool:
	return false


func requires_edge_snap_placement() -> bool:
	# Hinge inside beams/frames — hub bonds to host volume, not outside edge snap.
	return false


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.LEFT


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func default_joint_kind_with(other: BuildPart) -> int:
	return Joints.Kind.HINGE


func get_joint_anchor_with(_other: BuildPart) -> Vector2:
	return global_position


func set_arm_blend(t: float) -> void:
	super.set_arm_blend(t)
	angular_damp = lerpf(CONSTRUCTION_ANGULAR_DAMP, LIVE_ANGULAR_DAMP_WHEEL, _arm_blend)


func enter_live() -> void:
	super.enter_live()
	angular_damp = LIVE_ANGULAR_DAMP_WHEEL
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	lock_rotation = false


func prefers_weld_pin() -> bool:
	# Never absorb wheels into welded compounds — they must stay separate to spin.
	return true
