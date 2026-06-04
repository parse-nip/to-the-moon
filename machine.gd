extends Node2D
class_name Machine

enum State { CONSTRUCTION, ARMED, LIVE }

const GROUP_RADIUS := 160.0
const ARM_DURATION := 0.65
const CORNER_BUCKET_SIZE := 22.0
const Joints = preload("res://build_joint.gd")
const FusionMarkerScript = preload("res://fusion_marker.gd")
const PowerWireScript = preload("res://power_wire.gd")
const PipeLinkScript = preload("res://pipe_link.gd")

var state: State = State.CONSTRUCTION
var root_part: BuildPart = null
var parts: Array[BuildPart] = []

# { a, b, kind, marker, physics_a?, physics_b? } — a/b stay as placed parts for anchors.
var _connections: Array = []

# absorbed part instance_id -> survivor instance_id
var _merge_survivor: Dictionary = {}

var _arm_tween: Tween = null
var _ropes: Array[Node2D] = []
var _signal_wires: Array[Node2D] = []
var _power_wires: Array[Node2D] = []
var _pipes: Array[Node2D] = []


func _ready() -> void:
	add_to_group("machines")
	process_priority = 50
	set_physics_process(true)


func allows_player_interaction() -> bool:
	return state == State.LIVE


func has_active_seat() -> bool:
	for part in parts:
		if is_instance_valid(part) and part is SeatPart and part.is_occupied():
			return true
	return false


func _is_power_wire(node: Variant) -> bool:
	return is_instance_valid(node) and node is PowerWire


func _is_pipe(node: Variant) -> bool:
	return is_instance_valid(node) and node.get_script() == PipeLinkScript


## True while the machine is in the builder (CONSTRUCTION) or arming (ARMED) phase.
func is_being_built() -> bool:
	return state == State.CONSTRUCTION


## Player avatar treats edited/construction machines as ghosts — no walk/bounce/lever physics.
func is_player_ghost() -> bool:
	return not allows_player_interaction()


func _physics_process(delta: float) -> void:
	if state != State.LIVE:
		_set_all_propulsion_active(false)
		_set_signal_targets_active(false)
		_set_power_consumers_active(false)
		return
	sync_control_signals()
	sync_power_networks(delta)
	_apply_fin_stabilization(delta)


func _apply_fin_stabilization(delta: float) -> void:
	if state != State.LIVE or root_part == null or not is_instance_valid(root_part):
		return

	var speed := root_part.linear_velocity.length()
	const MIN_SPEED := 40.0
	if speed < MIN_SPEED:
		return

	var body_up := -root_part.global_transform.y
	var tilt := body_up.angle_to(Vector2.UP)
	var torque := -tilt * 420.0 - root_part.angular_velocity * 2.8

	var fin_count := 0
	for part in parts:
		if is_instance_valid(part) and part is FinPart and part.is_edge_mounted():
			fin_count += 1

	if fin_count <= 0:
		return

	root_part.apply_torque(torque * float(fin_count))


func _set_all_propulsion_active(active: bool) -> void:
	for part in parts:
		if is_instance_valid(part) and part is PropulsionPart:
			(part as PropulsionPart).set_thrust_active(active)


func _set_signal_targets_active(active: bool) -> void:
	for part in parts:
		if is_instance_valid(part) and part.has_signal_port_in():
			part.set_signal_active(active)


func _set_power_consumers_active(active: bool) -> void:
	for part in parts:
		if is_instance_valid(part) and part.has_power_port_in():
			part.set_powered(active)


## Only engines and signal-driven parts wired to active signal sources respond.
func sync_control_signals() -> void:
	if state != State.LIVE:
		_set_all_propulsion_active(false)
		_set_signal_targets_active(false)
		return

	_prune_signal_wires()
	var active_ids: Dictionary = {}
	var signal_target_ids: Dictionary = {}

	for wire in _signal_wires:
		if not is_instance_valid(wire) or not wire is SignalWire:
			continue
		var link := wire as SignalWire
		var source := link.get_source_part()
		var target := link.get_target_part()
		if source == null or target == null:
			continue
		if not source.is_signal_active():
			continue
		signal_target_ids[target.get_instance_id()] = true
		if target is PropulsionPart and (target as PropulsionPart).is_ready_to_thrust():
			active_ids[target.get_instance_id()] = true

	for part in parts:
		if not is_instance_valid(part):
			continue
		if part is PropulsionPart:
			(part as PropulsionPart).set_thrust_active(
				active_ids.has(part.get_instance_id())
			)
		if part.has_signal_port_in():
			part.set_signal_active(signal_target_ids.has(part.get_instance_id()))


func sync_propulsion_from_levers() -> void:
	sync_control_signals()


func should_propulsion_thrust(engine: PropulsionPart) -> bool:
	if state != State.LIVE:
		return false
	if engine == null or not is_instance_valid(engine):
		return false
	if engine.mode != BuildPart.PartMode.LIVE:
		return false

	_prune_signal_wires()
	for wire in _signal_wires:
		if not is_instance_valid(wire) or not wire is SignalWire:
			continue
		var link := wire as SignalWire
		if link.get_target_part() != engine:
			continue
		var source := link.get_source_part()
		if source == null:
			continue
		if source.is_signal_active():
			return true
	return false


func sync_power_networks(delta: float) -> void:
	_prune_power_wires()

	for part in parts:
		if is_instance_valid(part) and part.has_power_port_in():
			part.set_powered(false)

	var producer_draw: Dictionary = {}
	var powered_links := 0

	for wire in _power_wires:
		if not _is_power_wire(wire):
			continue
		var link := wire as PowerWire
		var source := link.get_source_part()
		var target := link.get_target_part()
		if source == null or target == null or not target.has_power_port_in():
			continue

		var supply := maxf(0.0, source.get_power_output())
		var demand := maxf(target.get_power_demand(), 1.0)
		if supply < demand * 0.45:
			continue

		target.set_powered(true)
		powered_links += 1
		producer_draw[source] = float(producer_draw.get(source, 0.0)) + demand

	if powered_links <= 0:
		return

	for producer in producer_draw.keys():
		if is_instance_valid(producer):
			(producer as BuildPart).consume_power(float(producer_draw[producer]), delta)


func _pipes_touch_part(target: BuildPart) -> Array:
	_prune_pipes()
	var out: Array = []
	for pipe in _pipes:
		if not _is_pipe(pipe):
			continue
		var link: Variant = pipe
		if target in link.get_endpoint_parts():
			out.append(link)
	return out


