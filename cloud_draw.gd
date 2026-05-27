extends Node2D

@export var cloud_scale := 1.0
@export var cloud_color := Color(1.0, 1.0, 1.0, 1.0)


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var s := cloud_scale
	var flat_y := 10.0 * s
	var puffs := [
		{"center": Vector2(-34.0 * s, 2.0 * s), "radius": 16.0 * s},
		{"center": Vector2(-12.0 * s, -6.0 * s), "radius": 20.0 * s},
		{"center": Vector2(12.0 * s, -4.0 * s), "radius": 22.0 * s},
		{"center": Vector2(34.0 * s, 0.0 * s), "radius": 17.0 * s},
		{"center": Vector2(0.0 * s, 4.0 * s), "radius": 14.0 * s},
	]
	for puff in puffs:
		draw_circle(puff["center"], puff["radius"], cloud_color)
	# Flat bottom so clouds read like the reference art.
	draw_rect(
		Rect2(Vector2(-52.0 * s, flat_y), Vector2(104.0 * s, 28.0 * s)),
		cloud_color
	)
