extends Node2D

## Darkens the view outside the playable X band (world-locked, follows camera X only).

@export var local_play_left: float = -320.0
@export var local_play_right: float = 320.0
@export var curtain_alpha: float = 0.22
@export var curtain_height: float = 3200.0

const COLOR_CURTAIN := Color(0.05, 0.08, 0.12, 1.0)


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var half_h := curtain_height * 0.5
	var top := -half_h
	var bot := half_h
	var alpha := curtain_alpha * modulate.a
	var c := Color(COLOR_CURTAIN.r, COLOR_CURTAIN.g, COLOR_CURTAIN.b, alpha)

	var left_outer := local_play_left - 2400.0
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(left_outer, top),
			Vector2(local_play_left, top),
			Vector2(local_play_left, bot),
			Vector2(left_outer, bot),
		]),
		c
	)
	var right_outer := local_play_right + 2400.0
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(local_play_right, top),
			Vector2(right_outer, top),
			Vector2(right_outer, bot),
			Vector2(local_play_right, bot),
		]),
		c
	)
