extends Control
class_name LevitationHud

@onready var _bar: ProgressBar = $Bar
@onready var _label: Label = $Caption

var _player: Node2D


func _ready() -> void:
	visible = false
	_bar.max_value = 100.0
	_bar.value = 100.0
	_bar.show_percentage = false


func bind_player(player: Node2D) -> void:
	_player = player


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_bar.value = 0.0
		return
	if not _player.has_method("get_levitate_charge_ratio"):
		return
	var ratio: float = _player.call("get_levitate_charge_ratio")
	_bar.value = ratio * 100.0
	var empty := ratio <= 0.02
	_label.modulate = Color(0.55, 0.55, 0.55, 0.85) if empty else Color(0.75, 0.95, 1.0, 1.0)
	_bar.modulate = Color(0.45, 0.45, 0.45, 0.7) if empty else Color.WHITE
