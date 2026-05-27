extends Node2D
class_name FusionMarker

const Joints = preload("res://build_joint.gd")

const RADIUS := 14.0
const HOVER_EXTRA := 8.0

var part_a: BuildPart = null
var part_b: BuildPart = null
var machine: Node2D = null
var kind: Joints.Kind = Joints.Kind.FIXED


func setup(a: BuildPart, b: BuildPart, owner_machine: Node2D, start_kind: Joints.Kind = Joints.Kind.FIXED) -> void:
	part_a = a
	part_b = b
	machine = owner_machine
	kind = start_kind
	z_index = 20
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(part_a) or not is_instance_valid(part_b):
		queue_free()
		return
	global_position = BuildPart.compute_joint_anchor(part_a, part_b)
	queue_redraw()


func _draw() -> void:
	var fill := _fill_for_kind()
	if is_mouse_over():
		fill = fill.lightened(0.25)
	draw_circle(Vector2.ZERO, RADIUS, fill)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.95), 2.0)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-5, 5),
		_label_for_kind(),
		HORIZONTAL_ALIGNMENT_CENTER,
		-1,
		14,
		Color(0.08, 0.08, 0.1)
	)


func is_mouse_over() -> bool:
	return global_position.distance_to(get_global_mouse_position()) <= RADIUS + HOVER_EXTRA


func cycle_kind() -> void:
	match kind:
		Joints.Kind.FIXED:
			kind = Joints.Kind.HINGE
		Joints.Kind.HINGE:
			kind = Joints.Kind.SPRING
		Joints.Kind.SPRING:
			kind = Joints.Kind.NONE
		_:
			kind = Joints.Kind.FIXED
	if is_instance_valid(machine) and machine.has_method("set_connection_kind"):
		machine.set_connection_kind(part_a, part_b, kind)
	queue_redraw()


func _fill_for_kind() -> Color:
	match kind:
		Joints.Kind.FIXED:
			return Color(0.95, 0.55, 0.2, 0.92)
		Joints.Kind.HINGE:
			return Color(0.35, 0.75, 0.95, 0.92)
		Joints.Kind.SPRING:
			return Color(0.55, 0.9, 0.45, 0.92)
		Joints.Kind.NONE:
			return Color(0.55, 0.55, 0.58, 0.75)
	return Color.WHITE


func _label_for_kind() -> String:
	match kind:
		Joints.Kind.FIXED:
			return "F"
		Joints.Kind.HINGE:
			return "H"
		Joints.Kind.SPRING:
			return "S"
		Joints.Kind.NONE:
			return "N"
	return "?"
