extends Area2D
class_name DeliveryCrate

signal unpacked(item_id: String)

var item_id: String = ""
var _label: Label
var _player_near := false


func configure(p_item_id: String) -> void:
	item_id = p_item_id
	add_to_group("delivery_crates")
	collision_layer = 0
	collision_mask = BuildPart.LAYER_PLAYER
	monitoring = true
	monitorable = false

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(36, 36)
	shape.shape = rect
	add_child(shape)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-60, -38)
	_label.custom_minimum_size = Vector2(120, 0)
	add_child(_label)
	_refresh_label()
	queue_redraw()


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			unpack()


func unpack() -> void:
	if item_id.is_empty():
		queue_free()
		return
	unpacked.emit(item_id)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_refresh_label()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	var item := PartCatalog.get_item(item_id)
	var name := str(item.get("name", item_id))
	if _player_near:
		_label.text = "[E] Unpack\n" + name
	else:
		_label.text = name


func _draw() -> void:
	draw_rect(Rect2(-18, -18, 36, 36), Color(0.72, 0.52, 0.28))
	draw_rect(Rect2(-16, -16, 32, 32), Color(0.58, 0.4, 0.22))
	draw_line(Vector2(-10, -4), Vector2(10, -4), Color(0.35, 0.25, 0.15), 2.0)
	draw_line(Vector2(-10, 4), Vector2(10, 4), Color(0.35, 0.25, 0.15), 2.0)
