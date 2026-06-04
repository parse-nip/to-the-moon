extends Node
class_name BuildBudget

signal spend_changed(total: float)

var session_spend: float = 0.0
var _machine_spend: Dictionary = {}


func reset_session() -> void:
	session_spend = 0.0
	_machine_spend.clear()
	spend_changed.emit(session_spend)


func record_purchase(amount: float, machine: Machine = null) -> void:
	if amount <= 0.0:
		return
	session_spend += amount
	if machine != null and is_instance_valid(machine):
		var mid := machine.get_instance_id()
		_machine_spend[mid] = float(_machine_spend.get(mid, 0.0)) + amount
	spend_changed.emit(session_spend)


func machine_spend(machine: Machine) -> float:
	if machine == null or not is_instance_valid(machine):
		return 0.0
	return float(_machine_spend.get(machine.get_instance_id(), 0.0))


func format_dollars(amount: float) -> String:
	return "$" + str(snapped(amount, 0.1))


func export_state() -> Dictionary:
	return {"session_spend": session_spend}


func import_state(data: Dictionary) -> void:
	session_spend = float(data.get("session_spend", 0.0))
	_machine_spend.clear()
	spend_changed.emit(session_spend)
