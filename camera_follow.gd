extends Camera2D

## Manual camera dead zone — the view only scrolls when the player leaves the center box.
@export var dead_zone_half := Vector2(140.0, 100.0)
@export var follow_smooth := 5.5
@export var catch_up_boost_distance := 100.0
@export var catch_up_smooth_multiplier := 5.0
@export var max_camera_lag := 200.0
@export var velocity_boost_speed := 280.0
@export var floor_padding := 20.0

var _focus := Vector2.ZERO
var _half_viewport := Vector2(576.0, 324.0)
var _limit_top_value := -1_000_000_000
var _player_transform_prev := Transform2D.IDENTITY
var _player_transform_curr := Transform2D.IDENTITY
var _player_transform_valid := false


func _ready() -> void:
	make_current()
	position_smoothing_enabled = false

	limit_left = -1_000_000_000
	limit_right = 1_000_000_000
	# Manual lerp already smooths; engine limit smoothing fights it at high speed.
	limit_smoothed = false

	await get_tree().process_frame
	_recalc_viewport()

	var player := _get_player()
	if player != null:
		_focus = player.global_position
		_focus.y = minf(_focus.y, _max_focus_y())
		global_position = _focus

	if not get_viewport().size_changed.is_connected(_on_viewport_changed):
		get_viewport().size_changed.connect(_on_viewport_changed)


func _on_viewport_changed() -> void:
	_recalc_viewport()


func _recalc_viewport() -> void:
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x > 0.0:
		_half_viewport = view_size * 0.5 / zoom


func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _sea_level_y() -> float:
	var plains := get_tree().get_first_node_in_group("plains_stage")
	if plains != null and plains.has_method("get_sea_level_y"):
		return plains.get_sea_level_y()
	return 606.0


func _ground_bottom_y() -> float:
	var plains := get_tree().get_first_node_in_group("plains_stage")
	if plains != null and plains.has_method("get_ground_bottom_y"):
		return plains.get_ground_bottom_y()
	return 680.0


func _max_focus_y() -> float:
	# Lowest camera center allowed so the bottom of the screen stays on the dirt.
	return _ground_bottom_y() - _half_viewport.y - floor_padding


func _physics_process(_delta: float) -> void:
	var player := _get_player()
	if player == null:
		_player_transform_valid = false
		return

	_player_transform_prev = _player_transform_curr
	_player_transform_curr = player.global_transform
	if not _player_transform_valid:
		_player_transform_prev = _player_transform_curr
	_player_transform_valid = true


func _follow_position(player: Node2D) -> Vector2:
	# 2D has no get_global_transform_interpolated(); blend last/current physics transforms.
	if (
		_player_transform_valid
		and player is RigidBody2D
		and (player as RigidBody2D).physics_interpolation_mode
		!= Node.PHYSICS_INTERPOLATION_MODE_OFF
	):
		var fraction := Engine.get_physics_interpolation_fraction()
		return _player_transform_prev.interpolate_with(_player_transform_curr, fraction).origin
	return player.global_position


func _process(delta: float) -> void:
	var player := _get_player()
	if player == null:
		return

	var player_pos := _follow_position(player)
	var diff := player_pos - _focus

	if absf(diff.x) > dead_zone_half.x:
		_focus.x += diff.x - signf(diff.x) * dead_zone_half.x

	if absf(diff.y) > dead_zone_half.y:
		_focus.y += diff.y - signf(diff.y) * dead_zone_half.y

	# Near the ground, don't scroll low enough to show empty space underneath.
	if player_pos.y < _sea_level_y() + 160.0:
		_focus.y = minf(_focus.y, _max_focus_y())

	# Quantize so tiny vertical wobble while sprinting doesn't retarget limits every frame.
	var desired_top := int(floorf(_focus.y - 1400.0))
	if desired_top != _limit_top_value:
		_limit_top_value = desired_top
		limit_top = _limit_top_value
	if limit_bottom != int(_ground_bottom_y() + 200):
		limit_bottom = int(_ground_bottom_y() + 200)

	var lag := global_position.distance_to(_focus)
	var smooth := follow_smooth
	if lag > catch_up_boost_distance:
		var overshoot := (lag - catch_up_boost_distance) / 120.0
		smooth *= lerpf(1.0, catch_up_smooth_multiplier, clampf(overshoot, 0.0, 1.0))
	if player is RigidBody2D:
		var speed := (player as RigidBody2D).linear_velocity.length()
		if speed > velocity_boost_speed:
			var speed_t := clampf((speed - velocity_boost_speed) / 520.0, 0.0, 1.0)
			smooth *= lerpf(1.0, 2.8, speed_t)

	var blend := 1.0 - exp(-smooth * delta)
	if lag > max_camera_lag:
		blend = 1.0
	global_position = global_position.lerp(_focus, blend)


func snap_to_player() -> void:
	var player := _get_player()
	if player == null:
		return
	_focus = _follow_position(player)
	_focus.y = minf(_focus.y, _max_focus_y())
	global_position = _focus
	reset_physics_interpolation()
