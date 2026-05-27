extends Node2D
class_name PlainsStage

const PLAY_LEFT := 280.0
const PLAY_RIGHT := 1920.0
const GROUND_BASE_Y := 606.0
const GRASS_DEPTH := 44.0
const DIRT_DEPTH := 150.0
const DIRT_FILL_EXTRA := 520.0
const TERRAIN_STEP := 24.0
const TERRAIN_MARGIN := 5000.0
const VISUAL_CHUNK_WIDTH := 512.0
const VISUAL_CHUNK_MARGIN := 4096.0
const VISUAL_CHUNK_PRUNE_PAD := 4
const VISUAL_SURFACE_STEP := 32.0
const PLAY_BLEND_DISTANCE := 320.0
const COLOR_DIRT := Color(0.72, 0.50, 0.30, 1.0)
const COLOR_DIRT_SPECKLE := Color(0.58, 0.38, 0.20, 1.0)
const COLOR_GRASS := Color(0.40, 0.76, 0.34, 1.0)
const COLOR_GRASS_DARK := Color(0.32, 0.66, 0.28, 1.0)
const COLOR_GRASS_LIGHT := Color(0.46, 0.82, 0.38, 1.0)
const DELIVERY_SLOT_OFFSETS: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(72, 0),
	Vector2(-72, 0),
	Vector2(144, 0),
	Vector2(-144, 0),
	Vector2(216, 0),
	Vector2(-216, 0),
	Vector2(0, -48),
	Vector2(72, -48),
	Vector2(-72, -48),
	Vector2(144, -48),
	Vector2(-144, -48),
	Vector2(288, 0),
	Vector2(-288, 0),
]

@export var spawn_position: Vector2 = Vector2(400.0, 480.0)
@export var delivery_pad: Node2D

@onready var terrain_body: StaticBody2D = $Terrain
@onready var visuals: Node2D = $Visuals
@onready var sea_level: Marker2D = $SeaLevel
@onready var _delivery_pad_marker: Marker2D = $DeliveryPad

var _floor_segment_nodes: Dictionary = {}
var _visual_chunk_nodes: Dictionary = {}
var _ground_chunks: Node2D
var _terrain_noise: FastNoiseLite
var _terrain_detail_noise: FastNoiseLite


func get_sea_level_y() -> float:
	return sea_level.global_position.y if sea_level != null else GROUND_BASE_Y


func get_ground_bottom_y() -> float:
	return GROUND_BASE_Y + GRASS_DEPTH + DIRT_DEPTH + 48.0


func get_ground_surface_y_at(x: float) -> float:
	return _ground_y_at(x)


func get_delivery_position(slot: int = 0) -> Vector2:
	var base := spawn_position + Vector2(120, 0)
	if delivery_pad != null and is_instance_valid(delivery_pad):
		base = delivery_pad.global_position
	elif _delivery_pad_marker != null:
		base = _delivery_pad_marker.global_position

	var offset := DELIVERY_SLOT_OFFSETS[slot % DELIVERY_SLOT_OFFSETS.size()]
	var x := base.x + offset.x
	return Vector2(x, _surface_y_at(x) - 4.0)


func _ready() -> void:
	add_to_group("plains_stage")
	_init_terrain_noise()
	if sea_level != null:
		sea_level.position.y = GROUND_BASE_Y
	_build_terrain()
	_build_visuals()
	spawn_position = Vector2(400.0, _surface_y_at(400.0) - 28.0)
	if _delivery_pad_marker != null:
		_delivery_pad_marker.position = Vector2(520.0, _surface_y_at(520.0) - 4.0)
	var shop := get_node_or_null("ShopPC") as Node2D
	if shop != null:
		shop.position = Vector2(620.0, _surface_y_at(620.0) - 20.0)


func _process(_delta: float) -> void:
	var focus_x := _terrain_focus_x()
	_ensure_floor_coverage(focus_x - TERRAIN_MARGIN, focus_x + TERRAIN_MARGIN)
	_ensure_ground_visual_coverage(focus_x)


