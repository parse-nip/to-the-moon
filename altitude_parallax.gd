extends Node2D
class_name AltitudeParallax

## Full-screen sky layers parented to the camera. Crossfade by altitude (meters).
## Plains still draws the launch ground; this handles the climb to space.

const PIXELS_PER_METER := 32.0
const LAYER_SIZE := Vector2(2600.0, 1600.0)

# Altitude band edges (meters) — tune feel in playtest
const BAND_MOUNTAINS := Vector2(0.0, 3200.0)
const BAND_ABOVE_PEAKS := Vector2(600.0, 5600.0)
const BAND_CLOUDS := Vector2(1800.0, 16000.0)
const BAND_STARS := Vector2(9000.0, 72000.0)
const BAND_MOON := Vector2(42000.0, 100000.0)

const COLOR_SKY_LOW := Color(0.529, 0.808, 0.922, 1.0)
const COLOR_SKY_MID := Color(0.18, 0.34, 0.62, 1.0)
const COLOR_SKY_HIGH := Color(0.06, 0.05, 0.14, 1.0)
const COLOR_SKY_SPACE := Color(0.02, 0.02, 0.06, 1.0)
const COLOR_MOUNTAIN_BACK := Color(0.22, 0.38, 0.28, 1.0)
const COLOR_HILL_FAR := Color(0.30, 0.50, 0.32, 1.0)
const COLOR_HILL_NEAR := Color(0.38, 0.62, 0.36, 1.0)
const COLOR_CLOUD := Color(1.0, 1.0, 1.0, 0.92)
const COLOR_MOON := Color(0.92, 0.9, 0.82, 1.0)
const COLOR_MOON_SHADE := Color(0.72, 0.7, 0.66, 0.35)

@export var pixels_per_meter: float = PIXELS_PER_METER
@export var play_left: float = 280.0
@export var play_right: float = 1920.0
@export var side_curtain_alpha: float = 0.22

var _camera: Camera2D
var _player: Node2D
var _sea_level_y: float = 606.0
var _altitude_m: float = 0.0

var _sky_rect: ColorRect
var _mountains_back: Node2D
var _mountains_far: Node2D
var _mountains_near: Node2D
var _clouds: Node2D
var _stars: Node2D
var _moon: Node2D
var _side_curtains: Node2D
var _star_points: PackedVector2Array = PackedVector2Array()
var _last_curtain_left: float = NAN
var _last_curtain_right: float = NAN


func _ready() -> void:
	z_index = -30
	_camera = get_parent() as Camera2D
	_build_layers()
	_seed_stars()
	_bind_player_deferred()


func _bind_player_deferred() -> void:
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player") as Node2D
	var plains: PlainsStage = null
	for node in get_tree().get_nodes_in_group("plains_stage"):
		if node is PlainsStage:
			plains = node as PlainsStage
			break
	if plains != null:
		_sea_level_y = plains.get_sea_level_y()
		play_left = plains.PLAY_LEFT
		play_right = plains.PLAY_RIGHT


func _build_layers() -> void:
	_sky_rect = ColorRect.new()
	_sky_rect.size = LAYER_SIZE
	_sky_rect.position = -LAYER_SIZE * 0.5
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_rect.z_index = -50
	add_child(_sky_rect)

	_mountains_back = _make_hill_layer(
		0.06, COLOR_MOUNTAIN_BACK, 78.0, 920.0, 0.0, -49,
		0.0011, 51001, 40.0, 0.82
	)
	_mountains_far = _make_hill_layer(
		0.12, COLOR_HILL_FAR, 58.0, 620.0, 0.2, -48,
		0.0016, 41812, 52.0, 0.65
	)
	_mountains_near = _make_hill_layer(
		0.28, COLOR_HILL_NEAR, 42.0, 380.0, 1.1, -47,
		0.0022, 90210, 64.0, 0.52
	)
	_clouds = Node2D.new()
	_clouds.z_index = -46
	add_child(_clouds)
	for i in range(14):
		var cloud: Node2D = load("res://cloud_draw.gd").new()
		cloud.set("cloud_scale", randf_range(0.65, 1.35))
		cloud.set("cloud_color", COLOR_CLOUD)
		cloud.position = Vector2(randf_range(-520.0, 520.0), randf_range(-280.0, 120.0))
		cloud.z_index = -46
		_clouds.add_child(cloud)

	_stars = Node2D.new()
	_stars.z_index = -45
	_stars.set_script(load("res://altitude_parallax_stars.gd"))
	add_child(_stars)

	_moon = Node2D.new()
	_moon.z_index = -44
	_moon.position = Vector2(420.0, -260.0)
	_moon.set_script(load("res://altitude_parallax_moon.gd"))
	add_child(_moon)

	_side_curtains = Node2D.new()
	_side_curtains.z_index = -43
	_side_curtains.set_script(load("res://altitude_parallax_curtains.gd"))
	_side_curtains.set("curtain_alpha", side_curtain_alpha)
	add_child(_side_curtains)


func _make_hill_layer(
	scroll: float,
	color: Color,
	amplitude: float,
	wavelength: float,
	phase: float,
	z: int,
	noise_frequency: float = 0.0016,
	noise_seed: int = 41812,
	base_y: float = 120.0,
	noise_amplitude_scale: float = 0.55
) -> Node2D:
	var layer := Node2D.new()
	layer.set_script(load("res://altitude_parallax_hills.gd"))
	layer.z_index = z
	layer.set_meta("scroll", scroll)
	layer.set_meta("hill_color", color)
	layer.set_meta("amplitude", amplitude)
	layer.set_meta("wavelength", wavelength)
	layer.set_meta("phase", phase)
	layer.set_meta("noise_frequency", noise_frequency)
	layer.set_meta("noise_seed", noise_seed)
	layer.set_meta("crest_base", base_y)
	layer.set_meta("noise_amplitude", amplitude * noise_amplitude_scale)
	add_child(layer)
	return layer


