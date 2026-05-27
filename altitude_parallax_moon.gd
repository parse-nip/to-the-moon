extends Node2D

const MOON_RADIUS := 72.0


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, MOON_RADIUS, Color(0.92, 0.9, 0.82, 1.0))
	draw_circle(Vector2(-22.0, -12.0), MOON_RADIUS * 0.88, Color(0.06, 0.05, 0.12, 0.55))
	draw_circle(Vector2(18.0, 20.0), 14.0, Color(0.78, 0.76, 0.7, 0.25))
	draw_circle(Vector2(-8.0, 28.0), 9.0, Color(0.78, 0.76, 0.7, 0.2))
