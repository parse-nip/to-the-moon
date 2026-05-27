extends Node2D

@export var radius := 11.0
@export var fill_color := Color(0.55, 0.4, 0.26, 0.9)
@export var stroke_color := Color(1.0, 1.0, 1.0, 0.88)
@export var stroke_width := 2.0


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, fill_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, stroke_color, stroke_width, true)