func _pipe_component(start: BuildPart) -> Array[BuildPart]:
	var seen: Dictionary = {}
	var queue: Array[BuildPart] = [start]
	var out: Array[BuildPart] = []
	while not queue.is_empty():
		var part := queue.pop_front() as BuildPart
		if part == null or not is_instance_valid(part):
			continue
		if seen.has(part.get_instance_id()):
			continue
		seen[part.get_instance_id()] = true
		out.append(part)
		for pipe in _pipes_touch_part(part):
			for other in pipe.get_endpoint_parts():
				if other != part and not seen.has(other.get_instance_id()):
					queue.append(other)
	return out


func engine_has_piped_fuel(engine: PropulsionPart) -> bool:
	for part in _pipe_component(engine):
		if part != null and part.has_method("resource_amount"):
			if part.resource_amount("fuel") > 0.05:
				return true
	return false


func engine_has_oxidizer(engine: PropulsionPart) -> bool:
	for part in _pipe_component(engine):
		if part != null and part.has_method("resource_amount"):
			if part.resource_amount("oxidizer") > 0.05:
				return true
	return false


func engine_has_powered_pump(engine: PropulsionPart) -> bool:
	for part in _pipe_component(engine):
		if part != null and part.has_method("is_powered") and part.is_powered():
			return true
	return false


func consume_engine_resources(engine: PropulsionPart, fuel_liters: float, oxidizer_liters: float) -> bool:
	var component := _pipe_component(engine)
	var fuel_needed := fuel_liters
	for part in component:
		if fuel_needed <= 0.0:
			break
		if part != null and part.has_method("take_resource"):
			fuel_needed -= part.take_resource("fuel", fuel_needed)
	if fuel_needed > 0.01:
		return false

	var ox_needed := oxidizer_liters
	for part in component:
		if ox_needed <= 0.0:
			break
		if part != null and part.has_method("take_resource"):
			ox_needed -= part.take_resource("oxidizer", ox_needed)
	return true


func engine_thrust_multiplier(engine: PropulsionPart) -> float:
	var fuel := engine_has_piped_fuel(engine)
	var oxidizer := engine_has_oxidizer(engine)
	if not fuel:
		return 1.0
	var multiplier := 0.85
	if oxidizer:
		multiplier = 1.25
	if engine_has_powered_pump(engine):
		multiplier += 0.2
	if not oxidizer:
		multiplier *= _air_breathing_altitude_factor(engine.global_position.y)
	return multiplier


func _air_breathing_altitude_factor(world_y: float) -> float:
	var sea_y := 0.0
	for node in get_tree().get_nodes_in_group("plains_stage"):
		if node is PlainsStage:
			sea_y = (node as PlainsStage).get_sea_level_y()
			break
	var altitude_px := maxf(0.0, sea_y - world_y)
	return lerpf(1.0, 0.55, clampf(altitude_px / 900.0, 0.0, 1.0))


func impact_break_multiplier() -> float:
	for part in parts:
		if is_instance_valid(part) and part.provides_landing_absorption():
			return 1.35
	return 1.0


func register_rope(rope: Node2D) -> void:
	if rope != null and rope not in _ropes:
		_ropes.append(rope)


func unregister_rope(rope: Node2D) -> void:
	_ropes.erase(rope)
	_prune_ropes()


func register_signal_wire(wire: Node2D) -> void:
	if wire != null and wire not in _signal_wires:
		_signal_wires.append(wire)


func unregister_signal_wire(wire: Node2D) -> void:
	_signal_wires.erase(wire)
	_prune_signal_wires()


func register_power_wire(wire: Node2D) -> void:
	if wire != null and wire not in _power_wires:
		_power_wires.append(wire)


func unregister_power_wire(wire: Node2D) -> void:
	_power_wires.erase(wire)
	_prune_power_wires()


func register_pipe(pipe: Node2D) -> void:
	if pipe != null and pipe not in _pipes:
		_pipes.append(pipe)


func unregister_pipe(pipe: Node2D) -> void:
	_pipes.erase(pipe)
	_prune_pipes()


func trigger_signal_from(source: BuildPart) -> void:
	if not allows_player_interaction():
		return
	if source == null or not is_instance_valid(source):
		return

	_prune_signal_wires()
	var source_id := source.get_instance_id()

	for wire in _signal_wires:
		if not is_instance_valid(wire) or not wire is SignalWire:
			continue
		var link := wire as SignalWire
		if link.source_id != source_id:
			continue
		var target_rope := link.get_target_rope()
		if target_rope != null:
			if target_rope.can_cut():
				target_rope.cut()
			continue

	sync_propulsion_from_levers()


func release_signal_from(source: BuildPart) -> void:
	if not allows_player_interaction():
		return
	if source == null or not is_instance_valid(source):
		return
	sync_propulsion_from_levers()


func _prune_signal_wires() -> void:
	var kept: Array[Node2D] = []
	for wire in _signal_wires:
		if not is_instance_valid(wire) or not wire is SignalWire:
			continue
		var link := wire as SignalWire
		if link.get_source_part() == null:
			link.queue_free()
			continue
		if link.get_target_part() == null and link.get_target_rope() == null:
			link.queue_free()
			continue
		kept.append(wire)
	_signal_wires = kept


func _prune_power_wires() -> void:
	var kept: Array[Node2D] = []
	for wire in _power_wires:
		if not _is_power_wire(wire):
			continue
		var link: Variant = wire
		if link.get_source_part() == null or link.get_target_part() == null:
			link.queue_free()
			continue
		kept.append(wire)
	_power_wires = kept


func _prune_pipes() -> void:
	var kept: Array[Node2D] = []
	for pipe in _pipes:
		if not _is_pipe(pipe):
			continue
		var link: Variant = pipe
		if link.get_source_part() == null or link.get_target_part() == null:
			link.queue_free()
			continue
		kept.append(pipe)
	_pipes = kept


func _retarget_signal_wires_from_part(from_part: BuildPart, to_part: BuildPart) -> void:
	_prune_signal_wires()
	for wire in _signal_wires:
		if is_instance_valid(wire) and wire.has_method("retarget_endpoint"):
			wire.retarget_endpoint(from_part, to_part)


func _retarget_power_wires_from_part(from_part: BuildPart, to_part: BuildPart) -> void:
	_prune_power_wires()
	for wire in _power_wires:
		if is_instance_valid(wire) and wire.has_method("retarget_endpoint"):
			wire.retarget_endpoint(from_part, to_part)


func _retarget_pipes_from_part(from_part: BuildPart, to_part: BuildPart) -> void:
	_prune_pipes()
	for pipe in _pipes:
		if is_instance_valid(pipe) and pipe.has_method("retarget_endpoint"):
			pipe.retarget_endpoint(from_part, to_part)


