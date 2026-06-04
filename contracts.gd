extends Node
class_name Contracts

signal contract_completed(contract_id: String, reward: float)
signal contract_progress(contract_id: String, progress: Dictionary)
signal contract_accepted(contract_id: String)
signal contract_declined(contract_id: String)
signal active_contract_changed(contract_id: String)

const PLAYER_EMAIL := "pilot@workshop.local"

## Career ladder — easy intro first; Mara Chen shoestring flight comes later.
const CONTRACTS: Array = [
	{
		"id": "reach_150m_under_50",
		"tier": 1,
		"difficulty": "easy",
		"date": "Today, 9:02 AM",
		"title": "Workshop Shakedown",
		"from": "Workshop Admin <admin@workshop.local>",
		"subject": "Welcome — your first paid hop (easy mode)",
		"description": "Reach 150 m altitude with total build spend under $50.",
		"body": (
			"Hi pilot,\n\n"
			+ "Workshop admin here. Your bay is live and the shop tab is unlocked — "
			+ "time for a gentle shakedown before we forward you real job offers.\n\n"
			+ "Climb to 150 m AGL on any build you like. Keep parts + fuel under $50 "
			+ "(plenty of room for planks, fuel, and mistakes).\n\n"
			+ "Tag the altitude and we'll drop $20 into your wallet.\n\n"
			+ "— Workshop Admin"
		),
		"goal_meters": 150.0,
		"max_spend": 50.0,
		"reward": 20.0,
	},
	{
		"id": "reach_400m_under_55",
		"tier": 2,
		"difficulty": "easy",
		"date": "Today, 11:30 AM",
		"title": "Tall Grass Test",
		"from": "Dee Okonkwo <dee@plainfield-hangar.mail>",
		"subject": "Nice hop — try 400 m before lunch?",
		"description": "Reach 400 m altitude with total build spend under $55.",
		"body": (
			"Howdy,\n\n"
			+ "Dee at the Plainfield hangar. Saw your shakedown log — clean enough "
			+ "that I'll slip you a follow-up gig.\n\n"
			+ "Punch 400 m on a $55 budget. Still friendly — just prove you can "
			+ "climb past the tree line without blowing the bank.\n\n"
			+ "$25 waiting when you land it.\n\n"
			+ "Cheers,\n"
			+ "Dee Okonkwo"
		),
		"goal_meters": 400.0,
		"max_spend": 55.0,
		"reward": 25.0,
	},
	{
		"id": "reach_800m_under_60",
		"tier": 3,
		"difficulty": "easy",
		"date": "Mon, 9:30 AM",
		"title": "Club Intro Hop",
		"from": "Plainfield RC Club <club@plainfield.local>",
		"subject": "Guest pass — 800 m club hop",
		"description": "Reach 800 m altitude with total build spend under $60.",
		"body": (
			"Hello pilot,\n\n"
			+ "Plainfield RC Club membership desk. Dee vouched for you, "
			+ "so here's a proper intro hop: 800 m on a $60 cap.\n\n"
			+ "Nothing fancy — stable climb, safe descent, send the log.\n\n"
			+ "$35 honorarium on completion.\n\n"
			+ "Blue skies,\n"
			+ "Plainfield RC Club"
		),
		"goal_meters": 800.0,
		"max_spend": 60.0,
		"reward": 35.0,
	},
	{
		"id": "reach_500m_under_10",
		"tier": 4,
		"difficulty": "hard",
		"date": "Tue, 8:14 AM",
		"title": "Flight School — Shoestring Check",
		"from": "Mara Chen <mara@flightschool.local>",
		"subject": "Mandatory orientation — 500 m on $10 (HARD)",
		"description": "Reach 500 m altitude. Total build spend must stay under $10.",
		"body": (
			"Hey,\n\n"
			+ "Mara Chen, Flight School. You've got some flights under your belt now — "
			+ "good. This is the orientation everyone talks about.\n\n"
			+ "Hit 500 m AGL and keep your *entire* parts + fuel bill under ten dollars. "
			+ "Yes, ten. It's meant to hurt.\n\n"
			+ "Clear it for a $30 stipend. This one separates tourists from pilots.\n\n"
			+ "Fly weird, fly cheap,\n"
			+ "Mara Chen"
		),
		"goal_meters": 500.0,
		"max_spend": 10.0,
		"reward": 30.0,
	},
	{
		"id": "reach_3km_under_70",
		"tier": 5,
		"difficulty": "medium",
		"date": "Tue, 11:05 AM",
		"title": "Club Rating Flight",
		"from": "Plainfield RC Club <ratings@plainfield.local>",
		"subject": "Rating board slot — 3 km on $70 materials",
		"description": "Reach 3 km altitude with total build spend under $70.",
		"body": (
			"Pilot,\n\n"
			+ "Ratings committee checking in. Your intro hop looked tidy, so here's the "
			+ "standard club rating: 3 km AGL, materials + fuel under $70.\n\n"
			+ "We've got picnic tables full of kids with binoculars — try not to lawn-dart "
			+ "in front of them.\n\n"
			+ "Clear it for a $65 payout and we'll float your name to regional ops.\n\n"
			+ "— Ratings Board\n"
			+ "Plainfield RC Club"
		),
		"goal_meters": 3000.0,
		"max_spend": 70.0,
		"reward": 65.0,
	},
	{
		"id": "reach_5km_under_85",
		"tier": 6,
		"difficulty": "medium",
		"date": "Wed, 2:18 PM",
		"title": "Regional Bid — Frugal Stack",
		"from": "Launch Ops <ops@aero.gov>",
		"subject": "RE: 5 km demonstration — frugal stack still eligible",
		"description": "Reach 5 km altitude with total build spend under $85.",
		"body": (
			"Pilot,\n\n"
			+ "Launch Ops procurement reviewing regional builders. We need a 5 km ceiling demo "
			+ "before we issue heavier fuel contracts.\n\n"
			+ "Budget cap: $85 all-in (parts + fuel). Show us you can get altitude without "
			+ "gold-plating every joint.\n\n"
			+ "Successful flights trigger a $90 disbursement to your workshop account.\n\n"
			+ "Regards,\n"
			+ "A. Morales\n"
			+ "Regional Demonstrations — Launch Ops"
		),
		"goal_meters": 5000.0,
		"max_spend": 85.0,
		"reward": 90.0,
	},
	{
		"id": "reach_8km_under_95",
		"tier": 7,
		"difficulty": "hard",
		"date": "Thu, 7:40 AM",
		"title": "Alpine Courier Ceiling Test",
		"from": "Alpine Freight <dispatch@alpine.mail>",
		"subject": "URGENT: 8 km ceiling test — tight materials cap",
		"description": "Reach 8 km altitude with total build spend under $95.",
		"body": (
			"Pilot,\n\n"
			+ "Alpine Freight dispatch. We're routing medical parcels over the ridge line "
			+ "and need proof you can hold 8 km on lean builds.\n\n"
			+ "Cap: $95 materials + fuel. Weather window closes Friday — "
			+ "no extensions, no hand-holding.\n\n"
			+ "Hit the ceiling, snap your altitude log, and we release $115 to your wallet.\n\n"
			+ "Stay icy,\n"
			+ "Dispatch Lead\n"
			+ "Alpine Freight LLC"
		),
		"goal_meters": 8000.0,
		"max_spend": 95.0,
		"reward": 115.0,
	},
	{
		"id": "reach_10km_under_110",
		"tier": 7,
		"difficulty": "hard",
		"date": "Fri, 6:55 AM",
		"title": "Stratosphere Scout",
		"from": "Launch Ops <ops@aero.gov>",
		"subject": "FINAL: 10 km scout flight — prove the frugal stack",
		"description": "Reach 10 km altitude with total build spend under $110.",
		"body": (
			"Pilot,\n\n"
			+ "Final evaluation from Launch Ops. Ten kilometers, $110 cap, no exceptions.\n\n"
			+ "This is the altitude band where cheap builds either graduate or explode trying. "
			+ "We're not looking for pretty — we're looking for repeatable.\n\n"
			+ "Clear it and we stamp your file for stratospheric work ($150 bonus).\n\n"
			+ "Good luck. You'll need it.\n\n"
			+ "A. Morales\n"
			+ "Stratospheric Programs — Launch Ops"
		),
		"goal_meters": 10000.0,
		"max_spend": 110.0,
		"reward": 150.0,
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


func contract_index(contract_id: String) -> int:
	for i in CONTRACTS.size():
		if CONTRACTS[i].get("id", "") == contract_id:
			return i
	return -1


func prerequisite_contract_id(contract_id: String) -> String:
	var idx := contract_index(contract_id)
	if idx <= 0:
		return ""
	return str(CONTRACTS[idx - 1].get("id", ""))


func is_unlocked(contract_id: String) -> bool:
	var prereq := prerequisite_contract_id(contract_id)
	if prereq.is_empty():
		return true
	return is_completed(prereq)


func difficulty_label(contract: Dictionary) -> String:
	match str(contract.get("difficulty", "")):
		"hard":
			return "HARD"
		"easy":
			return "Easy"
		"medium":
			return "Medium"
		_:
			return ""


func requirements_block(contract: Dictionary) -> String:
	return (
		"── CONTRACT TERMS ──\n"
		+ "Altitude target: "
		+ _format_meters(float(contract.get("goal_meters", 0.0)))
		+ "\n"
		+ "Max build spend: $"
		+ str(int(contract.get("max_spend", 0)))
		+ " (parts + fuel)\n"
		+ "Payout on success: $"
		+ str(int(contract.get("reward", 0)))
		+ "\n"
		+ "Difficulty: "
		+ difficulty_label(contract)
	)


func formatted_email(contract: Dictionary, locked: bool = false) -> String:
	var body := str(contract.get("body", contract.get("description", "")))
	var text := body + "\n\n" + requirements_block(contract)
	if locked:
		var prereq := prerequisite_contract_id(str(contract.get("id", "")))
		if not prereq.is_empty():
			var prev := get_contract(prereq)
			text += (
				"\n\n[ Locked — complete \""
				+ str(prev.get("title", prereq))
				+ "\" first. ]"
			)
	return text


func _format_meters(meters: float) -> String:
	if meters >= 1000.0 and int(meters) % 1000 == 0:
		return str(int(meters / 1000.0)) + " km"
	return str(int(meters)) + " m"


func completed_tier_count() -> int:
	var count := 0
	for contract in CONTRACTS:
		if is_completed(str(contract.get("id", ""))):
			count += 1
	return count


func career_summary() -> String:
	return (
		str(completed_tier_count())
		+ " / "
		+ str(CONTRACTS.size())
		+ " contracts cleared"
	)


func current_inbox_offer() -> Dictionary:
	for contract in CONTRACTS:
		var cid: String = contract.get("id", "")
		if cid.is_empty() or is_completed(cid) or is_declined(cid):
			continue
		if cid == _accepted_id:
			continue
		if is_unlocked(cid):
			return contract
	return {}


func inbox_contracts() -> Array:
	var offer := current_inbox_offer()
	if offer.is_empty():
		return []
	return [offer]


func upcoming_contracts() -> Array:
	var out: Array = []
	for contract in CONTRACTS:
		var cid: String = contract.get("id", "")
		if cid.is_empty() or is_completed(cid) or is_declined(cid):
			continue
		if is_unlocked(cid):
			continue
		out.append(contract)
	return out


func all_contracts() -> Array:
	return CONTRACTS


func accept_contract(contract_id: String) -> bool:
	var contract := get_contract(contract_id)
	if contract.is_empty() or is_completed(contract_id) or is_declined(contract_id):
		return false
	if not is_unlocked(contract_id):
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
		"tier": int(contract.get("tier", 0)),
		"difficulty": str(contract.get("difficulty", "")),
		"career": career_summary(),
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


func export_state() -> Dictionary:
	return {
		"completed": _completed.keys(),
		"declined": _declined.keys(),
		"accepted_id": _accepted_id,
	}


func import_state(data: Dictionary) -> void:
	_completed.clear()
	_declined.clear()
	for cid in data.get("completed", []):
		_completed[str(cid)] = true
	for cid in data.get("declined", []):
		_declined[str(cid)] = true
	_accepted_id = str(data.get("accepted_id", ""))
	active_contract_changed.emit(_accepted_id)


func _budget() -> BuildBudget:
	var tree := get_tree()
	if tree == null:
		return null
	var node := tree.get_first_node_in_group("build_budget")
	return node as BuildBudget
