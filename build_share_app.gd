extends CanvasLayer
class_name BuildShareApp

signal closed

var _main: Node2D
var _export_field: TextEdit
var _import_field: LineEdit
var _status: Label


func setup(main: Node2D) -> void:
	_main = main
	layer = 20
	_build_ui()
	hide()


func open_app() -> void:
	_status.text = "Export your current machine or paste a friend's build code."
	_export_field.text = ""
	_import_field.text = ""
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
	panel.custom_minimum_size = Vector2(640, 420)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -320
	panel.offset_top = -210
	panel.offset_right = 320
	panel.offset_bottom = 210
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "Build Share"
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

	var export_row := HBoxContainer.new()
	export_row.add_theme_constant_override("separation", 8)
	vbox.add_child(export_row)
	var export_btn := Button.new()
	export_btn.text = "Export Machine"
	export_btn.pressed.connect(_on_export)
	export_row.add_child(export_btn)
	var copy_btn := Button.new()
	copy_btn.text = "Copy Code"
	copy_btn.pressed.connect(_on_copy)
	export_row.add_child(copy_btn)

	_export_field = TextEdit.new()
	_export_field.custom_minimum_size = Vector2(0, 120)
	_export_field.placeholder_text = "Build code appears here…"
	_export_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	vbox.add_child(_export_field)

	var import_lbl := Label.new()
	import_lbl.text = "Paste a build code to spawn at your cursor:"
	import_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(import_lbl)

	_import_field = LineEdit.new()
	_import_field.placeholder_text = "TTM1:…"
	vbox.add_child(_import_field)

	var import_row := HBoxContainer.new()
	import_row.add_theme_constant_override("separation", 8)
	vbox.add_child(import_row)
	var import_btn := Button.new()
	import_btn.text = "Import at Cursor"
	import_btn.pressed.connect(_on_import)
	import_row.add_child(import_btn)
	var paste_btn := Button.new()
	paste_btn.text = "Paste from Clipboard"
	paste_btn.pressed.connect(_on_paste)
	import_row.add_child(paste_btn)


func _on_export() -> void:
	if _main == null or not _main.has_method("_export_active_blueprint"):
		_status.text = "Export unavailable."
		return
	var code: String = _main.call("_export_active_blueprint")
	if code.is_empty():
		_status.text = "Edit a machine first, then export."
		return
	_export_field.text = code
	_status.text = "Build exported — copy and send the code to a friend."


func _on_copy() -> void:
	if _export_field.text.is_empty():
		_status.text = "Nothing to copy yet."
		return
	DisplayServer.clipboard_set(_export_field.text)
	_status.text = "Copied to clipboard."


func _on_paste() -> void:
	_import_field.text = DisplayServer.clipboard_get()
	_status.text = "Pasted from clipboard."


func _on_import() -> void:
	if _main == null or not _main.has_method("_import_blueprint_code"):
		_status.text = "Import unavailable."
		return
	var code := _import_field.text.strip_edges()
	if code.is_empty():
		code = _export_field.text.strip_edges()
	if code.is_empty():
		_status.text = "Paste a build code first."
		return
	var ok: bool = _main.call("_import_blueprint_code", code)
	if ok:
		_status.text = "Build imported at cursor — still in edit mode."
		close_app()
	else:
		_status.text = "Could not import — check the code."
