extends BuildPart
class_name PropulsionPart

## Thrust at default engine size (36×28 collision).
const BASE_ENGINE_AREA := 36.0 * 28.0
const BASE_THRUST_FORCE := 6400.0
const THRUST_PER_AREA := BASE_THRUST_FORCE / BASE_ENGINE_AREA
## Lift the whole machine, not just the nozzle body's share of weight.
const LIFT_MARGIN := 1.55
## Mounted nozzle follows the frame — planks collide with ground, not the nozzle tip.
const MASK_MOUNTED_LIVE := LAYER_BUILD | LAYER_PLAYER
const GROUND_SKIN := 2.0
const NOZZLE_TIP_LOCAL := Vector2(0.0, 22.0)

@onready var flame: ColorRect = $Nozzle/Flame
@onready var signal_in: Node2D = $SignalIn
@onready var pipe_in: Node2D = $PipeIn

var _thrust_active := false
var _freeflight_exceptions: Array[BuildPart] = []
var fuel_liters: float = 0.0
var _fuel_waste_logged := false


func _ready() -> void:
	add_to_group("propulsion_engines")
	process_priority = 100
	super._ready()


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.UP


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.DOWN


func prefers_weld_pin() -> bool:
	return true


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func has_signal_port_in() -> bool:
	return true


func get_signal_port_in_world() -> Vector2:
	if signal_in != null:
		return signal_in.global_position
	return global_position


func has_pipe_port_in() -> bool:
	return true


func get_pipe_port_in_world() -> Vector2:
	if pipe_in != null:
		return pipe_in.global_position
	return global_position


func enter_construction(owner_machine: Node2D) -> void:
	_thrust_active = false
	super.enter_construction(owner_machine)
	_sync_mounted_physics()


func enter_live() -> void:
	super.enter_live()
	_thrust_active = false
	_sync_mounted_physics()
	if is_edge_mounted():
		can_sleep = false


func refresh_mount_cache() -> void:
	super.refresh_mount_cache()
	_sync_mounted_physics()


func clear_edge_mount() -> void:
	super.clear_edge_mount()
	_sync_mounted_physics()


func set_thrust_active(active: bool) -> void:
	if active == _thrust_active:
		return
	_thrust_active = active
	if mode == PartMode.LIVE:
		_sync_mounted_physics()
		_update_freeflight_collision_exceptions()
		if is_edge_mounted() or active:
			can_sleep = false
			sleeping = false
		else:
			can_sleep = true


func is_ready_to_thrust() -> bool:
	if mode != PartMode.LIVE:
		return false
	return _has_usable_fuel()


func _has_usable_fuel() -> bool:
	if fuel_liters > 0.05:
		return true
	var owner := machine as Machine
	if owner != null and owner.engine_has_piped_fuel(self):
		return true
	return false


func fuel_capacity() -> float:
	return maxf(8.0, _engine_area() * PartCatalog.FUEL_TANK_LITERS_PER_AREA)


func fill_fuel(liters: float) -> float:
	if liters <= 0.0:
		return 0.0
	var room := fuel_capacity() - fuel_liters
	var added := minf(liters, room)
	fuel_liters += added
	return added


func fuel_ratio() -> float:
	var cap := fuel_capacity()
	if cap <= 0.0:
		return 0.0
	return clampf(fuel_liters / cap, 0.0, 1.0)


func _connection_leaks_fuel() -> bool:
	if not is_edge_mounted():
		return true
	var owner := machine as Machine
	if owner == null:
		return true
	var info := owner.get_partner_connection(self)
	if info.is_empty():
		return true
	var kind: int = info.get("kind", BuildJointUtils.Kind.FIXED)
	return kind != BuildJointUtils.Kind.FIXED


func _leak_rate() -> float:
	if mode != PartMode.LIVE or fuel_liters <= 0.0:
		return 0.0
	if not is_edge_mounted():
		return PartCatalog.FUEL_LEAK_LPS_UNMOUNTED
	if _connection_leaks_fuel():
		return PartCatalog.FUEL_LEAK_LPS_LOOSE
	return 0.0


