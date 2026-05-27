extends Node2D
class_name PipeLink

const SNAP_RADIUS := 40.0
const PIPE_COLOR := Color(0.25, 0.95, 0.66, 0.9)
const PIPE_COLOR_DIM := Color(0.25, 0.95, 0.66, 0.5)
const PIPE_COLOR_INVALID := Color(0.95, 0.22, 0.15, 0.88)
const HOVER_HIT_RADIUS := 14.0

var machine: Node2D = null
var source_id := 0
var target_id := 0
var _highlighted := false


func _ready() -> void:
	add_to_group("pipes")
	z_index = 23
	set_process(true)


static func part_from_id(instance_id: int) -> BuildPart:
	if instance_id == 0:
		return null
	var obj := instance_from_id(instance_id)
	if obj is BuildPart and is_instance_valid(obj):
		return obj as BuildPart
	return null


static func resolve_output_endpoint(world_pos: Vector2) -> Dictionary:
	return _resolve_endpoint(world_pos, true)


static func resolve_input_endpoint(world_pos: Vector2) -> Dictionary:
	return _resolve_endpoint(world_pos, false)


static func _resolve_endpoint(world_pos: Vector2, want_output: bool) -> Dictionary:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return {}
	var best: BuildPart = null
	var best_dist := SNAP_RADIUS * SNAP_RADIUS
	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var part := node as BuildPart
		if part == null or not is_instance_valid(part) or part.mode == BuildPart.PartMode.GHOST:
			continue
		var has_port := part.has_pipe_port_out() if want_output else part.has_pipe_port_in()
		if not has_port:
			continue
		var point := part.get_pipe_port_out_world() if want_output else part.get_pipe_port_in_world()
		var dist := world_pos.distance_squared_to(point)
		if dist < best_dist:
			best_dist = dist
			best = part
	if best == null:
		return {}
	return {
		"part": best,
		"part_id": best.get_instance_id(),
		"point": best.get_pipe_port_out_world() if want_output else best.get_pipe_port_in_world(),
	}


static func placement_error(source: Dictionary, target: Dictionary) -> String:
	var source_part := part_from_id(source.get("part_id", 0))
	if source_part == null:
		source_part = source.get("part")
	var target_part := part_from_id(target.get("part_id", 0))
	if target_part == null:
		target_part = target.get("part")
	if source_part == null:
		return "Pipe needs a tank or pump output."
	if target_part == null:
		return "Pipe needs an engine or pump input."
	if source_part == target_part:
		return "Pick two different pipe parts."
	if not source_part.has_pipe_port_out():
		return "Start on a green output port."
	if not target_part.has_pipe_port_in():
		return "End on a green input port."
	return ""


static func create_between(host: Node2D, source_part: BuildPart, target_part: BuildPart, owner_machine: Node2D) -> Node2D:
	if source_part == null or target_part == null:
		return null
	var err := placement_error(
		{"part": source_part, "part_id": source_part.get_instance_id()},
		{"part": target_part, "part_id": target_part.get_instance_id()}
	)
	if not err.is_empty():
		return null
	var pipe := (load("res://pipe_link.gd") as Script).new() as Node2D
	host.add_child(pipe)
	pipe.set("source_id", source_part.get_instance_id())
	pipe.set("target_id", target_part.get_instance_id())
	pipe.set("machine", owner_machine)
	return pipe


static func pipe_exists_between(source_part: BuildPart, target_part: BuildPart) -> bool:
	if source_part == null or target_part == null:
		return false
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return false
	for node in (tree as SceneTree).get_nodes_in_group("pipes"):
		var pipe := node as Node2D
		if pipe != null and int(pipe.get("source_id")) == source_part.get_instance_id() and int(pipe.get("target_id")) == target_part.get_instance_id():
			return true
	return false


static func find_under_mouse(world_pos: Vector2) -> Node2D:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return null
	var best: Node2D = null
	var best_dist := HOVER_HIT_RADIUS * HOVER_HIT_RADIUS
	for node in (tree as SceneTree).get_nodes_in_group("pipes"):
		var pipe := node as Node2D
		if pipe == null or not pipe.has_method("_distance_sq_to_line"):
			continue
		var dist := float(pipe.call("_distance_sq_to_line", world_pos))
		if dist < best_dist:
			best_dist = dist
			best = pipe
	return best


func get_source_part() -> BuildPart:
	return part_from_id(source_id)


func get_target_part() -> BuildPart:
	return part_from_id(target_id)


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
	_highlighted = is_highlighted
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var src := get_source_part()
	var tgt := get_target_part()
	if src == null or tgt == null:
		return
	SignalWire.draw_dotted_line(
		self,
		src.get_pipe_port_out_world(),
		tgt.get_pipe_port_in_world(),
		PIPE_COLOR if _highlighted else PIPE_COLOR_DIM,
		2.6,
		7.0
	)


func remove() -> void:
	var owner := machine as Machine
	if owner != null and is_instance_valid(owner):
		owner.unregister_pipe(self)
	queue_free()


func _distance_sq_to_line(world_pos: Vector2) -> float:
	var src := get_source_part()
	var tgt := get_target_part()
	if src == null or tgt == null:
		return INF
	var a := src.get_pipe_port_out_world()
	var b := tgt.get_pipe_port_in_world()
	var closest := Geometry2D.get_closest_point_to_segment(world_pos, a, b)
	return world_pos.distance_squared_to(closest)