func _retarget_connections_from_part(from_part: BuildPart, to_part: BuildPart) -> void:
	if from_part == null or to_part == null or from_part == to_part:
		return

	for conn in _connections:
		var updated := false
		if _part_from_conn(conn, "a") == from_part:
			conn["a"] = to_part
			updated = true
		if _part_from_conn(conn, "b") == from_part:
			conn["b"] = to_part
			updated = true
		if not updated:
			continue

		var marker: Variant = conn.get("marker")
		if is_instance_valid(marker) and marker.has_method("setup"):
			marker.setup(
				_part_from_conn(conn, "a"),
				_part_from_conn(conn, "b"),
				self,
				conn.get("kind", Joints.Kind.FIXED)
			)


func _part_skips_fixed_merge(part: BuildPart) -> bool:
	if part == null or not is_instance_valid(part):
		return false
	return part.prefers_weld_pin()


func _retarget_ropes_from_part(from_part: BuildPart, to_part: BuildPart) -> void:
	_prune_ropes()
	for rope in _ropes:
		if is_instance_valid(rope) and rope.has_method("retarget_body"):
			rope.retarget_body(from_part, to_part)


func _unify_rope_machines() -> void:
	_prune_ropes()
	var guard := 0

	while guard < 8:
		guard += 1
		var merged := false

		for rope in _ropes:
			if not is_instance_valid(rope) or not rope.has_method("get_endpoint_parts"):
				continue

			var endpoints: Array[BuildPart] = rope.get_endpoint_parts()
			if endpoints.size() < 2:
				continue

			var part_a := endpoints[0]
			var part_b := endpoints[1]
			if not is_instance_valid(part_a) or not is_instance_valid(part_b):
				continue

			var machine_a := part_a.machine as Machine
			var machine_b := part_b.machine as Machine
			if machine_a == null or machine_b == null or machine_a == machine_b:
				continue

			if machine_a != self and machine_b != self:
				continue

			if machine_a == self:
				if machine_b.state != State.CONSTRUCTION:
					machine_b.enter_edit_mode()
				_absorb_other_machine_if_needed(part_b, part_a)
				merged = true
			elif machine_b == self:
				if machine_a.state != State.CONSTRUCTION:
					machine_a.enter_edit_mode()
				_absorb_other_machine_if_needed(part_a, part_b)
				merged = true

		if not merged:
			break


func _finalize_ropes_for_arm() -> void:
	_prune_ropes()
	var kept: Array[Node2D] = []

	for rope in _ropes:
		if not is_instance_valid(rope):
			continue

		if rope.has_method("validate_for_simulation") and not rope.validate_for_simulation():
			rope.queue_free()
			continue

		kept.append(rope)

	_ropes = kept


func _activate_ropes() -> void:
	_prune_ropes()
	for rope in _ropes:
		if is_instance_valid(rope) and rope.has_method("activate"):
			rope.activate()


func _freeze_ropes() -> void:
	_prune_ropes()
	for rope in _ropes:
		if is_instance_valid(rope) and rope.has_method("freeze_rope"):
			rope.freeze_rope()


func _prune_ropes() -> void:
	var kept: Array[Node2D] = []
	for rope in _ropes:
		if is_instance_valid(rope):
			kept.append(rope)
	_ropes = kept


func _has_rope_between(part_a: BuildPart, part_b: BuildPart) -> bool:
	if part_a == null or part_b == null or part_a == part_b:
		return false
	_prune_ropes()
	for rope in _ropes:
		if not is_instance_valid(rope) or not rope.has_method("get_endpoint_parts"):
			continue
		var endpoints: Array[BuildPart] = rope.get_endpoint_parts()
		if endpoints.size() < 2:
			continue
		var has_a := part_a in endpoints
		var has_b := part_b in endpoints
		if has_a and has_b:
			return true
	return false


func remove_part(part: BuildPart) -> void:
	if part == null or not is_instance_valid(part):
		return

	if part not in parts:
		return

	if state != State.CONSTRUCTION:
		return

	_prune_ropes()
	var ropes_to_remove: Array = []

	for rope in _ropes:
		if not is_instance_valid(rope) or not rope.has_method("get_endpoint_parts"):
			continue

		var endpoints: Array[BuildPart] = rope.get_endpoint_parts()
		if part in endpoints:
			ropes_to_remove.append(rope)

	for rope in ropes_to_remove:
		unregister_rope(rope)
		rope.queue_free()

	_prune_signal_wires()
	var wires_to_remove: Array = []
	for wire in _signal_wires:
		if not is_instance_valid(wire) or not wire is SignalWire:
			continue
		var link := wire as SignalWire
		var endpoints: Array[BuildPart] = link.get_endpoint_parts()
		if part in endpoints:
			wires_to_remove.append(wire)

	for wire in wires_to_remove:
		unregister_signal_wire(wire)
		wire.queue_free()

	_prune_power_wires()
	var power_wires_to_remove: Array = []
	for wire in _power_wires:
		if not _is_power_wire(wire):
			continue
		var power_link: Variant = wire
		var power_endpoints: Array[BuildPart] = power_link.get_endpoint_parts()
		if part in power_endpoints:
			power_wires_to_remove.append(wire)

	for wire in power_wires_to_remove:
		unregister_power_wire(wire)
		wire.queue_free()

	_prune_pipes()
	var pipes_to_remove: Array = []
	for pipe in _pipes:
		if not _is_pipe(pipe):
			continue
		var pipe_link: Variant = pipe
		var pipe_endpoints: Array[BuildPart] = pipe_link.get_endpoint_parts()
		if part in pipe_endpoints:
			pipes_to_remove.append(pipe)

	for pipe in pipes_to_remove:
		unregister_pipe(pipe)
		pipe.queue_free()

	var kept: Array = []

	for conn in _connections:
		var a := _part_from_conn(conn, "a")
		var b := _part_from_conn(conn, "b")

		if a == part or b == part:
			var marker: Variant = conn.get("marker")
			if is_instance_valid(marker):
				marker.queue_free()
			continue

		kept.append(conn)

	_connections = kept
	parts.erase(part)

	if root_part == part:
		root_part = parts[0] if not parts.is_empty() else null

	part.machine = null
	part.queue_free()

	if parts.is_empty() and _ropes.is_empty() and _signal_wires.is_empty():
		queue_free()
	else:
		global_position = _centroid()


func handle_part_broken(part: BuildPart) -> void:
	if part == null or not is_instance_valid(part):
		return
	if part not in parts:
		part.queue_free()
		return

	_remove_links_for_part(part)
	var kept_connections: Array = []
	for conn in _connections:
		var a := _part_from_conn(conn, "a")
		var b := _part_from_conn(conn, "b")
		if a == part or b == part:
			var marker: Variant = conn.get("marker")
			if is_instance_valid(marker):
				marker.queue_free()
			continue
		kept_connections.append(conn)
	_connections = kept_connections

	parts.erase(part)
	if root_part == part:
		root_part = parts[0] if not parts.is_empty() else null
	part.machine = null
	part.clear_physics_joints()
	part.queue_free()
	_prune_connections()
	global_position = _centroid()


