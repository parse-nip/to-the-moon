extends Node2D
class_name SignalWire

const SNAP_RADIUS := 40.0
const DOT_RADIUS := 2.2
const DOT_SPACING := 8.0
const HOVER_HIT_RADIUS := 14.0
const WIRE_COLOR := Color(1.0, 0.82, 0.12, 0.95)
const WIRE_COLOR_DIM := Color(1.0, 0.82, 0.12, 0.55)
const WIRE_COLOR_INVALID := Color(0.95, 0.22, 0.15, 0.88)
const COSMETIC_COLORS: Array[Color] = [
	Color(1.0, 0.82, 0.12, 0.95),
	Color(0.22, 0.72, 1.0, 0.92),
	Color(0.35, 0.95, 0.45, 0.92),
	Color(0.95, 0.35, 0.55, 0.92),
	Color(0.92, 0.92, 0.92, 0.92),
]

var machine: Node2D = null
var source_id: int = 0
var target_id: int = 0
var target_rope_id: int = 0
var target_rope_anchor: int = 0
var cosmetic_color_index := 0

var _highlighted := false


func _ready() -> void:
	add_to_group("signal_wires")
	z_index = 25
	set_process(true)


static func part_from_id(instance_id: int) -> BuildPart:
	return _part_from_id(instance_id)


static func _part_from_id(instance_id: int) -> BuildPart:
	if instance_id == 0:
		return null
	var obj := instance_from_id(instance_id)
	if obj is BuildPart and is_instance_valid(obj):
		return obj as BuildPart
	return null


static func draw_dotted_line(
	canvas: CanvasItem,
	from_world: Vector2,
	to_world: Vector2,
	color: Color,
	dot_radius: float = DOT_RADIUS,
	spacing: float = DOT_SPACING
) -> void:
	var from_local: Vector2 = canvas.to_local(from_world)
	var to_local: Vector2 = canvas.to_local(to_world)
	var offset: Vector2 = to_local - from_local
	var length: float = offset.length()
	if length < 0.001:
		canvas.draw_circle(from_local, dot_radius, color)
		return

	var dir: Vector2 = offset / length
	var cursor: float = dot_radius
	while cursor < length - dot_radius:
		canvas.draw_circle(from_local + dir * cursor, dot_radius, color)
		cursor += spacing


static func resolve_output_endpoint(world_pos: Vector2) -> Dictionary:
	return _resolve_endpoint(world_pos, true)


static func resolve_input_endpoint(world_pos: Vector2) -> Dictionary:
	var rope_hit := Rope.resolve_signal_input_endpoint(world_pos)
	if not rope_hit.is_empty():
		return rope_hit
	return _resolve_endpoint(world_pos, false)


static func _resolve_endpoint(world_pos: Vector2, want_output: bool) -> Dictionary:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return {}

	var snap_radius_sq := SNAP_RADIUS * SNAP_RADIUS
	var best: BuildPart = null
	var best_dist := snap_radius_sq

	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var part := node as BuildPart
		if part == null or not is_instance_valid(part):
			continue
		if part.mode == BuildPart.PartMode.GHOST:
			continue

		var has_port := (
			part.has_signal_port_out()
			if want_output
			else part.has_signal_port_in()
		)
		if not has_port:
			continue

		var port_world := (
			part.get_signal_port_out_world()
			if want_output
			else part.get_signal_port_in_world()
		)
		var dist_sq := world_pos.distance_squared_to(port_world)
		if dist_sq < best_dist:
			best_dist = dist_sq
			best = part

	if best == null:
		return {}

	return {
		"part": best,
		"part_id": best.get_instance_id(),
		"point": (
			best.get_signal_port_out_world()
			if want_output
			else best.get_signal_port_in_world()
		),
	}


static func _rope_from_endpoint(endpoint: Dictionary) -> Rope:
	var rope_id: int = endpoint.get("rope_id", 0)
	if rope_id != 0:
		var from_id := Rope.rope_from_id(rope_id)
		if from_id != null:
			return from_id
	var rope: Rope = endpoint.get("rope")
	if rope != null and is_instance_valid(rope):
		return rope
	return null


