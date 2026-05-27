extends Control
class_name AltitudeHud

const FONT_PATH := "res://assets/fonts/BebasNeue-Regular.ttf"
const MAX_SHAKE := 10.0
const UP_SPEED_START := 175.0
const UP_SPEED_FOR_MAX := 340.0
const HEIGHT_START_M := 6.0
const HEIGHT_FOR_MAX_M := 50.0
const KM_THRESHOLD_M := 1000.0
const COLOR_LOW := Color(0.92, 0.96, 1.0, 1.0)
const COLOR_MID := Color(0.45, 0.72, 1.0, 1.0)
const COLOR_HIGH := Color(0.22, 0.48, 0.95, 1.0)
const COLOR_KM := Color(1.0, 0.42, 0.32, 1.0)
const COLOR_KM_DEEP := Color(1.0, 0.22, 0.18, 1.0)
const SHAKE_ATTACK := 14.0
const SHAKE_RELEASE := 18.0

@export var pixels_per_meter: float = 32.0
@export var sea_level_y: float = 606.0

var _player: Node2D
var _display_meters: float = 0.0
var _target_meters: float = 0.0
var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _rest_shake_pos := Vector2.ZERO

@onready var _shake_root: Control = $ShakeRoot
@onready var _label: Label = $ShakeRoot/AltitudeLabel


func _ready() -> void:
	_rest_shake_pos = _shake_root.position
	var font := load(FONT_PATH) as FontFile
	if font != null:
		_label.add_theme_font_override("font", font)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_font_size_override("font_size", 52)
	_label.text = "0 m"


func bind_player(player: Node2D, ground_y: float = -1.0) -> void:
	_player = player
	if ground_y >= 0.0:
		sea_level_y = ground_y
	if _player != null and _player.has_node("Wallet"):
		var wallet: Wallet = _player.get_node("Wallet") as Wallet
		if wallet != null:
			pixels_per_meter = wallet.pixels_per_meter


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	var raw_meters := maxf(0.0, (sea_level_y - _player.global_position.y) / pixels_per_meter)
	_target_meters = raw_meters

	var smooth_rate := 10.0 if _target_meters > _display_meters else 6.0
	_display_meters = lerpf(_display_meters, _target_meters, 1.0 - exp(-smooth_rate * delta))

	_update_label_text()
	_update_theme_colors(raw_meters)
	# Sky color is driven by AltitudeParallax on the camera.

	var target_shake := _target_shake_strength(raw_meters)
	var rate := SHAKE_ATTACK if target_shake > _shake_strength else SHAKE_RELEASE
	_shake_strength = lerpf(_shake_strength, target_shake, 1.0 - exp(-rate * delta))

	if _shake_strength < 0.15:
		_shake_strength = 0.0
		_shake_root.position = _rest_shake_pos
		return

	_shake_time += delta * 42.0
	var jitter := Vector2(
		sin(_shake_time * 1.9) * _shake_strength,
		cos(_shake_time * 2.7) * _shake_strength * 0.85
	)
	_shake_root.position = _rest_shake_pos + jitter


func _target_shake_strength(altitude_m: float) -> float:
	if _player == null or not (_player is RigidBody2D):
		return 0.0

	var up_speed := -(_player as RigidBody2D).linear_velocity.y
	if up_speed < UP_SPEED_START:
		return 0.0

	if altitude_m < HEIGHT_START_M:
		return 0.0

	var speed_t := clampf(
		(up_speed - UP_SPEED_START) / (UP_SPEED_FOR_MAX - UP_SPEED_START),
		0.0,
		1.0
	)
	var height_t := clampf(
		(altitude_m - HEIGHT_START_M) / (HEIGHT_FOR_MAX_M - HEIGHT_START_M),
		0.0,
		1.0
	)
	return MAX_SHAKE * speed_t * height_t


func _update_label_text() -> void:
	if _display_meters >= KM_THRESHOLD_M:
		var km := _display_meters / 1000.0
		if km >= 10.0:
			_label.text = str(snapped(km, 0.1)) + " km"
		else:
			_label.text = "%.1f km" % km
	else:
		var whole := int(floor(_display_meters))
		_label.text = str(whole) + " m"


func _update_theme_colors(altitude_m: float) -> void:
	var label_color: Color
	if altitude_m >= KM_THRESHOLD_M:
		var t := clampf((altitude_m - KM_THRESHOLD_M) / 2500.0, 0.0, 1.0)
		label_color = COLOR_KM.lerp(COLOR_KM_DEEP, t)
	else:
		var low_t := clampf(altitude_m / 120.0, 0.0, 1.0)
		var mid_t := clampf((altitude_m - 120.0) / 380.0, 0.0, 1.0)
		if altitude_m < 120.0:
			label_color = COLOR_LOW.lerp(COLOR_MID, low_t)
		else:
			label_color = COLOR_MID.lerp(COLOR_HIGH, mid_t)
	_label.add_theme_color_override("font_color", label_color)
