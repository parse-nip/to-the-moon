extends RigidBody2D
class_name BuildPart

enum PartMode { GHOST, CONSTRUCTION, LIVE }

const CONSTRUCTION_GRAVITY := 0.0
const CONSTRUCTION_LINEAR_DAMP := 12.0
const CONSTRUCTION_ANGULAR_DAMP := 14.0
const LIVE_GRAVITY := 1.0
const LIVE_LINEAR_DAMP := 0.3
const LIVE_ANGULAR_DAMP := 0.5

const LAYER_WORLD := 1
const LAYER_BUILD := 2
const LAYER_PLAYER := 4
## Live parts only — player stands on this, not on construction/edit ghosts.
const LAYER_PLAYER_WALK := 8
# Construction: ground and other build pieces only — no player physics while building.
const MASK_CONSTRUCTION := LAYER_WORLD | LAYER_BUILD
# Live: ground, player, and all other build parts (machines collide with each other).
const MASK_LIVE := LAYER_WORLD | LAYER_BUILD | LAYER_PLAYER

const HANDLE_RADIUS := 7.0
const HANDLE_HIT_RADIUS := 10.0
const MIN_RECT_SIZE := Vector2(16.0, 16.0)
const MIN_CIRCLE_RADIUS := 8.0
const Joints = preload("res://build_joint.gd")
const Poly = preload("res://part_polygon.gd")
const Edge = preload("res://edge_mount.gd")
const Placement = preload("res://part_placement.gd")
const JOINT_KIND_DEFAULT := -1
## Max gap (px) between part outlines to count as touching / connected.
const TOUCH_EPSILON := Poly.TOUCH_EPSILON
## Minimum overlap area (px²) to auto-bond / merge (resting contact is smaller or zero).
const MIN_BOND_OVERLAP_AREA := Poly.MIN_BOND_OVERLAP_AREA
const BOND_AREA_RATIO := Poly.BOND_AREA_RATIO
## How close the cursor can be to a target edge before edge-snap is offered (not a connection).
const EDGE_SEARCH_RADIUS := Edge.SEARCH_RADIUS
const EDGE_SURFACE_GAP := Edge.SURFACE_GAP
const EDGE_PUSH_STEP := Edge.PUSH_STEP

enum ResizeHandle {
	NONE,
	NW, N, NE, E, SE, S, SW, W,
	CIRCLE_N, CIRCLE_E, CIRCLE_S, CIRCLE_W,
}

var is_compound: bool = false
## Restored in edit mode after fixed-joint merge ({scene, offset, rot, state}[]).
var _absorbed_chunks: Array = []
var _physics_joints: Array[Joint2D] = []

var mode: PartMode = PartMode.GHOST
var machine: Node2D = null
var _arm_blend: float = 0.0
var _base_modulate: Color = Color.WHITE
var _placement_locked: bool = false
var _lock_position: Vector2 = Vector2.ZERO
var _lock_rotation: float = 0.0
var _selected: bool = false
var _base_mass: float = 1.0
var _base_rect_size: Vector2 = Vector2.ZERO
var _base_circle_radius: float = 0.0
var _base_sprite_scale: Vector2 = Vector2.ONE
var _mount_partner: BuildPart = null
var _mount_collision_partner: BuildPart = null
var _mount_rotation_offset: float = 0.0
var _mount_local_offset: Vector2 = Vector2.ZERO
var _edge_snap_free_rotation: float = NAN
var _edge_snap_use_hint_rotation: bool = false

@export var impact_break_speed: float = 0.0


func get_primary_collision_shape() -> CollisionShape2D:
	return _get_primary_collision_shape()


func _get_primary_collision_shape() -> CollisionShape2D:
	for child in get_children():
		if child is CollisionShape2D:
			return child as CollisionShape2D
	return null


func _ready() -> void:
	add_to_group("build_parts")
	_base_mass = mass
	if mass < 0.1:
		mass = 1.0
		_base_mass = mass
	_cache_base_shape_metrics()
	_base_modulate = modulate
	_setup_impact_breaking()
	if mode == PartMode.GHOST:
		_apply_ghost()


func _cache_base_shape_metrics() -> void:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return

	if collision_shape.shape is RectangleShape2D:
		_base_rect_size = (collision_shape.shape as RectangleShape2D).size
	elif collision_shape.shape is CircleShape2D:
		_base_circle_radius = (collision_shape.shape as CircleShape2D).radius
		for child in get_children():
			if child is Sprite2D:
				_base_sprite_scale = (child as Sprite2D).scale
				break


func set_ghost_preview(is_ghost: bool) -> void:
	if is_ghost:
		mode = PartMode.GHOST
		machine = null
		_apply_ghost()


func enter_construction(owner_machine: Node2D) -> void:
	clear_physics_joints()
	machine = owner_machine
	mode = PartMode.CONSTRUCTION
	_arm_blend = 0.0
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	_apply_construction()
	refresh_mount_cache()
	sync_placement_from_mount()
	if _placement_locked and not is_edge_mounted():
		global_position = _lock_position
		rotation = _lock_rotation


func reopen_construction(owner_machine: Node2D) -> void:
	lock_placement(global_position, rotation)
	enter_construction(owner_machine)


func clear_physics_joints() -> void:
	for joint in _physics_joints:
		if is_instance_valid(joint):
			joint.queue_free()
	_physics_joints.clear()


func attach_physics_joint(joint: Joint2D) -> void:
	if joint != null and is_instance_valid(joint):
		_physics_joints.append(joint)


func is_structure_frame() -> bool:
	var path := scene_file_path
	return (
		path.ends_with("plank.tscn")
		or path.ends_with("log.tscn")
		or path.ends_with("rock.tscn")
	)


func has_absorbed_chunks() -> bool:
	return is_compound and not _absorbed_chunks.is_empty()


func absorb_part_at_world(other: BuildPart) -> void:
	if other == self or not is_instance_valid(other):
		return

	var origin := global_position
	_absorbed_chunks.append({
		"scene": other.scene_file_path,
		"offset": [other.global_position.x - origin.x, other.global_position.y - origin.y],
		"rot": other.rotation,
		"state": other.export_placement_state(),
		"mass": other.mass,
	})

	other.clear_physics_joints()
	clear_physics_joints()

	is_compound = true
	mass += other.mass

	var fill := _extract_fill_color(other)

	for child in other.get_children():
		if child is CollisionShape2D:
			_absorb_collision_at_world(child as CollisionShape2D, fill)
		elif child is Sprite2D:
			_absorb_sprite_at_world(child as Sprite2D)

	other.queue_free()


