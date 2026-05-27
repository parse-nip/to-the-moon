extends BuildPart
class_name MotorCrankPart

const WIND_RATE := 22.0
const MOTOR_TORQUE := 180.0
const CRANK_VISUAL_SPEED := 4.5

@onready var crank_pivot: Node2D = $CrankPivot
@onready var rope_hook: Marker2D = $RopeHook

var _crank_angle := 0.0


func _ready() -> void:
	add_to_group("rope_motors")
	super._ready()


func default_joint_kind_with(other: BuildPart) -> int:
	if other is WheelPart:
		return Joints.Kind.HINGE
	return JOINT_KIND_DEFAULT


func get_joint_anchor_with(_other: BuildPart) -> Vector2:
	return global_position


func get_wind_anchor_world() -> Vector2:
	if rope_hook != null:
		return rope_hook.global_position
	return global_position


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not allows_player_interaction():
		return

	_crank_angle += CRANK_VISUAL_SPEED * delta
	if crank_pivot != null:
		crank_pivot.rotation = _crank_angle

	_wind_attached_ropes(delta)
	_drive_hinged_wheels(delta)


func _wind_attached_ropes(delta: float) -> void:
	var hook := get_wind_anchor_world()
	for node in get_tree().get_nodes_in_group("ropes"):
		var rope := node as Rope
		if rope == null or not rope.is_active():
			continue
		if not rope.touches_world_point(hook, 28.0):
			continue
		rope.wind_rest_length(-WIND_RATE * delta)


func _drive_hinged_wheels(delta: float) -> void:
	if machine == null or not machine is Machine:
		return

	var m: Machine = machine as Machine
	for part in m.parts:
		if part is WheelPart and part != self and part.mode == PartMode.LIVE:
			var dist := global_position.distance_to(part.global_position)
			if dist < 80.0:
				part.apply_torque(MOTOR_TORQUE * delta)
