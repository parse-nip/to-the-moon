extends BuildPart
class_name LeverTriggerPart

const HANDLE_OFF_DEG := -42.0
const HANDLE_ON_DEG := 42.0
const ANIM_SPEED_DEG := 320.0
const CLICK_RADIUS := 36.0

@onready var handle_pivot: Node2D = $HandlePivot
@onready var handle_collider: CollisionShape2D = $HandlePivot/HandleCollider
@onready var handle_area: Area2D = $HandlePivot/HandleArea
@onready var signal_out: Node2D = $SignalOut

var _is_on := false
var _handle_angle_deg := HANDLE_OFF_DEG
var _target_angle_deg := HANDLE_OFF_DEG


func _ready() -> void:
	add_to_group("lever_triggers")
	process_priority = 0
	super._ready()
	_disable_handle_physics()
	_reset_handle()


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.DOWN


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return [Vector2.DOWN, Vector2.UP]


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.UP


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func enter_construction(owner_machine: Node2D) -> void:
	super.enter_construction(owner_machine)
	_disable_handle_physics()


func enter_live() -> void:
	super.enter_live()
	_reset_handle()
	_disable_handle_physics()
	sleeping = false


func is_switch_on() -> bool:
	return _is_on


func is_signal_active() -> bool:
	return is_switch_on()


func has_signal_port_out() -> bool:
	return true


func get_signal_port_out_world() -> Vector2:
	return signal_out.global_position if signal_out != null else global_position


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if integrate_as_edge_mount(state):
		return


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_animate_handle(delta)


func try_click_at(world_pos: Vector2) -> bool:
	if not allows_player_interaction():
		return false
	if world_pos.distance_to(global_position) > CLICK_RADIUS:
		return false
	_toggle_switch()
	return true


func _disable_handle_physics() -> void:
	if handle_collider != null:
		handle_collider.disabled = true
	if handle_area != null:
		handle_area.monitoring = false
		handle_area.monitorable = false
	contact_monitor = false


func _toggle_switch() -> void:
	_set_switch(not _is_on)


func _reset_handle() -> void:
	_is_on = false
	_target_angle_deg = HANDLE_OFF_DEG
	_handle_angle_deg = HANDLE_OFF_DEG
	_apply_handle_angle()


func _animate_handle(delta: float) -> void:
	var step := ANIM_SPEED_DEG * delta
	if absf(_handle_angle_deg - _target_angle_deg) <= step:
		_handle_angle_deg = _target_angle_deg
	else:
		_handle_angle_deg += signf(_target_angle_deg - _handle_angle_deg) * step
	_apply_handle_angle()


func _set_switch(on: bool) -> void:
	if _is_on == on:
		return
	_is_on = on
	_target_angle_deg = HANDLE_ON_DEG if on else HANDLE_OFF_DEG
	_notify_machine(on)


func _notify_machine(on: bool) -> void:
	var owner := machine as Machine
	if owner == null or not is_instance_valid(owner):
		return
	if on:
		owner.trigger_signal_from(self)
	else:
		owner.release_signal_from(self)
	if owner.state == Machine.State.LIVE:
		owner.sync_propulsion_from_levers()


func _apply_handle_angle() -> void:
	if handle_pivot != null:
		handle_pivot.rotation_degrees = _handle_angle_deg