func _init_terrain_noise() -> void:
	_terrain_noise = FastNoiseLite.new()
	_terrain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_terrain_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_terrain_noise.fractal_octaves = 4
	_terrain_noise.fractal_lacunarity = 2.0
	_terrain_noise.fractal_gain = 0.52
	_terrain_noise.frequency = 0.0028
	_terrain_noise.seed = 882001

	_terrain_detail_noise = FastNoiseLite.new()
	_terrain_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_terrain_detail_noise.frequency = 0.011
	_terrain_detail_noise.seed = 441007


func _terrain_focus_x() -> float:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		return player.global_position.x
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		return camera.global_position.x
	return spawn_position.x


func _surface_y_at(x: float) -> float:
	return _playable_surface_y(x)


func _playable_surface_y(x: float) -> float:
	var play_w := PLAY_RIGHT - PLAY_LEFT
	var t := (x - PLAY_LEFT) / play_w
	var gentle := sin(t * TAU * 1.35) * 10.0 + sin(t * TAU * 3.1) * 4.0
	var roll := sin(t * TAU * 0.45) * 12.0
	var play_y := GROUND_BASE_Y + gentle + roll

	var wobble := _terrain_noise.get_noise_1d(x) * 22.0
	wobble += _terrain_detail_noise.get_noise_1d(x) * 7.0
	wobble += sin(x * 0.0054) * 6.0
	var procedural_y := GROUND_BASE_Y + wobble

	var edge_dist := minf(absf(x - PLAY_LEFT), absf(x - PLAY_RIGHT))
	var blend := smoothstep(0.0, PLAY_BLEND_DISTANCE, edge_dist)
	return lerpf(play_y, procedural_y, blend)


func _ground_y_at(x: float) -> float:
	return _playable_surface_y(x)


func _build_terrain() -> void:
	terrain_body.collision_mask = (
		BuildPart.LAYER_PLAYER | BuildPart.LAYER_BUILD | BuildPart.LAYER_WORLD
	)
	var focus_x := spawn_position.x
	_ensure_floor_coverage(focus_x - TERRAIN_MARGIN, focus_x + TERRAIN_MARGIN)


func _ensure_floor_coverage(from_x: float, to_x: float) -> void:
	var index_min := int(floor(from_x / TERRAIN_STEP))
	var index_max := int(ceil(to_x / TERRAIN_STEP))
	for index in range(index_min, index_max + 1):
		_ensure_floor_segment(index)


func _ensure_floor_segment(index: int) -> void:
	if _floor_segment_nodes.has(index):
		return

	var x0 := float(index) * TERRAIN_STEP
	var x1 := x0 + TERRAIN_STEP
	var a := Vector2(x0, _ground_y_at(x0))
	var b := Vector2(x1, _ground_y_at(x1))
	if a.distance_to(b) < 4.0:
		return

	var seg := SegmentShape2D.new()
	seg.a = a
	seg.b = b
	var seg_node := CollisionShape2D.new()
	seg_node.shape = seg
	terrain_body.add_child(seg_node)
	_floor_segment_nodes[index] = seg_node


func _build_visuals() -> void:
	_ground_chunks = Node2D.new()
	_ground_chunks.name = "GroundChunks"
	visuals.add_child(_ground_chunks)
	_ensure_ground_visual_coverage(spawn_position.x)


func _ensure_ground_visual_coverage(focus_x: float) -> void:
	if _ground_chunks == null:
		return

	var index_min := int(floor((focus_x - VISUAL_CHUNK_MARGIN) / VISUAL_CHUNK_WIDTH))
	var index_max := int(ceil((focus_x + VISUAL_CHUNK_MARGIN) / VISUAL_CHUNK_WIDTH))
	for index in range(index_min, index_max + 1):
		_ensure_ground_visual_chunk(index)
	_prune_ground_visual_chunks(index_min, index_max)


