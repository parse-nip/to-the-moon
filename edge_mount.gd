extends RefCounted
class_name EdgeMount

const SEARCH_RADIUS := 48.0
const SURFACE_GAP := 0.0
const PUSH_STEP := 2.0
const MAX_ESCAPE := 360.0
const ESCAPE_BIN_STEPS := 16
## Corner contact at arbitrary rotation can leave a thin sliver — only block deep embed.
const OVERLAP_BLOCK_RATIO := 0.42

const Poly := preload("res://part_polygon.gd")


static func max_gap(mount: BuildPart) -> float:
	if mount == null:
		return Poly.TOUCH_EPSILON
	return mount.get_edge_mount_clearance() + SURFACE_GAP + Poly.TOUCH_EPSILON


static func parts_attached(a: BuildPart, b: BuildPart) -> bool:
	if a == null or b == null or a == b:
		return false
	if not is_instance_valid(a) or not is_instance_valid(b):
		return false

	var mount: BuildPart = null
	if a.requires_edge_mount():
		mount = a
	elif b.requires_edge_mount():
		mount = b
	if mount == null:
		return false

	var host := b if mount == a else a
	var mount_polys := mount.get_collision_world_polygons()
	var host_polys := host.get_collision_world_polygons()
	if mount_polys.is_empty() or host_polys.is_empty():
		return false

	var gap := Poly.min_distance_between(mount_polys, host_polys)
	if mount.requires_edge_mount() and host.requires_edge_mount():
		return gap <= max_gap(mount) or gap <= max_gap(host)
	return gap <= max_gap(mount)


static func try_snap(
	mount: BuildPart,
	body_pos: Vector2,
	body_rot: float,
	edge_query_pos = null,
	preserve_rotation: bool = false
) -> Dictionary:
	var result := {
		"valid": false,
		"position": body_pos,
		"rotation": body_rot,
		"partner": null,
		"anchor": Vector2.ZERO,
	}
	if mount == null or not mount.requires_edge_snap_placement():
		result["valid"] = true
		return result

	var query_pos: Vector2 = body_pos if edge_query_pos == null else edge_query_pos as Vector2
	var target := find_target(query_pos, body_rot, mount)
	if target == null:
		return result

	var snapped := snap_to_edge(
		mount, target, body_pos, body_rot, query_pos, preserve_rotation
	)
	snapped["partner"] = target
	return snapped


static func find_target(query_pos: Vector2, body_rot: float, ghost: BuildPart) -> BuildPart:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return null

	var best_target: BuildPart = null
	var best_score := INF

	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var target := node as BuildPart
		if target == null or target == ghost:
			continue
		if target.mode == BuildPart.PartMode.GHOST:
			continue
		if target.mode != BuildPart.PartMode.CONSTRUCTION:
			continue
		if target.requires_edge_mount():
			continue

		var target_polys := target.get_collision_world_polygons()
		if target_polys.is_empty():
			continue

		var edge := Poly.closest_edge_among(target_polys, query_pos)
		var edge_dist: float = edge.get("distance", INF)
		if edge_dist > SEARCH_RADIUS:
			continue

		var outward := _normal_toward_query(edge, query_pos)

		var snap_test := snap_to_edge(ghost, target, query_pos, body_rot, query_pos)
		if not snap_test.get("valid", false):
			continue

		var snap_pos: Vector2 = snap_test.get("position", query_pos)
		var score := query_pos.distance_squared_to(snap_pos) + edge_dist * 0.25
		if score < best_score:
			best_score = score
			best_target = target

	return best_target


static func find_partner(world_pos: Vector2, body_rot: float, ghost: BuildPart) -> BuildPart:
	var snap := try_snap(ghost, world_pos, body_rot)
	if not snap.get("valid", false):
		return null
	return snap.get("partner") as BuildPart


static func compute_anchor(a: BuildPart, b: BuildPart) -> Vector2:
	if a == null or b == null or not is_instance_valid(a) or not is_instance_valid(b):
		return Vector2.ZERO

	var polys_a := a.get_collision_world_polygons()
	var polys_b := b.get_collision_world_polygons()
	if polys_a.is_empty() or polys_b.is_empty():
		return a.global_position.lerp(b.global_position, 0.5)

	var anchor := Poly.compute_contact_anchor_among(polys_a, polys_b)
	if anchor != Vector2.ZERO:
		return anchor
	return a.global_position.lerp(b.global_position, 0.5)


static func _normal_toward_query(edge: Dictionary, query_pos: Vector2) -> Vector2:
	var normal: Vector2 = edge.get("normal", Vector2.UP)
	if normal.length_squared() < 0.0001:
		return Vector2.UP

	var closest: Vector2 = edge.get("closest", query_pos)
	var toward := query_pos - closest
	if toward.length_squared() > 1.0 and normal.dot(toward) < 0.0:
		normal = -normal
	return normal