static func placement_error(source: Dictionary, target: Dictionary) -> String:
	var source_part := _part_from_id(source.get("part_id", 0))
	if source_part == null:
		source_part = source.get("part")
		if source_part != null and not is_instance_valid(source_part):
			source_part = null

	var target_rope := _rope_from_endpoint(target)
	var target_part := _part_from_id(target.get("part_id", 0))
	if target_part == null:
		target_part = target.get("part")
		if target_part != null and not is_instance_valid(target_part):
			target_part = null

	if source_part == null:
		return "Wire needs a signal output — click a yellow source port."
	if target_rope == null and target_part == null:
		return "Wire needs an input — engine, parachute, or rope end knot."
	if source_part == target_part:
		return "Pick two different parts."
	if not source_part.has_signal_port_out():
		return "Start the wire on a signal output port."
	if target_rope != null:
		if not target_rope._bodies_valid():
			return "That rope anchor is gone — pick another rope end."
		return ""
	if not target_part.has_signal_port_in():
		return "End the wire on a signal input port or a rope end knot."
	return ""


static func create_between(
	host: Node2D,
	source_part: BuildPart,
	target_part: BuildPart,
	owner_machine: Node2D
) -> SignalWire:
	if source_part == null or target_part == null:
		return null
	if not is_instance_valid(source_part) or not is_instance_valid(target_part):
		return null

	return _create_wire(
		host,
		source_part,
		{"part": target_part, "part_id": target_part.get_instance_id()},
		owner_machine
	)


static func create_between_lever_and_rope(
	host: Node2D,
	source_part: BuildPart,
	target_rope: Rope,
	rope_anchor: int,
	owner_machine: Node2D
) -> SignalWire:
	if source_part == null or target_rope == null:
		return null
	if not is_instance_valid(source_part) or not is_instance_valid(target_rope):
		return null

	return _create_wire(
		host,
		source_part,
		{
			"rope": target_rope,
			"rope_id": target_rope.get_instance_id(),
			"rope_anchor": rope_anchor,
			"point": target_rope.get_signal_port_in_world(rope_anchor),
		},
		owner_machine
	)


static func _create_wire(
	host: Node2D,
	source_part: BuildPart,
	target: Dictionary,
	owner_machine: Node2D
) -> SignalWire:
	if not placement_error(
		{"part": source_part, "part_id": source_part.get_instance_id()},
		target
	).is_empty():
		return null

	var wire := SignalWire.new()
	host.add_child(wire)
	wire.source_id = source_part.get_instance_id()

	var target_rope := _rope_from_endpoint(target)
	if target_rope != null:
		wire.target_id = 0
		wire.target_rope_id = target_rope.get_instance_id()
		wire.target_rope_anchor = int(target.get("rope_anchor", 0))
	else:
		var target_part := _part_from_id(target.get("part_id", 0))
		if target_part == null:
			target_part = target.get("part")
		if target_part == null:
			wire.queue_free()
			return null
		wire.target_id = target_part.get_instance_id()
		wire.target_rope_id = 0

	wire.machine = owner_machine
	wire.queue_redraw()
	return wire


static func wire_exists_between(source_part: BuildPart, target_part: BuildPart) -> bool:
	if source_part == null or target_part == null:
		return false
	if not is_instance_valid(source_part) or not is_instance_valid(target_part):
		return false
	return _wire_exists(
		source_part.get_instance_id(),
		target_part.get_instance_id(),
		0,
		0
	)


static func wire_exists_between_lever_and_rope(
	source_part: BuildPart,
	target_rope: Rope,
	rope_anchor: int
) -> bool:
	if source_part == null or target_rope == null:
		return false
	if not is_instance_valid(source_part) or not is_instance_valid(target_rope):
		return false
	return _wire_exists(
		source_part.get_instance_id(),
		0,
		target_rope.get_instance_id(),
		rope_anchor
	)


static func _wire_exists(
	source_key: int,
	target_part_key: int,
	target_rope_key: int,
	rope_anchor: int
) -> bool:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return false

	for node in (tree as SceneTree).get_nodes_in_group("signal_wires"):
		var wire := node as SignalWire
		if wire == null or not is_instance_valid(wire):
			continue
		if wire.source_id != source_key:
			continue
		if target_rope_key != 0:
			if wire.target_rope_id == target_rope_key and wire.target_rope_anchor == rope_anchor:
				return true
		elif wire.target_id == target_part_key and wire.target_rope_id == 0:
			return true
	return false