func _remove_links_for_part(part: BuildPart) -> void:
	_prune_ropes()
	for rope in _ropes.duplicate():
		if not is_instance_valid(rope) or not rope.has_method("get_endpoint_parts"):
			continue
		if part in rope.get_endpoint_parts():
			unregister_rope(rope)
			rope.queue_free()

	_prune_signal_wires()
	for wire in _signal_wires.duplicate():
		if not is_instance_valid(wire) or not wire is SignalWire:
			continue
		if part in (wire as SignalWire).get_endpoint_parts():
			unregister_signal_wire(wire)
			wire.queue_free()

	_prune_power_wires()
	for wire in _power_wires.duplicate():
		if not _is_power_wire(wire):
			continue
		var power_link: Variant = wire
		if part in power_link.get_endpoint_parts():
			unregister_power_wire(wire)
			wire.queue_free()

	_prune_pipes()
	for pipe in _pipes.duplicate():
		if not _is_pipe(pipe):
			continue
		var pipe_link: Variant = pipe
		if part in pipe_link.get_endpoint_parts():
			unregister_pipe(pipe)
			pipe.queue_free()


func refresh_part_connections(part: BuildPart) -> void:
	if state != State.CONSTRUCTION:
		return

	if part == null or not is_instance_valid(part) or part not in parts:
		return

	var kept: Array = []

	for conn in _connections:
		var a := _part_from_conn(conn, "a")
		var b := _part_from_conn(conn, "b")

		if a == part or b == part:
			var other := b if a == part else a
			if other == null or not BuildPart.parts_connected(part, other):
				var marker: Variant = conn.get("marker")
				if is_instance_valid(marker):
					marker.queue_free()
				continue

		kept.append(conn)

	_connections = kept

	for other in parts:
		if other == part or not is_instance_valid(other):
			continue

		if BuildPart.parts_connected(part, other):
			_ensure_connection(part, other)

	_register_global_overlaps(part)
	_rebuild_connections_from_parts()
	_prune_non_touching_connections()
	_collapse_corner_markers()
	_rebuild_missing_markers()
	update_marker_visibility_for_selection([])
	if part.requires_edge_mount():
		part.refresh_mount_cache()
		part.sync_placement_from_mount()
	global_position = _centroid()


func add_part(
	part: BuildPart,
	as_root: bool = false,
	connect_to: BuildPart = null,
	place_pos: Vector2 = Vector2.ZERO,
	place_rot: float = 0.0,
	use_placement: bool = false
) -> void:
	if use_placement:
		part.lock_placement(place_pos, place_rot)

	if connect_to == null:
		connect_to = _find_overlap_in_machine(part)

	if connect_to == null:
		connect_to = BuildPart.find_overlap_partner(
			part.global_position,
			part.rotation,
			part
		)

	if part in parts:
		return

	if as_root or root_part == null:
		root_part = part

	parts.append(part)
	part.enter_construction(self)

	_register_global_overlaps(part)
	_rebuild_connections_from_parts()

	if connect_to != null and is_instance_valid(connect_to) and connect_to != part:
		_absorb_other_machine_if_needed(connect_to, part)

		if connect_to not in parts:
			parts.append(connect_to)

		_register_connection(connect_to, part)

	_prune_non_touching_connections()

	if part.requires_edge_mount():
		part.refresh_mount_cache()
		part.sync_placement_from_mount()

	_collapse_corner_markers()
	_rebuild_missing_markers()
	update_marker_visibility_for_selection([])
	global_position = _centroid()


func _machine_is_mergeable(peer: Machine) -> bool:
	return (
		peer != null
		and is_instance_valid(peer)
		and peer != self
		and peer.state == State.CONSTRUCTION
		and state == State.CONSTRUCTION
	)


func _absorb_other_machine_if_needed(connect_to: BuildPart, incoming: BuildPart) -> void:
	var other_machine: Variant = connect_to.machine

	if other_machine == null or other_machine == self:
		return

	if not is_instance_valid(other_machine):
		return

	var donor := other_machine as Machine

	if donor == null or donor == self:
		return

	if not _machine_is_mergeable(donor):
		if donor.state != State.CONSTRUCTION:
			donor.enter_edit_mode()
		if not _machine_is_mergeable(donor):
			return

	for donor_part in donor.parts:
		if not is_instance_valid(donor_part):
			continue

		if donor_part == incoming:
			continue

		if donor_part not in parts:
			parts.append(donor_part)
			donor_part.machine = self

			if donor_part.mode == BuildPart.PartMode.LIVE:
				donor_part.reopen_construction(self)
			else:
				donor_part.enter_construction(self)

	for conn in donor._connections:
		var da := _part_from_conn(conn, "a")
		var db := _part_from_conn(conn, "b")

		if da == null or db == null:
			continue

		if _has_connection(da, db):
			continue

		_register_connection(
			da,
			db,
			conn.get("kind", Joints.Kind.FIXED)
		)

	for rope in donor._ropes:
		if not is_instance_valid(rope):
			continue
		register_rope(rope)
		if rope.has_method("reassign_machine"):
			rope.reassign_machine(self)

	for wire in donor._signal_wires:
		if not is_instance_valid(wire):
			continue
		register_signal_wire(wire)
		if wire.has_method("reassign_machine"):
			wire.reassign_machine(self)

	for wire in donor._power_wires:
		if not is_instance_valid(wire):
			continue
		register_power_wire(wire)
		if wire.has_method("reassign_machine"):
			wire.reassign_machine(self)

	for pipe in donor._pipes:
		if not is_instance_valid(pipe):
			continue
		register_pipe(pipe)
		if pipe.has_method("reassign_machine"):
			pipe.reassign_machine(self)

	_clear_connection_markers_on(donor)

	donor.parts.clear()
	donor._connections.clear()
	donor._ropes.clear()
	donor._signal_wires.clear()
	donor._power_wires.clear()
	donor._pipes.clear()
	donor.queue_free()


func get_marker_at_mouse() -> Node2D:
	for conn in _connections:
		var marker: Variant = conn.get("marker")

		if not is_instance_valid(marker):
			continue
		if not marker.visible:
			continue

		if marker.has_method("is_mouse_over") and marker.is_mouse_over():
			return marker as Node2D

	return null


func set_connection_kind(a: BuildPart, b: BuildPart, new_kind: Joints.Kind) -> void:
	for conn in _connections:
		if not _same_pair(conn, a, b):
			continue
		_apply_connection_kind(conn, new_kind)
		if _is_flexible_kind(new_kind):
			_demote_other_flexible_at_corner(conn)
		return