func _strip_absorbed_collision_children() -> void:
	for child in get_children():
		if child is CollisionShape2D and child.get_meta(&"absorbed_chunk", false):
			child.queue_free()
		elif child is Polygon2D and child.get_meta(&"absorbed_chunk", false):
			child.queue_free()
		elif child is Sprite2D and child.get_meta(&"absorbed_chunk", false):
			child.queue_free()


func _extract_fill_color(body: BuildPart) -> Color:
	for child in body.get_children():
		if child is ColorRect:
			return (child as ColorRect).color
	return Color.WHITE


func _absorb_collision_at_world(col: CollisionShape2D, fill: Color) -> void:
	if col.shape == null:
		return

	var world_xf := col.global_transform
	var copy := CollisionShape2D.new()
	copy.shape = col.shape.duplicate()
	copy.set_meta(&"absorbed_chunk", true)
	add_child(copy)
	copy.global_transform = world_xf
	_add_polygon_visual_for_collision(copy, fill)


func _absorb_sprite_at_world(sprite: Sprite2D) -> void:
	var world_xf := sprite.global_transform
	var copy := Sprite2D.new()
	copy.texture = sprite.texture
	copy.scale = sprite.scale
	add_child(copy)
	copy.global_transform = world_xf


func _add_polygon_visual_for_collision(col: CollisionShape2D, fill: Color) -> void:
	var world_pts := _shape_to_world_polygon(col.shape, col.global_position, col.global_rotation)
	if world_pts.size() < 3:
		return

	var local_pts := PackedVector2Array()
	for wp in world_pts:
		local_pts.append(to_local(wp))

	var poly := Polygon2D.new()
	poly.polygon = local_pts
	poly.color = fill
	poly.set_meta(&"absorbed_chunk", true)
	add_child(poly)


func set_selected(selected: bool) -> void:
	if _selected == selected:
		return
	_selected = selected
	queue_redraw()


func is_selected() -> bool:
	return _selected


func has_signal_port_out() -> bool:
	return false


func has_signal_port_in() -> bool:
	return false


func is_signal_active() -> bool:
	return false


func set_signal_active(_active: bool) -> void:
	pass


func get_signal_port_out_world() -> Vector2:
	return global_position


func get_signal_port_in_world() -> Vector2:
	return global_position


func has_power_port_out() -> bool:
	return false


func has_power_port_in() -> bool:
	return false


func get_power_port_out_world() -> Vector2:
	return global_position


func get_power_port_in_world() -> Vector2:
	return global_position


func get_power_output() -> float:
	return 0.0


func get_power_demand() -> float:
	return 0.0


func consume_power(_watts: float, _delta: float) -> void:
	pass


func set_powered(_powered: bool) -> void:
	pass


func has_pipe_port_out() -> bool:
	return false


func has_pipe_port_in() -> bool:
	return false


func get_pipe_port_out_world() -> Vector2:
	return global_position


func get_pipe_port_in_world() -> Vector2:
	return global_position


func provides_landing_absorption() -> bool:
	return false


func can_resize() -> bool:
	return not is_compound and (mode == PartMode.CONSTRUCTION or mode == PartMode.GHOST)


func get_material_scale() -> float:
	if is_compound:
		return 1.0

	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return 1.0

	if collision_shape.shape is RectangleShape2D:
		var size := (collision_shape.shape as RectangleShape2D).size
		var base_area := maxf(_base_rect_size.x * _base_rect_size.y, 1.0)
		var new_area := maxf(size.x * size.y, 1.0)
		return new_area / base_area

	if collision_shape.shape is CircleShape2D:
		var radius := (collision_shape.shape as CircleShape2D).radius
		if _base_circle_radius <= 0.0:
			return 1.0
		var ratio := radius / _base_circle_radius
		return ratio * ratio

	return 1.0


func multiply_material_scale(factor: float) -> void:
	if factor <= 0.0 or not can_resize():
		return

	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return

	if collision_shape.shape is RectangleShape2D:
		var size := (collision_shape.shape as RectangleShape2D).size
		var linear := sqrt(factor)
		set_rect_size(size * linear)
	elif collision_shape.shape is CircleShape2D:
		var radius := (collision_shape.shape as CircleShape2D).radius
		set_circle_radius(radius * sqrt(factor))


func export_placement_state() -> Dictionary:
	var state := {
		"rotation": rotation,
	}
	if scene_file_path != "":
		state["scene_path"] = scene_file_path

	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return state

	if collision_shape.shape is RectangleShape2D:
		var rect := (collision_shape.shape as RectangleShape2D).size
		state["rect_size"] = [rect.x, rect.y]
	elif collision_shape.shape is CircleShape2D:
		state["circle_radius"] = (collision_shape.shape as CircleShape2D).radius

	if is_compound and not _absorbed_chunks.is_empty():
		state["absorbed"] = _absorbed_chunks.duplicate(true)

	return state


func apply_placement_state(state: Dictionary) -> void:
	if state.has("rotation"):
		rotation = float(state["rotation"])
	if state.has("rect_size"):
		set_rect_size(_coerce_vector2(state["rect_size"]))
	elif state.has("circle_radius"):
		set_circle_radius(float(state["circle_radius"]))
	if state.has("absorbed") and state["absorbed"] is Array:
		_absorbed_chunks = (state["absorbed"] as Array).duplicate(true)
		is_compound = not _absorbed_chunks.is_empty()


func explode_absorbed_chunks(owner: Node) -> Array[BuildPart]:
	var spawned: Array[BuildPart] = []
	if not has_absorbed_chunks() or owner == null:
		return spawned

	var records := _absorbed_chunks.duplicate(true)
	_absorbed_chunks.clear()
	is_compound = false

	for record in records:
		if not record is Dictionary:
			continue
		var chunk: Dictionary = record
		var scene_path := str(chunk.get("scene", ""))
		if scene_path.is_empty():
			continue
		var packed := load(scene_path) as PackedScene
		if packed == null:
			continue
		var part := packed.instantiate() as BuildPart
		if part == null:
			continue
		owner.add_child(part)
		var offset_arr: Array = chunk.get("offset", [0, 0])
		var pos := global_position + Vector2(float(offset_arr[0]), float(offset_arr[1]))
		part.apply_placement_state(chunk.get("state", {}))
		part.global_position = pos
		part.rotation = float(chunk.get("rot", 0.0))
		part.mass = float(chunk.get("mass", part.mass))
		spawned.append(part)

	# Drop merged collision meshes — survivor keeps only its original shape.
	_strip_absorbed_collision_children()
	queue_redraw()
	return spawned


