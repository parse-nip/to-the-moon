extends BuildPart
class_name ParachutePart

@export var drag_force := 2600.0
@export var tear_speed := 720.0

@onready var signal_in: Node2D = $SignalIn
@onready var canopy: ColorRect = $Canopy

var _deployed := false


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


func has_signal_port_in() -> bool:
	return true


func get_signal_port_in_world() -> Vector2:
	return signal_in.global_position if signal_in != null else global_position


func set_signal_active(active: bool) -> void:
	if active:
		_deployed = true
	if canopy != null:
		canopy.visible = _deployed


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if integrate_as_edge_mount(state):
		return
	if mode != PartMode.LIVE or not _deployed:
		return
	var speed := state.linear_velocity.length()
	if speed > tear_speed:
		break_apart()
		return
	if speed < 1.0:
		return
	var drag := -state.linear_velocity.normalized() * drag_force
	state.apply_central_force(drag)
