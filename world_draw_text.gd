extends RefCounted
class_name WorldDrawText

## Centered world-space text for Node2D._draw() (avoids Control labels under Node2D).


static func draw_lines_centered(
	canvas: CanvasItem,
	lines: PackedStringArray,
	center: Vector2,
	font_size: int = 12,
	color: Color = Color(1, 1, 1, 0.95),
	line_gap: float = 14.0
) -> void:
	if lines.is_empty():
		return
	var font := ThemeDB.fallback_font
	var total_h := float(lines.size() - 1) * line_gap + float(font_size)
	var y := center.y - total_h * 0.5 + float(font_size) * 0.35
	for line in lines:
		if line.is_empty():
			continue
		var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		canvas.draw_string(
			font,
			Vector2(center.x - width * 0.5, y),
			line,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			color
		)
		y += line_gap