static func _coerce_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		var x_key: Variant = dict.get("x", dict.get(0, 0.0))
		var y_key: Variant = dict.get("y", dict.get(1, 0.0))
		return Vector2(float(x_key), float(y_key))
	return Vector2.ZERO


func _get_resize_center_world() -> Vector2:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape != null:
		return to_global(collision_shape.position)
	return global_position


func get_resize_handle_at(world_pos: Vector2) -> ResizeHandle:
	if not can_resize():
		return ResizeHandle.NONE
	if not _selected and mode != PartMode.GHOST:
		return ResizeHandle.NONE

	var center := _get_resize_center_world()
	var handles := _get_handle_positions_local()
	var best := ResizeHandle.NONE
	var best_dist := HANDLE_HIT_RADIUS

	for handle in handles.keys():
		var handle_world := to_global(handles[handle])
		var dist := world_pos.distance_to(handle_world)
		if dist > HANDLE_HIT_RADIUS:
			continue
		# Ignore edge handles when the click is nearer the part center (common on thin planks).
		if dist >= world_pos.distance_to(center):
			continue
		if dist < best_dist:
			best_dist = dist
			best = handle

	return best


func get_resize_anchor_world(handle: ResizeHandle) -> Vector2:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return global_position

	var origin: Vector2 = collision_shape.position

	if collision_shape.shape is RectangleShape2D:
		var half := (collision_shape.shape as RectangleShape2D).size * 0.5
		match handle:
			ResizeHandle.NW:
				return to_global(origin + Vector2(half.x, half.y))
			ResizeHandle.N:
				return to_global(origin + Vector2(0.0, half.y))
			ResizeHandle.NE:
				return to_global(origin + Vector2(-half.x, half.y))
			ResizeHandle.E:
				return to_global(origin + Vector2(-half.x, 0.0))
			ResizeHandle.SE:
				return to_global(origin + Vector2(-half.x, -half.y))
			ResizeHandle.S:
				return to_global(origin + Vector2(0.0, -half.y))
			ResizeHandle.SW:
				return to_global(origin + Vector2(half.x, -half.y))
			ResizeHandle.W:
				return to_global(origin + Vector2(half.x, 0.0))

	if collision_shape.shape is CircleShape2D:
		return global_position

	return global_position


func apply_resize(handle: ResizeHandle, mouse_world: Vector2, anchor_world: Vector2) -> void:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return

	if collision_shape.shape is RectangleShape2D:
		_apply_rect_resize(handle, mouse_world, anchor_world)
	elif collision_shape.shape is CircleShape2D:
		_apply_circle_resize(mouse_world)


func set_rect_size(new_size: Vector2) -> void:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or not collision_shape.shape is RectangleShape2D:
		return

	var updated := (collision_shape.shape as RectangleShape2D).duplicate()
	updated.size = new_size
	collision_shape.shape = updated
	_sync_rect_visual(new_size)

	var base_area := maxf(_base_rect_size.x * _base_rect_size.y, 1.0)
	var new_area := maxf(new_size.x * new_size.y, 1.0)
	mass = _base_mass * (new_area / base_area)
	_sync_physics_state()


func set_circle_radius(new_radius: float) -> void:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or not collision_shape.shape is CircleShape2D:
		return

	var updated := (collision_shape.shape as CircleShape2D).duplicate()
	updated.radius = new_radius
	collision_shape.shape = updated
	_sync_circle_visual(new_radius)

	if _base_circle_radius > 0.0:
		var ratio := new_radius / _base_circle_radius
		mass = _base_mass * ratio * ratio
	_sync_physics_state()


func _sync_rect_visual(size: Vector2) -> void:
	var half := size * 0.5
	for child in get_children():
		if child is ColorRect:
			var rect := child as ColorRect
			rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
			rect.position = -half
			rect.size = size


func _sync_circle_visual(radius: float) -> void:
	if _base_circle_radius <= 0.0:
		return

	var scale_factor := radius / _base_circle_radius
	for child in get_children():
		if child is Sprite2D:
			(child as Sprite2D).scale = _base_sprite_scale * scale_factor


func _apply_rect_resize(handle: ResizeHandle, mouse_world: Vector2, anchor_world: Vector2) -> void:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or not collision_shape.shape is RectangleShape2D:
		return

	var origin: Vector2 = collision_shape.position
	var current_size := (collision_shape.shape as RectangleShape2D).size
	var basis := Transform2D(rotation, Vector2.ZERO)
	var delta_local := basis.affine_inverse() * (mouse_world - anchor_world)

	var new_size := current_size
	var center_from_anchor := Vector2.ZERO

	match handle:
		ResizeHandle.NW:
			new_size = Vector2(
				maxf(MIN_RECT_SIZE.x, -delta_local.x),
				maxf(MIN_RECT_SIZE.y, -delta_local.y)
			)
			center_from_anchor = Vector2(-new_size.x * 0.5, -new_size.y * 0.5)
		ResizeHandle.N:
			new_size = Vector2(
				current_size.x,
				maxf(MIN_RECT_SIZE.y, -delta_local.y)
			)
			center_from_anchor = Vector2(0.0, -new_size.y * 0.5)
		ResizeHandle.NE:
			new_size = Vector2(
				maxf(MIN_RECT_SIZE.x, delta_local.x),
				maxf(MIN_RECT_SIZE.y, -delta_local.y)
			)
			center_from_anchor = Vector2(new_size.x * 0.5, -new_size.y * 0.5)
		ResizeHandle.E:
			new_size = Vector2(
				maxf(MIN_RECT_SIZE.x, delta_local.x),
				current_size.y
			)
			center_from_anchor = Vector2(new_size.x * 0.5, 0.0)
		ResizeHandle.SE:
			new_size = Vector2(
				maxf(MIN_RECT_SIZE.x, delta_local.x),
				maxf(MIN_RECT_SIZE.y, delta_local.y)
			)
			center_from_anchor = Vector2(new_size.x * 0.5, new_size.y * 0.5)
		ResizeHandle.S:
			new_size = Vector2(
				current_size.x,
				maxf(MIN_RECT_SIZE.y, delta_local.y)
			)
			center_from_anchor = Vector2(0.0, new_size.y * 0.5)
		ResizeHandle.SW:
			new_size = Vector2(
				maxf(MIN_RECT_SIZE.x, -delta_local.x),
				maxf(MIN_RECT_SIZE.y, delta_local.y)
			)
			center_from_anchor = Vector2(-new_size.x * 0.5, new_size.y * 0.5)
		ResizeHandle.W:
			new_size = Vector2(
				maxf(MIN_RECT_SIZE.x, -delta_local.x),
				current_size.y
			)
			center_from_anchor = Vector2(-new_size.x * 0.5, 0.0)
		_:
			return

	var shape_center_world := anchor_world + basis * center_from_anchor
	var new_body_pos := shape_center_world - basis * origin
	set_rect_size(new_size)
	lock_placement(new_body_pos, rotation)


