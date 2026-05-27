extends Node2D
class_name WorldLabel

@export var text: String = ""
@export var font_size: int = 28
@export var modulate_color: Color = Color(1, 1, 1, 0.35)


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	draw_string(
		ThemeDB.fallback_font,
		Vector2.ZERO,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		modulate_color
	)
