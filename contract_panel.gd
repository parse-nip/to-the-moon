extends Control
class_name ContractPanel

@onready var _title: Label = $VBox/Title
@onready var _body: Label = $VBox/Body
@onready var _progress: Label = $VBox/Progress

var _contracts: Contracts
var _budget: BuildBudget
var _wallet: Wallet


func setup(contracts: Contracts, budget: BuildBudget, wallet: Wallet) -> void:
	_contracts = contracts
	_budget = budget
	_wallet = wallet
	if _contracts != null:
		_contracts.contract_progress.connect(_on_contract_progress)
		_contracts.contract_completed.connect(_on_contract_completed)
		_contracts.active_contract_changed.connect(_on_active_changed)
	_refresh_static()


func _refresh_static() -> void:
	if _contracts == null:
		return
	var accepted := _contracts.get_accepted_contract()
	if accepted.is_empty():
		_title.text = "Contract: none active"
		_body.text = "Open Mail on the PC [F] to accept a job."
		_progress.text = "Spend tracked when a contract is accepted."
		return
	var diff := ""
	if _contracts != null:
		diff = _contracts.difficulty_label(accepted)
	var diff_txt := (" [" + diff + "]") if not diff.is_empty() else ""
	_title.text = (
		"Contract (Tier "
		+ str(int(accepted.get("tier", 0)))
		+ diff_txt
		+ "): "
		+ str(accepted.get("title", ""))
	)
	_body.text = str(accepted.get("description", ""))
	if accepted.has("from"):
		_body.text = "From: " + str(accepted.get("from", "")) + "\n\n" + _body.text
	if _contracts != null:
		_body.text += "\n\n" + _contracts.career_summary() + "."
	_progress.text = (
		"Spend: $0 / $"
		+ str(int(accepted.get("max_spend", 0)))
		+ " · Alt: 0 m"
	)


func _on_active_changed(_contract_id: String) -> void:
	_refresh_static()


func _on_contract_progress(_cid: String, progress: Dictionary) -> void:
	if _contracts == null or _contracts.get_accepted_id().is_empty():
		return
	var spend: float = float(progress.get("spend", 0.0))
	var max_spend: float = float(progress.get("max_spend", 0.0))
	var alt: float = float(progress.get("altitude_m", 0.0))
	var goal: float = float(progress.get("goal_m", 0.0))
	var spend_ok: bool = progress.get("spend_ok", true)
	var spend_txt := "$" + str(snapped(spend, 0.1)) + " / $" + str(int(max_spend))
	if not spend_ok:
		spend_txt += " (over budget!)"
	var alt_txt := str(int(floor(alt))) + " m / " + str(int(goal)) + " m"
	var career := str(progress.get("career", ""))
	_progress.text = "Spend: " + spend_txt + " · Alt: " + alt_txt
	if not career.is_empty():
		_progress.text += " · " + career


func _on_contract_completed(_cid: String, reward: float) -> void:
	if _wallet != null:
		_wallet.dollars += reward
		_wallet.cash_changed.emit(_wallet.dollars)
	_progress.text = "Contract complete! +$" + str(int(reward))
	_refresh_static()
