extends CanvasLayer
class_name InventoryHud

var _inventory: PartInventory
var _slot_labels: Array[Label] = []


func setup(inventory: PartInventory) -> void:
	_inventory = inventory
	layer = 12
	_build_ui()
	if _inventory != null:
		_inventory.changed.connect(_refresh)
		_inventory.slot_selected.connect(func(_i): _refresh())
	_refresh()


func _build_ui() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -52
	bar.offset_bottom = -8
	bar.offset_left = 80
	bar.offset_right = -80
	add_child(bar)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	bar.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	margin.add_child(row)

	_slot_labels.clear()
	for i in PartInventory.MAX_SLOTS:
		var slot := Label.new()
		slot.custom_minimum_size = Vector2(72, 36)
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_theme_font_size_override("font_size", 11)
		row.add_child(slot)
		_slot_labels.append(slot)


func _refresh() -> void:
	if _inventory == null:
		return
	for i in _slot_labels.size():
		var lbl := _slot_labels[i]
		var item_id := _inventory.get_slot_item(i)
		var key := _inventory.hotkey_for_slot(i)
		if item_id.is_empty():
			lbl.text = "[%s]" % key if not key.is_empty() else ""
			lbl.modulate = Color(0.55, 0.55, 0.55, 0.65)
		else:
			var short_name := _inventory.slot_label(i)
			if short_name.length() > 12:
				short_name = short_name.substr(0, 11) + "…"
			lbl.text = "[%s]\n%s" % [key, short_name]
			if i == _inventory.selected_slot:
				lbl.modulate = Color(0.55, 1.0, 0.7, 1.0)
			else:
				lbl.modulate = Color(1.0, 1.0, 1.0, 0.92)