func _consume_fuel(delta: float) -> void:
	if mode != PartMode.LIVE:
		return

	var leak := _leak_rate()
	if leak > 0.0:
		fuel_liters = maxf(0.0, fuel_liters - leak * delta)
		if not _fuel_waste_logged and fuel_liters <= 0.05:
			_fuel_waste_logged = true
			print("Fuel wasted — mount engines flush & pin joints to stop leaks.")

	if _is_commanded_to_thrust():
		_consume_thrust_resource(delta)


func _consume_thrust_resource(delta: float) -> void:
	if not _has_usable_fuel():
		return
	var owner := machine as Machine
	var amount := PartCatalog.FUEL_CONSUMPTION_LPS * delta
	if owner != null and owner.engine_has_piped_fuel(self):
		var ox := amount * 0.65 if owner.engine_has_oxidizer(self) else 0.0
		if not owner.consume_engine_resources(self, amount, ox):
			return
		return
	if fuel_liters > 0.0:
		fuel_liters = maxf(0.0, fuel_liters - amount)


func _is_commanded_to_thrust() -> bool:
	var owner := machine as Machine
	if owner == null or not is_instance_valid(owner):
		return false
	return owner.should_propulsion_thrust(self)


func _uses_thruster_physics() -> bool:
	return mode == PartMode.LIVE and _is_commanded_to_thrust()


func _physics_process(delta: float) -> void:
	if _uses_thruster_physics() and is_edge_mounted():
		_correct_machine_ground_penetration()
	super._physics_process(delta)
	if mode != PartMode.LIVE:
		_set_flame_active(false)
		_clear_freeflight_collision_exceptions()
		if _thrust_active:
			_thrust_active = false
		return

	_consume_fuel(delta)
	var thrust_on := _is_commanded_to_thrust() and is_ready_to_thrust()
	_set_flame_active(thrust_on)
	if is_edge_mounted():
		can_sleep = false
		sleeping = false
	elif thrust_on:
		_wake_machine()
		sleeping = false


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if mode != PartMode.LIVE:
		return

	if is_edge_mounted():
		if _uses_thruster_physics():
			_correct_machine_ground_penetration()
		_apply_edge_mount_to_state(state)
		if _uses_thruster_physics() and _can_push_mount_partner():
			_apply_lift_force(-state.transform.y)
		return

	if integrate_as_edge_mount(state):
		return

	if not _is_commanded_to_thrust() or not is_ready_to_thrust():
		return

	var thrust_dir := -state.transform.y
	if thrust_dir.length_squared() < 0.0001:
		return
	state.apply_central_force(thrust_dir.normalized() * _thrust_force())


func _sync_mounted_physics() -> void:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape != null:
		collision_shape.disabled = false
	if mode == PartMode.CONSTRUCTION:
		collision_mask = MASK_CONSTRUCTION
		return
	if mode != PartMode.LIVE:
		return
	# Side-mounted engines always skip ground — the frame's planks handle terrain.
	# Using full MASK_LIVE here lets the nozzle hit dirt and pop off the mount.
	if is_edge_mounted():
		collision_mask = MASK_MOUNTED_LIVE
	else:
		collision_mask = MASK_LIVE


func _apply_lift_force(thrust_dir: Vector2) -> void:
	if thrust_dir.length_squared() < 0.0001:
		return
	var owner := machine as Machine
	if owner == null:
		return

	var force := thrust_dir.normalized() * _thrust_force()
	var hull: Array[BuildPart] = []
	for part in owner.parts:
		if is_instance_valid(part) and not part is PropulsionPart:
			hull.append(part)

	if hull.is_empty():
		if _mount_partner != null and is_instance_valid(_mount_partner):
			PhysicsServer2D.body_apply_central_force(_mount_partner.get_rid(), force)
			_mount_partner.sleeping = false
	else:
		var share := force / float(hull.size())
		for part in hull:
			PhysicsServer2D.body_apply_central_force(part.get_rid(), share)
			part.sleeping = false
			part.freeze = false

	for part in owner.parts:
		if is_instance_valid(part):
			part.sleeping = false