func _is_flexible_kind(kind: Joints.Kind) -> bool:
	return kind == Joints.Kind.HINGE or kind == Joints.Kind.SPRING


func _demote_other_flexible_at_corner(keeper: Dictionary) -> void:
	var key := _corner_bucket_key(_connection_anchor(keeper))
	for conn in _connections:
		if conn == keeper:
			continue
		if _corner_bucket_key(_connection_anchor(conn)) != key:
			continue
		var kind: Joints.Kind = conn.get("kind", Joints.Kind.FIXED)
		if not _is_flexible_kind(kind):
			continue
		_apply_connection_kind(conn, Joints.Kind.FIXED)


func _apply_connection_kind(conn: Dictionary, kind: Joints.Kind) -> void:
	var a := _part_from_conn(conn, "a")
	var b := _part_from_conn(conn, "b")
	if a == null:
		a = _conn_live_part(conn, "a")
	if b == null:
		b = _conn_live_part(conn, "b")
	if a != null and b != null:
		kind = _sanitize_connection_kind(a, b, kind)

	conn["kind"] = kind
	var marker: Variant = conn.get("marker")
	if is_instance_valid(marker):
		marker.kind = kind
		if marker.has_method("queue_redraw"):
			marker.queue_redraw()


func _find_overlap_in_machine(part: BuildPart) -> BuildPart:
	for other in parts:
		if other == part:
			continue

		if not is_instance_valid(other):
			continue

		if BuildPart.should_merge(part, other):
			return other

	return null


func _register_global_overlaps(part: BuildPart) -> void:
	for node in get_tree().get_nodes_in_group("build_parts"):
		var other := node as BuildPart

		if other == null:
			continue

		if other == part:
			continue

		if not is_instance_valid(other):
			continue

		if other.mode == BuildPart.PartMode.GHOST:
			continue

		if not BuildPart.should_merge(part, other):
			continue

		var other_machine := other.machine as Machine
		if other_machine != null and other_machine != self:
			if other_machine.state != State.CONSTRUCTION:
				other_machine.enter_edit_mode()
			if not _machine_is_mergeable(other_machine):
				continue

		_absorb_other_machine_if_needed(other, part)

		if other not in parts:
			parts.append(other)
			other.machine = self

			if other.mode == BuildPart.PartMode.LIVE:
				other.reopen_construction(self)
			else:
				other.enter_construction(self)

		if not BuildPart.parts_connected(part, other):
			continue

		_ensure_connection(other, part)


func _part_from_conn(conn: Dictionary, key: String) -> BuildPart:
	var p: Variant = conn.get(key)

	if p == null:
		return null

	if not is_instance_valid(p):
		return null

	return p as BuildPart


func _same_pair(conn: Dictionary, a: BuildPart, b: BuildPart) -> bool:
	var ca := _part_from_conn(conn, "a")
	var cb := _part_from_conn(conn, "b")

	if ca == null or cb == null:
		return false

	return (ca == a and cb == b) or (ca == b and cb == a)


func _has_connection(a: BuildPart, b: BuildPart) -> bool:
	for conn in _connections:
		if _same_pair(conn, a, b):
			return true

	return false


func get_partner_connection(part: BuildPart) -> Dictionary:
	part = _resolve_part(part)
	if part == null or not is_instance_valid(part):
		return {}

	var needs_edge_host := part.requires_edge_mount()
	var fallback: Dictionary = {}
	var best: Dictionary = {}
	var best_score := INF

	for conn in _connections:
		var a := _conn_live_part(conn, "a")
		var b := _conn_live_part(conn, "b")
		if a == null or b == null:
			continue

		var other: BuildPart = null
		if a == part and b != part:
			other = b
		elif b == part and a != part:
			other = a

		if other == null:
			continue

		var kind: Joints.Kind = conn.get("kind", Joints.Kind.FIXED)
		var candidate := {
			"partner": other,
			"kind": kind,
		}

		if not needs_edge_host:
			return candidate

		if kind != Joints.Kind.FIXED or not BuildPart.parts_edge_attached(part, other):
			if fallback.is_empty():
				fallback = candidate
			continue

		var score := BuildPart.gap_from_point_to_part(part.global_position, other)
		if other.requires_edge_mount():
			score += 1000000.0
		if best.is_empty() or score < best_score:
			best = candidate
			best_score = score

	if not best.is_empty():
		return best
	return fallback


func _conn_live_part(conn: Dictionary, key: String) -> BuildPart:
	var physics_key := "physics_a" if key == "a" else "physics_b"
	var via_physics: Variant = conn.get(physics_key)
	if via_physics != null and is_instance_valid(via_physics):
		return _resolve_part(via_physics as BuildPart)

	var placed := _part_from_conn(conn, key)
	if placed != null:
		return _resolve_part(placed)

	return null


func _infer_connection_kind(a: BuildPart, b: BuildPart) -> Joints.Kind:
	if a.requires_edge_mount() or b.requires_edge_mount():
		return Joints.Kind.FIXED

	if a is WheelPart or b is WheelPart:
		return Joints.Kind.HINGE

	var kind := Joints.Kind.FIXED
	var kind_a := a.default_joint_kind_with(b)
	if kind_a != BuildPart.JOINT_KIND_DEFAULT:
		kind = kind_a as Joints.Kind
	var kind_b := b.default_joint_kind_with(a)
	if kind_b != BuildPart.JOINT_KIND_DEFAULT:
		if kind == Joints.Kind.FIXED or _is_flexible_kind(kind_b as Joints.Kind):
			kind = kind_b as Joints.Kind
	return kind


func _connection_pair_requires_fixed(a: BuildPart, b: BuildPart) -> bool:
	if a == null or b == null:
		return false
	if not is_instance_valid(a) or not is_instance_valid(b):
		return false
	return a.requires_edge_mount() or b.requires_edge_mount()


func _sanitize_connection_kind(
	a: BuildPart,
	b: BuildPart,
	kind: Joints.Kind
) -> Joints.Kind:
	if _connection_pair_requires_fixed(a, b):
		return Joints.Kind.FIXED
	return kind


func _register_connection(
	a: BuildPart,
	b: BuildPart,
	kind: Joints.Kind = Joints.Kind.FIXED
) -> void:

	if not is_instance_valid(a):
		return

	if not is_instance_valid(b):
		return

	kind = _sanitize_connection_kind(a, b, kind)

	for conn in _connections:
		if _same_pair(conn, a, b):
			var resolved_kind: Joints.Kind = kind
			if kind == Joints.Kind.FIXED and not _connection_pair_requires_fixed(a, b):
				resolved_kind = conn.get("kind", Joints.Kind.FIXED)
			_apply_connection_kind(conn, resolved_kind)
			if not is_instance_valid(conn.get("marker")):
				_spawn_connection_marker(conn)
			return

	if kind == Joints.Kind.FIXED:
		kind = _infer_connection_kind(a, b)

	var marker: Node2D = FusionMarkerScript.new()
	add_child(marker)
	marker.setup(a, b, self, kind)

	_connections.append({
		"a": a,
		"b": b,
		"kind": kind,
		"marker": marker,
	})

	_collapse_corner_markers()


