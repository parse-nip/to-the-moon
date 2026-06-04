extends RefCounted
class_name BuildJointUtils

enum Kind { FIXED, HINGE, SPRING, NONE }

const WELD_HALF_SPAN := 10.0
const WELD_STRONG_HALF_SPAN := 14.0
const WELD_STRONG_PIN_COUNT := 4
const SPRING_SOFTNESS := 0.35
const SPRING_BIAS := 0.35


static func spawn_between(
	body_a: RigidBody2D,
	body_b: RigidBody2D,
	world_anchor: Vector2,
	kind: Kind
) -> Array[Joint2D]:
	if not is_instance_valid(body_a) or not is_instance_valid(body_b) or body_a == body_b:
		return []

	if body_a.get_parent() != body_b.get_parent():
		push_warning("BuildJoint: bodies need the same parent node.")
		return []

	var joints: Array[Joint2D] = []
	match kind:
		Kind.FIXED:
			if _needs_strong_weld(body_a, body_b):
				joints = _spawn_weld_strong(body_a, body_b, world_anchor)
			else:
				joints = _spawn_weld(body_a, body_b, world_anchor)
		Kind.HINGE:
			var hinge := _spawn_hinge(body_a, body_b, world_anchor)
			if hinge != null:
				joints.append(hinge)
		Kind.SPRING:
			var spring := _spawn_spring(body_a, body_b, world_anchor)
			if spring != null:
				joints.append(spring)

	for joint in joints:
		if is_instance_valid(joint) and joint.is_inside_tree():
			body_a.sleeping = false
			body_b.sleeping = false
			body_a.freeze = false
			body_b.freeze = false

	return joints


static func _needs_strong_weld(body_a: RigidBody2D, body_b: RigidBody2D) -> bool:
	if not is_instance_valid(body_a) or not is_instance_valid(body_b):
		return false
	for body in [body_a, body_b]:
		if body is BuildPart:
			var part := body as BuildPart
			if part.requires_edge_mount() or part.prefers_weld_pin():
				return true
	return false


static func _spawn_weld_strong(
	body_a: RigidBody2D,
	body_b: RigidBody2D,
	world_anchor: Vector2
) -> Array[Joint2D]:
	var tangent := (body_b.global_position - body_a.global_position).orthogonal()
	if tangent.length_squared() < 0.001:
		tangent = body_a.global_transform.x
	tangent = tangent.normalized()
	var normal := tangent.orthogonal()

	var offsets: Array[float] = []
	var span := WELD_STRONG_HALF_SPAN
	for i in range(WELD_STRONG_PIN_COUNT):
		var t := -1.0 + 2.0 * float(i) / float(WELD_STRONG_PIN_COUNT - 1)
		offsets.append(t * span)

	var joints: Array[Joint2D] = []
	for t_off in offsets:
		var pin := _spawn_pin(body_a, body_b, world_anchor + tangent * t_off)
		if pin == null:
			for joint in joints:
				if is_instance_valid(joint):
					joint.queue_free()
			return []
		joints.append(pin)
	# Cross pin for edge mounts that shear apart under thrust.
	var cross := _spawn_pin(body_a, body_b, world_anchor + normal * (span * 0.35))
	if cross != null:
		joints.append(cross)
	return joints


static func _spawn_weld(
	body_a: RigidBody2D,
	body_b: RigidBody2D,
	world_anchor: Vector2
) -> Array[Joint2D]:
	var tangent := (body_b.global_position - body_a.global_position).orthogonal()
	if tangent.length_squared() < 0.001:
		tangent = body_a.global_transform.x
	tangent = tangent.normalized()

	var joints: Array[Joint2D] = []
	for offset in [-WELD_HALF_SPAN, WELD_HALF_SPAN]:
		var pin := _spawn_pin(body_a, body_b, world_anchor + tangent * offset)
		if pin == null:
			for joint in joints:
				if is_instance_valid(joint):
					joint.queue_free()
			return []
		joints.append(pin)
	return joints


static func _spawn_pin(
	body_a: RigidBody2D,
	body_b: RigidBody2D,
	world_anchor: Vector2
) -> PinJoint2D:
	var joint := PinJoint2D.new()
	joint.softness = 0.0
	joint.bias = 0.0
	joint.motor_enabled = false
	if not _attach_joint(body_a, body_b, world_anchor, joint):
		return null
	return joint


static func _spawn_hinge(
	body_a: RigidBody2D,
	body_b: RigidBody2D,
	world_anchor: Vector2
) -> PinJoint2D:
	var joint := PinJoint2D.new()
	joint.softness = 0.02
	joint.bias = 0.15
	joint.motor_enabled = false
	if not _attach_joint(body_a, body_b, world_anchor, joint):
		return null
	return joint


static func _spawn_spring(
	body_a: RigidBody2D,
	body_b: RigidBody2D,
	world_anchor: Vector2
) -> PinJoint2D:
	var joint := PinJoint2D.new()
	joint.softness = SPRING_SOFTNESS
	joint.bias = SPRING_BIAS
	joint.motor_enabled = false
	if not _attach_joint(body_a, body_b, world_anchor, joint):
		return null
	return joint


## Joint is parented to body_a. node_a/node_b paths are relative to the joint node.
static func _attach_joint(
	body_a: RigidBody2D,
	body_b: RigidBody2D,
	world_anchor: Vector2,
	joint: Joint2D
) -> bool:
	if not is_instance_valid(body_a) or not is_instance_valid(body_b):
		return false
	if body_a == body_b:
		return false

	body_a.add_child(joint)
	joint.position = body_a.to_local(world_anchor)
	joint.node_a = NodePath("..")
	var path_b := joint.get_path_to(body_b)
	if path_b.is_empty():
		joint.queue_free()
		push_warning("BuildJoint: could not resolve path to second body from %s." % body_a.name)
		return false

	joint.node_b = path_b
	joint.disable_collision = true

	if joint.get_node_or_null(joint.node_a) != body_a:
		joint.queue_free()
		push_warning("BuildJoint: node_a does not resolve to parent body.")
		return false

	if joint.get_node_or_null(joint.node_b) != body_b:
		joint.queue_free()
		push_warning("BuildJoint: node_b does not resolve to partner body.")
		return false

	return true