static func pick_rotation(
	mount: BuildPart,
	outward: Vector2,
	hint_rot: float,
	front_bias: Vector2 = Vector2.ZERO
) -> float:
	if outward.length_squared() < 0.0001:
		return hint_rot

	var outward_n := outward.normalized()
	var bias_n := outward_n
	if front_bias.length_squared() > 0.25:
		bias_n = front_bias.normalized()
	var face_normals: Array[Vector2] = mount.get_edge_mount_face_normals_local()
	if face_normals.is_empty():
		var single := mount.get_edge_mount_face_normal_local()
		if single.length_squared() < 0.0001:
			single = Vector2.RIGHT
		face_normals = [single]

	var outward_hint := mount.get_edge_mount_outward_hint_local()
	var use_bias := outward_hint.length_squared() > 0.0001
	if use_bias:
		outward_hint = outward_hint.normalized()

	var best := hint_rot
	var best_score := INF
	for local_face in face_normals:
		if local_face.length_squared() < 0.0001:
			continue
		local_face = local_face.normalized()
		var base := (-outward_n).angle() - local_face.angle()
		base = wrapf(base, -PI, PI)
		for flip in 2:
			var rot := base if flip == 0 else base + PI
			var delta := absf(wrapf(rot - hint_rot, -PI, PI))
			var score := delta
			if use_bias:
				var world_hint := outward_hint.rotated(rot)
				# Face tip/port toward the cursor side (works for interior A-frames too).
				score -= world_hint.dot(bias_n) * 10.0
			if score < best_score:
				best_score = score
				best = rot
	return best


static func snap_to_edge(
	mount: BuildPart,
	target: BuildPart,
	body_pos: Vector2,
	body_rot: float,
	edge_query_pos: Vector2,
	preserve_rotation: bool = false
) -> Dictionary:
	var result := {
		"valid": false,
		"position": body_pos,
		"rotation": body_rot,
		"anchor": Vector2.ZERO,
	}

	var target_polys := target.get_collision_world_polygons()
	if target_polys.is_empty():
		return result

	var edge := Poly.closest_edge_among(target_polys, edge_query_pos)
	var outward := _normal_toward_query(edge, edge_query_pos)
	if outward.length_squared() < 0.0001:
		return result

	var closest: Vector2 = edge.get("closest", edge_query_pos)
	var front_bias := edge_query_pos - closest
	if front_bias.length_squared() < 1.0:
		front_bias = outward

	var face_rot := pick_rotation(mount, outward, body_rot, front_bias)
	if preserve_rotation:
		face_rot = body_rot
	var pos := _resolve_flush_position(mount, target_polys, body_pos, face_rot, outward)
	var mount_poly := mount.get_snap_polygon_at(pos, face_rot)
	if Poly.placement_blocked_against(mount_poly, target_polys, OVERLAP_BLOCK_RATIO):
		return result

	if Poly.min_distance_among(mount_poly, target_polys) > max_gap(mount):
		return result

	result["valid"] = true
	result["position"] = pos
	result["rotation"] = face_rot
	result["anchor"] = edge.get("closest", pos)
	result["edge_a"] = edge.get("a", pos)
	result["edge_b"] = edge.get("b", pos)
	return result


static func _resolve_flush_position(
	mount: BuildPart,
	target_polys: Array,
	start_pos: Vector2,
	rot: float,
	outward: Vector2
) -> Vector2:
	var escape := _find_escape_distance(mount, target_polys, start_pos, rot, outward)
	if escape < 0.0:
		return start_pos

	var pos := start_pos + outward * escape
	for _i in 64:
		var mount_poly := mount.get_snap_polygon_at(pos, rot)
		if Poly.placement_blocked_against(mount_poly, target_polys, OVERLAP_BLOCK_RATIO):
			pos += outward * PUSH_STEP
			continue

		var gap := Poly.min_distance_among(mount_poly, target_polys)
		if gap <= Poly.TOUCH_EPSILON:
			break

		pos -= outward * minf(PUSH_STEP, gap)

	return pos


static func _find_escape_distance(
	mount: BuildPart,
	target_polys: Array,
	start_pos: Vector2,
	rot: float,
	outward: Vector2
) -> float:
	var start_poly := mount.get_snap_polygon_at(start_pos, rot)
	if not Poly.placement_blocked_against(start_poly, target_polys, OVERLAP_BLOCK_RATIO):
		return 0.0

	var hi := PUSH_STEP
	while hi <= MAX_ESCAPE:
		var test_poly := mount.get_snap_polygon_at(start_pos + outward * hi, rot)
		if not Poly.placement_blocked_against(test_poly, target_polys, OVERLAP_BLOCK_RATIO):
			break
		hi += PUSH_STEP

	if hi > MAX_ESCAPE:
		return -1.0

	var lo := 0.0
	for _step in ESCAPE_BIN_STEPS:
		var mid := (lo + hi) * 0.5
		var test_poly := mount.get_snap_polygon_at(start_pos + outward * mid, rot)
		if Poly.placement_blocked_against(test_poly, target_polys, OVERLAP_BLOCK_RATIO):
			lo = mid
		else:
			hi = mid

	return hi
