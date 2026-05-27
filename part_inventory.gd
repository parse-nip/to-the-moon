extends RefCounted
class_name PartInventory

signal changed
signal slot_selected(slot_index: int)

const MAX_SLOTS := 12

var _slots: Array = []
var selected_slot: int = -1


func _init() -> void:
	_slots.resize(MAX_SLOTS)
	for i in MAX_SLOTS:
		_slots[i] = ""


func add_item(item_id: String, count: int = 1) -> void:
	if item_id.is_empty() or count <= 0:
		return

	var existing := find_slot(item_id)
	if existing >= 0:
		_slots[existing] = item_id
		changed.emit()
		return

	for i in MAX_SLOTS:
		if str(_slots[i]).is_empty():
			_slots[i] = item_id
			changed.emit()
			return

	print("Inventory full — place or discard something first.")


func remove_from_slot(slot_index: int, count: int = 1) -> String:
	if slot_index < 0 or slot_index >= MAX_SLOTS or count <= 0:
		return ""
	var item_id := str(_slots[slot_index])
	if item_id.is_empty():
		return ""
	_slots[slot_index] = ""
	if selected_slot == slot_index:
		selected_slot = -1
	changed.emit()
	return item_id


func get_slot_item(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return ""
	return str(_slots[slot_index])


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
		if not str(_slots[i]).is_empty():
			n += 1
	return n


func slot_label(slot_index: int) -> String:
	var item_id := get_slot_item(slot_index)
	if item_id.is_empty():
		return ""
	var item := PartCatalog.get_item(item_id)
	var name := str(item.get("name", item_id))
	return name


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
