extends Node2D

var show_line := false
var from_world := Vector2.ZERO
var to_world := Vector2.ZERO
var line_color: Color = Color(1.0, 0.82, 0.12, 0.72)


func _draw() -> void:
	if not show_line:
		return
	SignalWire.draw_dotted_line(self, from_world, to_world, line_color)
