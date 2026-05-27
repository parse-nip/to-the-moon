extends "res://power_consumer.gd"
class_name PropellerPart

@export var thrust_force := 2300.0

@onready var blade: ColorRect = $Blade
@onready var signal_in: Node2D = $SignalIn
@onready var thrust_arrow: CanvasItem = $ThrustArrow

var _signal_active := false


func has_signal_port_in() -> bool:
	return true


func get_signal_port_in_world() -> Vector2:
	return signal_in.global_position if signal_in != null else global_position


func set_signal_active(active: bool) -> void:
	_signal_active = active and mode == PartMode.LIVE


func is_signal_active() -> bool:
	return _signal_active and mode == PartMode.LIVE


func enter_construction(owner_machine: Node2D) -> void:
	_signal_active = false
	super.enter_construction(owner_machine)
	_sync_thrust_arrow()


func enter_live() -> void:
	_signal_active = false
	super.enter_live()
	_sync_thrust_arrow()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var thrusting := _is_thrusting()
	if blade != null and thrusting:
		blade.rotation += 18.0 * delta
	_sync_thrust_arrow()


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if integrate_as_edge_mount(state):
		return
	if not _is_thrusting():
		return
	state.apply_central_force(-state.transform.y * thrust_force)


func _is_thrusting() -> bool:
	return mode == PartMode.LIVE and is_powered() and is_signal_active()


func _sync_thrust_arrow() -> void:
	if thrust_arrow != null:
		thrust_arrow.visible = mode != PartMode.LIVE
