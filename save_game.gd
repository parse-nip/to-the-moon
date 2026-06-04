extends RefCounted
class_name SaveGame

const SAVE_PATH := "user://savegame.json"
const VERSION := 1


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func save(main: Node2D) -> bool:
	if main == null:
		return false
	var data := _collect(main)
	var json := JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Save failed: could not write %s" % SAVE_PATH)
		return false
	file.store_string(json)
	return true


static func load(main: Node2D) -> bool:
	if main == null or not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return false
	return _apply(main, parsed)


static func _collect(main: Node2D) -> Dictionary:
	var player := main.get_node_or_null("Player") as Node2D
	var wallet := main.get_node_or_null("Player/Wallet") as Wallet

	var data := {
		"version": VERSION,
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
		var machine := node as Machine
		if machine == null:
			continue
		var blueprint := machine.export_blueprint_dict()
		if blueprint.is_empty() or not blueprint.has("parts"):
			continue
		var origin := machine.get_blueprint_origin()
		data["machines"].append({
			"state": int(machine.state),
			"origin": [origin.x, origin.y],
			"blueprint": blueprint,
		})

	return data


static func _apply(main: Node2D, data: Dictionary) -> bool:
	if int(data.get("version", 0)) != VERSION:
		push_error("Unsupported save version.")
		return false

	if not main.has_method("_restore_save_game"):
		return false
	return bool(main.call("_restore_save_game", data))
