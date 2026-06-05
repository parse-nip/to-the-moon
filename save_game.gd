extends RefCounted
class_name SaveGame

const SAVE_DIR := "user://saves/"
const LEGACY_SAVE_PATH := "user://savegame.json"
const SLOT_COUNT := 5
const VERSION := 1
const SHARE_FORMAT := "to-the-moon-save"
const SHARE_FORMAT_VERSION := 1

static var _legacy_migrated := false


static func _ensure_save_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


static func _migrate_legacy_once() -> void:
	if _legacy_migrated:
		return
	_legacy_migrated = true
	if not FileAccess.file_exists(LEGACY_SAVE_PATH):
		return
	if has_slot(1):
		return
	var legacy: FileAccess = FileAccess.open(LEGACY_SAVE_PATH, FileAccess.READ)
	if legacy == null:
		return
	var text: String = legacy.get_as_text()
	legacy = null
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	_ensure_save_dir()
	var dest: FileAccess = FileAccess.open(_slot_path(1), FileAccess.WRITE)
	if dest == null:
		return
	dest.store_string(text)
	DirAccess.remove_absolute(LEGACY_SAVE_PATH)


static func _slot_path(slot: int) -> String:
	return "%sslot_%d.json" % [SAVE_DIR, slot]


static func _valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOT_COUNT


static func has_slot(slot: int) -> bool:
	if not _valid_slot(slot):
		return false
	_migrate_legacy_once()
	return FileAccess.file_exists(_slot_path(slot))


static func has_any_save() -> bool:
	for slot in range(1, SLOT_COUNT + 1):
		if has_slot(slot):
			return true
	return false


static func get_slot_summary(slot: int) -> Dictionary:
	var empty: Dictionary = {
		"slot": slot,
		"has_data": false,
		"saved_at": 0,
		"dollars": 0.0,
		"machine_count": 0,
		"peak_y_milestone": 0.0,
	}
	if not has_slot(slot):
		return empty
	var data: Dictionary = _read_slot_data(slot)
	if data.is_empty():
		return empty
	var wallet: Dictionary = data.get("wallet", {}) as Dictionary
	var machines: Array = data.get("machines", []) as Array
	var meta: Dictionary = data.get("meta", {}) as Dictionary
	empty["has_data"] = true
	empty["saved_at"] = int(meta.get("saved_at", 0))
	empty["dollars"] = float(wallet.get("dollars", 0.0))
	empty["machine_count"] = machines.size()
	empty["peak_y_milestone"] = float(wallet.get("peak_y_milestone", 0.0))
	return empty


static func list_slot_summaries() -> Array:
	var out: Array = []
	for slot in range(1, SLOT_COUNT + 1):
		out.append(get_slot_summary(slot))
	return out


static func save_slot(main: Node2D, slot: int) -> bool:
	if main == null or not _valid_slot(slot):
		return false
	_ensure_save_dir()
	var data: Dictionary = _collect(main)
	var meta: Dictionary = data.get("meta", {}) as Dictionary
	meta["saved_at"] = Time.get_unix_time_from_system()
	meta["slot"] = slot
	data["meta"] = meta
	return _write_dictionary(_slot_path(slot), data)


static func load_slot(main: Node2D, slot: int) -> bool:
	if main == null or not _valid_slot(slot) or not has_slot(slot):
		return false
	var data: Dictionary = _read_slot_data(slot)
	if data.is_empty():
		return false
	return _apply(main, data)


static func delete_slot(slot: int) -> bool:
	if not _valid_slot(slot) or not has_slot(slot):
		return false
	return DirAccess.remove_absolute(_slot_path(slot)) == OK


static func export_slot_to_path(slot: int, path: String) -> bool:
	if not has_slot(slot):
		return false
	var data: Dictionary = _read_slot_data(slot)
	if data.is_empty():
		return false
	var wrapper: Dictionary = _wrap_for_share(data)
	var json: String = JSON.stringify(wrapper, "\t")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Export failed: could not write %s" % path)
		return false
	file.store_string(json)
	return true


static func import_to_slot(path: String, slot: int) -> bool:
	if not _valid_slot(slot):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Dictionary = parse_save_text(file.get_as_text())
	if parsed.is_empty():
		return false
	_ensure_save_dir()
	return _write_dictionary(_slot_path(slot), parsed)