func _ensure_connection(a: BuildPart, b: BuildPart) -> void:
	if _has_connection(a, b):
		for conn in _connections:
			if not _same_pair(conn, a, b):
				continue
			var marker: Variant = conn.get("marker")
			if not is_instance_valid(marker):
				_spawn_connection_marker(conn)
			break
		return

	_register_connection(a, b)


func _connection_kind(conn: Dictionary) -> Joints.Kind:
	# After _sync_connection_kinds_from_markers() runs, conn["kind"] is authoritative.
	# Don't re-read the marker here — it may already be hidden/freed during arming.
	return conn.get("kind", Joints.Kind.FIXED)


func _sync_connection_kinds_from_markers() -> void:
	for conn in _connections:
		var marker: Variant = conn.get("marker")
		if is_instance_valid(marker):
			_apply_connection_kind(conn, marker.kind)
		else:
			_apply_connection_kind(conn, conn.get("kind", Joints.Kind.FIXED))


func _rebuild_connections_from_parts() -> void:
	for i in range(parts.size()):
		var a := parts[i]

		if not is_instance_valid(a):
			continue

		for j in range(i + 1, parts.size()):
			var b := parts[j]

			if not is_instance_valid(b):
				continue

			if BuildPart.parts_connected(a, b):
				_ensure_connection(a, b)

	_collapse_corner_markers()


func _prune_non_touching_connections() -> void:
	var kept: Array = []

	for conn in _connections:
		var a := _part_from_conn(conn, "a")
		var b := _part_from_conn(conn, "b")
		if a == null or b == null or not BuildPart.parts_connected(a, b):
			var marker: Variant = conn.get("marker")
			if is_instance_valid(marker):
				marker.queue_free()
			continue
		kept.append(conn)

	_connections = kept


func _corner_bucket_key(anchor: Vector2) -> Vector2i:
	return Vector2i(
		int(round(anchor.x / CORNER_BUCKET_SIZE)),
		int(round(anchor.y / CORNER_BUCKET_SIZE))
	)


func _connection_anchor(conn: Dictionary) -> Vector2:
	var a := _part_from_conn(conn, "a")
	var b := _part_from_conn(conn, "b")
	if a == null or b == null:
		return Vector2.ZERO
	return BuildPart.compute_joint_anchor(a, b)


func _connection_pair_sort_key(conn: Dictionary) -> Vector2i:
	var a := _part_from_conn(conn, "a")
	var b := _part_from_conn(conn, "b")
	if a == null or b == null:
		return Vector2i(2147483647, 2147483647)
	var lo := mini(a.get_instance_id(), b.get_instance_id())
	var hi := maxi(a.get_instance_id(), b.get_instance_id())
	return Vector2i(lo, hi)


func _pick_primary_corner_connection(group: Array) -> Dictionary:
	var best: Dictionary = group[0]
	var best_key := _connection_pair_sort_key(best)

	for conn in group:
		var kind: Joints.Kind = conn.get("kind", Joints.Kind.FIXED)
		var best_kind: Joints.Kind = best.get("kind", Joints.Kind.FIXED)
		if _is_flexible_kind(kind) and not _is_flexible_kind(best_kind):
			best = conn
			best_key = _connection_pair_sort_key(conn)
			continue

		var key := _connection_pair_sort_key(conn)
		if key < best_key:
			best = conn
			best_key = key

	return best


func _connection_involves_wheel(conn: Dictionary) -> bool:
	var a := _part_from_conn(conn, "a")
	var b := _part_from_conn(conn, "b")
	return a is WheelPart or b is WheelPart


## One fuse dot per corner while building.
func _collapse_corner_markers() -> void:
	var buckets: Dictionary = {}

	for conn in _connections:
		var anchor := _connection_anchor(conn)
		if anchor == Vector2.ZERO:
			continue
		var key := _corner_bucket_key(anchor)
		if not buckets.has(key):
			buckets[key] = []
		(buckets[key] as Array).append(conn)

	for key in buckets:
		var group: Array = buckets[key]
		if group.size() <= 1:
			continue

		var keeper: Dictionary = _pick_primary_corner_connection(group)
		for conn in group:
			if conn == keeper:
				continue
			# Wheel hinges stay visible — they're the primary joint to edit.
			if _connection_involves_wheel(conn):
				continue
			var marker: Variant = conn.get("marker")
			if is_instance_valid(marker):
				marker.queue_free()
			conn["marker"] = null


## One hinge/spring joint per corner when arming.
func _dedupe_corner_flexible_joints() -> void:
	var buckets: Dictionary = {}

	for conn in _connections:
		var kind: Joints.Kind = conn.get("kind", Joints.Kind.FIXED)
		if not _is_flexible_kind(kind):
			continue

		var anchor := _connection_anchor(conn)
		if anchor == Vector2.ZERO:
			continue

		var key := _corner_bucket_key(anchor)
		if not buckets.has(key):
			buckets[key] = []
		(buckets[key] as Array).append(conn)

	for key in buckets:
		var group: Array = buckets[key]
		if group.size() <= 1:
			continue

		var keeper: Dictionary = _pick_primary_corner_connection(group)
		for conn in group:
			if conn == keeper:
				continue
			_apply_connection_kind(conn, Joints.Kind.FIXED)


func _uf_find(parent: Dictionary, node: BuildPart) -> BuildPart:
	var root: BuildPart = parent[node]

	if root != node:
		root = _uf_find(parent, root)
		parent[node] = root

	return root


# ONLY fixed links merge.
# HINGE/SPRING links NEVER collapse bodies together.
func _fixed_connection_groups() -> Array:
	var parent: Dictionary = {}

	for p in parts:
		if is_instance_valid(p):
			parent[p] = p

	for conn in _connections:
		var kind: Joints.Kind = conn.get("kind", Joints.Kind.FIXED)

		if kind != Joints.Kind.FIXED:
			continue

		var a := _part_from_conn(conn, "a")
		var b := _part_from_conn(conn, "b")

		if a == null or b == null:
			continue

		if not parent.has(a):
			parent[a] = a

		if not parent.has(b):
			parent[b] = b

		var ra := _uf_find(parent, a)
		var rb := _uf_find(parent, b)

		if ra != rb:
			parent[ra] = rb

	var grouped: Dictionary = {}

	for p in parts:
		if not is_instance_valid(p):
			continue

		var root := _uf_find(parent, p)

		if not grouped.has(root):
			grouped[root] = []

		(grouped[root] as Array).append(p)

	return grouped.values()


