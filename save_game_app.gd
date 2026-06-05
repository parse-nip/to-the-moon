extends CanvasLayer
class_name SaveGameApp

signal closed

var _main: Node2D
var _status: Label
var _slot_list: ItemList
var _selected_slot := 1
var _export_dialog: FileDialog
var _import_dialog: FileDialog
var _delete_dialog: ConfirmationDialog


func setup(main: Node2D) -> void:
	_main = main
	layer = 20
	_build_ui()
	hide()


func open_app() -> void:
	_refresh_slots()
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
	panel.custom_minimum_size = Vector2(620, 460)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -310
	panel.offset_top = -230
	panel.offset_right = 310
	panel.offset_bottom = 230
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

	var slots_lbl := Label.new()
	slots_lbl.text = "Choose a save slot:"
	slots_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(slots_lbl)

	_slot_list = ItemList.new()
	_slot_list.custom_minimum_size = Vector2(0, 140)
	_slot_list.allow_reselect = true
	_slot_list.item_selected.connect(_on_slot_selected)
	vbox.add_child(_slot_list)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	vbox.add_child(action_row)

	var save_btn := Button.new()
	save_btn.text = "Save to Slot"
	save_btn.custom_minimum_size = Vector2(130, 40)
	save_btn.pressed.connect(_on_save)
	action_row.add_child(save_btn)

	var load_btn := Button.new()
	load_btn.text = "Load Slot"
	load_btn.custom_minimum_size = Vector2(130, 40)
	load_btn.pressed.connect(_on_load)
	action_row.add_child(load_btn)

	var delete_btn := Button.new()
	delete_btn.text = "Delete Slot"
	delete_btn.custom_minimum_size = Vector2(130, 40)
	delete_btn.pressed.connect(_on_delete_pressed)
	action_row.add_child(delete_btn)

	var share_lbl := Label.new()
	share_lbl.text = "Share saves with friends (export a file or copy JSON):"
	share_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(share_lbl)

	var share_row := HBoxContainer.new()
	share_row.add_theme_constant_override("separation", 8)
	vbox.add_child(share_row)

	var export_file_btn := Button.new()
	export_file_btn.text = "Export to File…"
	export_file_btn.pressed.connect(_on_export_file)
	share_row.add_child(export_file_btn)

	var import_file_btn := Button.new()
	import_file_btn.text = "Import from File…"
	import_file_btn.pressed.connect(_on_import_file)
	share_row.add_child(import_file_btn)

	var copy_btn := Button.new()
	copy_btn.text = "Copy Save JSON"
	copy_btn.pressed.connect(_on_copy_save)
	share_row.add_child(copy_btn)

	var paste_btn := Button.new()
	paste_btn.text = "Paste into Slot"
	paste_btn.pressed.connect(_on_paste_save)
	share_row.add_child(paste_btn)

	var hint := Label.new()
	hint.text = "Saves cash, inventory, contracts, budget, and every machine. Share .json files or paste save data from clipboard."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	vbox.add_child(hint)

	_export_dialog = FileDialog.new()
	_export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_dialog.filters = PackedStringArray(["*.json ; Save files", "*.ttm-save ; To The Moon saves"])
	_export_dialog.title = "Export Save"
	_export_dialog.file_selected.connect(_on_export_path_chosen)
	add_child(_export_dialog)

	_import_dialog = FileDialog.new()
	_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_dialog.filters = PackedStringArray(["*.json ; Save files", "*.ttm-save ; To The Moon saves", "*.* ; All files"])
	_import_dialog.title = "Import Save"
	_import_dialog.file_selected.connect(_on_import_path_chosen)
	add_child(_import_dialog)

	_delete_dialog = ConfirmationDialog.new()
	_delete_dialog.title = "Delete Save Slot"
	_delete_dialog.ok_button_text = "Delete"
	_delete_dialog.confirmed.connect(_on_delete_confirmed)
	add_child(_delete_dialog)


func _refresh_slots() -> void:
	_slot_list.clear()
	var summaries: Array = SaveGame.list_slot_summaries()
	var first_used := -1
	for summary in summaries:
		if not summary is Dictionary:
			continue
		var info: Dictionary = summary as Dictionary
		var slot: int = int(info.get("slot", 0))
		var label: String = _format_slot_label(info)
		var idx: int = _slot_list.add_item(label)
		_slot_list.set_item_metadata(idx, slot)
		if first_used < 0 and bool(info.get("has_data", false)):
			first_used = idx

	if _slot_list.item_count == 0:
		_status.text = "No save slots available."
		return

	var select_idx := 0
	for i in _slot_list.item_count:
		if int(_slot_list.get_item_metadata(i)) == _selected_slot:
			select_idx = i
			break
	if first_used >= 0 and not SaveGame.has_slot(_selected_slot):
		select_idx = first_used
	_slot_list.select(select_idx)
	_on_slot_selected(select_idx)
	_update_status_for_slot()


