extends Node2D
class_name Rope

## Rest-length link: pulls toward placed length. Cannot extend past rest; slack gently takes up.

const MIN_SPAN := 32.0
const MAX_SPAN := 500.0
const SNAP_RADIUS := 36.0
const REST_SCROLL_STEP := 6.0
const STRETCH_STIFFNESS := 260.0
const SLACK_STIFFNESS := 120.0
const ROPE_WIDTH := 8.0
const COLLISION_PAD := 2.0

const ROPE_LOOSE_COLOR := Color(0.58, 0.42, 0.28, 0.92)
const ROPE_TIGHT_COLOR := Color(0.92, 0.24, 0.18, 0.96)
const HOVER_COLOR := Color(0.92, 0.28, 0.22, 0.98)
const CUT_HIT_RADIUS := 14.0
const SIGNAL_PORT_RADIUS := 36.0

var machine: Node2D = null

var _body_a: RigidBody2D = null
var _body_b: RigidBody2D = null
var _body_a_id := 0
var _body_b_id := 0
var _anchor_local_a := Vector2.ZERO
var _anchor_local_b := Vector2.ZERO
var _rest_length := 0.0

var _line: Line2D
var _tension_label: Label
var _dot_a: Node2D
var _dot_b: Node2D
var _collision_body: AnimatableBody2D
var _collision_shape: CollisionShape2D
var _rect_shape: RectangleShape2D
var _active := false
var _hovered := false
var _last_error := 0.0


func _ready() -> void:
	add_to_group("ropes")


static func resolve_endpoint(world_pos: Vector2) -> Dictionary:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return {
			"part": null,
			"point": world_pos,
		}

	var snap_radius_sq := SNAP_RADIUS * SNAP_RADIUS
	var inside_best: BuildPart = null
	var inside_best_dist := INF
	var anchor_best: BuildPart = null
	var anchor_best_dist := snap_radius_sq
	var surface_best: BuildPart = null
	var surface_best_dist := snap_radius_sq
	var surface_best_point := world_pos

	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var part := node as BuildPart
		if part == null or part.mode == BuildPart.PartMode.GHOST:
			continue

		if part.is_in_group("rope_anchors"):
			var d_anchor := world_pos.distance_squared_to(part.global_position)
			if d_anchor < anchor_best_dist:
				anchor_best_dist = d_anchor
				anchor_best = part
			continue

		var poly := part.get_world_polygon()
		if poly.size() < 3:
			continue

		if Geometry2D.is_point_in_polygon(world_pos, poly):
			var d_inside := world_pos.distance_squared_to(part.global_position)
			if d_inside < inside_best_dist:
				inside_best_dist = d_inside
				inside_best = part
			continue

		var surface := _closest_point_on_polygon(world_pos, poly)
		var d_surface := world_pos.distance_squared_to(surface)
		if d_surface < surface_best_dist:
			surface_best_dist = d_surface
			surface_best = part
			surface_best_point = surface

	if inside_best != null:
		return {
			"part": inside_best,
			"point": world_pos,
		}

	if anchor_best != null:
		return {
			"part": anchor_best,
			"point": anchor_best.global_position,
		}

	if surface_best != null:
		return {
			"part": surface_best,
			"point": surface_best_point,
		}

	return {
		"part": null,
		"point": world_pos,
	}


static func preview_point(world_pos: Vector2) -> Vector2:
	var resolved := resolve_endpoint(world_pos)
	return resolved.get("point", world_pos)


static func rope_from_id(instance_id: int) -> Rope:
	if instance_id == 0:
		return null
	var obj := instance_from_id(instance_id)
	if obj is Rope and is_instance_valid(obj):
		return obj as Rope
	return null


static func resolve_signal_input_endpoint(world_pos: Vector2) -> Dictionary:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return {}

	var snap_radius_sq := SIGNAL_PORT_RADIUS * SIGNAL_PORT_RADIUS
	var best: Rope = null
	var best_anchor := 0
	var best_dist := snap_radius_sq

	for node in (tree as SceneTree).get_nodes_in_group("ropes"):
		var rope := node as Rope
		if rope == null or not rope._bodies_valid():
			continue

		for anchor in 2:
			var port_world := rope.get_signal_port_in_world(anchor)
			var dist_sq := world_pos.distance_squared_to(port_world)
			if dist_sq < best_dist:
				best_dist = dist_sq
				best = rope
				best_anchor = anchor

	if best == null:
		return {}

	return {
		"rope": best,
		"rope_id": best.get_instance_id(),
		"rope_anchor": best_anchor,
		"point": best.get_signal_port_in_world(best_anchor),
	}


