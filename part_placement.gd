extends RefCounted
class_name PartPlacement

enum Category { STRUCTURAL, CONNECTION_ZONE, BALLAST }

const Poly := preload("res://part_polygon.gd")
const Edge := preload("res://edge_mount.gd")

const ZONE_HALF_DEFAULT := Vector2(12.0, 8.0)
const WHEEL_ZONE_RADIUS := 14.0


static func category_for(part: BuildPart) -> int:
	if part == null:
		return Category.STRUCTURAL
	if part is WheelPart:
		return Category.CONNECTION_ZONE
	if part is BallastPart:
		return Category.BALLAST
	if part.requires_edge_snap_placement():
		return Category.CONNECTION_ZONE
	var path := part.scene_file_path
	if path.ends_with("plank.tscn") or path.ends_with("log.tscn"):
		return Category.STRUCTURAL
	return Category.STRUCTURAL


static func allows_body_overlap(a: BuildPart, b: BuildPart) -> bool:
	if a == null or b == null:
		return false
	return (
		category_for(a) == Category.STRUCTURAL
		and category_for(b) == Category.STRUCTURAL
	)


static func connection_zone_polygons_at(part: BuildPart, body_pos: Vector2, body_rot: float) -> Array:
	if part == null:
		return []

	if part is WheelPart:
		var hub := PackedVector2Array()
		for i in 12:
			var angle := TAU * float(i) / 12.0
			hub.append(
				body_pos + Vector2(cos(angle), sin(angle)) * WHEEL_ZONE_RADIUS
			)
		return [hub]

	var collision_shape := part.get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return []

	var body_xf := Transform2D(body_rot, body_pos)
	var shape_xf := body_xf * Transform2D(collision_shape.rotation, collision_shape.position)
	var face_local := part.get_edge_mount_face_normal_local().normalized()
	var zone_half := ZONE_HALF_DEFAULT

	if collision_shape.shape is RectangleShape2D:
		var size := (collision_shape.shape as RectangleShape2D).size
		zone_half.x = minf(zone_half.x, maxf(8.0, size.x * 0.38))
		zone_half.y = minf(zone_half.y, maxf(6.0, size.y * 0.38))
		var extent := size.x * 0.5 if absf(face_local.x) > 0.5 else size.y * 0.5
		var zone_center := face_local * extent
		var tangent := Vector2(-face_local.y, face_local.x)
		var corners := PackedVector2Array()
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				corners.append(
					shape_xf * (zone_center + face_local * sy * 2.0 + tangent * sx * zone_half.x)
				)
		return [corners]

	if collision_shape.shape is CircleShape2D:
		var radius := (collision_shape.shape as CircleShape2D).radius * 0.35
		var circle := PackedVector2Array()
		for i in 12:
			var angle := TAU * float(i) / 12.0
			circle.append(shape_xf.origin + Vector2(cos(angle), sin(angle)) * radius)
		return [circle]

	return []


static func placement_check_polygons_at(part: BuildPart, body_pos: Vector2, body_rot: float) -> Array:
	if part == null:
		return []
	if category_for(part) == Category.CONNECTION_ZONE:
		return connection_zone_polygons_at(part, body_pos, body_rot)
	return part.get_collision_polygons_at(body_pos, body_rot)


static func placement_blocked_at(part: BuildPart, body_pos: Vector2, body_rot: float) -> bool:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree or part == null:
		return false

	var check_polys := placement_check_polygons_at(part, body_pos, body_rot)
	if check_polys.is_empty():
		return false

	var ghost_cat := category_for(part)

	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var target := node as BuildPart
		if target == null or target == part:
			continue
		if target.mode == BuildPart.PartMode.GHOST:
			continue
		if target.mode != BuildPart.PartMode.CONSTRUCTION:
			continue
		if allows_body_overlap(part, target):
			continue
		if part is WheelPart and BuildPart._wheel_bonded_at(part, body_pos, body_rot, target):
			continue

		var target_polys := target.get_collision_world_polygons()
		if target_polys.is_empty():
			continue

		if ghost_cat == Category.CONNECTION_ZONE:
			for zone_poly in check_polys:
				var piece: PackedVector2Array = zone_poly
				if Poly.placement_blocked_against(
					piece, target_polys, Edge.OVERLAP_BLOCK_RATIO
				):
					return true
			continue

		for mount_poly in part.get_collision_polygons_at(body_pos, body_rot):
			var body_piece: PackedVector2Array = mount_poly
			if Poly.placement_blocked_against(
				body_piece, target_polys, Edge.OVERLAP_BLOCK_RATIO
			):
				return true

	return false


static func wheel_has_host(part: BuildPart, body_pos: Vector2, body_rot: float) -> bool:
	if part == null or not (part is WheelPart):
		return false
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return false
	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var target := node as BuildPart
		if target == null or target == part:
			continue
		if target.mode == BuildPart.PartMode.GHOST:
			continue
		if target.mode != BuildPart.PartMode.CONSTRUCTION:
			continue
		if target.requires_edge_mount():
			continue
		if BuildPart._wheel_bonded_at(part, body_pos, body_rot, target):
			return true
	return false


static func placement_is_valid(part: BuildPart, body_pos: Vector2, body_rot: float) -> bool:
	if part == null:
		return false

	if part is WheelPart:
		return wheel_has_host(part, body_pos, body_rot) and not placement_blocked_at(
			part, body_pos, body_rot
		)

	if part.requires_edge_snap_placement():
		var snap := BuildPart.try_edge_snap_placement(part, body_pos, body_rot, body_pos)
		return snap.get("valid", false)

	return not placement_blocked_at(part, body_pos, body_rot)
