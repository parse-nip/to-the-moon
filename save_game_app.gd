extends CanvasLayer
class_name SaveGameApp

signal closed

var _main: Node2D
var _status: Label


func setup(main: Node2D) -> void:
	_main = main
	layer = 20
	_build_ui()
	hide()


func open_app() -> void:
	_refresh_status()
	show()


func close_app() -> void:
	hide()
	closed.emit()


func is_open() -> bool:
	return visible


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 280)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_top = -140
	panel.offset_right = 260
	panel.offset_bottom = 140
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "Save Game"
	title.add_theme_font_size_override("font_size", 22)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(close_app)
	header.add_child(close_btn)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_status)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var save_btn := Button.new()
	save_btn.text = "Save Game"
	save_btn.custom_minimum_size = Vector2(180, 44)
	save_btn.pressed.connect(_on_save)
	btn_row.add_child(save_btn)

	var load_btn := Button.new()
	load_btn.text = "Load Game"
	load_btn.custom_minimum_size = Vector2(180, 44)
	load_btn.pressed.connect(_on_load)
	btn_row.add_child(load_btn)

	var hint := Label.new()
	hint.text = "Saves cash, inventory, contracts, and every machine in the world."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	vbox.add_child(hint)


func _refresh_status() -> void:
	if SaveGame.has_save():
		_status.text = "Save file found — load to continue where you left off."
	else:
		_status.text = "No save yet. Play, then save your progress here."


func _on_save() -> void:
	if _main == null:
		_status.text = "Save unavailable."
		return
	if SaveGame.save(_main):
		_status.text = "Game saved!"
	else:
		_status.text = "Save failed — try again."


func _on_load() -> void:
	if _main == null:
		_status.text = "Load unavailable."
		return
	if not SaveGame.has_save():
		_status.text = "Nothing to load — save first."
		return
	if SaveGame.load(_main):
		_status.text = "Game loaded!"
		close_app()
	else:
		_status.text = "Load failed — save file may be corrupt."