func _seed_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41812
	for _i in range(220):
		_star_points.append(Vector2(rng.randf_range(-620.0, 620.0), rng.randf_range(-480.0, 480.0)))
	if _stars != null and _stars.has_method("set_points"):
		_stars.set_points(_star_points)


func _process(_delta: float) -> void:
	if _camera == null:
		return
	if _player != null and is_instance_valid(_player):
		_altitude_m = maxf(0.0, (_sea_level_y - _player.global_position.y) / pixels_per_meter)
	else:
		_altitude_m = maxf(0.0, (_sea_level_y - _camera.global_position.y) / pixels_per_meter)

	var cam := _camera.global_position
	_apply_parallax_offset(_mountains_back, cam, float(_mountains_back.get_meta("scroll", 0.06)))
	_apply_parallax_offset(_mountains_far, cam, float(_mountains_far.get_meta("scroll", 0.12)))
	_apply_parallax_offset(_mountains_near, cam, float(_mountains_near.get_meta("scroll", 0.28)))
	_update_hill_view_centers(cam)
	_apply_parallax_offset(_clouds, cam, 0.45)
	_apply_parallax_offset(_stars, cam, 0.82)
	_apply_parallax_offset(_moon, cam, 0.92)
	_update_side_curtains(cam)

	# Visible on the ground; fade out as altitude climbs toward space.
	var w_mountains := 1.0 - _band_weight(_altitude_m, BAND_MOUNTAINS)
	var w_above := _band_weight(_altitude_m, BAND_ABOVE_PEAKS)
	var w_clouds := _band_weight(_altitude_m, BAND_CLOUDS)
	var w_stars := _band_weight(_altitude_m, BAND_STARS)
	var w_moon := _band_weight(_altitude_m, BAND_MOON)

	# Below peaks: near hills dominate; higher up: far layer reads as "under" you.
	_set_layer_alpha(_mountains_back, w_mountains * lerpf(0.55, 1.0, w_above))
	_set_layer_alpha(_mountains_far, w_mountains * lerpf(0.75, 1.0, w_above))
	_set_layer_alpha(_mountains_near, w_mountains * lerpf(1.0, 0.35, w_above))
	_set_layer_alpha(_clouds, w_clouds * (1.0 - w_stars * 0.65))
	_set_layer_alpha(_stars, w_stars)
	_set_layer_alpha(_moon, w_moon)

	_sky_rect.color = _sky_color_for_altitude(_altitude_m)
	RenderingServer.set_default_clear_color(_sky_rect.color)


func _apply_parallax_offset(layer: Node2D, cam: Vector2, scroll: float) -> void:
	if layer == null:
		return
	layer.position = cam * (scroll - 1.0)


func _update_hill_view_centers(cam: Vector2) -> void:
	for layer in [_mountains_back, _mountains_far, _mountains_near]:
		if layer == null:
			continue
		var scroll: float = float(layer.get_meta("scroll", 0.12))
		# Anchor hill bases to the ground line in each layer's local space.
		var floor_local := _sea_level_y - cam.y * scroll
		if layer.has_method("set_view_center_x"):
			layer.call("set_view_center_x", cam.x)
		if layer.has_method("set_horizon_local_y"):
			layer.call("set_horizon_local_y", floor_local)


func _update_side_curtains(cam: Vector2) -> void:
	if _side_curtains == null:
		return
	_side_curtains.position = Vector2(cam.x, 0.0)
	_side_curtains.set("local_play_left", play_left - cam.x)
	_side_curtains.set("local_play_right", play_right - cam.x)
	var curtain_w := _band_weight(_altitude_m, Vector2(80.0, 2200.0))
	_side_curtains.modulate.a = lerpf(0.08, side_curtain_alpha, curtain_w)
	var local_left := play_left - cam.x
	var local_right := play_right - cam.x
	if (
		is_nan(_last_curtain_left)
		or absf(local_left - _last_curtain_left) >= 24.0
		or absf(local_right - _last_curtain_right) >= 24.0
	):
		_last_curtain_left = local_left
		_last_curtain_right = local_right
		_side_curtains.queue_redraw()


func _band_weight(alt_m: float, band: Vector2) -> float:
	if alt_m <= band.x:
		return 0.0
	if alt_m >= band.y:
		return 1.0
	return smoothstep(band.x, band.y, alt_m)


func _set_layer_alpha(layer: Node2D, alpha: float) -> void:
	if layer == null:
		return
	layer.modulate.a = clampf(alpha, 0.0, 1.0)


func _sky_color_for_altitude(alt_m: float) -> Color:
	if alt_m < 350.0:
		return COLOR_SKY_LOW.lerp(COLOR_SKY_MID, smoothstep(0.0, 350.0, alt_m))
	if alt_m < 2200.0:
		return COLOR_SKY_MID.lerp(COLOR_SKY_HIGH, smoothstep(350.0, 2200.0, alt_m))
	if alt_m < 12000.0:
		return COLOR_SKY_HIGH.lerp(COLOR_SKY_SPACE, smoothstep(2200.0, 12000.0, alt_m))
	return COLOR_SKY_SPACE