func _apply_circle_resize(mouse_world: Vector2) -> void:
	var collision_shape := _get_primary_collision_shape()
	var origin := collision_shape.position if collision_shape != null else Vector2.ZERO
	var center_world := to_global(origin)
	var new_radius := maxf(MIN_CIRCLE_RADIUS, center_world.distance_to(mouse_world))
	set_circle_radius(new_radius)
	lock_placement(global_position, rotation)


func _get_handle_positions_local() -> Dictionary:
	var collision_shape := _get_primary_collision_shape()
	var handles: Dictionary = {}

	if collision_shape == null or collision_shape.shape == null:
		return handles

	var origin: Vector2 = collision_shape.position

	if collision_shape.shape is RectangleShape2D:
		var half := (collision_shape.shape as RectangleShape2D).size * 0.5
		handles[ResizeHandle.NW] = origin + Vector2(-half.x, -half.y)
		handles[ResizeHandle.N] = origin + Vector2(0.0, -half.y)
		handles[ResizeHandle.NE] = origin + Vector2(half.x, -half.y)
		handles[ResizeHandle.E] = origin + Vector2(half.x, 0.0)
		handles[ResizeHandle.SE] = origin + Vector2(half.x, half.y)
		handles[ResizeHandle.S] = origin + Vector2(0.0, half.y)
		handles[ResizeHandle.SW] = origin + Vector2(-half.x, half.y)
		handles[ResizeHandle.W] = origin + Vector2(-half.x, 0.0)
	elif collision_shape.shape is CircleShape2D:
		var radius := (collision_shape.shape as CircleShape2D).radius
		handles[ResizeHandle.CIRCLE_N] = origin + Vector2(0.0, -radius)
		handles[ResizeHandle.CIRCLE_E] = origin + Vector2(radius, 0.0)
		handles[ResizeHandle.CIRCLE_S] = origin + Vector2(0.0, radius)
		handles[ResizeHandle.CIRCLE_W] = origin + Vector2(-radius, 0.0)

	return handles


func allows_player_physics() -> bool:
	if mode != PartMode.LIVE:
		return false
	var owner := machine as Machine
	if owner != null and is_instance_valid(owner):
		return owner.allows_player_interaction()
	return true


## Gameplay hooks (bounce, lever, spring, etc.) — blocked while machine is edited/ghost.
func allows_player_interaction() -> bool:
	return allows_player_physics()


func prefers_weld_pin() -> bool:
	return has_signal_port_out() or has_signal_port_in()


## Trampoline, lever, etc. — must sit on a host's outer edge, never inside its volume.
func requires_edge_mount() -> bool:
	return false


## Placement preview/placement snap without fixed edge-mount physics (e.g. hinged wheels).
func requires_edge_snap_placement() -> bool:
	return requires_edge_mount()


func get_standard_edge_mount_face_normals_local() -> Array[Vector2]:
	return [
		Vector2.LEFT,
		Vector2.RIGHT,
		Vector2.UP,
		Vector2.DOWN,
	]


## Standoff along the host face normal — always zero so mounts sit flush on the surface.
func get_edge_mount_clearance() -> float:
	return 0.0


## Local direction from part center toward the face that presses the host.
func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.RIGHT


## Alternate mount faces (thin-axis sides). Empty = only use face_normal above.
func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return []


## Local direction that should point away from the host along the edge outward normal.
func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.RIGHT


func get_mount_gap() -> float:
	return TOUCH_EPSILON


static func edge_mount_max_gap(mount: BuildPart) -> float:
	return Edge.max_gap(mount)


func default_joint_kind_with(_other: BuildPart) -> int:
	return JOINT_KIND_DEFAULT


func get_joint_anchor_with(_other: BuildPart) -> Vector2:
	return Vector2.INF


func lock_placement(world_pos: Vector2, world_rot: float) -> void:
	_placement_locked = true
	_lock_position = world_pos
	_lock_rotation = world_rot
	global_position = world_pos
	rotation = world_rot
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	_sync_physics_state()


func _sync_physics_state() -> void:
	if not is_inside_tree():
		return

	var collision_shape := _get_primary_collision_shape()
	if collision_shape != null and collision_shape.shape != null:
		# Reassign so PhysicsServer picks up shape size changes immediately.
		var shape := collision_shape.shape
		collision_shape.shape = null
		collision_shape.shape = shape

	var pos := _lock_position if _placement_locked else global_position
	var rot := _lock_rotation if _placement_locked else rotation
	var xf := Transform2D(rot, pos)

	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, xf)
	PhysicsServer2D.body_set_state(
		get_rid(),
		PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY,
		Vector2.ZERO
	)
	PhysicsServer2D.body_set_state(
		get_rid(),
		PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY,
		0.0
	)
	reset_physics_interpolation()


func clear_edge_mount() -> void:
	_clear_mount_collision_exception()
	_mount_partner = null
	_mount_rotation_offset = 0.0
	_mount_local_offset = Vector2.ZERO


func _clear_mount_collision_exception() -> void:
	if _mount_collision_partner != null and is_instance_valid(_mount_collision_partner):
		remove_collision_exception_with(_mount_collision_partner)
	_mount_collision_partner = null


func _sync_mount_collision_exception() -> void:
	_clear_mount_collision_exception()
	if _mount_partner != null and is_instance_valid(_mount_partner):
		add_collision_exception_with(_mount_partner)
		_mount_collision_partner = _mount_partner


