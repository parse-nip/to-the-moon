extends BuildPart
class_name FinPart

const ALIGN_TORQUE := 420.0
const ANGULAR_DAMP_BONUS := 2.8
const MIN_SPEED := 40.0

@onready var fin_visual: Polygon2D = $FinVisual


func _ready() -> void:
	super._ready()


func requires_edge_mount() -> bool:
	return true


## 10×34 box: broad sides (L/R) for beam edges, root/tip (U/D) for flat faces.
func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.RIGHT


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]


## Tip points toward +Y in default pose — bias keeps it facing away from the host.
func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.DOWN


func prefers_weld_pin() -> bool:
	return true


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if integrate_as_edge_mount(state):
		return

	if mode != PartMode.LIVE:
		return
	if machine is Machine and not (machine as Machine).allows_player_interaction():
		return

	if state.linear_velocity.length() < MIN_SPEED:
		return

	var body_up := -state.transform.y
	var tilt := body_up.angle_to(Vector2.UP)
	state.apply_torque(-tilt * ALIGN_TORQUE - state.angular_velocity * ANGULAR_DAMP_BONUS)
