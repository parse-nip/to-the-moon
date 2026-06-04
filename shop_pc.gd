extends Area2D
class_name ShopPC

const WorldDrawText = preload("res://world_draw_text.gd")

@export var prompt_text := "Workshop PC — [F]"

signal shop_requested
signal computer_requested

var _player_near := false


func _ready() -> void:
	add_to_group("shop_pc")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_F:
			get_viewport().set_input_as_handled()
			shop_requested.emit()
			computer_requested.emit()


func is_player_near() -> bool:
	return _player_near


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		queue_redraw()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-28, -20, 56, 40), Color(0.18, 0.2, 0.24))
	draw_rect(Rect2(-24, -16, 48, 32), Color(0.08, 0.1, 0.14))
	draw_rect(Rect2(-20, -12, 40, 24), Color(0.35, 0.55, 0.42))
	if _player_near:
		draw_arc(Vector2(0, -34), 6, 0, TAU, 16, Color(1, 0.85, 0.2), 2.0)
		WorldDrawText.draw_lines_centered(
			self,
			PackedStringArray([prompt_text]),
			Vector2(0, -48)
		)
