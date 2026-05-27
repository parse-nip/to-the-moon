extends Node2D
class_name ParachuteDrop

signal landed(crate: DeliveryCrate)

const FALL_SPEED := 140.0
const SWAY_AMP := 18.0
const SWAY_FREQ := 1.6

var _target: Vector2
var _item_id: String = ""
var _crate_scene: PackedScene
var _chute: Polygon2D
var _box: Polygon2D
var _time: float = 0.0
var _done := false


func configure(target: Vector2, item_id: String, start_height: float = 320.0) -> void:
	_item_id = item_id
	_target = target
	global_position = target + Vector2(0, -start_height)
	z_index = 40
	_build_visuals()


func get_target_position() -> Vector2:
	return _target


func _ready() -> void:
	add_to_group("parachute_drops")


func _build_visuals() -> void:
	_chute = Polygon2D.new()
	_chute.color = Color(0.92, 0.22, 0.18, 0.9)
	_chute.polygon = PackedVector2Array([
		Vector2(-48, -8), Vector2(0, -52), Vector2(48, -8),
	])
	add_child(_chute)

	_box = Polygon2D.new()
	_box.color = Color(0.72, 0.52, 0.28)
	_box.polygon = PackedVector2Array([
		Vector2(-16, -12), Vector2(16, -12), Vector2(16, 12), Vector2(-16, 12),
	])
	add_child(_box)

	var strap := Line2D.new()
	strap.width = 2.0
	strap.default_color = Color(0.35, 0.25, 0.15)
	strap.points = PackedVector2Array([
		Vector2(-12, -12), Vector2(-20, -8), Vector2(-32, 0),
		Vector2(12, -12), Vector2(20, -8), Vector2(32, 0),
	])
	add_child(strap)


func _process(delta: float) -> void:
	if _done:
		return
	_time += delta
	var sway := sin(_time * SWAY_FREQ) * SWAY_AMP
	global_position.x = lerpf(global_position.x, _target.x + sway, 1.0 - exp(-2.5 * delta))
	global_position.y += FALL_SPEED * delta
	if global_position.y >= _target.y:
		global_position = _target
		_land()


func _land() -> void:
	if _done:
		return
	_done = true
	var crate := DeliveryCrate.new()
	crate.configure(_item_id)
	get_parent().add_child(crate)
	crate.global_position = _target
	landed.emit(crate)
	queue_free()
