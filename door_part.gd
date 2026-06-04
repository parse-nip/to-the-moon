extends BuildPart
class_name DoorPart

const CLICK_RADIUS := 40.0

@onready var frame_collider: CollisionShape2D = $CollisionShape2D
@onready var door_blocker: CollisionShape2D = $DoorBlocker
@onready var door_visual: ColorRect = $DoorVisual

var _open := false


func _ready() -> void:
	add_to_group("doors")
	super._ready()
	_apply_open_state()


func set_ghost_preview(is_ghost: bool) -> void:
	super.set_ghost_preview(is_ghost)
	if frame_collider != null:
		frame_collider.disabled = true
	if door_blocker != null:
		door_blocker.disabled = true


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.RIGHT


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.DOWN


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func has_signal_port_in() -> bool:
	return true


func get_signal_port_in_world() -> Vector2:
	var port := get_node_or_null("SignalIn") as Node2D
	return port.global_position if port != null else global_position


func has_signal_port_out() -> bool:
	return false


func set_signal_active(active: bool) -> void:
	_set_open(active)


func is_signal_active() -> bool:
	return _open


func try_click_at(world_pos: Vector2) -> bool:
	if mode != PartMode.LIVE:
		return false
	if world_pos.distance_to(global_position) > CLICK_RADIUS:
		return false
	_set_open(not _open)
	return true


func get_collision_polygons_at(body_pos: Vector2, body_rot: float) -> Array:
	return _polygons_for_shapes(_placement_shapes(), body_pos, body_rot)


func get_collision_world_polygons() -> Array:
	var polys: Array = []
	for cs in _placement_shapes():
		if cs == null or cs.shape == null:
			continue
		var piece := _shape_to_world_polygon(
			cs.shape, cs.global_position, cs.global_rotation
		)
		if piece.size() >= 3:
			polys.append(piece)
	return polys


func _placement_shapes() -> Array[CollisionShape2D]:
	if frame_collider != null:
		return [frame_collider]
	return []


func _polygons_for_shapes(
	shapes: Array[CollisionShape2D],
	body_pos: Vector2,
	body_rot: float
) -> Array:
	var polys: Array = []
	var body_xf := Transform2D(body_rot, body_pos)
	for cs in shapes:
		if cs == null or cs.shape == null:
			continue
		var shape_xf := body_xf * Transform2D(cs.rotation, cs.position)
		var piece := _shape_to_world_polygon(
			cs.shape, shape_xf.origin, shape_xf.get_rotation()
		)
		if piece.size() >= 3:
			polys.append(piece)
	return polys


func _set_open(open: bool) -> void:
	if _open == open:
		return
	_open = open
	_apply_open_state()


func is_passage_open() -> bool:
	return _open and mode == PartMode.LIVE


func _apply_open_state() -> void:
	var passage_clear := is_passage_open()
	if frame_collider != null:
		frame_collider.disabled = passage_clear
	if door_blocker != null:
		door_blocker.disabled = passage_clear or mode != PartMode.LIVE
	if door_visual != null:
		door_visual.modulate = Color(0.55, 0.42, 0.28, 0.35 if _open else 1.0)


func enter_construction(owner_machine: Node2D) -> void:
	super.enter_construction(owner_machine)
	if frame_collider != null:
		frame_collider.disabled = true
	if door_blocker != null:
		door_blocker.disabled = true


func enter_live() -> void:
	super.enter_live()
	_apply_open_state()