func _ensure_ground_visual_chunk(index: int) -> void:
	if _visual_chunk_nodes.has(index):
		return

	var chunk := Node2D.new()
	chunk.name = "GroundChunk_%d" % index
	_ground_chunks.add_child(chunk)
	_build_ground_visual_chunk(chunk, index)
	_visual_chunk_nodes[index] = chunk


func _build_ground_visual_chunk(parent: Node2D, index: int) -> void:
	var x0 := float(index) * VISUAL_CHUNK_WIDTH
	var x1 := x0 + VISUAL_CHUNK_WIDTH

	var surface: PackedVector2Array = []
	var x := x0
	while x <= x1 + 0.001:
		surface.append(Vector2(x, _playable_surface_y(x)))
		x += VISUAL_SURFACE_STEP

	_add_strip_segments(parent, surface, GRASS_DEPTH, COLOR_GRASS, -5, true)

	var grass_bottom: PackedVector2Array = []
	for p in surface:
		grass_bottom.append(Vector2(p.x, p.y + GRASS_DEPTH))
	_add_strip_segments(parent, grass_bottom, DIRT_FILL_EXTRA + 400.0, COLOR_DIRT, -6)
	_add_dirt_speckles_for_chunk(parent, x0, x1)


func _prune_ground_visual_chunks(keep_min: int, keep_max: int) -> void:
	var prune_min := keep_min - VISUAL_CHUNK_PRUNE_PAD
	var prune_max := keep_max + VISUAL_CHUNK_PRUNE_PAD
	var stale: Array = []
	for key in _visual_chunk_nodes.keys():
		var index: int = key
		if index < prune_min or index > prune_max:
			stale.append(index)

	for index in stale:
		var node: Node2D = _visual_chunk_nodes[index]
		if is_instance_valid(node):
			node.queue_free()
		_visual_chunk_nodes.erase(index)


func _add_strip_segments(
	parent: Node,
	top: PackedVector2Array,
	depth: float,
	color: Color,
	z_index: int,
	variant_grass: bool = false
) -> void:
	# One convex quad per step — a single wavy strip polygon is non-convex and renders grey.
	for i in range(top.size() - 1):
		var a: Vector2 = top[i]
		var b: Vector2 = top[i + 1]
		var piece := Polygon2D.new()
		piece.polygon = PackedVector2Array([
			a,
			b,
			Vector2(b.x, b.y + depth),
			Vector2(a.x, a.y + depth),
		])
		var piece_color := color
		if variant_grass:
			var mid_x := (a.x + b.x) * 0.5
			var tint := _terrain_detail_noise.get_noise_1d(mid_x)
			piece_color = COLOR_GRASS.lerp(
				COLOR_GRASS_DARK if tint < 0.0 else COLOR_GRASS_LIGHT,
				absf(tint) * 0.35
			)
		piece.color = piece_color
		piece.z_index = z_index
		parent.add_child(piece)


func _add_dirt_speckles_for_chunk(parent: Node2D, x_min: float, x_max: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(90210, int(x_min)))
	var y_min := GROUND_BASE_Y + GRASS_DEPTH + 6.0
	var y_max := GROUND_BASE_Y + GRASS_DEPTH + DIRT_DEPTH - 8.0
	var count := int((x_max - x_min) * (y_max - y_min) * 0.0018)
	for _i in range(count):
		var sx := rng.randf_range(x_min, x_max)
		var sy := rng.randf_range(y_min, y_max)
		var size := rng.randf_range(3.0, 6.0)
		var speck := Polygon2D.new()
		speck.polygon = PackedVector2Array([
			Vector2(sx, sy),
			Vector2(sx + size, sy),
			Vector2(sx + size, sy + size),
			Vector2(sx, sy + size),
		])
		speck.color = COLOR_DIRT_SPECKLE
		speck.z_index = -4
		parent.add_child(speck)