func _consolidate_fixed_groups() -> void:
	var to_remove: Array[BuildPart] = []

	for group in _fixed_connection_groups():
		var members: Array = group

		if members.size() < 2:
			continue

		var root := members[0] as BuildPart

		if root_part != null and root_part in members:
			root = root_part

		for other in members:
			if other == root:
				continue

			if not is_instance_valid(other):
				continue

			if _has_rope_between(other, root):
				continue

			if _part_skips_fixed_merge(other) or _part_skips_fixed_merge(root):
				continue

			_retarget_ropes_from_part(other, root)
			_retarget_signal_wires_from_part(other, root)
			_retarget_power_wires_from_part(other, root)
			_retarget_pipes_from_part(other, root)
			_retarget_connections_from_part(other, root)
			root.absorb_part_at_world(other)

			_merge_survivor[other.get_instance_id()] = root.get_instance_id()

			if other not in to_remove:
				to_remove.append(other)

	for dead in to_remove:
		parts.erase(dead)


func _resolve_part(part: BuildPart) -> BuildPart:
	if not is_instance_valid(part):
		return null

	var current_id := part.get_instance_id()
	var guard := 0

	while _merge_survivor.has(current_id) and guard < 32:
		guard += 1

		var survivor_id: int = _merge_survivor[current_id]
		var survivor := instance_from_id(survivor_id)

		if survivor == null:
			return null

		if not is_instance_valid(survivor):
			return null

		part = survivor as BuildPart

		if part == null:
			return null

		current_id = part.get_instance_id()

	return part


func _prune_connections() -> void:
	var kept: Array = []

	for conn in _connections:
		var resolved_a: BuildPart = _conn_live_part(conn, "a")
		var resolved_b: BuildPart = _conn_live_part(conn, "b")

		if resolved_a == null or resolved_b == null:
			var marker: Variant = conn.get("marker")
			if is_instance_valid(marker):
				marker.queue_free()
			continue

		if resolved_a == resolved_b:
			var kind: Joints.Kind = _connection_kind(conn)
			if _is_flexible_kind(kind):
				push_warning(
					"Flexible joint collapsed into same body: %s"
					% str(kind)
				)
			var marker: Variant = conn.get("marker")
			if is_instance_valid(marker):
				marker.queue_free()
			continue

		conn["a"] = resolved_a
		conn["b"] = resolved_b
		conn["physics_a"] = resolved_a
		conn["physics_b"] = resolved_b
		kept.append(conn)

	_connections = kept


func _spawn_fixed_weld_pins() -> int:
	var spawned := 0

	for conn in _connections:
		var kind: Joints.Kind = _connection_kind(conn)
		if kind != Joints.Kind.FIXED:
			continue

		var phys_a: BuildPart = conn.get("physics_a") as BuildPart
		var phys_b: BuildPart = conn.get("physics_b") as BuildPart

		if phys_a == null or phys_b == null:
			continue
		if phys_a == phys_b:
			continue
		if phys_a.requires_edge_mount() or phys_b.requires_edge_mount():
			continue

		var anchor := BuildPart.compute_joint_anchor(phys_a, phys_b)
		var joints := Joints.spawn_between(phys_a, phys_b, anchor, Joints.Kind.FIXED)

		if joints.is_empty():
			push_warning(
				"Machine: fixed weld pin failed (%s ↔ %s)."
				% [phys_a.name, phys_b.name]
			)
			continue

		for joint in joints:
			phys_a.attach_physics_joint(joint)
			phys_b.attach_physics_joint(joint)

		spawned += 1

	return spawned


func _spawn_flexible_joints() -> int:
	var spawned := 0

	for conn in _connections:
		var kind: Joints.Kind = conn.get("kind", Joints.Kind.FIXED)
		if kind == Joints.Kind.FIXED or kind == Joints.Kind.NONE:
			continue

		var phys_a: BuildPart = conn.get("physics_a") as BuildPart
		var phys_b: BuildPart = conn.get("physics_b") as BuildPart

		if phys_a == null or phys_b == null:
			continue
		if phys_a == phys_b:
			continue

		var anchor := BuildPart.compute_joint_anchor(phys_a, phys_b)
		var joints := Joints.spawn_between(phys_a, phys_b, anchor, kind)

		if joints.is_empty():
			push_warning(
                "Machine: no joint created (kind=%s, %s ↔ %s)."
				% [str(kind), phys_a.name, phys_b.name]
			)
			continue

		for joint in joints:
			# Joints.spawn_between already parents each joint to phys_a.
			phys_a.attach_physics_joint(joint)
			phys_b.attach_physics_joint(joint)

		spawned += 1

	return spawned


func set_markers_visible(is_visible: bool) -> void:
	for conn in _connections:
		var marker: Variant = conn.get("marker")
		if is_instance_valid(marker):
			marker.visible = is_visible


func update_marker_visibility_for_selection(selected: Array) -> void:
	if state != State.CONSTRUCTION:
		set_markers_visible(false)
		return
	for conn in _connections:
		var marker: Variant = conn.get("marker")
		if not is_instance_valid(marker):
			continue
		if selected.is_empty():
			marker.visible = false
			continue
		var a := _part_from_conn(conn, "a")
		var b := _part_from_conn(conn, "b")
		marker.visible = a in selected or b in selected


func _clear_connection_markers_on(target: Machine) -> void:
	for conn in target._connections:
		var marker: Variant = conn.get("marker")
		if is_instance_valid(marker):
			marker.queue_free()


func reopen_construction() -> void:
	enter_edit_mode()


func _restore_compound_parts() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var main := tree.current_scene
	if main == null:
		return

	var to_split: Array[BuildPart] = []
	for part in parts:
		if is_instance_valid(part) and part.has_absorbed_chunks():
			to_split.append(part)

	for survivor in to_split:
		if not is_instance_valid(survivor):
			continue
		var spawned := survivor.explode_absorbed_chunks(main)
		for chunk in spawned:
			if chunk == null or not is_instance_valid(chunk):
				continue
			if chunk not in parts:
				parts.append(chunk)
			chunk.enter_construction(self)
			_register_global_overlaps(chunk)


func enter_edit_mode() -> void:
	if state == State.CONSTRUCTION:
		_restore_compound_parts()
		_prune_non_touching_connections()
		_rebuild_missing_markers()
		update_marker_visibility_for_selection([])
		return

	if _arm_tween and _arm_tween.is_valid():
		_arm_tween.kill()
		_arm_tween = null

	state = State.CONSTRUCTION
	_merge_survivor.clear()

	_prune_ropes()
	for rope in _ropes:
		if is_instance_valid(rope) and rope.has_method("freeze_rope"):
			rope.freeze_rope()

	_restore_compound_parts()

	for part in parts:
		if is_instance_valid(part):
			part.reopen_construction(self)

	_rebuild_connections_from_parts()
	_prune_non_touching_connections()
	_rebuild_missing_markers()
	update_marker_visibility_for_selection([])
	global_position = _centroid()