static func export_slot_to_clipboard(slot: int) -> bool:
	if not has_slot(slot):
		return false
	var data: Dictionary = _read_slot_data(slot)
	if data.is_empty():
		return false
	var wrapper: Dictionary = _wrap_for_share(data)
	DisplayServer.clipboard_set(JSON.stringify(wrapper, "\t"))
	return true


static func import_to_slot_from_clipboard(slot: int) -> bool:
	return import_to_slot_from_text(DisplayServer.clipboard_get(), slot)


static func import_to_slot_from_text(text: String, slot: int) -> bool:
	if not _valid_slot(slot):
		return false
	var parsed: Dictionary = parse_save_text(text)
	if parsed.is_empty():
		return false
	_ensure_save_dir()
	return _write_dictionary(_slot_path(slot), parsed)


static func parse_save_text(text: String) -> Dictionary:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(trimmed)
	if not parsed is Dictionary:
		return {}
	var root: Dictionary = parsed
	if str(root.get("format", "")) == SHARE_FORMAT:
		var inner: Variant = root.get("data", {})
		if inner is Dictionary:
			return _validate_game_data(inner as Dictionary)
	return _validate_game_data(root)


static func _wrap_for_share(data: Dictionary) -> Dictionary:
	return {
		"format": SHARE_FORMAT,
		"format_version": SHARE_FORMAT_VERSION,
		"exported_at": Time.get_unix_time_from_system(),
		"data": data,
	}


static func _validate_game_data(data: Dictionary) -> Dictionary:
	if int(data.get("version", 0)) != VERSION:
		push_error("Unsupported save version.")
		return {}
	if not data.has("player") or not data.has("wallet"):
		push_error("Save file is missing required data.")
		return {}
	return data


static func _read_slot_data(slot: int) -> Dictionary:
	var file: FileAccess = FileAccess.open(_slot_path(slot), FileAccess.READ)
	if file == null:
		return {}
	return parse_save_text(file.get_as_text())


static func _write_dictionary(path: String, data: Dictionary) -> bool:
	var json: String = JSON.stringify(data, "\t")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Save failed: could not write %s" % path)
		return false
	file.store_string(json)
	return true


static func _collect(main: Node2D) -> Dictionary:
	var player: Node2D = main.get_node_or_null("Player") as Node2D
	var wallet: Wallet = main.get_node_or_null("Player/Wallet") as Wallet

	var data: Dictionary = {
		"version": VERSION,
		"meta": {},
		"player": {"x": 0.0, "y": 0.0},
		"wallet": {"dollars": 0.0, "peak_y_milestone": 0.0},
		"inventory": {},
		"contracts": {},
		"budget": {},
		"machines": [],
	}

	if player != null:
		data["player"] = {
			"x": player.global_position.x,
			"y": player.global_position.y,
		}
	if wallet != null:
		data["wallet"] = {
			"dollars": wallet.dollars,
			"peak_y_milestone": wallet.peak_y_milestone,
		}

	if main.has_method("_get_part_inventory"):
		var inv: PartInventory = main.call("_get_part_inventory")
		if inv != null:
			data["inventory"] = inv.export_state()

	if main.has_method("_get_contracts"):
		var contracts: Contracts = main.call("_get_contracts")
		if contracts != null:
			data["contracts"] = contracts.export_state()

	if main.has_method("_get_build_budget"):
		var budget: BuildBudget = main.call("_get_build_budget")
		if budget != null:
			data["budget"] = budget.export_state()

	for node in main.get_tree().get_nodes_in_group("machines"):
		var machine: Machine = node as Machine
		if machine == null:
			continue
		var blueprint: Dictionary = machine.export_blueprint_dict()
		if blueprint.is_empty() or not blueprint.has("parts"):
			continue
		var origin: Vector2 = machine.get_blueprint_origin()
		data["machines"].append({
			"state": int(machine.state),
			"origin": [origin.x, origin.y],
			"blueprint": blueprint,
		})

	return data


static func _apply(main: Node2D, data: Dictionary) -> bool:
	var validated: Dictionary = _validate_game_data(data)
	if validated.is_empty():
		return false
	if not main.has_method("_restore_save_game"):
		return false
	return bool(main.call("_restore_save_game", validated))
