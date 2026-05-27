extends Node
class_name Contracts

signal contract_completed(contract_id: String, reward: float)
signal contract_progress(contract_id: String, progress: Dictionary)
signal contract_accepted(contract_id: String)
signal contract_declined(contract_id: String)
signal active_contract_changed(contract_id: String)

const CONTRACTS: Array = [
	{
		"id": "reach_5km_under_50",
		"title": "Frugal Flyer",
		"from": "Launch Ops <ops@aero.gov>",
		"subject": "RE: 5 km bid — keep it under $50",
		"description": "Reach 5 km altitude spending under $50 on parts & fuel.",
		"goal_meters": 5000.0,
		"max_spend": 50.0,
		"reward": 75.0,
	},
	{
		"id": "reach_2km_under_30",
		"title": "Budget Hop",
		"from": "Plainfield RC Club <club@plainfield.local>",
		"subject": "Small grant — 2 km on the cheap",
		"description": "Reach 2 km altitude with total build spend under $30.",
		"goal_meters": 2000.0,
		"max_spend": 30.0,
		"reward": 40.0,
	},
	{
		"id": "reach_1km_under_15",
		"title": "Pocket Change Challenge",
		"from": "Neighborhood Bets <bets@mail.local>",
		"subject": "Bet you can't break 1 km for $15",
		"description": "Reach 1 km altitude spending no more than $15 total.",
		"goal_meters": 1000.0,
		"max_spend": 15.0,
		"reward": 25.0,
	},
]

var _completed: Dictionary = {}
var _declined: Dictionary = {}
var _accepted_id := ""
var _active_machine: Machine = null
var _active_machine_spend_snapshot: float = 0.0


func is_completed(contract_id: String) -> bool:
	return _completed.has(contract_id)


func is_declined(contract_id: String) -> bool:
	return _declined.has(contract_id)


func get_accepted_id() -> String:
	return _accepted_id


func get_accepted_contract() -> Dictionary:
	if _accepted_id.is_empty():
		return {}
	return get_contract(_accepted_id)


func get_contract(contract_id: String) -> Dictionary:
	for contract in CONTRACTS:
		if contract.get("id", "") == contract_id:
			return contract
	return {}


func inbox_contracts() -> Array:
	var out: Array = []
	for contract in CONTRACTS:
		var cid: String = contract.get("id", "")
		if cid.is_empty() or is_completed(cid) or is_declined(cid):
			continue
		out.append(contract)
	return out


func all_contracts() -> Array:
	return CONTRACTS


func accept_contract(contract_id: String) -> bool:
	var contract := get_contract(contract_id)
	if contract.is_empty() or is_completed(contract_id) or is_declined(contract_id):
		return false
	_accepted_id = contract_id
	contract_accepted.emit(contract_id)
	active_contract_changed.emit(contract_id)
	return true


func decline_contract(contract_id: String) -> bool:
	var contract := get_contract(contract_id)
	if contract.is_empty() or is_completed(contract_id):
		return false
	if _accepted_id == contract_id:
		_accepted_id = ""
		active_contract_changed.emit("")
	_declined[contract_id] = true
	contract_declined.emit(contract_id)
	return true


func clear_active_contract() -> void:
	_accepted_id = ""
	active_contract_changed.emit("")


func bind_machine(machine: Machine) -> void:
	_active_machine = machine
	if machine != null and is_instance_valid(machine):
		var budget := _budget()
		if budget != null:
			_active_machine_spend_snapshot = budget.machine_spend(machine)


func clear_machine() -> void:
	_active_machine = null
	_active_machine_spend_snapshot = 0.0


func evaluate_altitude(altitude_m: float, machine: Machine = null) -> void:
	if _accepted_id.is_empty():
		return

	var contract := get_contract(_accepted_id)
	if contract.is_empty() or is_completed(_accepted_id):
		return

	var budget := _budget()
	if budget == null:
		return

	var spend := budget.session_spend
	if machine != null and is_instance_valid(machine):
		spend = budget.machine_spend(machine)

	var goal_m: float = float(contract.get("goal_meters", 0.0))
	var max_spend: float = float(contract.get("max_spend", INF))
	var progress := {
		"altitude_m": altitude_m,
		"goal_m": goal_m,
		"spend": spend,
		"max_spend": max_spend,
		"altitude_ok": altitude_m >= goal_m,
		"spend_ok": spend <= max_spend,
	}
	contract_progress.emit(_accepted_id, progress)

	if altitude_m >= goal_m and spend <= max_spend:
		_complete_contract(contract)


func _complete_contract(contract: Dictionary) -> void:
	var cid: String = contract.get("id", "")
	if cid.is_empty() or is_completed(cid):
		return
	_completed[cid] = true
	if _accepted_id == cid:
		_accepted_id = ""
		active_contract_changed.emit("")
	var reward: float = float(contract.get("reward", 0.0))
	contract_completed.emit(cid, reward)


func _budget() -> BuildBudget:
	var tree := get_tree()
	if tree == null:
		return null
	var node := tree.get_first_node_in_group("build_budget")
	return node as BuildBudget
