extends Node2D

var _points: PackedVector2Array = PackedVector2Array()


func set_points(points: PackedVector2Array) -> void:
	_points = points
	queue_redraw()


func _draw() -> void:
	for p in _points:
		var twinkle := 0.65 + 0.35 * sin(p.x * 0.07 + p.y * 0.11)
		draw_circle(p, 1.2 * twinkle, Color(1.0, 1.0, 1.0, 0.75 * twinkle))