func _can_push_mount_partner() -> bool:
	if _mount_partner == null or not is_instance_valid(_mount_partner):
		return false
	if BuildPart.is_resting_on(self, _mount_partner):
		return false
	if BuildPart.is_resting_on(_mount_partner, self):
		return false
	return true


func _plains_stage() -> PlainsStage:
	for node in get_tree().get_nodes_in_group("plains_stage"):
		if node is PlainsStage:
			return node as PlainsStage
	return null


func _lowest_world_y_for_transform(xf: Transform2D) -> float:
	var lowest := xf.origin.y
	for point in get_world_polygon_at(xf.origin, xf.get_rotation()):
		lowest = maxf(lowest, point.y)
	lowest = maxf(lowest, (xf * NOZZLE_TIP_LOCAL).y)
	return lowest


func _ground_penetration_at(xf: Transform2D) -> float:
	var plains := _plains_stage()
	if plains == null:
		return 0.0
	var surface_y := plains.get_ground_surface_y_at(xf.origin.x)
	var max_lowest := surface_y + GROUND_SKIN
	return maxf(0.0, _lowest_world_y_for_transform(xf) - max_lowest)


func _nudge_machine_up(pixels: float) -> void:
	if pixels <= 0.0:
		return
	var owner := machine as Machine
	if owner == null:
		global_position.y -= pixels
		return
	for part in owner.parts:
		if is_instance_valid(part):
			part.global_position.y -= pixels


func _correct_machine_ground_penetration() -> void:
	var depth := _ground_penetration_at(_mount_transform())
	if depth > 0.0:
		_nudge_machine_up(depth)


func _engine_area() -> float:
	var collision_shape := _get_primary_collision_shape()
	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		var size := (collision_shape.shape as RectangleShape2D).size
		return maxf(size.x * size.y, 1.0)
	return BASE_ENGINE_AREA


func _machine_mass() -> float:
	var owner := machine as Machine
	if owner == null:
		return mass
	var total := 0.0
	for part in owner.parts:
		if is_instance_valid(part):
			total += part.mass
	return maxf(total, mass)


func _machine_weight() -> float:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	return _machine_mass() * gravity * gravity_scale


func _thrust_force() -> float:
	var area_force := THRUST_PER_AREA * _engine_area()
	var lift_force := _machine_weight() * LIFT_MARGIN
	var multiplier := 1.0
	var owner := machine as Machine
	if owner != null and owner.has_method("engine_thrust_multiplier"):
		multiplier = owner.engine_thrust_multiplier(self)
	return maxf(area_force, lift_force) * multiplier


func _wake_machine() -> void:
	var owner := machine as Machine
	if owner == null:
		sleeping = false
		freeze = false
		return
	for part in owner.parts:
		if not is_instance_valid(part):
			continue
		part.sleeping = false
		part.freeze = false


func _update_freeflight_collision_exceptions() -> void:
	if _uses_thruster_physics() and not is_edge_mounted():
		_set_freeflight_collision_exceptions()
	else:
		_clear_freeflight_collision_exceptions()


func _set_freeflight_collision_exceptions() -> void:
	_clear_freeflight_collision_exceptions()
	for node in get_tree().get_nodes_in_group("build_parts"):
		var other := node as BuildPart
		if other == null or other == self:
			continue
		if other.machine == machine:
			continue
		add_collision_exception_with(other)
		_freeflight_exceptions.append(other)


func _clear_freeflight_collision_exceptions() -> void:
	for other in _freeflight_exceptions:
		if is_instance_valid(other):
			remove_collision_exception_with(other)
	_freeflight_exceptions.clear()


func _set_flame_active(active: bool) -> void:
	if flame == null:
		return
	flame.visible = active
	if active:
		flame.modulate = Color(1.0, 0.55, 0.12, 0.95)
	else:
		flame.modulate = Color(1.0, 0.55, 0.12, 0.0)
