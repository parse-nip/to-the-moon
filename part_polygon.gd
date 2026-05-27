extends RefCounted
class_name PartPolygon

const TOUCH_EPSILON := 2.0
const MIN_BOND_OVERLAP_AREA := 40.0
const BOND_AREA_RATIO := 0.035


static func centroid(poly: PackedVector2Array) -> Vector2:
	if poly.is_empty():
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for point in poly:
		sum += point
	return sum / float(poly.size())


static func area(poly: PackedVector2Array) -> float:
	if poly.size() < 3:
		return 0.0
	var a := 0.0
	for i in poly.size():
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % poly.size()]
		a += p0.x * p1.y - p1.x * p0.y
	return a * 0.5


static func overlap_centroid(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> Vector2:
	if poly_a.size() < 3 or poly_b.size() < 3:
		return Vector2.INF

	var intersections: Array = Geometry2D.intersect_polygons(poly_a, poly_b)
	if intersections.is_empty():
		return Vector2.INF

	var best: PackedVector2Array = intersections[0]
	for candidate in intersections:
		var points: PackedVector2Array = candidate
		if points.size() > best.size():
			best = points
	if best.is_empty():
		return Vector2.INF

	return centroid(best)


static func overlaps(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> bool:
	if poly_a.size() < 3 or poly_b.size() < 3:
		return false

	if not Geometry2D.intersect_polygons(poly_a, poly_b).is_empty():
		return true

	for point in poly_a:
		if Geometry2D.is_point_in_polygon(point, poly_b):
			return true

	for point in poly_b:
		if Geometry2D.is_point_in_polygon(point, poly_a):
			return true

	return false


static func overlap_area(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> float:
	if poly_a.size() < 3 or poly_b.size() < 3:
		return 0.0
	var total := 0.0
	for candidate in Geometry2D.intersect_polygons(poly_a, poly_b):
		total += absf(area(candidate))
	return total


static func has_significant_overlap(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> bool:
	var overlap := overlap_area(poly_a, poly_b)
	if overlap <= 0.0:
		return false
	if overlap >= MIN_BOND_OVERLAP_AREA:
		return true
	var min_area := minf(absf(area(poly_a)), absf(area(poly_b)))
	return overlap >= min_area * BOND_AREA_RATIO


static func min_distance(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> float:
	if poly_a.size() < 3 or poly_b.size() < 3:
		return INF
	if overlaps(poly_a, poly_b):
		return 0.0

	var min_dist := INF
	for i in poly_a.size():
		var a0: Vector2 = poly_a[i]
		var a1: Vector2 = poly_a[(i + 1) % poly_a.size()]
		for j in poly_b.size():
			var b0: Vector2 = poly_b[j]
			var b1: Vector2 = poly_b[(j + 1) % poly_b.size()]
			min_dist = minf(min_dist, _segment_to_segment(a0, a1, b0, b1))

	return min_dist


static func touching(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> bool:
	return min_distance(poly_a, poly_b) <= TOUCH_EPSILON


static func closest_edge(poly: PackedVector2Array, point: Vector2) -> Dictionary:
	var center := centroid(poly)
	var best_dist := INF
	var best := {}

	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
		var dist_sq := point.distance_squared_to(closest)
		if dist_sq >= best_dist:
			continue

		best_dist = dist_sq
		var tangent := (b - a).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var edge_mid := (a + b) * 0.5
		if normal.dot(edge_mid - center) < 0.0:
			normal = -normal

		best = {
			"a": a,
			"b": b,
			"closest": closest,
			"normal": normal,
			"distance": sqrt(dist_sq),
		}

	return best


static func closest_edge_among(polys: Array, point: Vector2) -> Dictionary:
	var best := {}
	var best_dist := INF
	for poly in polys:
		var piece: PackedVector2Array = poly
		if piece.size() < 2:
			continue
		var edge := closest_edge(piece, point)
		var dist: float = edge.get("distance", INF)
		if dist < best_dist:
			best_dist = dist
			best = edge
	return best


static func min_distance_among(poly_a: PackedVector2Array, polys_b: Array) -> float:
	var best := INF
	for poly_b in polys_b:
		var piece: PackedVector2Array = poly_b
		if piece.size() < 3:
			continue
		best = minf(best, min_distance(poly_a, piece))
	return best


static func min_distance_between(polys_a: Array, polys_b: Array) -> float:
	var best := INF
	for poly_a in polys_a:
		var piece_a: PackedVector2Array = poly_a
		if piece_a.size() < 3:
			continue
		best = minf(best, min_distance_among(piece_a, polys_b))
	return best


static func overlap_centroid_among(polys_a: Array, polys_b: Array) -> Vector2:
	for poly_a in polys_a:
		var piece_a: PackedVector2Array = poly_a
		if piece_a.size() < 3:
			continue
		for poly_b in polys_b:
			var piece_b: PackedVector2Array = poly_b
			if piece_b.size() < 3:
				continue
			var hit := overlap_centroid(piece_a, piece_b)
			if hit != Vector2.INF:
				return hit
	return Vector2.INF


static func compute_contact_anchor_among(polys_a: Array, polys_b: Array) -> Vector2:
	var best_dist := INF
	var best_a := Vector2.ZERO
	var best_b := Vector2.ZERO

	for poly_a in polys_a:
		var piece_a: PackedVector2Array = poly_a
		if piece_a.size() < 3:
			continue
		for point_a in piece_a:
			for poly_b in polys_b:
				var piece_b: PackedVector2Array = poly_b
				if piece_b.size() < 3:
					continue
				var closest := closest_boundary_point(point_a, piece_b)
				var dist := point_a.distance_squared_to(closest)
				if dist < best_dist:
					best_dist = dist
					best_a = point_a
					best_b = closest

	for poly_b in polys_b:
		var piece_b: PackedVector2Array = poly_b
		if piece_b.size() < 3:
			continue
		for point_b in piece_b:
			for poly_a in polys_a:
				var piece_a: PackedVector2Array = poly_a
				if piece_a.size() < 3:
					continue
				var closest := closest_boundary_point(point_b, piece_a)
				var dist := point_b.distance_squared_to(closest)
				if dist < best_dist:
					best_dist = dist
					best_a = closest
					best_b = point_b

	if best_dist == INF:
		return Vector2.ZERO
	return best_a.lerp(best_b, 0.5)


static func placement_blocked_against(
	mount_poly: PackedVector2Array,
	target_polys: Array,
	overlap_block_ratio: float
) -> bool:
	if mount_poly.size() < 3:
		return false

	for target_poly in target_polys:
		var piece: PackedVector2Array = target_poly
		if piece.size() < 3:
			continue
		if Geometry2D.is_point_in_polygon(centroid(mount_poly), piece):
			return true
		if not overlaps(mount_poly, piece):
			continue
		var overlap := overlap_area(mount_poly, piece)
		var mount_area := absf(area(mount_poly))
		if mount_area < 1.0:
			return true
		if overlap > mount_area * overlap_block_ratio:
			return true
	return false


static func closest_boundary_point(point: Vector2, poly: PackedVector2Array) -> Vector2:
	if poly.size() < 2:
		return point

	var best := poly[0]
	var best_dist := INF

	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
		var dist := point.distance_squared_to(closest)
		if dist < best_dist:
			best_dist = dist
			best = closest

	return best


static func point_near_polygon(point: Vector2, poly: PackedVector2Array, margin: float) -> bool:
	if poly.size() < 2:
		return false
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
		if point.distance_to(closest) <= margin:
			return true
	return false


static func near_each_other(
	poly_a: PackedVector2Array,
	poly_b: PackedVector2Array,
	margin: float = 24.0
) -> bool:
	if overlaps(poly_a, poly_b):
		return true
	for point in poly_a:
		if point_near_polygon(point, poly_b, margin):
			return true
	for point in poly_b:
		if point_near_polygon(point, poly_a, margin):
			return true
	return false


static func _point_to_segment(point: Vector2, seg_a: Vector2, seg_b: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, seg_a, seg_b))


static func _segment_to_segment(
	seg_a0: Vector2,
	seg_a1: Vector2,
	seg_b0: Vector2,
	seg_b1: Vector2
) -> float:
	return minf(
		minf(
			_point_to_segment(seg_a0, seg_b0, seg_b1),
			_point_to_segment(seg_a1, seg_b0, seg_b1)
		),
		minf(
			_point_to_segment(seg_b0, seg_a0, seg_a1),
			_point_to_segment(seg_b1, seg_a0, seg_a1)
		)
	)
