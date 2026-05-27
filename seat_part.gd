extends BuildPart
class_name SeatPart

const PROMPT_RADIUS := 72.0

@onready var signal_out: Node2D = $SignalOut

var _occupied := false
var _prompt: Label


func prefers_weld_pin() -> bool:
	return true


func requires_edge_mount() -> bool:
	return true


func get_edge_mount_face_normal_local() -> Vector2:
	return Vector2.DOWN


func get_edge_mount_face_normals_local() -> Array[Vector2]:
	return get_standard_edge_mount_face_normals_local()


func get_edge_mount_outward_hint_local() -> Vector2:
	return Vector2.UP


func get_joint_anchor_with(other: BuildPart) -> Vector2:
	return BuildPart.compute_edge_contact_anchor(self, other)


func _ready() -> void:
	super._ready()
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(-44, -44)
	_prompt.custom_minimum_size = Vector2(88, 0)
	_prompt.add_theme_font_size_override("font_size", 14)
	add_child(_prompt)
	set_process(true)


func enter_construction(owner_machine: Node2D) -> void:
	set_occupied(false)
	super.enter_construction(owner_machine)
	_refresh_prompt()


func enter_live() -> void:
	set_occupied(false)
	super.enter_live()
	_refresh_prompt()


func set_occupied(occupied: bool) -> void:
	_occupied = occupied and mode == PartMode.LIVE
	_refresh_prompt()


func is_occupied() -> bool:
	return _occupied and mode == PartMode.LIVE


func has_signal_port_out() -> bool:
	return true


func get_signal_port_out_world() -> Vector2:
	return signal_out.global_position if signal_out != null else global_position


func is_signal_active() -> bool:
	if not is_occupied():
		return false
	var owner := machine as Machine
	if owner == null or not owner.allows_player_interaction():
		return false
	return (
		absf(Input.get_axis("move_left", "move_right")) > 0.05
		or Input.is_action_pressed("jump")
	)


func _process(_delta: float) -> void:
	_refresh_prompt()


func _refresh_prompt() -> void:
	if _prompt == null:
		return
	if mode != PartMode.LIVE:
		_prompt.text = ""
		return
	if is_occupied():
		_prompt.text = ""
		return
	var owner := machine as Machine
	if owner == null or not owner.allows_player_interaction():
		_prompt.text = ""
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		_prompt.text = ""
		return
	if global_position.distance_to(player.global_position) <= PROMPT_RADIUS:
		_prompt.text = "[F] Sit"
	else:
		_prompt.text = ""
