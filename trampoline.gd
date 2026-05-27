extends BuildPart
class_name TrampolinePart

const UPWARD_IMPULSE := -500.0

@onready var bounce_collider: CollisionShape2D = $CollisionShape2D
@onready var ground_collider: CollisionShape2D = $GroundCollider


func _ready() -> void:
	is_compound = true
	_enable_contact_signals()
	super._ready()


func enter_construction(owner_machine: Node2D) -> void:
	super.enter_construction(owner_machine)
	_enable_contact_signals()


func enter_live() -> void:
	super.enter_live()
	_enable_contact_signals()


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.DOWN


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.UP


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func get_snap_polygon_at(body_pos: Vector2, body_rot: float) -> PackedVector2Array:
	var mount_shape := ground_collider if ground_collider != null else bounce_collider
	if mount_shape == null or mount_shape.shape == null:
		return super.get_snap_polygon_at(body_pos, body_rot)

	var body_xf := Transform2D(body_rot, body_pos)
	var shape_xf := body_xf * Transform2D(mount_shape.rotation, mount_shape.position)
	return _shape_to_world_polygon(
		mount_shape.shape,
		shape_xf.origin,
		shape_xf.get_rotation()
	)


func _enable_contact_signals() -> void:
	contact_monitor = true
	max_contacts_reported = 8
	if not body_shape_entered.is_connected(_on_body_shape_entered):
		body_shape_entered.connect(_on_body_shape_entered)


func _is_bounce_collider_hit(local_shape_index: int) -> bool:
	if bounce_collider == null or not is_instance_valid(bounce_collider):
		return false

	var owner_id := shape_find_owner(local_shape_index)
	if owner_id < 0:
		return false

	return shape_owner_get_owner(owner_id) == bounce_collider


func _on_body_shape_entered(
	_body_rid: RID,
	body: Node,
	_body_shape_index: int,
	local_shape_index: int
) -> void:
	if not allows_player_interaction():
		return

	if not _is_bounce_collider_hit(local_shape_index):
		return

	var rb := body as RigidBody2D
	if rb == null or rb == self:
		return

	rb.sleeping = false
	rb.linear_velocity.y = UPWARD_IMPULSE
