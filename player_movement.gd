# player.gd
extends RigidBody2D

@export var push_force: float = 2000.0
@export var max_speed: float = 300.0
@export var jump_force: float = -300.0
@export var floor_skin := 2.0
@export var floor_clip_respawn_margin := 36.0

const SEAT_LOCAL_OFFSET := Vector2(0.0, -20.0)

@onready var ground_check: RayCast2D = $RayCast2D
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


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE.ON
	# Walk/jump only on live released parts; construction/edit ghosts use LAYER_PLAYER_WALK.
	ground_check.collision_mask = BuildPart.LAYER_WORLD | BuildPart.LAYER_PLAYER_WALK
	collision_mask = (
		BuildPart.LAYER_WORLD
		| BuildPart.LAYER_PLAYER
		| BuildPart.LAYER_PLAYER_WALK
	)
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	_plains = _find_plains_stage()


func _physics_process(delta: float) -> void:
	if _seated_anchor != null and is_instance_valid(_seated_anchor):
		# Ride the seat/machine as a visible passenger.
		if get_parent() != _seated_anchor:
			position = SEAT_LOCAL_OFFSET
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		wallet.track_earnings(global_position.y, linear_velocity.y)
		return
	elif _seated_anchor != null:
		set_seated(null)

	ground_check.global_rotation = 0

	var direction := Input.get_axis("move_left", "move_right")
	if direction != 0:
		current_force = lerpf(current_force, direction * push_force, 0.1)
		apply_central_force(Vector2(current_force, 0))
	else:
		current_force = lerpf(current_force, 0.0, 0.2)

	linear_velocity.x = clampf(linear_velocity.x, -max_speed, max_speed)

	if Input.is_action_just_pressed("jump") and _can_jump_from_ground():
		apply_central_impulse(Vector2(0, jump_force))

	wallet.track_earnings(global_position.y, linear_velocity.y)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _seated_anchor != null:
		return
	_enforce_floor_from_state(state)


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


func _can_jump_from_ground() -> bool:
	if not ground_check.is_colliding():
		return false
	var collider := ground_check.get_collider()
	if collider is BuildPart:
		return (collider as BuildPart).allows_player_physics()
	return true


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
