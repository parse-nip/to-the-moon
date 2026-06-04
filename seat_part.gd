extends BuildPart
class_name SeatPart

const PROMPT_RADIUS := 72.0
const WorldDrawText = preload("res://world_draw_text.gd")

@onready var signal_out: Node2D = $SignalOut

var _occupied := false
var _show_prompt := false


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
	var show := false
	if mode == PartMode.LIVE and not is_occupied():
		var owner := machine as Machine
		if owner != null and owner.allows_player_interaction():
			var player := get_tree().get_first_node_in_group("player") as Node2D
			if (
				player != null
				and global_position.distance_to(player.global_position) <= PROMPT_RADIUS
			):
				show = true
	if show != _show_prompt:
		_show_prompt = show
		queue_redraw()


func _draw() -> void:
	super._draw()
	if not _show_prompt:
		return
	WorldDrawText.draw_lines_centered(
		self,
		PackedStringArray(["[F] Sit"]),
		Vector2(0, -34)
	)