static func tension_ratio_from_lengths(rest_length: float, span: float) -> float:
	if span <= 0.001:
		return 0.0
	return clampf(1.0 - (rest_length / span), 0.0, 1.0)


static func color_for_tension(ratio: float) -> Color:
	return ROPE_LOOSE_COLOR.lerp(ROPE_TIGHT_COLOR, clampf(ratio, 0.0, 1.0))


static func make_tension_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.98))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05, 0.92))
	label.add_theme_constant_override("outline_size", 4)
	label.custom_minimum_size = Vector2(48.0, 28.0)
	label.z_index = 3
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _closest_point_on_polygon(world_pos: Vector2, poly: PackedVector2Array) -> Vector2:
	if poly.is_empty():
		return world_pos

	var best := poly[0]
	var best_dist := world_pos.distance_squared_to(best)

	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var closest := Geometry2D.get_closest_point_to_segment(world_pos, a, b)
		var dist := world_pos.distance_squared_to(closest)
		if dist < best_dist:
			best_dist = dist
			best = closest

	return best


static func placement_error(
	endpoint_a: Dictionary,
	endpoint_b: Dictionary
) -> String:
	var part_a: BuildPart = endpoint_a.get("part")
	var part_b: BuildPart = endpoint_b.get("part")
	if part_a == null or part_b == null:
		return "Rope needs two anchors — click parts or empty space."
	if part_a == part_b:
		return "Pick two different anchors (not the same part)."

	var point_a: Vector2 = endpoint_a.get("point", Vector2.ZERO)
	var point_b: Vector2 = endpoint_b.get("point", Vector2.ZERO)
	var span := point_a.distance_to(point_b)
	if span < MIN_SPAN:
		return (
			"Rope too short (%d px) — need at least %d px between anchors."
			% [int(span), int(MIN_SPAN)]
		)
	if span > MAX_SPAN:
		return (
			"Rope too long (%d px) — max %d px between anchors."
			% [int(span), int(MAX_SPAN)]
		)
	return ""


static func create_between(
	host: Node2D,
	endpoint_a: Dictionary,
	endpoint_b: Dictionary,
	owner_machine: Node2D,
	rest_length: float = -1.0
) -> Rope:
	if not placement_error(endpoint_a, endpoint_b).is_empty():
		return null

	var rope := Rope.new()
	host.add_child(rope)
	if not rope.build(endpoint_a, endpoint_b, owner_machine, rest_length):
		rope.queue_free()
		return null

	return rope


static func find_under_mouse(world_pos: Vector2, active_only: bool = false) -> Rope:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return null

	var best: Rope = null
	var best_dist := CUT_HIT_RADIUS * CUT_HIT_RADIUS

	for node in (tree as SceneTree).get_nodes_in_group("ropes"):
		var rope := node as Rope
		if rope == null or not rope._bodies_valid():
			continue
		if active_only and not rope.can_cut():
			continue
		var dist_sq := rope._distance_sq_to_segment(world_pos)
		if dist_sq < best_dist:
			best_dist = dist_sq
			best = rope

	return best


func can_cut() -> bool:
	if not _active or not _bodies_valid():
		return false
	if is_instance_valid(machine) and machine is Machine:
		return (machine as Machine).state == Machine.State.LIVE
	return false


func is_active() -> bool:
	return _active and _bodies_valid()


func wind_rest_length(delta: float) -> void:
	if not _forces_enabled():
		return
	var span := get_anchor_span()
	var next := clampf(_rest_length + delta, MIN_SPAN, span)
	if is_equal_approx(next, _rest_length):
		return
	_rest_length = next
	_last_error = span - _rest_length
	_update_tension_visual()


func touches_world_point(world_pos: Vector2, radius: float) -> bool:
	if not _bodies_valid():
		return false
	var radius_sq := radius * radius
	for segment in get_world_segments():
		for i in segment.size() - 1:
			var a: Vector2 = segment[i]
			var b: Vector2 = segment[i + 1]
			var closest := Geometry2D.get_closest_point_to_segment(world_pos, a, b)
			if world_pos.distance_squared_to(closest) <= radius_sq:
				return true
	return false


func get_world_segments() -> Array:
	if not _bodies_valid():
		return []
	return [PackedVector2Array([_anchor_world_a(), _anchor_world_b()])]


func set_hovered(is_hovered: bool) -> void:
	if _hovered == is_hovered:
		return
	_hovered = is_hovered
	_update_tension_visual()


func cut() -> void:
	if not can_cut():
		return
	freeze_rope()
	if is_instance_valid(machine) and machine.has_method("unregister_rope"):
		machine.unregister_rope(self)
	queue_free()


