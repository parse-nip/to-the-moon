extends Node2D

const LAYER_WIDTH := 3200.0
const LAYER_HEIGHT := 900.0
const DRAW_STEP := 20.0

var _noise: FastNoiseLite


func _ready() -> void:
	_init_noise()
	queue_redraw()


func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 4
	_noise.fractal_lacunarity = 2.0
	_noise.fractal_gain = 0.48
	_noise.frequency = float(get_meta("noise_frequency", 0.0016))
	_noise.seed = int(get_meta("noise_seed", 41812))


func set_view_center_x(world_x: float) -> void:
	var prev: float = float(get_meta("view_center_x", NAN))
	if is_nan(prev) or absf(world_x - prev) >= DRAW_STEP:
		set_meta("view_center_x", world_x)
		queue_redraw()


func set_horizon_local_y(local_y: float) -> void:
	var prev: float = float(get_meta("floor_local_y", NAN))
	if is_nan(prev) or absf(local_y - prev) >= DRAW_STEP:
		set_meta("floor_local_y", local_y)
		queue_redraw()


func _height_at_world_x(world_x: float) -> float:
	_init_noise()
	var amplitude: float = get_meta("amplitude", 30.0)
	var wavelength: float = get_meta("wavelength", 400.0)
	var phase: float = get_meta("phase", 0.0)
	var crest_base: float = get_meta("crest_base", 80.0)

	var wave := sin((world_x * TAU / wavelength) + phase) * amplitude
	wave += sin((world_x * TAU / (wavelength * 0.52)) + phase * 1.6) * amplitude * 0.32
	var noise_amp: float = get_meta("noise_amplitude", amplitude * 0.55)
	wave += _noise.get_noise_1d(world_x) * noise_amp
	return crest_base + wave


func _draw() -> void:
	var color: Color = get_meta("hill_color", Color.GRAY)
	var scroll: float = get_meta("scroll", 0.12)
	var view_cx: float = get_meta("view_center_x", 0.0)
	var half_w := LAYER_WIDTH * 0.5
	var world_origin := view_cx * scroll - half_w
	var floor_y: float = get_meta("floor_local_y", LAYER_HEIGHT * 0.5)

	var top := PackedVector2Array()
	var local_x := -half_w
	while local_x <= half_w:
		var world_x := world_origin + local_x + half_w
		top.append(Vector2(local_x, _height_at_world_x(world_x)))
		local_x += DRAW_STEP

	var ring: PackedVector2Array = [Vector2(-half_w, floor_y)]
	ring.append_array(top)
	ring.append(Vector2(half_w, floor_y))
	draw_colored_polygon(ring, color)
