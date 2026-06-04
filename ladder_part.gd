extends BuildPart
class_name LadderPart

const CLIMB_SPEED := 180.0
const CLIMB_RADIUS := 28.0

@onready var climb_area: Area2D = $ClimbArea


func _ready() -> void:
	add_to_group("ladders")
	super._ready()
	_set_climb_active(false)


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.RIGHT


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.UP


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func set_ghost_preview(is_ghost: bool) -> void:
	super.set_ghost_preview(is_ghost)
	_set_climb_active(false)


func enter_construction(owner_machine: Node2D) -> void:
	super.enter_construction(owner_machine)
	_set_climb_active(false)


func enter_live() -> void:
	super.enter_live()
	_set_climb_active(true)


func allows_player_physics() -> bool:
	return mode == PartMode.LIVE


func _set_climb_active(active: bool) -> void:
	if climb_area == null:
		return
	climb_area.collision_layer = 0
	climb_area.collision_mask = BuildPart.LAYER_PLAYER
	climb_area.monitoring = active
	climb_area.monitorable = false


func _physics_process(_delta: float) -> void:
	if mode != PartMode.LIVE or climb_area == null or not climb_area.monitoring:
		return
	for body in climb_area.get_overlapping_bodies():
		if body == null or not body.is_in_group("player"):
			continue
		if not body is RigidBody2D:
			continue
		if not Input.is_action_pressed("jump") and not Input.is_action_pressed("move_left"):
			if not Input.is_action_pressed("move_right"):
				continue
		var player := body as RigidBody2D
		var climb_axis := -global_transform.y
		if Input.is_action_pressed("jump"):
			player.linear_velocity = climb_axis * -CLIMB_SPEED
		elif Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right"):
			var side := global_transform.x * signf(Input.get_axis("move_left", "move_right"))
			player.linear_velocity = side * CLIMB_SPEED * 0.35 + climb_axis * -CLIMB_SPEED * 0.15


static func is_player_on_ladder(player: Node2D) -> bool:
	if player == null:
		return false
	for node in player.get_tree().get_nodes_in_group("ladders"):
		var ladder := node as LadderPart
		if ladder == null or ladder.mode != PartMode.LIVE:
			continue
		if player.global_position.distance_to(ladder.global_position) <= CLIMB_RADIUS + 12.0:
			return true
	return false