func _distance_sq_to_segment(world_pos: Vector2) -> float:
	if not _bodies_valid():
		return INF
	var closest := Geometry2D.get_closest_point_to_segment(
		world_pos,
		_anchor_world_a(),
		_anchor_world_b()
	)
	return world_pos.distance_squared_to(closest)


func get_signal_port_in_world(anchor: int) -> Vector2:
	if not _bodies_valid():
		return global_position
	return _anchor_world_a() if anchor == 0 else _anchor_world_b()


func get_anchor_span() -> float:
	if not _bodies_valid():
		return _rest_length
	return _anchor_world_a().distance_to(_anchor_world_b())


func get_rest_length() -> float:
	return _rest_length


func get_endpoint_a_id() -> int:
	return _body_a_id


func get_endpoint_b_id() -> int:
	return _body_b_id


func get_anchor_local_a() -> Vector2:
	return _anchor_local_a


func get_anchor_local_b() -> Vector2:
	return _anchor_local_b


func adjust_rest_length(delta: float) -> void:
	if is_instance_valid(machine) and machine is Machine:
		var owner := machine as Machine
		if not owner.is_being_built() and not owner.allows_player_interaction():
			return
	var span := get_anchor_span()
	var next := clampf(_rest_length + delta, MIN_SPAN, span)
	if is_equal_approx(next, _rest_length):
		return
	_rest_length = next
	_last_error = span - _rest_length
	_update_tension_visual()


func build(
	endpoint_a: Dictionary,
	endpoint_b: Dictionary,
	owner_machine: Node2D,
	rest_length: float = -1.0
) -> bool:
	machine = owner_machine

	var part_a: BuildPart = endpoint_a.get("part")
	var part_b: BuildPart = endpoint_b.get("part")
	if part_a == null or part_b == null or part_a == part_b:
		return false

	_body_a = part_a
	_body_b = part_b
	_body_a_id = part_a.get_instance_id()
	_body_b_id = part_b.get_instance_id()

	var anchor_world_a: Vector2 = endpoint_a.get("point", part_a.global_position)
	var anchor_world_b: Vector2 = endpoint_b.get("point", part_b.global_position)
	_anchor_local_a = _body_a.to_local(anchor_world_a)
	_anchor_local_b = _body_b.to_local(anchor_world_b)
	var span := anchor_world_a.distance_to(anchor_world_b)
	if rest_length < 0.0:
		_rest_length = span
	else:
		_rest_length = clampf(rest_length, MIN_SPAN, span)

	_line = Line2D.new()
	_line.width = ROPE_WIDTH
	_line.default_color = ROPE_LOOSE_COLOR
	_line.antialiased = true
	_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_line.z_index = 0
	add_child(_line)

	_dot_a = _make_endpoint_dot()
	_dot_b = _make_endpoint_dot()
	add_child(_dot_a)
	add_child(_dot_b)

	_tension_label = make_tension_label()
	add_child(_tension_label)

	_setup_collision()
	_sync_collision_exceptions()

	_update_line()
	_sync_player_collision()
	set_physics_process(true)
	return true


func _make_endpoint_dot() -> Node2D:
	var dot: Node2D = preload("res://ui_knot.gd").new()
	dot.z_index = 2
	return dot


func reassign_machine(owner_machine: Node2D) -> void:
	machine = owner_machine


func get_endpoint_parts() -> Array[BuildPart]:
	var out: Array[BuildPart] = []
	if _body_a is BuildPart:
		out.append(_body_a)
	if _body_b is BuildPart and _body_b != _body_a:
		out.append(_body_b)
	return out


func retarget_body(from_part: BuildPart, to_part: BuildPart) -> void:
	if from_part == null or to_part == null or from_part == to_part:
		return

	if _body_a == from_part:
		var world_a := _anchor_world_a()
		_body_a = to_part
		_body_a_id = to_part.get_instance_id()
		_anchor_local_a = _body_a.to_local(world_a)

	if _body_b == from_part:
		var world_b := _anchor_world_b()
		_body_b = to_part
		_body_b_id = to_part.get_instance_id()
		_anchor_local_b = _body_b.to_local(world_b)

	_sync_collision_exceptions()


func _setup_collision() -> void:
	_collision_body = AnimatableBody2D.new()
	_collision_body.sync_to_physics = true
	_collision_body.collision_layer = BuildPart.LAYER_BUILD
	_collision_body.collision_mask = (
		BuildPart.LAYER_WORLD | BuildPart.LAYER_BUILD | BuildPart.LAYER_PLAYER
	)
	add_child(_collision_body)

	_collision_shape = CollisionShape2D.new()
	_rect_shape = RectangleShape2D.new()
	_rect_shape.size = Vector2(1.0, ROPE_WIDTH)
	_collision_shape.shape = _rect_shape
	_collision_body.add_child(_collision_shape)