func _spawn_connection_marker(conn: Dictionary) -> void:
	var a := _part_from_conn(conn, "a")
	var b := _part_from_conn(conn, "b")
	if a == null or b == null:
		return

	var kind: Joints.Kind = conn.get("kind", Joints.Kind.FIXED)
	var new_marker: Node2D = FusionMarkerScript.new()
	add_child(new_marker)
	new_marker.setup(a, b, self, kind)
	conn["marker"] = new_marker


func _rebuild_missing_markers() -> void:
	for conn in _connections:
		var marker: Variant = conn.get("marker")
		if is_instance_valid(marker):
			continue
		_spawn_connection_marker(conn)

	_collapse_corner_markers()


func remove_signal_wire(wire: SignalWire) -> void:
	if wire == null or not is_instance_valid(wire):
		return
	unregister_signal_wire(wire)
	wire.queue_free()


func is_position_near(global_pos: Vector2) -> bool:
	return distance_to_position(global_pos) <= GROUP_RADIUS


func distance_to_position(global_pos: Vector2) -> float:
	var best := INF

	for part in parts:
		if is_instance_valid(part):
			best = minf(
				best,
				part.global_position.distance_to(global_pos)
			)

	return best


func arm() -> void:
	if state != State.CONSTRUCTION:
		return

	if parts.is_empty() and _ropes.is_empty() and _signal_wires.is_empty():
		return

	_begin_arm_sequence()


func _begin_arm_sequence() -> void:
	await get_tree().physics_frame

	_merge_survivor.clear()

	_unify_rope_machines()
	_rebuild_connections_from_parts()
	_prune_non_touching_connections()
	_sync_connection_kinds_from_markers()
	_dedupe_corner_flexible_joints()

	_consolidate_fixed_groups()
	_prune_connections()

	_spawn_fixed_weld_pins()

	set_markers_visible(false)

	_spawn_flexible_joints()

	for part in parts:
		if is_instance_valid(part):
			part.prepare_for_release()

	_finalize_ropes_for_arm()
	_activate_ropes()

	await get_tree().physics_frame

	state = State.ARMED

	if _arm_tween and _arm_tween.is_valid():
		_arm_tween.kill()

	_arm_tween = create_tween()

	_arm_tween.set_ease(Tween.EASE_IN)
	_arm_tween.set_trans(Tween.TRANS_QUAD)

	_arm_tween.tween_method(
		_apply_arm_blend,
		0.0,
		1.0,
		ARM_DURATION
	)

	_arm_tween.tween_callback(_finish_arm)


func _apply_arm_blend(t: float) -> void:
	for part in parts:
		if is_instance_valid(part):
			part.set_arm_blend(t)


func _finish_arm() -> void:
	state = State.LIVE

	for part in parts:
		if is_instance_valid(part):
			part.enter_live()

	_arm_tween = null


func _centroid() -> Vector2:
	if parts.is_empty():
		return global_position

	var sum := Vector2.ZERO
	var count := 0

	for part in parts:
		if is_instance_valid(part):
			sum += part.global_position
			count += 1

	return sum / float(maxi(count, 1))


func get_blueprint_origin() -> Vector2:
	return _centroid()


func export_blueprint_dict() -> Dictionary:
	var origin := _centroid()
	var parts_data: Array = []
	var index_of: Dictionary = {}

	var export_parts: Array[BuildPart] = []
	for part in parts:
		if is_instance_valid(part):
			export_parts.append(part)
	export_parts.sort_custom(
		func(a: BuildPart, b: BuildPart) -> bool:
			return a.get_instance_id() < b.get_instance_id()
	)

	for part in export_parts:
		var scene_path := part.scene_file_path
		if scene_path.is_empty():
			continue
		index_of[part.get_instance_id()] = parts_data.size()
		var offset := part.global_position - origin
		parts_data.append({
			"scene": scene_path,
			"offset": [offset.x, offset.y],
			"rot": part.rotation,
			"state": part.export_placement_state(),
		})

	var connections: Array = []
	for conn in _connections:
		var a := _part_from_conn(conn, "a")
		var b := _part_from_conn(conn, "b")
		if a == null or b == null:
			continue
		if not index_of.has(a.get_instance_id()) or not index_of.has(b.get_instance_id()):
			continue
		connections.append({
			"a": index_of[a.get_instance_id()],
			"b": index_of[b.get_instance_id()],
			"kind": int(conn.get("kind", Joints.Kind.FIXED)),
		})

	var ropes: Array = []
	for rope in _ropes:
		if not is_instance_valid(rope) or not rope is Rope:
			continue
		var r := rope as Rope
		if not index_of.has(r.get_endpoint_a_id()) or not index_of.has(r.get_endpoint_b_id()):
			continue
		var la := r.get_anchor_local_a()
		var lb := r.get_anchor_local_b()
		ropes.append({
			"a": index_of[r.get_endpoint_a_id()],
			"b": index_of[r.get_endpoint_b_id()],
			"local_a": [la.x, la.y],
			"local_b": [lb.x, lb.y],
			"rest": r.get_rest_length(),
		})

	var signal_wires: Array = []
	for wire in _signal_wires:
		if not is_instance_valid(wire) or not wire is SignalWire:
			continue
		var w := wire as SignalWire
		var entry: Dictionary = {"color": w.cosmetic_color_index}
		if index_of.has(w.source_id):
			entry["src"] = index_of[w.source_id]
		if index_of.has(w.target_id):
			entry["tgt"] = index_of[w.target_id]
		if entry.has("src") and entry.has("tgt"):
			signal_wires.append(entry)

	var power_wires: Array = []
	for wire in _power_wires:
		if not is_instance_valid(wire) or not wire is PowerWire:
			continue
		var w := wire as PowerWire
		if not index_of.has(w.source_id) or not index_of.has(w.target_id):
			continue
		power_wires.append({
			"src": index_of[w.source_id],
			"tgt": index_of[w.target_id],
		})

	var pipes: Array = []
	for pipe in _pipes:
		if not is_instance_valid(pipe) or not pipe is PipeLink:
			continue
		var p := pipe as PipeLink
		if not index_of.has(p.source_id) or not index_of.has(p.target_id):
			continue
		pipes.append({"src": index_of[p.source_id], "tgt": index_of[p.target_id]})

	return {
		"version": 1,
		"parts": parts_data,
		"connections": connections,
		"ropes": ropes,
		"signal_wires": signal_wires,
		"power_wires": power_wires,
		"pipes": pipes,
	}