static func find_under_mouse(world_pos: Vector2) -> SignalWire:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return null

	var port_radius_sq := SNAP_RADIUS * SNAP_RADIUS
	var line_radius_sq := HOVER_HIT_RADIUS * HOVER_HIT_RADIUS
	var best: SignalWire = null
	var best_dist := line_radius_sq

	for node in (tree as SceneTree).get_nodes_in_group("signal_wires"):
		var wire := node as SignalWire
		if wire == null or not is_instance_valid(wire):
			continue

		var src := wire.get_source_part()
		var tgt := wire.get_target_part()
		var tgt_rope := wire.get_target_rope()
		if src != null:
			var d_sq := world_pos.distance_squared_to(src.get_signal_port_out_world())
			if d_sq <= port_radius_sq:
				return wire
		if tgt != null:
			var d_sq := world_pos.distance_squared_to(tgt.get_signal_port_in_world())
			if d_sq <= port_radius_sq:
				return wire
		if tgt_rope != null:
			var d_sq := world_pos.distance_squared_to(
				tgt_rope.get_signal_port_in_world(wire.target_rope_anchor)
			)
			if d_sq <= port_radius_sq:
				return wire

		var dist_sq := wire._distance_sq_to_line(world_pos)
		if dist_sq < best_dist:
			best_dist = dist_sq
			best = wire

	return best


func get_source_part() -> BuildPart:
	return _part_from_id(source_id)


func get_target_part() -> BuildPart:
	return _part_from_id(target_id)


func get_target_rope() -> Rope:
	return Rope.rope_from_id(target_rope_id)


func get_endpoint_parts() -> Array[BuildPart]:
	var out: Array[BuildPart] = []
	var src := get_source_part()
	var tgt := get_target_part()
	if src != null:
		out.append(src)
	if tgt != null and tgt != src:
		out.append(tgt)
	return out


func retarget_endpoint(from_part: BuildPart, to_part: BuildPart) -> void:
	if from_part == null or to_part == null:
		return
	var from_key := from_part.get_instance_id()
	var to_key := to_part.get_instance_id()
	if source_id == from_key:
		source_id = to_key
	if target_id == from_key:
		target_id = to_key


func reassign_machine(owner_machine: Node2D) -> void:
	machine = owner_machine


func set_highlighted(is_highlighted: bool) -> void:
	if _highlighted == is_highlighted:
		return
	_highlighted = is_highlighted
	queue_redraw()


func is_highlighted() -> bool:
	return _highlighted


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not _should_draw():
		return

	var src := get_source_part()
	if src == null:
		return

	if not _has_valid_target():
		return

	var color := _display_color(_highlighted)
	draw_dotted_line(
		self,
		src.get_signal_port_out_world(),
		_get_target_port_world(),
		color
	)


func _display_color(highlighted: bool) -> Color:
	var base := COSMETIC_COLORS[cosmetic_color_index % COSMETIC_COLORS.size()]
	if highlighted:
		return base
	return Color(base.r, base.g, base.b, base.a * 0.55)


func _has_valid_target() -> bool:
	if get_target_part() != null:
		return true
	var rope := get_target_rope()
	return rope != null and rope._bodies_valid()


func _get_target_port_world() -> Vector2:
	var tgt := get_target_part()
	if tgt != null:
		return tgt.get_signal_port_in_world()
	var rope := get_target_rope()
	if rope != null:
		return rope.get_signal_port_in_world(target_rope_anchor)
	return Vector2.ZERO


func _should_draw() -> bool:
	return get_source_part() != null and _has_valid_target()


func remove() -> void:
	var owner := machine as Machine
	if owner != null and is_instance_valid(owner):
		owner.remove_signal_wire(self)
	else:
		queue_free()


func _distance_sq_to_line(world_pos: Vector2) -> float:
	var src := get_source_part()
	if src == null:
		return INF

	if not _has_valid_target():
		return INF

	var a := src.get_signal_port_out_world()
	var b := _get_target_port_world()
	var closest := Geometry2D.get_closest_point_to_segment(world_pos, a, b)
	return world_pos.distance_squared_to(closest)
