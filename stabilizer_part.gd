extends "res://power_consumer.gd"
class_name StabilizerPart

@export var align_torque := 720.0
@export var damping_torque := 140.0


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if integrate_as_edge_mount(state):
		return
	if not is_powered():
		return
	var body_up := -state.transform.y
	var tilt := body_up.angle_to(Vector2.UP)
	state.apply_torque(-tilt * align_torque - state.angular_velocity * damping_torque)