func _sync_collision_exceptions() -> void:
	if _collision_body == null:
		return

	if is_instance_valid(_body_a):
		_collision_body.add_collision_exception_with(_body_a)
	if is_instance_valid(_body_b):
		_collision_body.add_collision_exception_with(_body_b)

	_sync_player_collision()


func _machine_is_live() -> bool:
	return is_instance_valid(machine) and machine is Machine and (machine as Machine).state == Machine.State.LIVE


func _show_tension_label() -> bool:
	if not is_instance_valid(machine) or not machine is Machine:
		return true
	return (machine as Machine).state == Machine.State.CONSTRUCTION


func _sync_player_collision() -> void:
	if _collision_body == null:
		return
	var mask := BuildPart.LAYER_WORLD | BuildPart.LAYER_BUILD
	var layer := BuildPart.LAYER_BUILD
	if _machine_is_live():
		mask |= BuildPart.LAYER_PLAYER
		layer |= BuildPart.LAYER_PLAYER_WALK
	_collision_body.collision_layer = layer
	_collision_body.collision_mask = mask


func _forces_enabled() -> bool:
	return _active and _machine_is_live() and _bodies_valid()


func get_tension_ratio() -> float:
	return tension_ratio_from_lengths(_rest_length, get_anchor_span())


func get_tension_percent() -> int:
	return int(round(get_tension_ratio() * 100.0))


func _update_collision() -> void:
	if _collision_body == null or not _bodies_valid():
		return

	var world_a := _anchor_world_a()
	var world_b := _anchor_world_b()
	var offset := world_b - world_a
	var length := offset.length()
	if length < 0.001:
		return

	var mid := (world_a + world_b) * 0.5
	_rect_shape.size = Vector2(length + ROPE_WIDTH, ROPE_WIDTH + COLLISION_PAD)
	_collision_body.global_position = mid
	_collision_body.global_rotation = offset.angle()


func validate_for_simulation() -> bool:
	if not _bodies_valid():
		return false
	if _body_a == _body_b:
		return _anchor_local_a.distance_to(_anchor_local_b) >= MIN_SPAN * 0.5
	return true


func activate() -> void:
	_active = true


func freeze_rope() -> void:
	_active = false


func _physics_process(_delta: float) -> void:
	_update_line()
	_sync_player_collision()

	if not _forces_enabled():
		return

	var world_a := _anchor_world_a()
	var world_b := _anchor_world_b()
	var offset := world_b - world_a
	var dist := offset.length()
	if dist < 0.001:
		return

	var dir := offset / dist
	var error := dist - _rest_length
	_last_error = error

	var stiffness := STRETCH_STIFFNESS if error > 0.0 else SLACK_STIFFNESS
	var force := dir * error * stiffness

	_body_a.apply_force(force, world_a - _body_a.global_position)
	_body_b.apply_force(-force, world_b - _body_b.global_position)


func _update_tension_visual() -> void:
	if _line == null or not _bodies_valid():
		return

	var ratio := get_tension_ratio()
	var pct := get_tension_percent()

	if _hovered:
		_line.default_color = HOVER_COLOR
	else:
		_line.default_color = color_for_tension(ratio)

	if _tension_label != null:
		var show_label := _show_tension_label()
		_tension_label.visible = show_label
		if show_label:
			_tension_label.text = str(pct)
			_tension_label.modulate = color_for_tension(ratio)
			var mid := (_anchor_world_a() + _anchor_world_b()) * 0.5
			_tension_label.position = to_local(mid) + Vector2(-24.0, -30.0)


func _bodies_valid() -> bool:
	return is_instance_valid(_body_a) and is_instance_valid(_body_b)


func _anchor_world_a() -> Vector2:
	return _body_a.to_global(_anchor_local_a)


func _anchor_world_b() -> Vector2:
	return _body_b.to_global(_anchor_local_b)


func _update_line() -> void:
	if _line == null or not _bodies_valid():
		return

	_line.points = PackedVector2Array([
		to_local(_anchor_world_a()),
		to_local(_anchor_world_b()),
	])

	if _dot_a != null:
		_dot_a.global_position = _anchor_world_a()
	if _dot_b != null:
		_dot_b.global_position = _anchor_world_b()

	_update_collision()
	_update_tension_visual()