func clear_edge_snap_rotation_memory() -> void:
	_edge_snap_free_rotation = NAN
	_edge_snap_use_hint_rotation = false


func uses_edge_snap_hint_rotation() -> bool:
	return _edge_snap_use_hint_rotation


func set_edge_snap_rotation_override(enabled: bool) -> void:
	_edge_snap_use_hint_rotation = enabled


func note_edge_snap_manual_rotation(rot: float) -> void:
	_edge_snap_use_hint_rotation = true
	_edge_snap_free_rotation = rot


func get_edge_snap_hint_rotation() -> float:
	if not is_nan(_edge_snap_free_rotation):
		return _edge_snap_free_rotation
	return rotation


func apply_edge_snap_result(
	snap: Dictionary,
	free_pos: Vector2,
	hint_rot: float,
	lock: bool = false
) -> void:
	if snap.get("valid", false):
		if is_nan(_edge_snap_free_rotation):
			_edge_snap_free_rotation = hint_rot
		elif _edge_snap_use_hint_rotation:
			_edge_snap_free_rotation = hint_rot
		var place_pos: Vector2 = snap.get("position", free_pos)
		var place_rot: float = (
			hint_rot if _edge_snap_use_hint_rotation else snap.get("rotation", hint_rot)
		)
		if lock:
			lock_placement(place_pos, place_rot)
		else:
			global_position = place_pos
			rotation = place_rot
		return

	var restore_rot := hint_rot
	if not is_nan(_edge_snap_free_rotation):
		restore_rot = _edge_snap_free_rotation
		_edge_snap_free_rotation = NAN
	_edge_snap_use_hint_rotation = false

	if lock:
		lock_placement(free_pos, restore_rot)
	else:
		global_position = free_pos
		rotation = restore_rot


func refresh_mount_cache() -> void:
	clear_edge_mount()
	if not requires_edge_mount():
		return

	var owner := machine as Machine
	if owner == null:
		return

	var info := owner.get_partner_connection(self)
	if info.is_empty():
		return

	var partner: BuildPart = info.get("partner")
	var kind: Joints.Kind = info.get("kind", Joints.Kind.FIXED)
	if partner == null or not is_instance_valid(partner):
		return
	if kind != Joints.Kind.FIXED:
		return
	if not parts_connected(self, partner):
		return
	if is_resting_on(self, partner) or is_resting_on(partner, self):
		return

	_mount_partner = partner
	_mount_rotation_offset = rotation - partner.rotation
	_mount_local_offset = partner.to_local(global_position)
	_sync_mount_collision_exception()


func is_edge_mounted() -> bool:
	return _mount_partner != null and is_instance_valid(_mount_partner)


func sync_placement_from_mount() -> void:
	if not is_edge_mounted():
		return
	var xf := _mount_transform()
	lock_placement(xf.origin, xf.get_rotation())


func _mount_transform() -> Transform2D:
	return _mount_partner.global_transform * Transform2D(
		_mount_rotation_offset,
		_mount_local_offset
	)


func _mount_velocity_at(xf: Transform2D) -> Vector2:
	var partner := _mount_partner
	var offset := xf.origin - partner.global_position
	return (
		partner.linear_velocity
		+ Vector2(-offset.y, offset.x) * partner.angular_velocity
	)


func _apply_edge_mount_to_state(state: PhysicsDirectBodyState2D) -> void:
	var xf := _mount_transform()
	state.transform = xf
	state.linear_velocity = _mount_velocity_at(xf)
	state.angular_velocity = _mount_partner.angular_velocity


func integrate_as_edge_mount(state: PhysicsDirectBodyState2D) -> bool:
	if requires_edge_mount() and is_edge_mounted():
		_apply_edge_mount_to_state(state)
		return true
	if _placement_locked and mode == PartMode.CONSTRUCTION:
		state.transform = Transform2D(_lock_rotation, _lock_position)
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		return true
	return false


func prepare_for_release() -> void:
	refresh_mount_cache()
	if requires_edge_mount() and is_edge_mounted():
		_placement_locked = false
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		freeze = false
		sleeping = false
		can_sleep = false
		return

	_placement_locked = false
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	freeze = false
	sleeping = false
	can_sleep = false


func enter_live() -> void:
	mode = PartMode.LIVE
	_arm_blend = 1.0
	refresh_mount_cache()
	freeze = false
	can_sleep = true
	_apply_live()


func set_arm_blend(t: float) -> void:
	_arm_blend = clampf(t, 0.0, 1.0)
	gravity_scale = lerpf(CONSTRUCTION_GRAVITY, LIVE_GRAVITY, _arm_blend)
	linear_damp = lerpf(CONSTRUCTION_LINEAR_DAMP, LIVE_LINEAR_DAMP, _arm_blend)
	angular_damp = lerpf(CONSTRUCTION_ANGULAR_DAMP, LIVE_ANGULAR_DAMP, _arm_blend)
	_apply_construction_modulate(lerpf(0.85, 1.0, _arm_blend))


func _apply_construction_modulate(alpha: float) -> void:
	modulate = _base_modulate
	modulate.a = alpha
	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).modulate = Color.WHITE


func get_snap_polygon_at(body_pos: Vector2, body_rot: float) -> PackedVector2Array:
	return get_world_polygon_at(body_pos, body_rot)


func get_world_polygon_at(body_pos: Vector2, body_rot: float) -> PackedVector2Array:
	var body_xf := Transform2D(body_rot, body_pos)
	var collision_shape := _get_primary_collision_shape()
	if collision_shape == null or collision_shape.shape == null:
		return PackedVector2Array([body_pos])

	var shape_xf := body_xf * Transform2D(collision_shape.rotation, collision_shape.position)
	return _shape_to_world_polygon(
		collision_shape.shape,
		shape_xf.origin,
		shape_xf.get_rotation()
	)


func get_world_polygon() -> PackedVector2Array:
	return get_world_polygon_at(global_position, rotation)


func get_collision_polygons_at(body_pos: Vector2, body_rot: float) -> Array:
	var polys: Array = []
	var body_xf := Transform2D(body_rot, body_pos)
	for child in get_children():
		if child is CollisionShape2D:
			var cs := child as CollisionShape2D
			if cs.shape == null:
				continue
			var shape_xf := body_xf * Transform2D(cs.rotation, cs.position)
			var piece := _shape_to_world_polygon(
				cs.shape, shape_xf.origin, shape_xf.get_rotation()
			)
			if piece.size() >= 3:
				polys.append(piece)
	if polys.is_empty():
		var fallback := get_world_polygon_at(body_pos, body_rot)
		if fallback.size() >= 3:
			polys.append(fallback)
	return polys


