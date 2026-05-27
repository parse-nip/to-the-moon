extends BuildPart
class_name LeverTriggerPart

const HANDLE_OFF_DEG := -42.0
const HANDLE_ON_DEG := 42.0
const FLICK_RATE_DEG := 260.0
const FLICK_IMPULSE_DEG := 28.0
const FLICK_TRAVEL_RATIO := 0.55

@onready var handle_pivot: Node2D = $HandlePivot
@onready var handle_collider: CollisionShape2D = $HandlePivot/HandleCollider
@onready var handle_area: Area2D = $HandlePivot/HandleArea
@onready var handle_sensor: CollisionShape2D = $HandlePivot/HandleArea/CollisionShape2D
@onready var signal_out: Node2D = $SignalOut

var _is_on := false
var _handle_angle_deg := HANDLE_OFF_DEG


func _ready() -> void:
	add_to_group("lever_triggers")
	process_priority = 0
	super._ready()
	_reset_handle()
	_setup_handle_detection()
	_enable_contact_monitor()


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.DOWN


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return [Vector2.DOWN, Vector2.UP]


## Handle + signal port point away from the mount face (UP = screen-up).
func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.UP


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func enter_construction(owner_machine: Node2D) -> void:
	super.enter_construction(owner_machine)
	_setup_handle_detection()


func enter_live() -> void:
	super.enter_live()
	_reset_handle()
	_setup_handle_detection()
	_enable_contact_monitor()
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
	if not allows_player_interaction():
		return

	var player := _find_player_on_handle()
	if _is_on:
		if player != null:
			_push_handle(_handle_push_sign(player), delta)
			if _handle_reached_off():
				_set_switch(false)
		else:
			_handle_angle_deg = HANDLE_ON_DEG
			_apply_handle_angle()
	elif player != null:
		_push_handle(_handle_push_sign(player), delta)
		if _handle_flicked_far_enough():
			_set_switch(true)


func _reset_handle() -> void:
	_is_on = false
	_handle_angle_deg = HANDLE_OFF_DEG
	_apply_handle_angle()


func _setup_handle_detection() -> void:
	if handle_area == null:
		return
	handle_area.collision_layer = LAYER_BUILD
	handle_area.collision_mask = LAYER_PLAYER
	handle_area.monitoring = allows_player_interaction()
	handle_area.monitorable = false
	if not handle_area.body_entered.is_connected(_on_handle_body_entered):
		handle_area.body_entered.connect(_on_handle_body_entered)


func _enable_contact_monitor() -> void:
	contact_monitor = true
	max_contacts_reported = 12
	if not body_shape_entered.is_connected(_on_body_shape_entered):
		body_shape_entered.connect(_on_body_shape_entered)


func _find_player_on_handle() -> Node:
	if handle_area != null:
		for body in handle_area.get_overlapping_bodies():
			if body != null and body.is_in_group("player"):
				return body
	return _query_player_with_sensor()


func _query_player_with_sensor() -> Node:
	if handle_sensor == null or handle_sensor.shape == null:
		return null

	var space := get_world_2d().direct_space_state
	if space == null:
		return null

	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = handle_sensor.shape
	params.transform = handle_sensor.global_transform
	params.collision_mask = LAYER_PLAYER
	params.collide_with_bodies = true
	params.collide_with_areas = false
	params.exclude = [get_rid()]

	for hit in space.intersect_shape(params, 8):
		var collider: Object = hit.get("collider")
		if collider != null and collider is Node and (collider as Node).is_in_group("player"):
			return collider as Node
	return null


func _push_handle(sign: float, delta: float) -> void:
	_handle_angle_deg += sign * FLICK_RATE_DEG * delta
	_handle_angle_deg = clampf(_handle_angle_deg, HANDLE_OFF_DEG, HANDLE_ON_DEG)
	_apply_handle_angle()


func _push_handle_impulse(sign: float) -> void:
	if _is_on:
		return
	_handle_angle_deg += sign * FLICK_IMPULSE_DEG
	_handle_angle_deg = clampf(_handle_angle_deg, HANDLE_OFF_DEG, HANDLE_ON_DEG)
	_apply_handle_angle()
	if _handle_flicked_far_enough():
		_set_switch(true)


func _handle_push_sign(player: Node) -> float:
	var toward := HANDLE_ON_DEG if not _is_on else HANDLE_OFF_DEG
	if is_zero_approx(_handle_angle_deg - toward):
		return _flick_sign_for(player)
	return signf(toward - _handle_angle_deg)


func _flick_sign_for(player: Node) -> float:
	if player is RigidBody2D:
		var body := player as RigidBody2D
		if absf(body.linear_velocity.x) > 8.0:
			return signf(body.linear_velocity.x)
	return -1.0 if player.global_position.x < global_position.x else 1.0


func _handle_travel_deg() -> float:
	return absf(HANDLE_ON_DEG - HANDLE_OFF_DEG)


func _handle_flicked_far_enough() -> bool:
	return absf(_handle_angle_deg - HANDLE_OFF_DEG) >= _handle_travel_deg() * FLICK_TRAVEL_RATIO


func _handle_reached_off() -> bool:
	return absf(_handle_angle_deg - HANDLE_ON_DEG) >= _handle_travel_deg() * FLICK_TRAVEL_RATIO


func _set_switch(on: bool) -> void:
	if _is_on == on:
		return
	_is_on = on
	_handle_angle_deg = HANDLE_ON_DEG if on else HANDLE_OFF_DEG
	_apply_handle_angle()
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


func _shape_owner_is(local_shape_index: int, shape_node: CollisionShape2D) -> bool:
	if shape_node == null or not is_instance_valid(shape_node):
		return false
	var owner_id := shape_find_owner(local_shape_index)
	return owner_id >= 0 and shape_owner_get_owner(owner_id) == shape_node


func _on_body_shape_entered(
	_body_rid: RID,
	body: Node,
	_body_shape_index: int,
	local_shape_index: int
) -> void:
	if body.is_in_group("player") and allows_player_interaction():
		if _shape_owner_is(local_shape_index, handle_collider):
			_push_handle_impulse(_handle_push_sign(body))


func _on_handle_body_entered(body: Node) -> void:
	if body.is_in_group("player") and allows_player_interaction():
		_push_handle_impulse(_handle_push_sign(body) * 0.65)
