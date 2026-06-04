# player.gd
extends RigidBody2D

@export var push_force: float = 2000.0
@export var max_speed: float = 300.0
@export var jump_force: float = -300.0
@export var floor_skin := 2.0
@export var floor_clip_respawn_margin := 36.0
@export var platform_carry_strength := 0.92
@export var platform_carry_min_speed := 80.0

const SEAT_LOCAL_OFFSET := Vector2(0.0, -20.0)

@onready var ground_check: RayCast2D = $RayCast2D
var ground_check_l: RayCast2D
var ground_check_r: RayCast2D
@onready var wallet: Wallet = $Wallet
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var current_force: float = 0.0
var _plains: PlainsStage
var _seated_anchor: Node2D = null
var _world_home: Node = null
var _saved_collision_layer := 0
var _saved_collision_mask := 0
var _saved_z_index := 0
var _saved_physics_state := false
var _platform_velocity := Vector2.ZERO


func _ready() -> void:
	_ensure_extra_ground_rays()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	ground_check.collision_mask = BuildPart.LAYER_WORLD | BuildPart.LAYER_PLAYER_WALK
	for ray in _ground_rays():
		ray.collision_mask = ground_check.collision_mask
		ray.enabled = true
		ray.hit_from_inside = true
	collision_mask = (
		BuildPart.LAYER_WORLD
		| BuildPart.LAYER_PLAYER
		| BuildPart.LAYER_PLAYER_WALK
	)
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	_plains = _find_plains_stage()


func _physics_process(delta: float) -> void:
	if _seated_anchor != null and is_instance_valid(_seated_anchor):
		if get_parent() != _seated_anchor:
			position = SEAT_LOCAL_OFFSET
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		wallet.track_earnings(global_position.y, linear_velocity.y, false)
		return
	elif _seated_anchor != null:
		set_seated(null)

	ground_check.global_rotation = 0
	if ground_check_l != null:
		ground_check_l.global_rotation = 0
	if ground_check_r != null:
		ground_check_r.global_rotation = 0

	_refresh_platform_velocity()

	var direction := Input.get_axis("move_left", "move_right")
	if direction != 0:
		current_force = lerpf(current_force, direction * push_force, 0.1)
		apply_central_force(Vector2(current_force, 0))
	else:
		current_force = lerpf(current_force, 0.0, 0.2)

	linear_velocity.x = clampf(linear_velocity.x, -max_speed, max_speed)

	if (
		Input.is_action_just_pressed("jump")
		and not LadderPart.is_player_on_ladder(self)
		and _can_jump_from_ground()
	):
		apply_central_impulse(Vector2(0, jump_force))

	wallet.track_earnings(global_position.y, linear_velocity.y, true)


func get_levitate_charge_ratio() -> float:
	return 0.0


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _seated_anchor != null:
		return
	_apply_platform_carry(state)
	_enforce_floor_from_state(state)
	_clamp_inside_fast_build(state)


func set_seated(anchor: Node2D) -> void:
	if anchor != null and is_instance_valid(anchor):
		if _seated_anchor == null:
			_world_home = get_parent()
			_saved_collision_layer = collision_layer
			_saved_collision_mask = collision_mask
			_saved_z_index = z_index
			_saved_physics_state = true

		_seated_anchor = anchor
		current_force = 0.0
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		freeze = true
		visible = true
		collision_layer = 0
		collision_mask = 0
		z_index = 6

		var world_xform := global_transform
		if _world_home != null and is_instance_valid(_world_home):
			_world_home.remove_child(self)
		anchor.add_child(self)
		global_transform = world_xform
		position = SEAT_LOCAL_OFFSET
		return

	if _seated_anchor != null and _world_home != null and is_instance_valid(_world_home):
		var world_xform := global_transform
		_seated_anchor.remove_child(self)
		_world_home.add_child(self)
		global_transform = world_xform

	_seated_anchor = null
	_world_home = null
	current_force = 0.0
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	freeze = false
	if _saved_physics_state:
		collision_layer = _saved_collision_layer
		collision_mask = _saved_collision_mask
		z_index = _saved_z_index
	_saved_physics_state = false


