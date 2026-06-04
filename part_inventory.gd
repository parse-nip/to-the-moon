extends RefCounted
class_name PartInventory

signal changed
signal slot_selected(slot_index: int)

const MAX_SLOTS := 12

var _slots: Array = []
var _counts: Array = []
var selected_slot: int = -1


func _init() -> void:
	_slots.resize(MAX_SLOTS)
	_counts.resize(MAX_SLOTS)
	for i in MAX_SLOTS:
		_slots[i] = ""
		_counts[i] = 0


func add_item(item_id: String, count: int = 1) -> void:
	if item_id.is_empty() or count <= 0:
		return

	var existing := find_slot(item_id)
	if existing >= 0:
		_counts[existing] = int(_counts[existing]) + count
		changed.emit()
		return

	for i in MAX_SLOTS:
		if str(_slots[i]).is_empty():
			_slots[i] = item_id
			_counts[i] = count
			changed.emit()
			return

	print("Inventory full — place or discard something first.")


func remove_from_slot(slot_index: int, count: int = 1) -> String:
	if slot_index < 0 or slot_index >= MAX_SLOTS or count <= 0:
		return ""
	var item_id := str(_slots[slot_index])
	if item_id.is_empty():
		return ""

	var remaining := int(_counts[slot_index]) - count
	if remaining <= 0:
		_slots[slot_index] = ""
		_counts[slot_index] = 0
		if selected_slot == slot_index:
			selected_slot = -1
	else:
		_counts[slot_index] = remaining
	changed.emit()
	return item_id


func get_slot_item(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return ""
	return str(_slots[slot_index])


func get_slot_count(slot_index: int) -> int:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return 0
	if str(_slots[slot_index]).is_empty():
		return 0
	return int(_counts[slot_index])


func find_slot(item_id: String) -> int:
	for i in MAX_SLOTS:
		if str(_slots[i]) == item_id:
			return i
	return -1


func select_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return
	if str(_slots[slot_index]).is_empty():
		selected_slot = -1
	else:
		selected_slot = slot_index
	slot_selected.emit(selected_slot)


func slot_count() -> int:
	var n := 0
	for i in MAX_SLOTS:
		if get_slot_count(i) > 0:
			n += 1
	return n


func slot_label(slot_index: int) -> String:
	var item_id := get_slot_item(slot_index)
	if item_id.is_empty():
		return ""
	var item := PartCatalog.get_item(item_id)
	var name := str(item.get("name", item_id))
	var count := get_slot_count(slot_index)
	if count > 1:
		return "%s x%d" % [name, count]
	return name


func export_state() -> Dictionary:
	return {
		"slots": _slots.duplicate(),
		"counts": _counts.duplicate(),
		"selected_slot": selected_slot,
	}


func import_state(data: Dictionary) -> void:
	for i in MAX_SLOTS:
		_slots[i] = ""
		_counts[i] = 0
	var slots: Array = data.get("slots", [])
	var counts: Array = data.get("counts", [])
	for i in mini(slots.size(), MAX_SLOTS):
		_slots[i] = str(slots[i])
	for i in mini(counts.size(), MAX_SLOTS):
		_counts[i] = int(counts[i])
	selected_slot = int(data.get("selected_slot", -1))
	changed.emit()


func hotkey_for_slot(slot_index: int) -> String:
	match slot_index:
		0: return "1"
		1: return "2"
		2: return "3"
		3: return "4"
		4: return "5"
		5: return "6"
		6: return "7"
		7: return "8"
		8: return "9"
		9: return "Q"
		10: return "-"
		_: return ""
	return ""