func _format_slot_label(info: Dictionary) -> String:
	var slot: int = int(info.get("slot", 0))
	if not bool(info.get("has_data", false)):
		return "Slot %d — Empty" % slot
	var saved_at: int = int(info.get("saved_at", 0))
	var when: String = ""
	if saved_at > 0:
		when = " — %s" % Time.get_datetime_string_from_unix_time(saved_at, true)
	var dollars: float = float(info.get("dollars", 0.0))
	var machines: int = int(info.get("machine_count", 0))
	return "Slot %d — $%.0f, %d machine(s)%s" % [slot, dollars, machines, when]


func _on_slot_selected(index: int) -> void:
	if index < 0 or index >= _slot_list.item_count:
		return
	_selected_slot = int(_slot_list.get_item_metadata(index))
	_update_status_for_slot()


func _update_status_for_slot() -> void:
	if SaveGame.has_slot(_selected_slot):
		var info: Dictionary = SaveGame.get_slot_summary(_selected_slot)
		_status.text = "Slot %d has a save. Load to continue, or save to overwrite." % _selected_slot
		if int(info.get("machine_count", 0)) == 0:
			_status.text += " (Warning: last save had no machines.)"
	else:
		_status.text = "Slot %d is empty — save your progress here." % _selected_slot


func _on_save() -> void:
	if _main == null:
		_status.text = "Save unavailable."
		return
	if SaveGame.save_slot(_main, _selected_slot):
		_status.text = "Saved to slot %d!" % _selected_slot
		_refresh_slots()
	else:
		_status.text = "Save failed — try again."


func _on_load() -> void:
	if _main == null:
		_status.text = "Load unavailable."
		return
	if not SaveGame.has_slot(_selected_slot):
		_status.text = "Slot %d is empty — save first or import a shared save." % _selected_slot
		return
	if SaveGame.load_slot(_main, _selected_slot):
		_status.text = "Loaded slot %d!" % _selected_slot
		close_app()
	else:
		_status.text = "Load failed — save file may be corrupt or from an older version."


func _on_delete_pressed() -> void:
	if not SaveGame.has_slot(_selected_slot):
		_status.text = "Slot %d is already empty." % _selected_slot
		return
	_delete_dialog.dialog_text = "Delete all progress in slot %d? This cannot be undone." % _selected_slot
	_delete_dialog.popup_centered()


func _on_delete_confirmed() -> void:
	if SaveGame.delete_slot(_selected_slot):
		_status.text = "Slot %d cleared." % _selected_slot
		_refresh_slots()
	else:
		_status.text = "Could not delete slot %d." % _selected_slot


func _on_export_file() -> void:
	if not SaveGame.has_slot(_selected_slot):
		_status.text = "Nothing in slot %d to export — save or import first." % _selected_slot
		return
	_export_dialog.current_file = "to-the-moon-slot%d.ttm-save" % _selected_slot
	_export_dialog.popup_centered(Vector2i(700, 400))


func _on_export_path_chosen(path: String) -> void:
	if SaveGame.export_slot_to_path(_selected_slot, path):
		_status.text = "Exported slot %d to file." % _selected_slot
	else:
		_status.text = "Export failed."


func _on_import_file() -> void:
	_import_dialog.popup_centered(Vector2i(700, 400))


func _on_import_path_chosen(path: String) -> void:
	if SaveGame.import_to_slot(path, _selected_slot):
		_status.text = "Imported into slot %d — load when ready." % _selected_slot
		_refresh_slots()
	else:
		_status.text = "Import failed — check the file is a valid save."


func _on_copy_save() -> void:
	if not SaveGame.has_slot(_selected_slot):
		_status.text = "Nothing in slot %d to copy." % _selected_slot
		return
	if SaveGame.export_slot_to_clipboard(_selected_slot):
		_status.text = "Slot %d copied to clipboard — send the JSON to a friend." % _selected_slot
	else:
		_status.text = "Copy failed."


func _on_paste_save() -> void:
	if SaveGame.import_to_slot_from_clipboard(_selected_slot):
		_status.text = "Pasted into slot %d — load when ready." % _selected_slot
		_refresh_slots()
	else:
		_status.text = "Paste failed — clipboard must contain valid save JSON."