## One closed outline per collision shape — never a stitched vertex soup.
func get_collision_world_polygons() -> Array:
	var polys: Array = []
	for child in get_children():
		if child is CollisionShape2D:
			var cs := child as CollisionShape2D
			if cs.shape == null:
				continue
			var piece := _shape_to_world_polygon(
				cs.shape, cs.global_position, cs.global_rotation
			)
			if piece.size() >= 3:
				polys.append(piece)
	if polys.is_empty():
		var fallback := get_world_polygon_at(global_position, rotation)
		if fallback.size() >= 3:
			polys.append(fallback)
	return polys


func _shape_to_world_polygon(shape: Shape2D, origin: Vector2, rot: float) -> PackedVector2Array:
	var xf := Transform2D(rot, origin)
	var points := PackedVector2Array()

	if shape is RectangleShape2D:
		var rect := shape as RectangleShape2D
		var half := rect.size * 0.5
		for corner in [
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y),
		]:
			points.append(xf * corner)
	elif shape is CircleShape2D:
		var circle := shape as CircleShape2D
		for i in 12:
			var angle := TAU * float(i) / 12.0
			points.append(xf * Vector2(cos(angle), sin(angle)) * circle.radius)

	return points


static func compute_joint_anchor(a: BuildPart, b: BuildPart) -> Vector2:
	if a == null or b == null or not is_instance_valid(a) or not is_instance_valid(b):
		return Vector2.ZERO

	var polys_a := a.get_collision_world_polygons()
	var polys_b := b.get_collision_world_polygons()
	var overlap := Poly.overlap_centroid_among(polys_a, polys_b)
	if overlap != Vector2.INF:
		return overlap

	if a.requires_edge_mount() or b.requires_edge_mount():
		return compute_edge_contact_anchor(a, b)

	var anchor_a := a.get_joint_anchor_with(b)
	var anchor_b := b.get_joint_anchor_with(a)
	if anchor_a != Vector2.INF and anchor_b == Vector2.INF:
		return anchor_a
	if anchor_b != Vector2.INF and anchor_a == Vector2.INF:
		return anchor_b
	if anchor_a != Vector2.INF and anchor_b != Vector2.INF:
		return compute_edge_contact_anchor(a, b)

	return a.global_position.lerp(b.global_position, 0.5)