func _ensure_extra_ground_rays() -> void:
	ground_check_l = get_node_or_null("GroundCheckL") as RayCast2D
	ground_check_r = get_node_or_null("GroundCheckR") as RayCast2D
	if ground_check_l == null:
		ground_check_l = RayCast2D.new()
		ground_check_l.name = "GroundCheckL"
		ground_check_l.position = Vector2(-8.0, 0.0)
		ground_check_l.target_position = Vector2(0, 15)
		add_child(ground_check_l)
	if ground_check_r == null:
		ground_check_r = RayCast2D.new()
		ground_check_r.name = "GroundCheckR"
		ground_check_r.position = Vector2(8.0, 0.0)
		ground_check_r.target_position = Vector2(0, 15)
		add_child(ground_check_r)


func _refresh_platform_velocity() -> void:
	_platform_velocity = Vector2.ZERO
	var ground := _ground_contact_part()
	if ground == null:
		return
	_platform_velocity = ground.linear_velocity
	var offset := global_position - ground.global_position
	_platform_velocity += Vector2(-offset.y, offset.x) * ground.angular_velocity


func _ground_contact_part() -> BuildPart:
	for ray in _ground_rays():
		if not ray.is_colliding():
			continue
		var collider: Object = ray.get_collider()
		if collider is BuildPart:
			var part := collider as BuildPart
			if part.allows_player_physics():
				return part
	return null


func _ground_rays() -> Array[RayCast2D]:
	var rays: Array[RayCast2D] = [ground_check]
	if ground_check_l != null:
		rays.append(ground_check_l)
	if ground_check_r != null:
		rays.append(ground_check_r)
	return rays


func _apply_platform_carry(state: PhysicsDirectBodyState2D) -> void:
	if _platform_velocity.length() < platform_carry_min_speed:
		return
	if _ground_contact_part() == null:
		return
	var blended := state.linear_velocity.lerp(
		_platform_velocity,
		clampf(platform_carry_strength, 0.0, 1.0)
	)
	state.linear_velocity = blended


func _clamp_inside_fast_build(state: PhysicsDirectBodyState2D) -> void:
	var params := PhysicsPointQueryParameters2D.new()
	params.position = state.transform.origin
	params.collision_mask = BuildPart.LAYER_BUILD | BuildPart.LAYER_PLAYER_WALK
	params.collide_with_bodies = true
	params.collide_with_areas = false
	params.exclude = [get_rid()]

	var space := state.get_space_state()
	if space == null:
		return

	var hits: Array[Dictionary] = space.intersect_point(params, 8)
	for hit: Dictionary in hits:
		var collider: Object = hit.get("collider")
		if collider is BuildPart:
			var part := collider as BuildPart
			if part.mode != BuildPart.PartMode.LIVE:
				continue
			if part.linear_velocity.length() < platform_carry_min_speed:
				continue
			var push := (state.transform.origin - part.global_position).normalized()
			if push.length_squared() < 0.01:
				push = Vector2.UP
			state.transform.origin += push * 2.0
			state.linear_velocity += push * part.linear_velocity.length() * 0.15


func _can_jump_from_ground() -> bool:
	for ray in _ground_rays():
		if not ray.is_colliding():
			continue
		var collider: Object = ray.get_collider()
		if collider is BuildPart:
			if (collider as BuildPart).allows_player_physics():
				return true
		else:
			return true
	return false


func _find_plains_stage() -> PlainsStage:
	for node in get_tree().get_nodes_in_group("plains_stage"):
		if node is PlainsStage:
			return node as PlainsStage
	return null


func _player_half_extents() -> Vector2:
	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		return (collision_shape.shape as RectangleShape2D).size * 0.5
	return Vector2(10.0, 10.0)


func _enforce_floor_from_state(state: PhysicsDirectBodyState2D) -> void:
	if _plains == null:
		return

	var half := _player_half_extents()
	var feet_y := state.transform.origin.y + half.y
	var surface_y := _plains.get_ground_surface_y_at(state.transform.origin.x)
	var max_feet_y := surface_y + floor_skin

	if feet_y <= max_feet_y:
		return

	if feet_y > max_feet_y + floor_clip_respawn_margin:
		_respawn_at_top(state)
		return

	var corrected := state.transform
	corrected.origin.y = max_feet_y - half.y
	state.transform = corrected
	state.linear_velocity.y = minf(state.linear_velocity.y, 0.0)


func _respawn_at_top(state: PhysicsDirectBodyState2D) -> void:
	var spawn := _plains.spawn_position
	state.transform = Transform2D(state.transform.get_rotation(), spawn)
	state.linear_velocity = Vector2.ZERO
	state.angular_velocity = 0.0
	current_force = 0.0
	reset_physics_interpolation()


func teleport_to(world_pos: Vector2) -> void:
	global_position = world_pos
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	current_force = 0.0
	reset_physics_interpolation()
