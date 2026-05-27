extends BuildPart
class_name SpringPart

const COMPRESS_STIFFNESS := 18.0
const MAX_COMPRESSION := 36.0
const RELEASE_IMPULSE_SCALE := 14.0
const MIN_RELEASE_IMPULSE := 120.0

@onready var pad_collider: CollisionShape2D = $PadCollider
@onready var pad_visual: ColorRect = $Pad

var _compression := 0.0
var _touching_bodies: Array[RigidBody2D] = []


func _ready() -> void:
	_enable_contact_signals()
	super._ready()


func enter_construction(owner_machine: Node2D) -> void:
	super.enter_construction(owner_machine)
	_enable_contact_signals()


func enter_live() -> void:
	super.enter_live()
	_enable_contact_signals()
	_compression = 0.0


func _enable_contact_signals() -> void:
	contact_monitor = true
	max_contacts_reported = 8
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	var rb := body as RigidBody2D
	if rb != null and rb != self and rb not in _touching_bodies:
		_touching_bodies.append(rb)


func _on_body_exited(body: Node) -> void:
	var rb := body as RigidBody2D
	if rb != null:
		_touching_bodies.erase(rb)
		if _touching_bodies.is_empty() and _compression > 4.0:
			_release_stored_energy()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not allows_player_interaction():
		return

	var prev := _compression
	_update_compression(delta)
	_sync_pad_visual()

	if prev > 8.0 and _compression < prev * 0.35 and _touching_bodies.is_empty():
		_release_stored_energy()


func _update_compression(delta: float) -> void:
	if pad_collider == null or pad_collider.shape == null:
		return

	var pad_top := global_position.y + pad_collider.position.y - _pad_half_height()
	var max_push := 0.0

	for rb in _touching_bodies:
		if not is_instance_valid(rb):
			continue
		var overlap := pad_top - rb.global_position.y
		if overlap > max_push:
			max_push = overlap

	_compression = clampf(
		lerpf(_compression, max_push, COMPRESS_STIFFNESS * delta),
		0.0,
		MAX_COMPRESSION
	)


func _pad_half_height() -> float:
	if pad_collider.shape is RectangleShape2D:
		return (pad_collider.shape as RectangleShape2D).size.y * 0.5
	return 6.0


func _sync_pad_visual() -> void:
	if pad_visual == null or pad_collider == null:
		return
	var ratio := _compression / MAX_COMPRESSION
	pad_visual.offset_top = -9.0 + ratio * 10.0
	pad_visual.color = Color(0.95, 0.72, 0.18, 1.0).lerp(
		Color(0.98, 0.35, 0.12, 1.0),
		ratio
	)


func _release_stored_energy() -> void:
	if _compression < 2.0:
		_compression = 0.0
		return

	var impulse_strength := maxf(
		MIN_RELEASE_IMPULSE,
		_compression * RELEASE_IMPULSE_SCALE
	)
	var direction := Vector2.UP

	for rb in _touching_bodies:
		if is_instance_valid(rb):
			rb.apply_central_impulse(direction * impulse_strength)

	_compression = 0.0
	sleeping = false