static func polygons_overlap(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> bool:
	return Poly.overlaps(poly_a, poly_b)


static func polygon_min_distance(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> float:
	return Poly.min_distance(poly_a, poly_b)


static func polygons_touching(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> bool:
	return Poly.touching(poly_a, poly_b)


static func polygon_overlap_area(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> float:
	return Poly.overlap_area(poly_a, poly_b)


static func has_significant_overlap(poly_a: PackedVector2Array, poly_b: PackedVector2Array) -> bool:
	return Poly.has_significant_overlap(poly_a, poly_b)


static func is_passive_deck_rest(upper: BuildPart) -> bool:
	# Levers hinge on beam edges — never treat them as passive weight on a deck.
	if upper is LeverTriggerPart:
		return false
	# Wheels attach via hinge joints, not passive deck stacking.
	if upper is WheelPart:
		return false
	return true


static func _wheel_radius(part: BuildPart) -> float:
	for child in part.get_children():
		if child is CollisionShape2D:
			var shape := (child as CollisionShape2D).shape
			if shape is CircleShape2D:
				return (shape as CircleShape2D).radius
	return MIN_CIRCLE_RADIUS


static func _pair_mount_gap(a: BuildPart, b: BuildPart) -> float:
	var gap := TOUCH_EPSILON
	if a != null and is_instance_valid(a):
		gap = maxf(gap, a.get_mount_gap())
	if b != null and is_instance_valid(b):
		gap = maxf(gap, b.get_mount_gap())
	return gap


static func _collision_polys_at_pose(
	part: BuildPart,
	world_pos: Vector2,
	body_rot: float
) -> Array:
	if part == null or not is_instance_valid(part):
		return []
	var outline := part.get_world_polygon_at(world_pos, body_rot)
	if outline.size() >= 3:
		return [outline]
	return []


static func _wheel_bonded_at(
	wheel: BuildPart,
	hub_pos: Vector2,
	hub_rot: float,
	host: BuildPart
) -> bool:
	if wheel == null or host == null:
		return false
	if not is_instance_valid(wheel) or not is_instance_valid(host):
		return false

	var wheel_polys := _collision_polys_at_pose(wheel, hub_pos, hub_rot)
	var host_polys := _part_collision_polys(host)
	if wheel_polys.is_empty() or host_polys.is_empty():
		return false

	for raw_a in wheel_polys:
		var poly_a: PackedVector2Array = raw_a
		for raw_b in host_polys:
			var poly_b: PackedVector2Array = raw_b
			if has_significant_overlap(poly_a, poly_b):
				return true

	var slack := maxf(_pair_mount_gap(wheel, host), TOUCH_EPSILON)
	if _polygons_list_min_distance(wheel_polys, host_polys) <= slack:
		return true

	# Round wheels: bond when the hub is close enough to the host surface.
	var hub_gap := gap_from_point_to_part(hub_pos, host)
	return hub_gap <= _wheel_radius(wheel) + slack


static func _wheel_bonded(a: BuildPart, b: BuildPart) -> bool:
	var wheel: BuildPart = a if a is WheelPart else b if b is WheelPart else null
	var host: BuildPart = b if wheel == a else a
	if wheel == null or host == null:
		return false
	return _wheel_bonded_at(wheel, wheel.global_position, wheel.rotation, host)


static func _is_roughly_horizontal(part: BuildPart) -> bool:
	# Ignore shallow plank tilts; diagonals and steep beams are never deck supports.
	return absf(sin(part.rotation)) < 0.35


static func _part_collision_polys(part: BuildPart) -> Array:
	if part == null or not is_instance_valid(part):
		return []
	if part.mode == PartMode.GHOST:
		return _collision_polys_at_pose(part, part.global_position, part.rotation)
	return part.get_collision_world_polygons()


static func _ghost_collision_polys(
	ghost: BuildPart,
	world_pos: Vector2,
	body_rot: float
) -> Array:
	if ghost == null or not is_instance_valid(ghost):
		return []

	var polys: Array = []
	if ghost.mode == PartMode.GHOST:
		var outline := ghost.get_world_polygon_at(world_pos, body_rot)
		if outline.size() >= 3:
			polys.append(outline)
		return polys

	return _part_collision_polys(ghost)


static func _polygons_list_min_distance(polys_a: Array, polys_b: Array) -> float:
	var best := INF
	for raw_a in polys_a:
		var poly_a: PackedVector2Array = raw_a
		if poly_a.size() < 3:
			continue
		for raw_b in polys_b:
			var poly_b: PackedVector2Array = raw_b
			if poly_b.size() < 3:
				continue
			best = minf(best, polygon_min_distance(poly_a, poly_b))
	return best


static func _parts_have_significant_overlap(a: BuildPart, b: BuildPart) -> bool:
	for raw_a in _part_collision_polys(a):
		var poly_a: PackedVector2Array = raw_a
		for raw_b in _part_collision_polys(b):
			var poly_b: PackedVector2Array = raw_b
			if has_significant_overlap(poly_a, poly_b):
				return true
	return false


static func _part_visual_center(part: BuildPart) -> Vector2:
	var polys := _part_collision_polys(part)
	if polys.is_empty():
		return part.global_position

	var sum := Vector2.ZERO
	var count := 0
	for raw_poly in polys:
		var poly: PackedVector2Array = raw_poly
		if poly.size() < 3:
			continue
		sum += Poly.centroid(poly)
		count += 1
	if count == 0:
		return part.global_position
	return sum / float(count)


static func is_resting_on(upper: BuildPart, support: BuildPart) -> bool:
	if upper == null or support == null or upper == support:
		return false
	if not is_instance_valid(upper) or not is_instance_valid(support):
		return false
	# Wheels always hinge — never treat them as deck furniture.
	if upper is WheelPart or support is WheelPart:
		return false
	if not is_passive_deck_rest(upper):
		return false

	var polys_upper := _part_collision_polys(upper)
	var polys_support := _part_collision_polys(support)
	if _parts_have_significant_overlap(upper, support):
		return false
	if _polygons_list_min_distance(polys_upper, polys_support) > TOUCH_EPSILON:
		return false

	# Only skip bonds for flat-on-flat deck stacking — not angled truss joints.
	if not _is_roughly_horizontal(upper) or not _is_roughly_horizontal(support):
		return false

	var upper_center := _part_visual_center(upper)
	var support_center := _part_visual_center(support)
	# In Godot 2D, smaller y = higher on screen — upper body sits above support.
	return upper_center.y < support_center.y - 4.0


static func parts_bonded(a: BuildPart, b: BuildPart) -> bool:
	if a is WheelPart or b is WheelPart:
		return _wheel_bonded(a, b)
	if is_resting_on(a, b) or is_resting_on(b, a):
		return false
	if _parts_have_significant_overlap(a, b):
		return true
	return _polygons_list_min_distance(
		_part_collision_polys(a),
		_part_collision_polys(b)
	) <= TOUCH_EPSILON


static func should_merge(a: BuildPart, b: BuildPart, _margin: float = TOUCH_EPSILON) -> bool:
	return parts_bonded(a, b)


static func parts_touching(a: BuildPart, b: BuildPart) -> bool:
	return _polygons_list_min_distance(
		_part_collision_polys(a),
		_part_collision_polys(b)
	) <= TOUCH_EPSILON


static func parts_edge_attached(a: BuildPart, b: BuildPart) -> bool:
	return Edge.parts_attached(a, b)


static func parts_connected(a: BuildPart, b: BuildPart) -> bool:
	return parts_bonded(a, b) or parts_edge_attached(a, b)


static func try_edge_snap_placement(
	mount: BuildPart,
	body_pos: Vector2,
	body_rot: float,
	edge_query_pos = null
) -> Dictionary:
	var preserve_rotation := mount._edge_snap_use_hint_rotation if mount != null else false
	return Edge.try_snap(mount, body_pos, body_rot, edge_query_pos, preserve_rotation)


static func find_edge_mount_target(
	query_pos: Vector2,
	body_rot: float,
	ghost: BuildPart
) -> BuildPart:
	return Edge.find_target(query_pos, body_rot, ghost)


static func find_edge_mount_partner(
	world_pos: Vector2,
	body_rot: float,
	ghost: BuildPart
) -> BuildPart:
	return Edge.find_partner(world_pos, body_rot, ghost)


static func compute_edge_contact_anchor(a: BuildPart, b: BuildPart) -> Vector2:
	return Edge.compute_anchor(a, b)


static func find_under_mouse(world_pos: Vector2, include_live: bool = false) -> BuildPart:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return null

	var best: BuildPart = null
	var best_dist := INF

	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var part := node as BuildPart
		if part == null or part.mode == PartMode.GHOST:
			continue
		if not include_live and part.mode != PartMode.CONSTRUCTION:
			continue
		if not _point_inside_part(part, world_pos):
			continue
		var dist := world_pos.distance_squared_to(part.global_position)
		if dist < best_dist:
			best_dist = dist
			best = part

	return best


static func _point_on_wheel(wheel: BuildPart, world_pos: Vector2) -> bool:
	var radius := _wheel_radius(wheel)
	if radius <= 0.0:
		return false
	var scale := maxf(absf(wheel.global_scale.x), absf(wheel.global_scale.y))
	var pick_radius := radius * scale + HANDLE_HIT_RADIUS
	return world_pos.distance_to(wheel.global_position) <= pick_radius


static func _point_inside_part(part: BuildPart, world_pos: Vector2) -> bool:
	if part is WheelPart:
		return _point_on_wheel(part, world_pos)
	for poly in part.get_collision_world_polygons():
		var piece: PackedVector2Array = poly
		if piece.size() >= 3 and Geometry2D.is_point_in_polygon(world_pos, piece):
			return true
	return false


static func find_nearest_construction_part(
	world_pos: Vector2,
	body_rot: float,
	ghost: BuildPart,
	max_gap: float
) -> BuildPart:
	var tree := Engine.get_main_loop()
	if tree is not SceneTree:
		return null

	var ghost_polys := _ghost_collision_polys(ghost, world_pos, body_rot)
	var wheel_search := ghost is WheelPart
	if ghost_polys.is_empty() and not wheel_search:
		return null

	var best_target: BuildPart = null
	var best_gap := INF

	for node in (tree as SceneTree).get_nodes_in_group("build_parts"):
		var target := node as BuildPart
		if target == null or target == ghost:
			continue
		if target.mode == PartMode.GHOST:
			continue
		if target.mode != PartMode.CONSTRUCTION:
			continue

		if ghost is WheelPart:
			if _wheel_bonded_at(ghost, world_pos, body_rot, target):
				var score := gap_from_point_to_part(world_pos, target)
				if score < best_gap:
					best_gap = score
					best_target = target
			continue

		if target is WheelPart:
			if _wheel_bonded_at(
				target,
				target.global_position,
				target.rotation,
				ghost
			):
				var score := gap_from_point_to_part(target.global_position, ghost)
				if score < best_gap:
					best_gap = score
					best_target = target
			continue

		if ghost_polys.is_empty():
			continue

		var target_polys := _part_collision_polys(target)
		if target_polys.is_empty():
			continue

		var gap := _polygons_list_min_distance(ghost_polys, target_polys)
		if gap > max_gap:
			continue
		if ghost != null and not parts_bonded(ghost, target):
			continue
		if gap < best_gap:
			best_gap = gap
			best_target = target

	return best_target


static func gap_from_point_to_part(point: Vector2, part: BuildPart) -> float:
	if part == null or not is_instance_valid(part):
		return INF

	var polys := _part_collision_polys(part)
	if polys.is_empty():
		return point.distance_to(part.global_position)

	var best := INF
	for raw_poly in polys:
		var poly: PackedVector2Array = raw_poly
		if poly.size() < 3:
			continue
		if Geometry2D.is_point_in_polygon(point, poly):
			return 0.0
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
			best = minf(best, point.distance_to(closest))

	return best


static func find_overlap_partner(
	world_pos: Vector2,
	body_rot: float,
	ghost: BuildPart
) -> BuildPart:
	if ghost != null and ghost.requires_edge_snap_placement():
		return find_edge_mount_partner(world_pos, body_rot, ghost)

	var max_gap := TOUCH_EPSILON
	if ghost != null and is_instance_valid(ghost):
		max_gap = maxf(max_gap, ghost.get_mount_gap())
	return find_nearest_construction_part(world_pos, body_rot, ghost, max_gap)


static func placement_is_valid(part: BuildPart, body_pos: Vector2, body_rot: float) -> bool:
	return Placement.placement_is_valid(part, body_pos, body_rot)


static func find_touching_construction_part(part: BuildPart, machine: Node2D) -> BuildPart:
	if machine == null or not is_instance_valid(machine):
		return null
	if not machine.has_method("set_connection_kind"):
		return null
	var m: Machine = machine as Machine
	for other in m.parts:
		if other == part or not is_instance_valid(other):
			continue
		if other.mode != PartMode.CONSTRUCTION:
			continue
		if parts_touching(part, other):
			return other
	return null


func _apply_ghost() -> void:
	modulate = _base_modulate
	modulate.a = 0.5
	freeze = true
	gravity_scale = 0.0
	for child in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = true


func _apply_construction() -> void:
	freeze = true
	for child in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = false
	gravity_scale = CONSTRUCTION_GRAVITY
	linear_damp = CONSTRUCTION_LINEAR_DAMP
	angular_damp = CONSTRUCTION_ANGULAR_DAMP
	collision_layer = LAYER_BUILD
	collision_mask = MASK_CONSTRUCTION
	_apply_construction_modulate(0.85)


func _apply_live() -> void:
	_placement_locked = false
	freeze = false
	for child in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = false
	gravity_scale = LIVE_GRAVITY
	linear_damp = LIVE_LINEAR_DAMP
	angular_damp = LIVE_ANGULAR_DAMP
	collision_layer = LAYER_BUILD | LAYER_PLAYER_WALK
	collision_mask = MASK_LIVE
	_apply_construction_modulate(1.0)
	_setup_impact_breaking()


func _setup_impact_breaking() -> void:
	if impact_break_speed <= 0.0:
		return
	contact_monitor = true
	max_contacts_reported = max(max_contacts_reported, 8)
	if not body_entered.is_connected(_on_impact_body_entered):
		body_entered.connect(_on_impact_body_entered)


func _impact_break_multiplier() -> float:
	var owner := machine as Machine
	if owner != null and is_instance_valid(owner) and owner.has_method("impact_break_multiplier"):
		return owner.impact_break_multiplier()
	return 1.0


func _on_impact_body_entered(body: Node) -> void:
	if mode != PartMode.LIVE or impact_break_speed <= 0.0:
		return
	var rb := body as RigidBody2D
	var relative_speed := linear_velocity.length()
	if rb != null:
		relative_speed = (linear_velocity - rb.linear_velocity).length()
	var threshold := impact_break_speed * _impact_break_multiplier()
	if relative_speed < threshold:
		return
	break_apart()


func break_apart() -> void:
	var owner := machine as Machine
	if owner != null and is_instance_valid(owner) and owner.has_method("handle_part_broken"):
		owner.handle_part_broken(self)
	else:
		queue_free()


func _draw() -> void:
	if not _selected:
		return
	if mode != PartMode.CONSTRUCTION and mode != PartMode.GHOST:
		return

	for poly in get_collision_world_polygons():
		if poly.size() < 2:
			continue
		var local := PackedVector2Array()
		for point in poly:
			local.append(to_local(point))
		local.append(local[0])
		draw_polyline(local, Color.WHITE, 2.0, true)

	if not can_resize():
		return

	for handle_pos in _get_handle_positions_local().values():
		var half := Vector2(HANDLE_RADIUS, HANDLE_RADIUS)
		draw_rect(
			Rect2(handle_pos - half, half * 2.0),
			Color(1.0, 1.0, 1.0, 0.35),
			true
		)
		draw_rect(
			Rect2(handle_pos - half, half * 2.0),
			Color.WHITE,
			false,
			1.5
		)


func _physics_process(_delta: float) -> void:
	if _selected:
		queue_redraw()

	if requires_edge_mount() and is_edge_mounted():
		var xf := _mount_transform()
		global_position = xf.origin
		rotation = xf.get_rotation()
		linear_velocity = _mount_velocity_at(xf)
		angular_velocity = _mount_partner.angular_velocity
		return

	if _placement_locked and mode == PartMode.CONSTRUCTION:
		global_position = _lock_position
		rotation = _lock_rotation
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if integrate_as_edge_mount(state):
		return
