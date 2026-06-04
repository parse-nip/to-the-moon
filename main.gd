extends Node2D

const ROCK_SCENE = preload("res://rock.tscn")
const PLANK_SCENE = preload("res://plank.tscn")
const LOG_SCENE = preload("res://log.tscn")
const ROPE_ANCHOR_SCENE = preload("res://rope_anchor.tscn")
const TRAMPOLINE_SCENE = preload("res://trampoline.tscn")
const WHEEL_SCENE = preload("res://wheel.tscn")
const LEVER_SCENE = preload("res://lever_trigger.tscn")
const PROPULSION_SCENE = preload("res://propulsion.tscn")
const FIN_SCENE = preload("res://fin.tscn")
const BATTERY_SCENE = preload("res://battery.tscn")
const GENERATOR_SCENE = preload("res://generator.tscn")
const SOLAR_PANEL_SCENE = preload("res://solar_panel.tscn")
const HAND_CRANK_SCENE = preload("res://hand_crank.tscn")
const POWERED_WHEEL_SCENE = preload("res://powered_wheel.tscn")
const PROPELLER_SCENE = preload("res://propeller.tscn")
const PUMP_SCENE = preload("res://pump.tscn")
const MAGNET_SCENE = preload("res://magnet.tscn")
const STABILIZER_SCENE = preload("res://stabilizer.tscn")
const WINCH_SCENE = preload("res://winch.tscn")
const LIGHT_SENSOR_SCENE = preload("res://light_sensor.tscn")
const FUEL_TANK_SCENE = preload("res://fuel_tank.tscn")
const OXIDIZER_TANK_SCENE = preload("res://oxidizer_tank.tscn")
const PARACHUTE_SCENE = preload("res://parachute.tscn")
const ALTITUDE_TRIGGER_SCENE = preload("res://altitude_trigger.tscn")
const SEAT_SCENE = preload("res://seat.tscn")
const LANDING_LEG_SCENE = preload("res://landing_leg.tscn")
const LADDER_SCENE = preload("res://ladder.tscn")
const DOOR_SCENE = preload("res://door.tscn")
const RopeScript = preload("res://rope.gd")
const SignalWireScript = preload("res://signal_wire.gd")
const PowerWireScript = preload("res://power_wire.gd")
const PipeLinkScript = preload("res://pipe_link.gd")
const WirePreviewDrawScript = preload("res://wire_preview_draw.gd")
const PartInventoryScript = preload("res://part_inventory.gd")
const InventoryHudScript = preload("res://inventory_hud.gd")
const BuildShareAppScript = preload("res://build_share_app.gd")
const BuildBlueprintScript = preload("res://build_blueprint.gd")
const SaveGameAppScript = preload("res://save_game_app.gd")

const COST_ROCK = 1.0
const COST_PLANK = 5.0
const COST_LOG = 2.0
const COST_ROPE = 3.0
const COST_TRAMPOLINE = 4.0
const COST_WHEEL = 3.0
const COST_LEVER = 6.0
const COST_WIRE = 1.0
const COST_POWER_WIRE = 1.0
const COST_PIPE = 1.0
const COST_PROPULSION = 8.0
const COST_FIN = 4.0
const COST_BATTERY = 7.0
const COST_GENERATOR = 9.0
const COST_SOLAR_PANEL = 8.0
const COST_HAND_CRANK = 5.0
const COST_POWERED_WHEEL = 7.0
const COST_PROPELLER = 7.0
const COST_PUMP = 5.0
const COST_MAGNET = 6.0
const COST_STABILIZER = 6.0
const COST_WINCH = 6.0
const COST_LIGHT_SENSOR = 3.0
const COST_FUEL_TANK = 7.0
const COST_OXIDIZER_TANK = 7.0
const COST_PARACHUTE = 6.0
const COST_ALTITUDE_TRIGGER = 7.0
const COST_SEAT = 5.0
const COST_LANDING_LEG = 4.0
const COST_LADDER = 4.0
const COST_DOOR = 6.0
const STARTING_CASH := 300.0
const PREVIEW_SCALE_STEP := 1.08
const SEAT_INTERACT_RADIUS := 72.0
const CRATE_UNPACK_RADIUS := 36.0

const SCENE_COSTS := {
	"res://plank.tscn": COST_PLANK,
	"res://rock.tscn": COST_ROCK,
	"res://log.tscn": COST_LOG,
	"res://trampoline.tscn": COST_TRAMPOLINE,
	"res://wheel.tscn": COST_WHEEL,
	"res://lever_trigger.tscn": COST_LEVER,
	"res://propulsion.tscn": COST_PROPULSION,
	"res://fin.tscn": COST_FIN,
	"res://battery.tscn": COST_BATTERY,
	"res://generator.tscn": COST_GENERATOR,
	"res://solar_panel.tscn": COST_SOLAR_PANEL,
	"res://hand_crank.tscn": COST_HAND_CRANK,
	"res://powered_wheel.tscn": COST_POWERED_WHEEL,
	"res://propeller.tscn": COST_PROPELLER,
	"res://pump.tscn": COST_PUMP,
	"res://magnet.tscn": COST_MAGNET,
	"res://stabilizer.tscn": COST_STABILIZER,
	"res://winch.tscn": COST_WINCH,
	"res://light_sensor.tscn": COST_LIGHT_SENSOR,
	"res://fuel_tank.tscn": COST_FUEL_TANK,
	"res://oxidizer_tank.tscn": COST_OXIDIZER_TANK,
	"res://parachute.tscn": COST_PARACHUTE,
	"res://altitude_trigger.tscn": COST_ALTITUDE_TRIGGER,
	"res://seat.tscn": COST_SEAT,
	"res://landing_leg.tscn": COST_LANDING_LEG,
	"res://ladder.tscn": COST_LADDER,
	"res://door.tscn": COST_DOOR,
}

const SCENE_PACKED := {
	"res://plank.tscn": PLANK_SCENE,
	"res://rock.tscn": ROCK_SCENE,
	"res://log.tscn": LOG_SCENE,
	"res://trampoline.tscn": TRAMPOLINE_SCENE,
	"res://wheel.tscn": WHEEL_SCENE,
	"res://lever_trigger.tscn": LEVER_SCENE,
	"res://propulsion.tscn": PROPULSION_SCENE,
	"res://fin.tscn": FIN_SCENE,
	"res://battery.tscn": BATTERY_SCENE,
	"res://generator.tscn": GENERATOR_SCENE,
	"res://solar_panel.tscn": SOLAR_PANEL_SCENE,
	"res://hand_crank.tscn": HAND_CRANK_SCENE,
	"res://powered_wheel.tscn": POWERED_WHEEL_SCENE,
	"res://propeller.tscn": PROPELLER_SCENE,
	"res://pump.tscn": PUMP_SCENE,
	"res://magnet.tscn": MAGNET_SCENE,
	"res://stabilizer.tscn": STABILIZER_SCENE,
	"res://winch.tscn": WINCH_SCENE,
	"res://light_sensor.tscn": LIGHT_SENSOR_SCENE,
	"res://fuel_tank.tscn": FUEL_TANK_SCENE,
	"res://oxidizer_tank.tscn": OXIDIZER_TANK_SCENE,
	"res://parachute.tscn": PARACHUTE_SCENE,
	"res://altitude_trigger.tscn": ALTITUDE_TRIGGER_SCENE,
	"res://seat.tscn": SEAT_SCENE,
	"res://landing_leg.tscn": LANDING_LEG_SCENE,
	"res://ladder.tscn": LADDER_SCENE,
	"res://door.tscn": DOOR_SCENE,
}

var _shop_deliver_at_player := false

@onready var player: RigidBody2D = $Player
@onready var player_wallet: Wallet = $Player/Wallet
@onready var cash_label: Label = $UI/CashLabel
@onready var hint_label: Label = $UI/HintLabel
@onready var altitude_hud: AltitudeHud = $UI/AltitudeHud
@onready var levitation_hud: LevitationHud = $UI/LevitationHud
@onready var contract_panel: ContractPanel = $UI/ContractPanel
@onready var plains: PlainsStage = $Plains

var build_budget: BuildBudget
var contracts: Contracts
var shop: BigRainforestShop
var computer: ComputerDesktop
var _shop_pc: ShopPC
var _prepaid_item_id := ""
var _prepaid_rope := false
var _prepaid_wire := false
var _prepaid_pipe := false
var _preview_is_prepaid := false
var _inventory_slot_pending := -1

var part_inventory: PartInventory
var inventory_hud: InventoryHud
var build_share: BuildShareApp
var save_game_app: SaveGameApp

var current_preview_node: BuildPart = null
var pending_cost: float = 0.0
var pending_base_cost: float = 0.0
var _part_clipboard: Dictionary = {}
var _selected_parts: Array[BuildPart] = []
var _drag_group_starts: Dictionary = {}
var _resize_start_scale: float = 1.0
var _resize_billed_base_cost: float = 0.0
var active_machine: Machine = null
var active_part: BuildPart = null
var _occupied_seat: SeatPart = null
var _delivery_slot_counter := 0
var _dragging_part := false
var _drag_offset := Vector2.ZERO
var _dragging_resize := false
var _resize_handle: BuildPart.ResizeHandle = BuildPart.ResizeHandle.NONE
var _resize_anchor_world := Vector2.ZERO

var rope_placing := false
var rope_start := Vector2.ZERO
var rope_start_endpoint: Dictionary = {}
var rope_preview_rest_length := -1.0
var _rope_preview: Line2D = null
var _rope_preview_dot_a: Node2D = null
var _rope_preview_dot_b: Node2D = null
var _rope_preview_label: Label = null
var _hovered_rope: Rope = null
var _hovered_wire: Node2D = null
var _hovered_pipe: Node2D = null

var wire_placing := false
var wire_start_endpoint: Dictionary = {}
var _wire_color_index := 0
var pipe_placing := false
var pipe_start_endpoint: Dictionary = {}
var _wire_preview: Node2D = null
var _wire_preview_dot_a: Node2D = null
var _wire_preview_dot_b: Node2D = null
var _preview_edge_rot: float = 0.0
var _preview_edge_snap_active := false
var _preview_snap_partner: BuildPart = null
var _preview_can_place := false
var _snap_edge_preview: Line2D = null


func _ready() -> void:
	build_budget = BuildBudget.new()
	build_budget.add_to_group("build_budget")
	add_child(build_budget)

	contracts = Contracts.new()
	add_child(contracts)

	shop = BigRainforestShop.new()
	shop.setup(player_wallet, build_budget)
	shop.order_placed.connect(_on_shop_order_placed)
	add_child(shop)

	computer = ComputerDesktop.new()
	computer.setup(player_wallet, build_budget, contracts, shop)
	add_child(computer)

	part_inventory = PartInventoryScript.new()
	inventory_hud = InventoryHudScript.new()
	inventory_hud.setup(part_inventory)
	add_child(inventory_hud)

	build_share = BuildShareAppScript.new()
	build_share.setup(self)
	add_child(build_share)
	computer.setup_build_share(build_share)

	save_game_app = SaveGameAppScript.new()
	save_game_app.setup(self)
	add_child(save_game_app)
	computer.setup_save_game(save_game_app)

	player_wallet.cash_changed.connect(_on_wallet_cash_changed)
	player_wallet.dollars = STARTING_CASH
	_on_wallet_cash_changed(player_wallet.dollars)

	if contract_panel != null:
		contract_panel.setup(contracts, build_budget, player_wallet)

	if plains != null:
		player.global_position = plains.spawn_position
		call_deferred("_snap_floating_delivery_crates")
		if altitude_hud != null:
			altitude_hud.bind_player(player, plains.get_sea_level_y())
		if levitation_hud != null:
			levitation_hud.bind_player(player)
		for node in plains.get_children():
			if node is ShopPC:
				_shop_pc = node as ShopPC
				_shop_pc.shop_requested.connect(_open_contracts_desktop)
				break

	var game_camera := get_node_or_null("GameCamera") as Camera2D
	if game_camera != null and game_camera.has_method("snap_to_player"):
		game_camera.call_deferred("snap_to_player")

	_rope_preview = Line2D.new()
	_rope_preview.width = 6.0
	_rope_preview.default_color = Color(0.58, 0.42, 0.28, 0.55)
	_rope_preview.visible = false
	_rope_preview.z_index = 30
	_rope_preview.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_rope_preview.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_rope_preview)

	_rope_preview_dot_a = _make_rope_preview_dot()
	_rope_preview_dot_b = _make_rope_preview_dot()
	add_child(_rope_preview_dot_a)
	add_child(_rope_preview_dot_b)

	_wire_preview = WirePreviewDrawScript.new()
	_wire_preview.z_index = 30
	add_child(_wire_preview)

	_wire_preview_dot_a = _make_wire_preview_dot()
	_wire_preview_dot_b = _make_wire_preview_dot()
	add_child(_wire_preview_dot_a)
	add_child(_wire_preview_dot_b)

	_update_hint_label()


func _process(_delta: float) -> void:
	if contracts != null and altitude_hud != null and player != null:
		var alt_m := maxf(0.0, (plains.get_sea_level_y() - player.global_position.y) / player_wallet.pixels_per_meter)
		contracts.evaluate_altitude(alt_m, active_machine)

	_sync_occupied_seat_state()

	if computer != null and computer.is_open():
		return

	if build_share != null and build_share.is_open():
		return

	if save_game_app != null and save_game_app.is_open():
		return

	if shop != null and shop.is_open():
		return

	if rope_placing:
		_update_rope_preview()
	elif wire_placing:
		_update_wire_preview()
	elif pipe_placing:
		_update_pipe_preview()
	elif current_preview_node != null:
		_update_part_preview_transform()
	elif _dragging_resize:
		var resize_part: BuildPart = null
		if current_preview_node != null:
			resize_part = current_preview_node
		elif active_part != null and is_instance_valid(active_part):
			resize_part = active_part
		if resize_part != null:
			resize_part.apply_resize(
				_resize_handle,
				get_global_mouse_position(),
				_resize_anchor_world
			)
			if current_preview_node != null:
				_refresh_pending_cost()
	elif _dragging_part and active_part != null and is_instance_valid(active_part):
		_apply_group_drag(active_part, get_global_mouse_position())
	else:
		_update_rope_hover()
		_update_wire_hover()
		_update_pipe_hover()
		_update_hint_label()


func _update_wire_hover() -> void:
	var mouse := get_global_mouse_position()
	var signal_wire: SignalWire = SignalWireScript.find_under_mouse(mouse)
	var power_wire: Node2D = PowerWireScript.find_under_mouse(mouse)
	var best: Node2D = null
	if signal_wire != null and power_wire != null:
		var sig_dist := INF
		if signal_wire.has_method("_distance_sq_to_line"):
			sig_dist = float(signal_wire.call("_distance_sq_to_line", mouse))
		var pwr_dist := INF
		if power_wire.has_method("_distance_sq_to_line"):
			pwr_dist = float(power_wire.call("_distance_sq_to_line", mouse))
		best = signal_wire if sig_dist <= pwr_dist else power_wire
	elif signal_wire != null:
		best = signal_wire
	elif power_wire != null:
		best = power_wire
	_set_hovered_wire(best)


func _set_hovered_wire(wire: Node2D) -> void:
	if _hovered_wire == wire:
		return
	if _hovered_wire != null and is_instance_valid(_hovered_wire):
		_hovered_wire.call("set_highlighted", false)
	_hovered_wire = wire
	if _hovered_wire != null:
		_hovered_wire.call("set_highlighted", true)


func _update_pipe_hover() -> void:
	var under_mouse: Node2D = PipeLinkScript.find_under_mouse(get_global_mouse_position())
	_set_hovered_pipe(under_mouse)


func _set_hovered_pipe(pipe: Node2D) -> void:
	if _hovered_pipe == pipe:
		return
	if _hovered_pipe != null and is_instance_valid(_hovered_pipe):
		_hovered_pipe.call("set_highlighted", false)
	_hovered_pipe = pipe
	if _hovered_pipe != null:
		_hovered_pipe.call("set_highlighted", true)


func _update_rope_hover() -> void:
	var under_mouse: Rope = RopeScript.find_under_mouse(get_global_mouse_position())
	_set_hovered_rope(under_mouse)


func _set_hovered_rope(rope: Rope) -> void:
	if _hovered_rope == rope:
		return
	if _hovered_rope != null and is_instance_valid(_hovered_rope):
		_hovered_rope.set_hovered(false)
	_hovered_rope = rope
	if _hovered_rope != null:
		_hovered_rope.set_hovered(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		if _try_global_hotkey(event.keycode):
			return

	if computer != null and computer.is_open():
		return

	if build_share != null and build_share.is_open():
		return

	if save_game_app != null and save_game_app.is_open():
		return

	if shop != null and shop.is_open():
		return

	if (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
		and current_preview_node == null
		and not rope_placing
		and not wire_placing
		and not pipe_placing
	):
		if _try_click_world_interactables(get_global_mouse_position()):
			get_viewport().set_input_as_handled()
			return

	if rope_placing:
		_handle_rope_input(event)
		return

	if wire_placing:
		_handle_wire_input(event)
		return

	if pipe_placing:
		_handle_pipe_input(event)
		return

	if current_preview_node == null:
		if event is InputEventKey and event.pressed and not event.is_echo():
			if event.is_command_or_control_pressed():
				if event.keycode == KEY_C:
					get_viewport().set_input_as_handled()
					_copy_selection_to_clipboard()
					return
				if event.keycode == KEY_V:
					get_viewport().set_input_as_handled()
					_paste_from_clipboard()
					return

			if event.keycode == KEY_DELETE or event.keycode == KEY_BACKSPACE:
				if _hovered_wire != null and is_instance_valid(_hovered_wire):
					get_viewport().set_input_as_handled()
					_delete_hovered_wire()
					return
				if _hovered_pipe != null and is_instance_valid(_hovered_pipe):
					get_viewport().set_input_as_handled()
					_delete_hovered_pipe()
					return
				if not _selected_parts.is_empty() or active_part != null:
					get_viewport().set_input_as_handled()
					_delete_selected_parts()
					return

			match event.keycode:
				KEY_E:
					get_viewport().set_input_as_handled()
					if not _try_unpack_nearby_crate():
						_try_enter_edit_mode_at_mouse()
				KEY_F:
					get_viewport().set_input_as_handled()
					if _try_toggle_seat_control():
						return
					_open_contracts_desktop()
				KEY_R:
					get_viewport().set_input_as_handled()
					_rotate_selected_parts(15.0)

		if _try_adjust_hovered_rope_length(event):
			return

		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				get_viewport().set_input_as_handled()
				if not _selected_parts.is_empty() or active_part != null:
					_rotate_selected_parts(15.0)
				return
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				get_viewport().set_input_as_handled()
				if not _selected_parts.is_empty() or active_part != null:
					_rotate_selected_parts(-15.0)
				return

		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var mouse_event := event as InputEventMouseButton
				var resize_target: BuildPart = active_part
				if resize_target != null and is_instance_valid(resize_target):
					var handle := resize_target.get_resize_handle_at(get_global_mouse_position())
					if handle != BuildPart.ResizeHandle.NONE:
						get_viewport().set_input_as_handled()
						_begin_resize_drag(resize_target, handle)
						return

				if _try_interact_fusion_marker(event):
					return

				var part := BuildPart.find_under_mouse(get_global_mouse_position(), true)
				if part != null:
					get_viewport().set_input_as_handled()
					var machine := part.machine as Machine
					if machine != null and machine.state != Machine.State.CONSTRUCTION:
						if mouse_event.double_click:
							machine.enter_edit_mode()
							active_machine = machine
							_update_hint_label()
						return
					if event.shift_pressed:
						_toggle_part_in_selection(part)
						return
					if part not in _selected_parts:
						_set_exclusive_selection(part)
					else:
						active_part = part
					_begin_group_drag(part, get_global_mouse_position())
					return

				_clear_selection()
			elif _dragging_resize:
				get_viewport().set_input_as_handled()
				_finish_resize_drag()
				return
			elif _dragging_part:
				get_viewport().set_input_as_handled()
				_dragging_part = false
				_drag_group_starts.clear()
				for part in _selected_parts:
					if not is_instance_valid(part):
						continue
					_finalize_edge_mount_placement(part)
					var machine := part.machine as Machine
					if machine != null:
						machine.refresh_part_connections(part)
						active_machine = machine
				_sync_fusion_marker_visibility()
				_update_hint_label()
				return

		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				get_viewport().set_input_as_handled()
				_handle_right_click()
				return
	else:
		if event is InputEventKey and event.pressed and not event.is_echo():
			if event.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_cancel_preview()
				return
			if event.is_command_or_control_pressed() and event.keycode == KEY_V:
				get_viewport().set_input_as_handled()
				_paste_from_clipboard()
				return

		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				get_viewport().set_input_as_handled()
				if event.shift_pressed:
					_preview_wheel_scale(true)
				else:
					_nudge_preview_rotation(15.0)
				return
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				get_viewport().set_input_as_handled()
				if event.shift_pressed:
					_preview_wheel_scale(false)
				else:
					_nudge_preview_rotation(-15.0)
				return
			if event.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				_deploy_preview_node()
				return

		if event is InputEventKey and event.pressed and event.keycode == KEY_R:
			get_viewport().set_input_as_handled()
			_nudge_preview_rotation(15.0)
			return

		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			get_viewport().set_input_as_handled()
			_handle_right_click()
			return


func _handle_right_click() -> void:
	# Cancel placement / pending inventory equip first, then edit/release.
	var had_preview := current_preview_node != null
	var had_pending := _preview_is_prepaid or _inventory_slot_pending >= 0
	if had_preview or had_pending:
		_cancel_preview()
		_cancel_rope_placement()
		_cancel_wire_placement()
		_cancel_power_wire_placement()
		_cancel_pipe_placement()
		return
	if _try_edit_released_machine_at_mouse():
		return
	_arm_active_or_nearest_machine()


func _handle_rope_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_cancel_rope_placement()
			return

	if _try_adjust_rope_placement_length(event):
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_commit_rope_click(get_global_mouse_position())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			if rope_start == Vector2.ZERO:
				_cancel_rope_placement()
			else:
				_undo_rope_first_anchor()


func _begin_rope_placement() -> void:
	_cancel_preview()
	_cancel_wire_placement()
	_cancel_power_wire_placement()
	_cancel_pipe_placement()
	_set_hovered_rope(null)
	_set_active_part(null)
	_try_enter_edit_mode_at_mouse(false)

	if player_wallet.dollars < COST_ROPE and not _prepaid_rope:
		print("Insufficient Funds!")
		return

	rope_placing = true
	rope_start = Vector2.ZERO
	rope_start_endpoint = {}
	rope_preview_rest_length = -1.0
	_update_hint_label()


func _cancel_rope_placement() -> void:
	rope_placing = false
	_clear_rope_placement_state()
	_update_hint_label()


func _undo_rope_first_anchor() -> void:
	rope_start = Vector2.ZERO
	rope_start_endpoint = {}
	rope_preview_rest_length = -1.0
	_update_rope_preview()
	_update_hint_label()


func _clear_rope_placement_state() -> void:
	rope_start = Vector2.ZERO
	rope_start_endpoint = {}
	rope_preview_rest_length = -1.0
	if _rope_preview != null:
		_rope_preview.visible = false
	if _rope_preview_dot_a != null:
		_rope_preview_dot_a.visible = false
	if _rope_preview_dot_b != null:
		_rope_preview_dot_b.visible = false
	if _rope_preview_label != null:
		_rope_preview_label.visible = false


func _try_adjust_rope_placement_length(event: InputEvent) -> bool:
	if rope_start == Vector2.ZERO:
		return false
	if not (event is InputEventMouseButton and event.pressed):
		return false
	if (
		event.button_index != MOUSE_BUTTON_WHEEL_UP
		and event.button_index != MOUSE_BUTTON_WHEEL_DOWN
	):
		return false

	var delta := -RopeScript.REST_SCROLL_STEP
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		delta = RopeScript.REST_SCROLL_STEP

	var mouse := get_global_mouse_position()
	var end_point := RopeScript.preview_point(mouse)
	var span := rope_start.distance_to(end_point)
	if rope_preview_rest_length < 0.0:
		rope_preview_rest_length = span
	rope_preview_rest_length = clampf(
		rope_preview_rest_length + delta,
		RopeScript.MIN_SPAN,
		span
	)
	get_viewport().set_input_as_handled()
	_update_rope_preview()
	return true


func _try_adjust_hovered_rope_length(event: InputEvent) -> bool:
	if _hovered_rope == null or not is_instance_valid(_hovered_rope):
		return false
	var machine := _hovered_rope.machine as Machine
	if (
		machine != null
		and not machine.is_being_built()
		and not machine.allows_player_interaction()
	):
		return false
	if not _hovered_rope.can_cut():
		return false
	if not (event is InputEventMouseButton and event.pressed):
		return false
	if (
		event.button_index != MOUSE_BUTTON_WHEEL_UP
		and event.button_index != MOUSE_BUTTON_WHEEL_DOWN
	):
		return false

	var delta := -RopeScript.REST_SCROLL_STEP
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		delta = RopeScript.REST_SCROLL_STEP

	_hovered_rope.adjust_rest_length(delta)
	get_viewport().set_input_as_handled()
	return true


func _make_rope_preview_dot() -> Node2D:
	var dot := preload("res://ui_knot.gd").new()
	dot.z_index = 31
	dot.visible = false
	dot.fill_color = Color(0.55, 0.4, 0.26, 0.65)
	return dot


func _update_rope_preview() -> void:
	if _rope_preview == null:
		return

	if rope_start == Vector2.ZERO:
		_rope_preview.visible = false
		if _rope_preview_dot_a != null:
			_rope_preview_dot_a.visible = false
		if _rope_preview_dot_b != null:
			_rope_preview_dot_b.visible = false
		if _rope_preview_label != null:
			_rope_preview_label.visible = false
		return

	var mouse := get_global_mouse_position()
	var end_point := RopeScript.preview_point(mouse)
	var span := rope_start.distance_to(end_point)
	if rope_preview_rest_length < 0.0:
		rope_preview_rest_length = span
	else:
		rope_preview_rest_length = clampf(
			rope_preview_rest_length,
			RopeScript.MIN_SPAN,
			span
		)

	_rope_preview.visible = true
	_rope_preview.points = PackedVector2Array([
		to_local(rope_start),
		to_local(end_point),
	])
	var placement_err := ""
	if rope_start != Vector2.ZERO:
		var preview_end := RopeScript.resolve_endpoint(mouse)
		placement_err = RopeScript.placement_error(
			rope_start_endpoint,
			preview_end
		)

	var tension := RopeScript.tension_ratio_from_lengths(rope_preview_rest_length, span)
	var preview_color := RopeScript.color_for_tension(tension)
	if not placement_err.is_empty():
		preview_color = Color(0.95, 0.2, 0.15, 0.85)
	preview_color.a = 0.72
	_rope_preview.default_color = preview_color

	if _rope_preview_label != null:
		var pct := int(round(tension * 100.0))
		if placement_err.is_empty():
			_rope_preview_label.text = str(pct)
		else:
			_rope_preview_label.text = "!"
		_rope_preview_label.modulate = preview_color
		var mid := (rope_start + end_point) * 0.5
		_rope_preview_label.position = to_local(mid) + Vector2(-24.0, -30.0)
		_rope_preview_label.visible = true

	if _rope_preview_dot_a != null:
		_rope_preview_dot_a.visible = true
		_rope_preview_dot_a.global_position = rope_start
	if _rope_preview_dot_b != null:
		_rope_preview_dot_b.visible = true
		_rope_preview_dot_b.global_position = end_point


func _commit_rope_click(world_pos: Vector2) -> void:
	if rope_start == Vector2.ZERO:
		var resolved_start: Dictionary = RopeScript.resolve_endpoint(world_pos)
		rope_start_endpoint = resolved_start
		rope_start = resolved_start.get("point", world_pos)
		rope_preview_rest_length = -1.0
		_update_rope_preview()
		return

	if player_wallet.dollars < COST_ROPE and not _prepaid_rope:
		print("Insufficient Funds!")
		_cancel_rope_placement()
		return

	var end_resolved: Dictionary = RopeScript.resolve_endpoint(world_pos)
	var start_endpoint := _ensure_rope_endpoint(
		rope_start_endpoint.get("point", rope_start),
		rope_start_endpoint
	)
	var end_endpoint := _ensure_rope_endpoint(
		end_resolved.get("point", world_pos),
		end_resolved
	)

	var machine := _unify_machines_for_rope(start_endpoint, end_endpoint)

	var placement_err := RopeScript.placement_error(start_endpoint, end_endpoint)
	if not placement_err.is_empty():
		print(placement_err)
		_update_rope_preview()
		return

	var rest_length := rope_preview_rest_length
	if rest_length < 0.0:
		var point_a: Vector2 = start_endpoint.get("point", Vector2.ZERO)
		var point_b: Vector2 = end_endpoint.get("point", Vector2.ZERO)
		rest_length = point_a.distance_to(point_b)

	var rope: Node2D = RopeScript.create_between(
		self,
		start_endpoint,
		end_endpoint,
		machine,
		rest_length
	)
	if rope == null:
		print("Rope failed — try different anchors.")
		_update_rope_preview()
		return

	if not _prepaid_rope:
		_charge_purchase(COST_ROPE, machine)
	else:
		_consume_inventory_pending()
	_prepaid_rope = false

	machine.register_rope(rope)
	active_machine = machine
	_cancel_rope_placement()


func _ensure_rope_endpoint(world_pos: Vector2, resolved: Dictionary) -> Dictionary:
	var part: BuildPart = resolved.get("part")
	if part != null and is_instance_valid(part):
		return resolved

	var anchor := ROPE_ANCHOR_SCENE.instantiate() as BuildPart
	add_child(anchor)
	anchor.mode = BuildPart.PartMode.CONSTRUCTION
	anchor.collision_layer = BuildPart.LAYER_BUILD
	anchor.collision_mask = BuildPart.MASK_CONSTRUCTION

	var machine := _find_machine_for_placement(world_pos, anchor, 0.0)
	if machine == null:
		machine = _create_machine()

	machine.add_part(anchor, machine.parts.is_empty(), null, world_pos, 0, true)
	return {
		"part": anchor,
		"point": world_pos,
	}


func _unify_machines_for_rope(start_endpoint: Dictionary, end_endpoint: Dictionary) -> Machine:
	var part_a: BuildPart = start_endpoint.get("part")
	var part_b: BuildPart = end_endpoint.get("part")

	var machine_a: Machine = null
	var machine_b: Machine = null
	if part_a != null and is_instance_valid(part_a):
		machine_a = part_a.machine as Machine
	if part_b != null and is_instance_valid(part_b):
		machine_b = part_b.machine as Machine

	var target: Machine = machine_a
	if target == null:
		target = machine_b
	if target == null:
		target = _find_machine_for_placement(start_endpoint.get("point", Vector2.ZERO))
	if target == null:
		target = _create_machine()

	if target.state != Machine.State.CONSTRUCTION:
		target.enter_edit_mode()

	if machine_a != null and machine_b != null and machine_a != machine_b:
		if target == machine_a:
			if machine_b.state != Machine.State.CONSTRUCTION:
				machine_b.enter_edit_mode()
			machine_a._absorb_other_machine_if_needed(part_b, part_a)
		elif target == machine_b:
			if machine_a.state != Machine.State.CONSTRUCTION:
				machine_a.enter_edit_mode()
			machine_b._absorb_other_machine_if_needed(part_a, part_b)
		else:
			if machine_b.state != Machine.State.CONSTRUCTION:
				machine_b.enter_edit_mode()
			machine_a._absorb_other_machine_if_needed(part_b, part_a)
			target = machine_a

	return target


func _make_wire_preview_dot() -> Node2D:
	var dot := preload("res://ui_knot.gd").new()
	dot.z_index = 31
	dot.visible = false
	dot.fill_color = Color(1.0, 0.82, 0.12, 0.75)
	return dot


func _begin_wire_placement() -> void:
	_cancel_preview()
	_cancel_rope_placement()
	_cancel_pipe_placement()
	_set_hovered_rope(null)
	_set_active_part(null)
	_try_enter_edit_mode_at_mouse(false)

	if player_wallet.dollars < COST_WIRE and not _prepaid_wire:
		print("Insufficient Funds!")
		return

	wire_placing = true
	wire_start_endpoint = {}
	_update_hint_label()


func _begin_power_wire_placement() -> void:
	_begin_wire_placement()


func _cancel_wire_placement() -> void:
	wire_placing = false
	wire_start_endpoint = {}
	if _wire_preview != null:
		_wire_preview.show_line = false
		_wire_preview.queue_redraw()
	if _wire_preview_dot_a != null:
		_wire_preview_dot_a.visible = false
	if _wire_preview_dot_b != null:
		_wire_preview_dot_b.visible = false
	_update_hint_label()


func _cancel_power_wire_placement() -> void:
	_cancel_wire_placement()


func _undo_wire_first_anchor() -> void:
	wire_start_endpoint = {}
	_update_wire_preview()
	_update_hint_label()


func _handle_wire_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_cancel_wire_placement()
			return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			get_viewport().set_input_as_handled()
			_wire_color_index = (_wire_color_index + 1) % SignalWireScript.COSMETIC_COLORS.size()
			_update_wire_preview()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			get_viewport().set_input_as_handled()
			_wire_color_index = (
				(_wire_color_index - 1 + SignalWireScript.COSMETIC_COLORS.size())
				% SignalWireScript.COSMETIC_COLORS.size()
			)
			_update_wire_preview()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_commit_wire_click(get_global_mouse_position())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			if wire_start_endpoint.is_empty():
				_cancel_wire_placement()
			else:
				_undo_wire_first_anchor()


func _part_from_wire_endpoint(endpoint: Dictionary) -> BuildPart:
	var part_id: int = endpoint.get("part_id", 0)
	if part_id != 0:
		var from_id := SignalWireScript.part_from_id(part_id)
		if from_id != null:
			return from_id
	var part: BuildPart = endpoint.get("part")
	if part != null and is_instance_valid(part):
		return part
	return null


func _rope_from_wire_endpoint(endpoint: Dictionary) -> Rope:
	var rope_id: int = endpoint.get("rope_id", 0)
	if rope_id != 0:
		var from_id := RopeScript.rope_from_id(rope_id)
		if from_id != null:
			return from_id
	var rope: Rope = endpoint.get("rope")
	if rope != null and is_instance_valid(rope):
		return rope
	return null


func _wire_preview_color(invalid: bool = false) -> Color:
	if invalid:
		return SignalWireScript.WIRE_COLOR_INVALID
	var base: Color = SignalWireScript.COSMETIC_COLORS[
		_wire_color_index % SignalWireScript.COSMETIC_COLORS.size()
	]
	base.a = 0.72
	return base


func _resolve_unified_wire_output(world_pos: Vector2) -> Dictionary:
	var signal_hit := SignalWireScript.resolve_output_endpoint(world_pos)
	var power_hit := PowerWireScript.resolve_output_endpoint(world_pos)
	if signal_hit.is_empty() and power_hit.is_empty():
		return {}
	if signal_hit.is_empty():
		power_hit["link_kind"] = "power"
		return power_hit
	if power_hit.is_empty():
		signal_hit["link_kind"] = "signal"
		return signal_hit
	var sig_dist := world_pos.distance_squared_to(signal_hit.get("point", world_pos))
	var pwr_dist := world_pos.distance_squared_to(power_hit.get("point", world_pos))
	if pwr_dist < sig_dist:
		power_hit["link_kind"] = "power"
		return power_hit
	signal_hit["link_kind"] = "signal"
	return signal_hit


func _resolve_unified_wire_input(world_pos: Vector2, link_kind: String) -> Dictionary:
	if link_kind == "power":
		return PowerWireScript.resolve_input_endpoint(world_pos)
	return SignalWireScript.resolve_input_endpoint(world_pos)


func _wire_placement_error(source: Dictionary, target: Dictionary) -> String:
	if str(source.get("link_kind", "signal")) == "power":
		return PowerWireScript.placement_error(source, target)
	return SignalWireScript.placement_error(source, target)


func _wire_start_point(endpoint: Dictionary, start_part: BuildPart) -> Vector2:
	if endpoint.has("point"):
		return endpoint.get("point")
	if str(endpoint.get("link_kind", "signal")) == "power":
		return start_part.get_power_port_out_world()
	return start_part.get_signal_port_out_world()


func _apply_wire_color(wire: Node2D) -> void:
	if wire == null:
		return
	wire.set("cosmetic_color_index", _wire_color_index)


func _update_wire_preview() -> void:
	if _wire_preview == null:
		return

	var mouse := get_global_mouse_position()
	_wire_preview.show_line = false

	if wire_start_endpoint.is_empty():
		var hover_out := _resolve_unified_wire_output(mouse)
		if _wire_preview_dot_a != null:
			_wire_preview_dot_a.visible = not hover_out.is_empty()
			if not hover_out.is_empty():
				_wire_preview_dot_a.global_position = hover_out.get("point", mouse)
		if _wire_preview_dot_b != null:
			_wire_preview_dot_b.visible = false
		_wire_preview.queue_redraw()
		return

	var start_part := _part_from_wire_endpoint(wire_start_endpoint)
	if start_part == null:
		wire_start_endpoint = {}
		_update_wire_preview()
		return

	var link_kind := str(wire_start_endpoint.get("link_kind", "signal"))
	var start_point := _wire_start_point(wire_start_endpoint, start_part)
	var end_resolved := _resolve_unified_wire_input(mouse, link_kind)

	if _wire_preview_dot_a != null:
		_wire_preview_dot_a.visible = true
		_wire_preview_dot_a.global_position = start_point

	if end_resolved.is_empty():
		if _wire_preview_dot_b != null:
			_wire_preview_dot_b.visible = false
		_wire_preview.queue_redraw()
		return

	var end_point: Vector2 = end_resolved.get("point", mouse)
	var err := _wire_placement_error(wire_start_endpoint, end_resolved)

	_wire_preview.show_line = true
	_wire_preview.from_world = start_point
	_wire_preview.to_world = end_point
	_wire_preview.line_color = _wire_preview_color(not err.is_empty())

	if _wire_preview_dot_b != null:
		_wire_preview_dot_b.visible = true
		_wire_preview_dot_b.global_position = end_point

	_wire_preview.queue_redraw()


func _commit_wire_click(world_pos: Vector2) -> void:
	if wire_start_endpoint.is_empty():
		var resolved_start := _resolve_unified_wire_output(world_pos)
		if resolved_start.is_empty():
			print("Click an output port to start the wire.")
			return
		wire_start_endpoint = resolved_start
		_update_wire_preview()
		_update_hint_label()
		return

	if player_wallet.dollars < COST_WIRE and not _prepaid_wire:
		print("Insufficient Funds!")
		_cancel_wire_placement()
		return

	var link_kind := str(wire_start_endpoint.get("link_kind", "signal"))
	var end_resolved := _resolve_unified_wire_input(world_pos, link_kind)
	var err := _wire_placement_error(wire_start_endpoint, end_resolved)
	if not err.is_empty():
		print(err)
		_update_wire_preview()
		return

	var source_part := _part_from_wire_endpoint(wire_start_endpoint)
	if source_part == null:
		print("Wire anchors are gone — place the wire again.")
		_cancel_wire_placement()
		return

	var wire: Node2D = null
	var machine: Machine = null

	if link_kind == "power":
		var target_part := _part_from_wire_endpoint(end_resolved)
		if target_part == null:
			print("Wire needs a power input port.")
			_update_wire_preview()
			return
		if PowerWireScript.wire_exists_between(source_part, target_part):
			print("That wire is already connected.")
			_update_wire_preview()
			return
		machine = _unify_machines_for_wire(source_part, target_part)
		wire = PowerWireScript.create_between(self, source_part, target_part, machine)
		if wire == null:
			print("Wire failed — check power ports.")
			_update_wire_preview()
			return
		_apply_wire_color(wire)
		if not _prepaid_wire:
			_charge_purchase(COST_WIRE, machine)
		_prepaid_wire = false
		machine.register_power_wire(wire)
		active_machine = machine
		_cancel_wire_placement()
		return

	var target_rope := _rope_from_wire_endpoint(end_resolved)
	var target_part := _part_from_wire_endpoint(end_resolved)

	if target_rope != null:
		var rope_anchor: int = int(end_resolved.get("rope_anchor", 0))
		if SignalWireScript.wire_exists_between_lever_and_rope(
			source_part, target_rope, rope_anchor
		):
			print("That wire is already connected.")
			_update_wire_preview()
			return
		machine = _unify_machines_for_wire_to_rope(source_part, target_rope)
		wire = SignalWireScript.create_between_lever_and_rope(
			self,
			source_part,
			target_rope,
			rope_anchor,
			machine
		)
	elif target_part != null:
		if SignalWireScript.wire_exists_between(source_part, target_part):
			print("That wire is already connected.")
			_update_wire_preview()
			return
		machine = _unify_machines_for_wire(source_part, target_part)
		wire = SignalWireScript.create_between(
			self,
			source_part,
			target_part,
			machine
		)
	else:
		print("Wire needs a valid input port or rope end knot.")
		_update_wire_preview()
		return

	if wire == null:
		print("Wire failed — check output and target ports.")
		_update_wire_preview()
		return

	_apply_wire_color(wire)
	if not _prepaid_wire:
		_charge_purchase(COST_WIRE, machine)
	else:
		_consume_inventory_pending()
	_prepaid_wire = false
	machine.register_signal_wire(wire)
	active_machine = machine
	_cancel_wire_placement()


func _begin_pipe_placement() -> void:
	_cancel_preview()
	_cancel_rope_placement()
	_cancel_wire_placement()
	_cancel_power_wire_placement()
	_set_active_part(null)
	_try_enter_edit_mode_at_mouse(false)
	if player_wallet.dollars < COST_PIPE and not _prepaid_pipe:
		print("Insufficient Funds!")
		return
	pipe_placing = true
	pipe_start_endpoint = {}
	_update_hint_label()


func _cancel_pipe_placement() -> void:
	pipe_placing = false
	pipe_start_endpoint = {}
	_clear_link_preview()
	_update_hint_label()


func _handle_pipe_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_cancel_pipe_placement()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_commit_pipe_click(get_global_mouse_position())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			if pipe_start_endpoint.is_empty():
				_cancel_pipe_placement()
			else:
				pipe_start_endpoint = {}
				_update_pipe_preview()


func _update_pipe_preview() -> void:
	_update_link_preview(
		pipe_start_endpoint,
		Callable(PipeLinkScript, "resolve_output_endpoint"),
		Callable(PipeLinkScript, "resolve_input_endpoint"),
		Callable(PipeLinkScript, "placement_error"),
		Color(0.25, 0.95, 0.66, 0.9),
		Color(0.95, 0.22, 0.15, 0.88)
	)


func _commit_pipe_click(world_pos: Vector2) -> void:
	if pipe_start_endpoint.is_empty():
		var start := PipeLinkScript.resolve_output_endpoint(world_pos)
		if start.is_empty():
			print("Click a green output port on a tank or pump.")
			return
		pipe_start_endpoint = start
		_update_pipe_preview()
		_update_hint_label()
		return
	if player_wallet.dollars < COST_PIPE and not _prepaid_pipe:
		print("Insufficient Funds!")
		_cancel_pipe_placement()
		return
	var end := PipeLinkScript.resolve_input_endpoint(world_pos)
	var err := PipeLinkScript.placement_error(pipe_start_endpoint, end)
	if not err.is_empty():
		print(err)
		_update_pipe_preview()
		return
	var source_part := PipeLinkScript.part_from_id(pipe_start_endpoint.get("part_id", 0))
	var target_part := PipeLinkScript.part_from_id(end.get("part_id", 0))
	if source_part == null or target_part == null:
		print("Pipe anchors are gone — place the pipe again.")
		_cancel_pipe_placement()
		return
	if PipeLinkScript.pipe_exists_between(source_part, target_part):
		print("That pipe is already connected.")
		return
	var machine := _unify_machines_for_wire(source_part, target_part)
	var pipe := PipeLinkScript.create_between(self, source_part, target_part, machine)
	if pipe == null:
		print("Pipe failed — check green ports.")
		return
	if not _prepaid_pipe:
		_charge_purchase(COST_PIPE, machine)
	else:
		_consume_inventory_pending()
	_prepaid_pipe = false
	machine.register_pipe(pipe)
	active_machine = machine
	_cancel_pipe_placement()


func _clear_link_preview() -> void:
	if _wire_preview != null:
		_wire_preview.show_line = false
		_wire_preview.queue_redraw()
	if _wire_preview_dot_a != null:
		_wire_preview_dot_a.visible = false
	if _wire_preview_dot_b != null:
		_wire_preview_dot_b.visible = false


func _update_link_preview(
	start_endpoint: Dictionary,
	resolve_output: Callable,
	resolve_input: Callable,
	placement_error: Callable,
	ok_color: Color,
	bad_color: Color
) -> void:
	if _wire_preview == null:
		return
	var mouse := get_global_mouse_position()
	_wire_preview.show_line = false
	if start_endpoint.is_empty():
		var hover_out: Dictionary = resolve_output.call(mouse)
		if _wire_preview_dot_a != null:
			_wire_preview_dot_a.visible = not hover_out.is_empty()
			if not hover_out.is_empty():
				_wire_preview_dot_a.global_position = hover_out.get("point", mouse)
		if _wire_preview_dot_b != null:
			_wire_preview_dot_b.visible = false
		_wire_preview.queue_redraw()
		return
	var start_point: Vector2 = start_endpoint.get("point", mouse)
	var end_resolved: Dictionary = resolve_input.call(mouse)
	if _wire_preview_dot_a != null:
		_wire_preview_dot_a.visible = true
		_wire_preview_dot_a.global_position = start_point
	if end_resolved.is_empty():
		if _wire_preview_dot_b != null:
			_wire_preview_dot_b.visible = false
		_wire_preview.queue_redraw()
		return
	var end_point: Vector2 = end_resolved.get("point", mouse)
	var err: String = placement_error.call(start_endpoint, end_resolved)
	var preview_color := ok_color
	if not err.is_empty():
		preview_color = bad_color
	preview_color.a = 0.72
	_wire_preview.show_line = true
	_wire_preview.from_world = start_point
	_wire_preview.to_world = end_point
	_wire_preview.line_color = preview_color
	if _wire_preview_dot_b != null:
		_wire_preview_dot_b.visible = true
		_wire_preview_dot_b.global_position = end_point
	_wire_preview.queue_redraw()


func _unify_machines_for_wire(source_part: BuildPart, target_part: BuildPart) -> Machine:
	var machine_a := source_part.machine as Machine if source_part != null else null
	var machine_b := target_part.machine as Machine if target_part != null else null

	var target: Machine = machine_a
	if target == null:
		target = machine_b
	if target == null:
		target = _create_machine()

	if target.state != Machine.State.CONSTRUCTION:
		target.enter_edit_mode()

	if machine_a != null and machine_b != null and machine_a != machine_b:
		if target == machine_a:
			if machine_b.state != Machine.State.CONSTRUCTION:
				machine_b.enter_edit_mode()
			machine_a._absorb_other_machine_if_needed(target_part, source_part)
		elif target == machine_b:
			if machine_a.state != Machine.State.CONSTRUCTION:
				machine_a.enter_edit_mode()
			machine_b._absorb_other_machine_if_needed(source_part, target_part)
		else:
			if machine_b.state != Machine.State.CONSTRUCTION:
				machine_b.enter_edit_mode()
			machine_a._absorb_other_machine_if_needed(target_part, source_part)
			target = machine_a

	return target


func _unify_machines_for_wire_to_rope(source_part: BuildPart, target_rope: Rope) -> Machine:
	var machine_a := source_part.machine as Machine if source_part != null else null
	var machine_b := target_rope.machine as Machine if target_rope != null else null

	var target: Machine = machine_a
	if target == null:
		target = machine_b
	if target == null:
		target = _create_machine()

	if target.state != Machine.State.CONSTRUCTION:
		target.enter_edit_mode()

	if machine_a != null and machine_b != null and machine_a != machine_b:
		var bridge := _rope_endpoint_on_machine(target_rope, machine_b)
		if target == machine_a:
			if machine_b.state != Machine.State.CONSTRUCTION:
				machine_b.enter_edit_mode()
			if bridge != null:
				machine_a._absorb_other_machine_if_needed(bridge, source_part)
		elif target == machine_b:
			if machine_a.state != Machine.State.CONSTRUCTION:
				machine_a.enter_edit_mode()
			if bridge != null:
				machine_b._absorb_other_machine_if_needed(source_part, bridge)
		else:
			if machine_b.state != Machine.State.CONSTRUCTION:
				machine_b.enter_edit_mode()
			if bridge != null:
				machine_a._absorb_other_machine_if_needed(bridge, source_part)
			target = machine_a

	if target_rope.machine != target:
		target.register_rope(target_rope)
		if target_rope.has_method("reassign_machine"):
			target_rope.reassign_machine(target)

	return target


func _rope_endpoint_on_machine(rope: Rope, machine: Machine) -> BuildPart:
	if rope == null or machine == null:
		return null
	for part in rope.get_endpoint_parts():
		if part != null and part.machine == machine:
			return part
	return null


func _merge_all_rope_machines_into(target: Machine) -> void:
	if target == null:
		return

	var guard := 0
	while guard < 16:
		guard += 1
		var merged := false

		for node in get_tree().get_nodes_in_group("ropes"):
			var rope := node as Rope
			if rope == null or not rope.has_method("get_endpoint_parts"):
				continue

			var endpoints: Array[BuildPart] = rope.get_endpoint_parts()
			if endpoints.size() < 2:
				continue

			var local_part: BuildPart = null
			var foreign_part: BuildPart = null

			for part in endpoints:
				if part.machine == target:
					local_part = part
				elif part.machine != null and part.machine != target:
					foreign_part = part

			if local_part != null and foreign_part != null:
				var foreign_machine := foreign_part.machine as Machine
				if (
					foreign_machine != null
					and foreign_machine != target
					and foreign_machine.state != Machine.State.CONSTRUCTION
				):
					foreign_machine.enter_edit_mode()
				target._absorb_other_machine_if_needed(foreign_part, local_part)
				merged = true

		if not merged:
			break


func _prune_selection() -> void:
	var kept: Array[BuildPart] = []
	for part in _selected_parts:
		if is_instance_valid(part):
			kept.append(part)
	_selected_parts = kept
	if active_part != null and not is_instance_valid(active_part):
		active_part = _selected_parts.back() if not _selected_parts.is_empty() else null


func _sync_fusion_marker_visibility() -> void:
	for node in get_tree().get_nodes_in_group("machines"):
		var machine := node as Machine
		if machine == null:
			continue
		machine.update_marker_visibility_for_selection(_selected_parts)


func _clear_selection() -> void:
	for part in _selected_parts:
		if is_instance_valid(part):
			part.set_selected(false)
	_selected_parts.clear()
	active_part = null
	_sync_fusion_marker_visibility()


func _set_exclusive_selection(part: BuildPart) -> void:
	_clear_selection()
	if part == null or not is_instance_valid(part):
		return
	_selected_parts.append(part)
	part.set_selected(true)
	active_part = part
	var machine := part.machine as Machine
	if machine != null:
		active_machine = machine
	_sync_fusion_marker_visibility()


func _toggle_part_in_selection(part: BuildPart) -> void:
	if part == null or not is_instance_valid(part):
		return
	var idx := _selected_parts.find(part)
	if idx >= 0:
		part.set_selected(false)
		_selected_parts.remove_at(idx)
		if active_part == part:
			active_part = _selected_parts.back() if not _selected_parts.is_empty() else null
	else:
		_selected_parts.append(part)
		part.set_selected(true)
		active_part = part
		var machine := part.machine as Machine
		if machine != null:
			active_machine = machine
	_sync_fusion_marker_visibility()


func _set_active_part(part: BuildPart) -> void:
	if part == null:
		_clear_selection()
	else:
		_set_exclusive_selection(part)


func _begin_group_drag(anchor: BuildPart, mouse: Vector2) -> void:
	_prune_selection()
	if anchor not in _selected_parts:
		_set_exclusive_selection(anchor)
	for part in _selected_parts:
		if is_instance_valid(part):
			part.clear_edge_snap_rotation_memory()
	_dragging_part = true
	_drag_offset = anchor.global_position - mouse
	_drag_group_starts.clear()
	for part in _selected_parts:
		if is_instance_valid(part):
			_drag_group_starts[part.get_instance_id()] = part.global_position


func _apply_group_drag(anchor: BuildPart, mouse: Vector2) -> void:
	if not is_instance_valid(anchor):
		return
	var anchor_pos := mouse + _drag_offset
	var anchor_id := anchor.get_instance_id()
	var anchor_start: Vector2 = _drag_group_starts.get(anchor_id, anchor.global_position)
	var delta := anchor_pos - anchor_start
	for part in _selected_parts:
		if not is_instance_valid(part):
			continue
		var start: Vector2 = _drag_group_starts.get(part.get_instance_id(), part.global_position)
		_apply_drag_placement(part, start + delta)


func _delete_selected_parts() -> void:
	_prune_selection()
	if _selected_parts.is_empty():
		return

	var doomed: Array[BuildPart] = []
	for part in _selected_parts:
		if is_instance_valid(part):
			doomed.append(part)
	_clear_selection()
	_dragging_part = false
	_dragging_resize = false
	_resize_handle = BuildPart.ResizeHandle.NONE
	_drag_group_starts.clear()

	for part in doomed:
		var machine := part.machine as Machine
		if machine != null and machine.state != Machine.State.CONSTRUCTION:
			machine.enter_edit_mode()
		if machine != null and is_instance_valid(machine):
			machine.remove_part(part)
		elif is_instance_valid(part):
			part.queue_free()

	active_machine = null


func _delete_hovered_wire() -> void:
	if _hovered_wire == null or not is_instance_valid(_hovered_wire):
		return

	var machine := _hovered_wire.get("machine") as Machine
	if machine != null and machine.state != Machine.State.CONSTRUCTION:
		machine.enter_edit_mode()

	_hovered_wire.call("remove")
	_set_hovered_wire(null)


func _delete_hovered_pipe() -> void:
	if _hovered_pipe == null or not is_instance_valid(_hovered_pipe):
		return
	var machine := _hovered_pipe.get("machine") as Machine
	if machine != null and machine.state != Machine.State.CONSTRUCTION:
		machine.enter_edit_mode()
	_hovered_pipe.call("remove")
	_set_hovered_pipe(null)


func _machine_at_mouse() -> Machine:
	var mouse := get_global_mouse_position()
	var part := BuildPart.find_under_mouse(mouse, true)
	if part != null:
		var machine := part.machine as Machine
		if machine != null and not machine.parts.is_empty():
			return machine

	var best: Machine = null
	var best_dist := 48.0

	for node in get_tree().get_nodes_in_group("machines"):
		var machine := node as Machine
		if machine == null or machine.parts.is_empty():
			continue

		var dist := machine.distance_to_position(mouse)
		if dist <= best_dist:
			best_dist = dist
			best = machine

	return best


func _try_enter_edit_mode_at_mouse(announce: bool = true) -> bool:
	var machine := _machine_at_mouse()
	if machine == null:
		if announce:
			print("No machine nearby — build something first or move closer.")
		return false

	if machine.state != Machine.State.CONSTRUCTION:
		machine.enter_edit_mode()

	active_machine = machine
	_update_hint_label()
	return true


func _try_edit_released_machine_at_mouse() -> bool:
	var machine := _machine_at_mouse()
	if machine == null:
		return false
	if machine.state == Machine.State.CONSTRUCTION:
		return false

	machine.enter_edit_mode()
	active_machine = machine
	_update_hint_label()
	return true


func _scaled_part_cost(base_cost: float, part: BuildPart) -> float:
	return base_cost * part.get_material_scale()


func _refresh_pending_cost() -> void:
	if current_preview_node == null:
		pending_cost = 0.0
		return
	pending_cost = _scaled_part_cost(pending_base_cost, current_preview_node)
	_update_hint_label()


func _resolve_part_scene_path(part: BuildPart) -> String:
	if part == null:
		return ""
	if part.scene_file_path != "":
		return part.scene_file_path
	var script_path := ""
	if part.get_script() != null:
		script_path = part.get_script().resource_path
	match script_path:
		"res://powered_wheel.gd":
			return "res://powered_wheel.tscn"
		"res://lever_trigger.gd":
			return "res://lever_trigger.tscn"
		"res://trampoline.gd":
			return "res://trampoline.tscn"
		"res://propulsion.gd":
			return "res://propulsion.tscn"
		"res://fin.gd":
			return "res://fin.tscn"
		"res://propeller_part.gd":
			return "res://propeller.tscn"
		"res://pump_part.gd":
			return "res://pump.tscn"
		"res://magnet_part.gd":
			return "res://magnet.tscn"
		"res://stabilizer_part.gd":
			return "res://stabilizer.tscn"
		"res://winch_part.gd":
			return "res://winch.tscn"
		"res://light_sensor_part.gd":
			return "res://light_sensor.tscn"
		"res://parachute_part.gd":
			return "res://parachute.tscn"
		"res://altitude_trigger.gd":
			return "res://altitude_trigger.tscn"
		"res://seat_part.gd":
			return "res://seat.tscn"
		"res://landing_leg.gd":
			return "res://landing_leg.tscn"
		"res://resource_tank.gd":
			return "res://oxidizer_tank.tscn" if str(part.get("resource_kind")) == "oxidizer" else "res://fuel_tank.tscn"
		"res://power_producer.gd":
			match str(part.get("producer_kind")):
				"battery":
					return "res://battery.tscn"
				"solar":
					return "res://solar_panel.tscn"
				"hand_crank":
					return "res://hand_crank.tscn"
				_:
					return "res://generator.tscn"
	if part is WheelPart:
		return "res://wheel.tscn"
	if part is LeverTriggerPart:
		return "res://lever_trigger.tscn"
	if part is TrampolinePart:
		return "res://trampoline.tscn"
	if part is PropulsionPart:
		return "res://propulsion.tscn"
	if part is FinPart:
		return "res://fin.tscn"
	if part is LadderPart:
		return "res://ladder.tscn"
	if part is DoorPart:
		return "res://door.tscn"
	return ""


func _base_cost_for_scene_path(scene_path: String) -> float:
	return float(SCENE_COSTS.get(scene_path, 0.0))


func _packed_scene_for_path(scene_path: String) -> PackedScene:
	if scene_path.is_empty():
		return null
	var cached: PackedScene = SCENE_PACKED.get(scene_path, null) as PackedScene
	if cached != null:
		return cached
	if ResourceLoader.exists(scene_path):
		return load(scene_path) as PackedScene
	return null


func _base_cost_for_part(part: BuildPart) -> float:
	return _base_cost_for_scene_path(_resolve_part_scene_path(part))


func _parts_for_copy() -> Array[BuildPart]:
	_prune_selection()
	if not _selected_parts.is_empty():
		return _selected_parts.duplicate()
	if active_part != null and is_instance_valid(active_part):
		return [active_part]
	var under := BuildPart.find_under_mouse(get_global_mouse_position(), true)
	if under != null:
		return [under]
	return []


func _selection_centroid(parts: Array[BuildPart]) -> Vector2:
	if parts.is_empty():
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for part in parts:
		if is_instance_valid(part):
			sum += part.global_position
	return sum / float(parts.size())


func _copy_selection_to_clipboard() -> void:
	var parts := _parts_for_copy()
	if parts.is_empty():
		print("Nothing selected to copy.")
		return

	var entries: Array = []
	var anchor := _selection_centroid(parts)
	for part in parts:
		if not is_instance_valid(part):
			continue
		var scene_path := _resolve_part_scene_path(part)
		if scene_path.is_empty():
			continue
		entries.append({
			"scene_path": scene_path,
			"state": part.export_placement_state(),
			"offset": part.global_position - anchor,
		})

	if entries.is_empty():
		print("Cannot copy selection.")
		return

	_part_clipboard = {"parts": entries}
	var n := entries.size()
	print("Copied ", n, " part", "" if n == 1 else "s", ".")


func _paste_from_clipboard() -> void:
	if _part_clipboard.is_empty():
		return
	if _part_clipboard.has("parts"):
		_paste_part_group(_part_clipboard["parts"] as Array)
		return
	_paste_single_as_preview()


func _paste_single_as_preview() -> void:
	var scene_path := str(_part_clipboard.get("scene_path", ""))
	var scene := _packed_scene_for_path(scene_path)
	var base_cost := _base_cost_for_scene_path(scene_path)
	if scene == null or base_cost <= 0.0:
		return
	_begin_part_preview(scene, base_cost)
	if current_preview_node == null:
		return
	current_preview_node.apply_placement_state(_part_clipboard)
	current_preview_node.global_position = get_global_mouse_position()
	_refresh_pending_cost()


func _paste_part_group(entries: Array) -> void:
	if entries.is_empty():
		return

	_cancel_preview()
	_try_enter_edit_mode_at_mouse(false)

	var mouse := get_global_mouse_position()
	var total_cost := 0.0
	var planned: Array = []

	for entry in entries:
		if not entry is Dictionary:
			continue
		var item: Dictionary = entry
		var scene_path := str(item.get("scene_path", ""))
		var scene := _packed_scene_for_path(scene_path)
		var base_cost := _base_cost_for_scene_path(scene_path)
		if scene == null or base_cost <= 0.0:
			continue
		var state: Dictionary = item.get("state", {})
		var offset: Vector2 = item.get("offset", Vector2.ZERO)
		var clone := scene.instantiate() as BuildPart
		clone.apply_placement_state(state)
		var cost := _scaled_part_cost(base_cost, clone)
		total_cost += cost
		var pos := mouse + offset
		clone.lock_placement(pos, clone.rotation)
		planned.append({"part": clone, "pos": pos, "rot": clone.rotation, "cost": cost})

	if planned.is_empty():
		return
	if player_wallet.dollars < total_cost:
		print("Insufficient Funds! Need $", _format_cost(total_cost))
		for item in planned:
			(item["part"] as BuildPart).queue_free()
		return

	_clear_selection()
	var pasted: Array[BuildPart] = []
	for item in planned:
		var part: BuildPart = item["part"]
		add_child(part)
		if not _place_part_in_machine(part, item["pos"], item["rot"], item["cost"], false):
			part.queue_free()
		else:
			pasted.append(part)

	for part in pasted:
		_selected_parts.append(part)
		part.set_selected(true)
	if not pasted.is_empty():
		active_part = pasted[0]

	_sync_fusion_marker_visibility()
	print("Pasted ", pasted.size(), " part", "" if pasted.size() == 1 else "s", ".")
	_update_hint_label()


func _begin_resize_drag(part: BuildPart, handle: BuildPart.ResizeHandle) -> void:
	_dragging_resize = true
	_resize_handle = handle
	_resize_anchor_world = part.get_resize_anchor_world(handle)
	_resize_start_scale = part.get_material_scale()
	_resize_billed_base_cost = _base_cost_for_part(part)


func _finish_resize_drag() -> void:
	var resized: BuildPart = null
	if current_preview_node != null:
		resized = current_preview_node
	elif active_part != null and is_instance_valid(active_part):
		resized = active_part

	_dragging_resize = false
	_resize_handle = BuildPart.ResizeHandle.NONE

	if resized == null:
		return

	resized._sync_physics_state()

	if current_preview_node != null:
		_refresh_pending_cost()
	else:
		_settle_resize_cost(resized)
		var machine := resized.machine as Machine
		if machine != null:
			machine.refresh_part_connections(resized)
		_sync_fusion_marker_visibility()


func _settle_resize_cost(part: BuildPart) -> void:
	if _resize_billed_base_cost <= 0.0:
		return
	var machine := part.machine as Machine
	if machine == null or machine.state != Machine.State.CONSTRUCTION:
		return

	var new_scale := part.get_material_scale()
	var delta := _resize_billed_base_cost * (new_scale - _resize_start_scale)
	if is_zero_approx(delta):
		return

	if delta > 0.0 and player_wallet.dollars < delta:
		print("Insufficient Funds — reverting resize.")
		_revert_part_material_scale(part, _resize_start_scale)
		return

	_charge_purchase(delta, machine)
	if delta < 0.0:
		print("Resize refund: $", snapped(-delta, 0.1))
	elif delta > 0.0:
		print("Resize cost: $", snapped(delta, 0.1))


func _revert_part_material_scale(part: BuildPart, target_scale: float) -> void:
	var current := part.get_material_scale()
	if current <= 0.0 or target_scale <= 0.0:
		return
	part.multiply_material_scale(target_scale / current)
	part._sync_physics_state()
	var machine := part.machine as Machine
	if machine != null:
		machine.refresh_part_connections(part)
	_sync_fusion_marker_visibility()


func _preview_wheel_scale(grow: bool) -> void:
	if current_preview_node == null or not current_preview_node.can_resize():
		return
	var mult := PREVIEW_SCALE_STEP if grow else 1.0 / PREVIEW_SCALE_STEP
	current_preview_node.multiply_material_scale(mult)
	_refresh_pending_cost()


func _format_cost(cost: float) -> String:
	return str(snapped(cost, 0.1))


func _print_placement_failure(part: BuildPart) -> void:
	if part is WheelPart:
		print("Could not place wheel — press the hub into a beam or frame.")
	elif part is LadderPart or part is DoorPart:
		print("Could not place — snap the outside face to a beam edge (green preview).")
	else:
		print("Could not place — use connection points, not inside other parts.")


func _ensure_construction_edit_for_part(part: BuildPart) -> Machine:
	var machine := part.machine as Machine
	if machine != null and machine.state != Machine.State.CONSTRUCTION:
		machine.enter_edit_mode()
	if machine == null or not is_instance_valid(machine):
		if not _try_enter_edit_mode_at_mouse(false):
			return null
		machine = active_machine
	if machine == null:
		return null
	active_machine = machine
	return machine


func _place_part_in_machine(
	part: BuildPart,
	place_pos: Vector2,
	place_rot: float,
	cost: float,
	select_after: bool = true,
	snap_partner: BuildPart = null
) -> bool:
	if not _preview_is_prepaid and player_wallet.dollars < cost:
		print("Insufficient Funds!")
		return false

	if not BuildPart.placement_is_valid(part, place_pos, place_rot):
		_print_placement_failure(part)
		return false

	var connect_target: BuildPart = snap_partner
	if connect_target == null and part.requires_edge_snap_placement():
		var cursor := get_global_mouse_position()
		var hint_rot := part.get_edge_snap_hint_rotation()
		var snap := BuildPart.try_edge_snap_placement(part, cursor, hint_rot, cursor)
		if not snap.get("valid", false):
			print("Could not place — keep the cursor on the outside face of the beam.")
			return false
		place_pos = snap.get("position", place_pos)
		if part.uses_edge_snap_hint_rotation():
			place_rot = hint_rot
		else:
			place_rot = snap.get("rotation", place_rot)
		connect_target = snap.get("partner") as BuildPart
	elif connect_target == null:
		connect_target = BuildPart.find_overlap_partner(place_pos, place_rot, part)

	if not _preview_is_prepaid and cost > 0.0:
		_charge_purchase(cost, active_machine)
	elif _inventory_slot_pending >= 0:
		part_inventory.remove_from_slot(_inventory_slot_pending)
		_inventory_slot_pending = -1
	_preview_is_prepaid = false
	_prepaid_item_id = ""

	part.mode = BuildPart.PartMode.CONSTRUCTION
	part.collision_layer = BuildPart.LAYER_BUILD
	part.collision_mask = BuildPart.MASK_CONSTRUCTION
	for child in part.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = false

	var machine: Machine = null
	if (
		connect_target != null
		and is_instance_valid(connect_target.machine)
		and connect_target.machine.has_method("add_part")
	):
		machine = connect_target.machine as Machine
	if machine == null:
		machine = _find_machine_for_placement(place_pos, part, place_rot)

	if machine == null:
		machine = _create_machine()
		machine.add_part(part, true, connect_target, place_pos, place_rot, true)
	elif machine.state == Machine.State.LIVE:
		machine.enter_edit_mode()
		machine.add_part(part, false, connect_target, place_pos, place_rot, true)
	else:
		machine.add_part(part, false, connect_target, place_pos, place_rot, true)

	active_machine = machine
	if contracts != null:
		contracts.bind_machine(machine)
	if select_after:
		_set_active_part(part)
	return true


func _begin_part_preview(item_scene: PackedScene, cost: float) -> void:
	_cancel_rope_placement()
	_cancel_wire_placement()
	_cancel_power_wire_placement()
	_cancel_pipe_placement()
	_set_hovered_rope(null)
	_clear_selection()

	if current_preview_node != null:
		_cancel_preview()

	if not _preview_is_prepaid and player_wallet.dollars < cost:
		print("Insufficient Funds!")
		return

	pending_base_cost = cost
	pending_cost = cost
	var inst := item_scene.instantiate()
	if inst == null:
		push_error("Could not instantiate part preview.")
		_clear_pending_placement()
		return
	if not inst is BuildPart:
		inst.queue_free()
		push_error("Part scene must extend BuildPart.")
		_clear_pending_placement()
		return
	current_preview_node = inst as BuildPart
	add_child(current_preview_node)
	current_preview_node.set_ghost_preview(true)
	current_preview_node.set_selected(true)
	current_preview_node.clear_edge_snap_rotation_memory()
	_preview_edge_rot = current_preview_node.rotation
	_preview_edge_snap_active = false
	_preview_snap_partner = null
	_preview_can_place = false
	_refresh_pending_cost()


func _try_interact_fusion_marker(event: InputEvent) -> bool:
	if not event is InputEventMouseButton:
		return false
	var mouse := event as InputEventMouseButton
	if not mouse.pressed:
		return false
	var scroll: bool = (
		mouse.button_index == MOUSE_BUTTON_WHEEL_UP
		or mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN
	)
	var click: bool = mouse.button_index == MOUSE_BUTTON_LEFT
	if not scroll and not click:
		return false

	var marker := _get_fusion_marker_at_mouse()
	if marker == null:
		return false

	get_viewport().set_input_as_handled()
	if marker.has_method("cycle_kind"):
		marker.call("cycle_kind")
	_update_hint_label()
	return true


func _get_fusion_marker_at_mouse() -> Node2D:
	for node in get_tree().get_nodes_in_group("machines"):
		var machine := node as Machine
		if machine == null or machine.state != Machine.State.CONSTRUCTION:
			continue
		var marker := machine.get_marker_at_mouse()
		if marker != null:
			return marker
	return null


func _show_snap_edge_preview(snap: Dictionary) -> void:
	if _snap_edge_preview == null:
		return
	var edge_a: Variant = snap.get("edge_a")
	var edge_b: Variant = snap.get("edge_b")
	if edge_a == null or edge_b == null:
		_hide_snap_edge_preview()
		return
	_snap_edge_preview.points = PackedVector2Array([edge_a as Vector2, edge_b as Vector2])
	_snap_edge_preview.visible = true


func _hide_snap_edge_preview() -> void:
	if _snap_edge_preview != null:
		_snap_edge_preview.visible = false


func _nudge_preview_rotation(degrees: float) -> void:
	if current_preview_node == null:
		return
	current_preview_node.rotation_degrees += degrees
	_preview_edge_rot = current_preview_node.rotation
	if _preview_edge_snap_active:
		current_preview_node.note_edge_snap_manual_rotation(_preview_edge_rot)


func _update_part_preview_transform() -> void:
	if current_preview_node == null:
		return

	var mouse := get_global_mouse_position()

	if current_preview_node.requires_edge_snap_placement():
		var snap := BuildPart.try_edge_snap_placement(
			current_preview_node, mouse, _preview_edge_rot, mouse
		)
		_preview_snap_partner = null
		_preview_can_place = false
		if snap.get("valid", false):
			_preview_edge_snap_active = true
			current_preview_node.apply_edge_snap_result(snap, mouse, _preview_edge_rot)
			_show_snap_edge_preview(snap)
			_preview_snap_partner = snap.get("partner") as BuildPart
			var edge_pos: Vector2 = snap.get("position", current_preview_node.global_position)
			var edge_rot: float = current_preview_node.rotation
			_preview_can_place = BuildPart.placement_is_valid(
				current_preview_node, edge_pos, edge_rot
			)
		else:
			_preview_edge_snap_active = false
			current_preview_node.apply_edge_snap_result(snap, mouse, _preview_edge_rot)
			_hide_snap_edge_preview()
		if _preview_edge_snap_active and _preview_can_place:
			current_preview_node.modulate = Color(0.55, 1.0, 0.65, 0.55)
		else:
			current_preview_node.modulate = Color(1.0, 0.38, 0.32, 0.55)
	else:
		_hide_snap_edge_preview()
		current_preview_node.global_position = mouse
		var rot := current_preview_node.rotation
		if BuildPart.placement_is_valid(current_preview_node, mouse, rot):
			current_preview_node.modulate = Color(0.55, 1.0, 0.65, 0.55)
		elif BuildPart.find_overlap_partner(mouse, rot, current_preview_node) != null:
			current_preview_node.modulate = Color(0.55, 1.0, 0.65, 0.55)
		else:
			current_preview_node.modulate = Color(1.0, 0.38, 0.32, 0.55)


func _apply_drag_placement(part: BuildPart, world_pos: Vector2) -> void:
	if part.requires_edge_snap_placement():
		var hint_rot := part.get_edge_snap_hint_rotation()
		var snap := BuildPart.try_edge_snap_placement(part, world_pos, hint_rot, world_pos)
		part.apply_edge_snap_result(snap, world_pos, hint_rot, true)
		if part.requires_edge_mount():
			if snap.get("valid", false):
				part.refresh_mount_cache()
			else:
				part.clear_edge_mount()
		return
	part.lock_placement(world_pos, part.rotation)


func _finalize_edge_mount_placement(part: BuildPart) -> void:
	if not part.requires_edge_snap_placement():
		return

	var hint_rot := part.get_edge_snap_hint_rotation()
	var snap := BuildPart.try_edge_snap_placement(
		part,
		part.global_position,
		hint_rot,
		get_global_mouse_position()
	)
	if snap.get("valid", false):
		part.apply_edge_snap_result(snap, part.global_position, hint_rot, true)
	if part.requires_edge_mount():
		part.refresh_mount_cache()
		part.sync_placement_from_mount()


func _deploy_preview_node() -> void:
	if current_preview_node == null:
		return

	_refresh_pending_cost()
	if not _preview_is_prepaid and player_wallet.dollars < pending_cost:
		print("Insufficient Funds!")
		return

	var part := current_preview_node
	var place_pos := part.global_position
	var place_rot := part.rotation
	var snap_partner: BuildPart = null
	if part.requires_edge_snap_placement():
		if not _preview_edge_snap_active or not _preview_can_place:
			print("Could not place — wait for a green edge snap on a beam.")
			return
		place_pos = part.global_position
		place_rot = part.rotation
		snap_partner = _preview_snap_partner
		if snap_partner == null or not is_instance_valid(snap_partner):
			var snap := BuildPart.try_edge_snap_placement(
				part, get_global_mouse_position(), _preview_edge_rot, get_global_mouse_position()
			)
			if snap.get("valid", false):
				snap_partner = snap.get("partner") as BuildPart
				place_pos = snap.get("position", part.global_position)
				place_rot = part.rotation
		if snap_partner == null or not is_instance_valid(snap_partner):
			print("Could not place — snap to a beam edge (green preview).")
			return
	elif not BuildPart.placement_is_valid(part, place_pos, place_rot):
		_print_placement_failure(part)
		return

	if part.requires_edge_snap_placement():
		if not BuildPart.placement_is_valid(part, place_pos, place_rot):
			_print_placement_failure(part)
			return
	elif not BuildPart.placement_is_valid(part, place_pos, place_rot):
		_print_placement_failure(part)
		return

	part.set_selected(false)
	var cost := pending_cost

	if not _place_part_in_machine(part, place_pos, place_rot, cost, true, snap_partner):
		part.set_selected(true)
		_refresh_pending_cost()
		return

	part.clear_edge_snap_rotation_memory()
	current_preview_node = null
	_preview_edge_snap_active = false
	_preview_snap_partner = null
	_preview_can_place = false
	pending_cost = 0.0
	pending_base_cost = 0.0
	_update_hint_label()


func _cancel_preview() -> void:
	if current_preview_node != null:
		current_preview_node.queue_free()
		current_preview_node = null
	_clear_pending_placement()
	_preview_edge_snap_active = false
	_preview_snap_partner = null
	_preview_can_place = false
	_hide_snap_edge_preview()
	pending_cost = 0.0
	pending_base_cost = 0.0
	_update_hint_label()


func _clear_pending_placement() -> void:
	_preview_is_prepaid = false
	_prepaid_item_id = ""
	_inventory_slot_pending = -1


func _create_machine() -> Machine:
	var machine := Machine.new()
	add_child(machine)
	return machine


func _find_machine_for_placement(
	global_pos: Vector2,
	placing_part: BuildPart = null,
	place_rot: float = 0.0
) -> Machine:
	if placing_part != null:
		var partner := BuildPart.find_overlap_partner(global_pos, place_rot, placing_part)
		if partner != null:
			var partner_machine := partner.machine as Machine
			if partner_machine != null:
				return partner_machine

	var best: Machine = null
	var best_gap := BuildPart.TOUCH_EPSILON + 1.0

	for node in get_tree().get_nodes_in_group("machines"):
		var machine := node as Machine
		if machine == null or machine.parts.is_empty():
			continue

		for part in machine.parts:
			if not is_instance_valid(part):
				continue
			var gap := BuildPart.gap_from_point_to_part(global_pos, part)
			if gap <= BuildPart.TOUCH_EPSILON and gap < best_gap:
				best_gap = gap
				best = machine

	return best


func _arm_active_or_nearest_machine() -> void:
	_clear_selection()
	_dragging_part = false
	_dragging_resize = false
	_resize_handle = BuildPart.ResizeHandle.NONE

	if active_machine != null and is_instance_valid(active_machine):
		if active_machine.state == Machine.State.CONSTRUCTION:
			_merge_all_rope_machines_into(active_machine)
			active_machine.arm()
			return

	var best: Machine = _machine_at_mouse()
	if best != null and best.state != Machine.State.CONSTRUCTION:
		best = null

	if best == null:
		var mouse := get_global_mouse_position()
		var best_dist := 48.0
		for node in get_tree().get_nodes_in_group("machines"):
			var machine := node as Machine
			if machine == null or machine.state != Machine.State.CONSTRUCTION:
				continue
			var dist := machine.distance_to_position(mouse)
			if dist < best_dist:
				best_dist = dist
				best = machine

	if best:
		active_machine = best
		_merge_all_rope_machines_into(best)
		best.arm()
	elif _machine_at_mouse() != null:
		print("Already released — press [E] or RMB to edit this machine.")


func _try_toggle_seat_control() -> bool:
	if _occupied_seat != null and is_instance_valid(_occupied_seat):
		_release_seat()
		return true

	var seat := _nearest_usable_seat()
	if seat == null:
		return false

	_occupy_seat(seat)
	return true


func _nearest_usable_seat() -> SeatPart:
	if player == null:
		return null

	var best: SeatPart = null
	var best_dist_sq := SEAT_INTERACT_RADIUS * SEAT_INTERACT_RADIUS
	for node in get_tree().get_nodes_in_group("build_parts"):
		var seat := node as SeatPart
		if seat == null or not is_instance_valid(seat):
			continue
		if not _seat_can_be_used(seat):
			continue
		var dist_sq := player.global_position.distance_squared_to(seat.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best = seat
	return best


func _seat_can_be_used(seat: SeatPart) -> bool:
	if seat == null or not is_instance_valid(seat):
		return false
	if seat.is_occupied():
		return false
	var machine := seat.machine as Machine
	if machine == null or not is_instance_valid(machine):
		return false
	return seat.mode == BuildPart.PartMode.LIVE and machine.allows_player_interaction()


func _occupy_seat(seat: SeatPart) -> void:
	if seat == null or not _seat_can_be_used(seat):
		return
	_release_seat(false)
	_occupied_seat = seat
	seat.set_occupied(true)
	var machine := seat.machine as Machine
	active_machine = machine
	if player != null and player.has_method("set_seated"):
		player.call("set_seated", seat)
	var powered_wheels := 0
	var wheel_count := 0
	if machine != null:
		for part in machine.parts:
			if part is PoweredWheelPart:
				wheel_count += 1
				if part.is_powered():
					powered_wheels += 1
	if wheel_count > 0 and powered_wheels == 0:
		print("Wire the battery output to each powered wheel, then press A/D.")
	else:
		print("Riding — A/D wheels or winch; signal wires control engines and propellers; F to exit.")
	_update_hint_label()


func _release_seat(announce: bool = true) -> void:
	var old_seat := _occupied_seat
	_occupied_seat = null
	if old_seat != null and is_instance_valid(old_seat):
		old_seat.set_occupied(false)
	if player != null and player.has_method("set_seated"):
		player.call("set_seated", null)
	if announce:
		print("Left seat.")
	_update_hint_label()


func _sync_occupied_seat_state() -> void:
	if _occupied_seat == null:
		return
	if not is_instance_valid(_occupied_seat):
		_release_seat(false)
		return
	var machine := _occupied_seat.machine as Machine
	if (
		machine == null
		or not is_instance_valid(machine)
		or _occupied_seat.mode != BuildPart.PartMode.LIVE
		or not machine.allows_player_interaction()
	):
		_release_seat(false)


func _update_hint_label() -> void:
	if hint_label == null:
		return
	var hover_hint := _live_hover_status_hint()
	if not hover_hint.is_empty():
		hint_label.text = hover_hint
		return
	if _occupied_seat != null and is_instance_valid(_occupied_seat):
		var ride_machine := _occupied_seat.machine as Machine
		var powered_wheels := 0
		var wheel_count := 0
		if ride_machine != null:
			for part in ride_machine.parts:
				if part is PoweredWheelPart:
					wheel_count += 1
					if part.is_powered():
						powered_wheels += 1
		if wheel_count > 0 and powered_wheels == 0:
			hint_label.text = (
				"Riding: no wheel power — wire battery out to each powered wheel · [F] exit"
			)
		else:
			hint_label.text = "Riding: A/D wheels & winch · signals control engines/propellers · [F] exit"
	elif pipe_placing:
		if pipe_start_endpoint.is_empty():
			hint_label.text = "Pipe: tank/pump out → pump/engine in · LMB connect · RMB exit ($1)"
		else:
			hint_label.text = "Pipe: hover a green input port, LMB finish · RMB undo"
	elif wire_placing:
		if wire_start_endpoint.is_empty():
			hint_label.text = (
				"Wire: output → input · scroll color · LMB connect · RMB exit ($"
				+ str(int(COST_WIRE))
				+ ")"
			)
		else:
			hint_label.text = "Wire: finish on input port · scroll color · RMB undo"
	elif rope_placing:
		if rope_start == Vector2.ZERO:
			hint_label.text = "Rope: LMB first anchor · RMB exit · snaps to parts ($3)"
		else:
			hint_label.text = (
				"Rope: LMB second anchor · scroll tighten/loosen · RMB undo first anchor"
			)
	elif current_preview_node != null:
		var cost_text := _format_cost(pending_cost)
		if current_preview_node.requires_edge_snap_placement():
			var snap_note := ""
			if current_preview_node is LadderPart or current_preview_node is DoorPart:
				snap_note = " · hover beam edge"
			hint_label.text = (
				"Scroll/R rotate (also while snapped) · green = face snap"
				+ snap_note
				+ " · LMB ($"
				+ cost_text
				+ ") · [1-9 Q -] switch part · RMB cancel"
			)
		elif current_preview_node.can_resize():
			hint_label.text = (
				"Scroll/R rotate · Shift+wheel scale · LMB place ($"
				+ cost_text
				+ ") · [1-9 Q -] switch part · RMB cancel"
			)
		else:
			hint_label.text = (
				"Scroll/R rotate · LMB place ($"
				+ cost_text
				+ ") · [1-9 Q -] switch part · RMB cancel"
			)
	else:
		var editing := (
			active_machine != null
			and is_instance_valid(active_machine)
			and active_machine.state == Machine.State.CONSTRUCTION
		)
		if editing:
			var sel_note := ""
			if _selected_parts.size() > 1:
				sel_note = str(_selected_parts.size()) + " selected · "
			hint_label.text = (
				sel_note
				+ "Scroll/R rotate selected · drag/resize (cost ∝ size) · "
				+ "fusion dots (F/H/S) · Ctrl+C/V · Del remove · RMB release joins solids"
			)
		else:
			var pc_hint := ""
			if _shop_pc != null and _shop_pc.is_player_near():
				pc_hint = "[F] contracts · "
			elif _nearest_usable_seat() != null:
				pc_hint = "[F] sit in seat · "
			hint_label.text = (
				pc_hint
				+ "[B] shop · [H] home · [M] save · [I] import · double-click build to split/edit · [1-9 Q -] equip · W jump"
			)


func _live_hover_status_hint() -> String:
	if (
		rope_placing
		or wire_placing
		or pipe_placing
		or current_preview_node != null
	):
		return ""
	var part := BuildPart.find_under_mouse(get_global_mouse_position(), true)
	if part == null or part.mode != BuildPart.PartMode.LIVE:
		return ""
	return _missing_requirements_hint(part)


func _missing_requirements_hint(part: BuildPart) -> String:
	if part is PropellerPart:
		var propeller := part as PropellerPart
		var missing := PackedStringArray()
		if not propeller.is_powered():
			missing.append("blue power")
		if not propeller.is_signal_active():
			missing.append("yellow signal")
		return _format_missing_hint("Propeller", missing)

	if part is PropulsionPart:
		var engine := part as PropulsionPart
		var owner := engine.machine as Machine
		var missing := PackedStringArray()
		var has_fuel := engine.fuel_liters > 0.05
		if owner != null:
			has_fuel = has_fuel or owner.engine_has_piped_fuel(engine)
		if not has_fuel:
			missing.append("green fuel")
		if owner == null or not owner.should_propulsion_thrust(engine):
			missing.append("yellow signal")
		return _format_missing_hint("Engine", missing)

	if part is ResourceTankPart:
		var tank := part as ResourceTankPart
		var missing := PackedStringArray()
		if tank.resource_amount(tank.resource_kind) <= 0.05:
			missing.append(str(tank.resource_kind))
		return _format_missing_hint(_status_name_for_part(part), missing)

	var generic_missing := PackedStringArray()
	if part.has_power_port_in() and part.has_method("is_powered"):
		if not bool(part.call("is_powered")):
			generic_missing.append("blue power")
	if part.has_signal_port_in() and not part.is_signal_active():
		generic_missing.append("yellow signal")
	return _format_missing_hint(_status_name_for_part(part), generic_missing)


func _format_missing_hint(part_label: String, missing: PackedStringArray) -> String:
	if missing.is_empty():
		return ""
	var missing_text := ""
	for i in range(missing.size()):
		if i > 0:
			missing_text += ", "
		missing_text += missing[i]
	return part_label + " missing: " + missing_text + "."


func _status_name_for_part(part: BuildPart) -> String:
	if part is PoweredWheelPart:
		return "Powered wheel"
	if part is PumpPart:
		return "Pump"
	if part is StabilizerPart:
		return "Stabilizer"
	if part is MagnetPart:
		return "Magnet"
	if part is WinchPart:
		return "Winch"
	if part is LightSensorPart:
		return "Light"
	if part is ResourceTankPart:
		var tank := part as ResourceTankPart
		return "Oxidizer tank" if tank.resource_kind == "oxidizer" else "Fuel tank"
	return str(part.name)


func _on_wallet_cash_changed(new_amount: float) -> void:
	cash_label.text = "Cash: $" + str(snapped(new_amount, 0.1))
	if shop != null:
		shop._refresh_cash()


func _charge_purchase(amount: float, machine: Machine = null) -> void:
	if amount <= 0.0:
		return
	player_wallet.dollars -= amount
	player_wallet.cash_changed.emit(player_wallet.dollars)
	if build_budget != null:
		build_budget.record_purchase(amount, machine)


func _try_global_hotkey(keycode: Key) -> bool:
	match keycode:
		KEY_B:
			_open_shop_direct()
			get_viewport().set_input_as_handled()
			return true
		KEY_H:
			_teleport_player_home()
			get_viewport().set_input_as_handled()
			return true
		KEY_M:
			if save_game_app != null:
				save_game_app.open_app()
				get_viewport().set_input_as_handled()
				return true
		KEY_I:
			if build_share != null:
				build_share.open_app()
				get_viewport().set_input_as_handled()
				return true
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_MINUS, KEY_Q:
			if (
				(computer == null or not computer.is_open())
				and (shop == null or not shop.is_open())
				and (save_game_app == null or not save_game_app.is_open())
				and (build_share == null or not build_share.is_open())
			):
				_try_inventory_hotkey(keycode)
				get_viewport().set_input_as_handled()
				return true
	return false


func _open_contracts_desktop() -> void:
	if computer == null:
		return
	if _shop_pc != null and not _shop_pc.is_player_near():
		print("Walk to the workshop PC for contracts.")
		return
	computer.open_desktop()


func _open_shop_direct() -> void:
	if shop == null:
		return
	_shop_deliver_at_player = true
	shop.open_shop()


func _teleport_player_home() -> void:
	if player == null or plains == null:
		return
	var home := plains.get_delivery_position(0)
	if player.has_method("teleport_to"):
		player.call("teleport_to", home)
	else:
		player.global_position = home
		player.linear_velocity = Vector2.ZERO
	print("Teleported to delivery pad.")


func _try_click_world_interactables(world_pos: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group("lever_triggers"):
		var lever := node as LeverTriggerPart
		if lever != null and lever.try_click_at(world_pos):
			return true
	for node in get_tree().get_nodes_in_group("doors"):
		var door := node as DoorPart
		if door != null and door.try_click_at(world_pos):
			return true
	return false


func _on_shop_order_placed(item_id: String) -> void:
	var item := PartCatalog.get_item(item_id)
	if item.is_empty():
		return
	var price := float(item.get("price", 0.0))
	if player_wallet.dollars < price:
		return
	_charge_purchase(price, active_machine)

	var special := str(item.get("special", ""))
	if special == "fuel":
		var liters := float(item.get("fuel_liters", 0.0))
		_deliver_fuel(liters)
		print("Fuel delivered: ", liters, " L split across engines.")
		return

	_spawn_parachute_delivery(item_id)


func _next_delivery_drop_position() -> Vector2:
	if _shop_deliver_at_player and player != null:
		_shop_deliver_at_player = false
		return _ground_delivery_position_near(player.global_position.x)

	var reserved: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("delivery_crates"):
		if node is Node2D:
			reserved.append((node as Node2D).global_position)
	for node in get_tree().get_nodes_in_group("parachute_drops"):
		var drop := node as ParachuteDrop
		if drop != null:
			reserved.append(drop.get_target_position())

	for slot in range(64):
		var pos := (
			plains.get_delivery_position(slot)
			if plains != null
			else player.global_position + Vector2(float(slot) * 72.0, 0.0)
		)
		var clear := true
		for existing in reserved:
			if pos.distance_to(existing) < 48.0:
				clear = false
				break
		if clear:
			return pos

	_delivery_slot_counter += 1
	if plains != null:
		return plains.get_delivery_position(_delivery_slot_counter)
	var x := player.global_position.x + float(_delivery_slot_counter) * 72.0
	return _ground_delivery_position_near(x)


func _ground_delivery_position_near(world_x: float) -> Vector2:
	if plains != null:
		return Vector2(world_x, plains.get_ground_surface_y_at(world_x) - 4.0)
	if player != null:
		return Vector2(world_x, player.global_position.y + 18.0)
	return Vector2(world_x, 520.0)


func _snap_floating_delivery_crates() -> void:
	if plains == null:
		return
	for node in get_tree().get_nodes_in_group("delivery_crates"):
		var crate := node as DeliveryCrate
		if crate == null:
			continue
		var ground := _ground_delivery_position_near(crate.global_position.x)
		if crate.global_position.y < ground.y - 24.0:
			crate.global_position = ground


func _spawn_parachute_delivery(item_id: String) -> void:
	var drop_pos := _next_delivery_drop_position()
	var drop := ParachuteDrop.new()
	add_child(drop)
	drop.configure(drop_pos, item_id)
	drop.landed.connect(_on_delivery_landed)


func _on_delivery_landed(crate: DeliveryCrate) -> void:
	crate.unpacked.connect(_on_crate_unpacked)


func _on_crate_unpacked(item_id: String) -> void:
	part_inventory.add_item(item_id, 1)
	var item := PartCatalog.get_item(item_id)
	var name := str(item.get("name", item_id))
	print("Unpacked ", name, " → inventory. Press a hotkey [1-9 Q -] to equip.")
	_update_hint_label()


func _begin_prepaid_part_preview(item_id: String) -> void:
	var item := PartCatalog.get_item(item_id)
	var scene_path := str(item.get("scene", ""))
	var scene := _packed_scene_for_path(scene_path)
	var base_cost := float(item.get("price", 0.0))
	if scene == null:
		return
	_preview_is_prepaid = true
	_prepaid_item_id = item_id
	_begin_part_preview(scene, base_cost)


func _try_unpack_nearby_crate() -> bool:
	var best: DeliveryCrate = null
	var max_dist_sq := CRATE_UNPACK_RADIUS * CRATE_UNPACK_RADIUS
	var closest_dist_sq := max_dist_sq
	for node in get_tree().get_nodes_in_group("delivery_crates"):
		var crate := node as DeliveryCrate
		if crate == null:
			continue
		var dist_sq := player.global_position.distance_squared_to(crate.global_position)
		if dist_sq <= max_dist_sq and (best == null or dist_sq < closest_dist_sq):
			closest_dist_sq = dist_sq
			best = crate
	if best != null:
		best.unpack()
		return true
	return false


func _deliver_fuel(liters: float) -> void:
	var tanks: Array[BuildPart] = []
	for node in get_tree().get_nodes_in_group("build_parts"):
		var part := node as BuildPart
		if part != null and part.has_method("fill_resource") and str(part.get("resource_kind")) == "fuel":
			tanks.append(part)
	if not tanks.is_empty():
		var remaining := liters
		for tank in tanks:
			if remaining <= 0.0:
				break
			remaining -= float(tank.call("fill_resource", "fuel", remaining))
		if remaining <= 0.01:
			return
		liters = remaining

	var engines: Array[PropulsionPart] = []
	for node in get_tree().get_nodes_in_group("propulsion_engines"):
		if node is PropulsionPart:
			engines.append(node as PropulsionPart)
	if engines.is_empty():
		print("No engines yet — order an engine first.")
		return
	var each := liters / float(engines.size())
	for engine in engines:
		engine.fill_fuel(each)


func _rotate_selected_parts(degrees: float) -> void:
	_prune_selection()
	if _selected_parts.is_empty():
		if active_part != null and is_instance_valid(active_part):
			_set_exclusive_selection(active_part)
		else:
			return
	if _selected_parts.is_empty():
		return

	var pivot := _selection_centroid(_selected_parts)
	var rad := deg_to_rad(degrees)
	for part in _selected_parts:
		if not is_instance_valid(part):
			continue
		var machine := part.machine as Machine
		if machine != null and machine.state != Machine.State.CONSTRUCTION:
			machine.enter_edit_mode()
		var offset := part.global_position - pivot
		offset = offset.rotated(rad)
		var new_rot := part.rotation + rad
		if part.requires_edge_snap_placement():
			part.note_edge_snap_manual_rotation(new_rot)
		part.lock_placement(pivot + offset, new_rot)

	for part in _selected_parts:
		if not is_instance_valid(part):
			continue
		_finalize_edge_mount_placement(part)
		var machine := part.machine as Machine
		if machine != null:
			machine.refresh_part_connections(part)
			active_machine = machine
	_sync_fusion_marker_visibility()
	_update_hint_label()

func _hotkey_slot_index(keycode: Key) -> int:
	match keycode:
		KEY_1: return 0
		KEY_2: return 1
		KEY_3: return 2
		KEY_4: return 3
		KEY_5: return 4
		KEY_6: return 5
		KEY_7: return 6
		KEY_8: return 7
		KEY_9: return 8
		KEY_Q: return 9
		KEY_MINUS: return 10
		_: return -1


func _try_inventory_hotkey(keycode: Key) -> void:
	var slot := _hotkey_slot_index(keycode)
	if slot < 0:
		return
	part_inventory.select_slot(slot)
	var item_id := part_inventory.get_slot_item(slot)
	if item_id.is_empty():
		print("Inventory slot ", slot + 1, " is empty.")
		_update_hint_label()
		return
	_equip_inventory_slot(slot, item_id)


func _equip_inventory_slot(slot: int, item_id: String) -> void:
	_cancel_preview()
	_inventory_slot_pending = slot
	_preview_is_prepaid = true
	_prepaid_item_id = item_id
	var item := PartCatalog.get_item(item_id)
	var special := str(item.get("special", ""))
	if special == "rope":
		_prepaid_rope = true
		_begin_rope_placement()
		return
	if special == "wire":
		_prepaid_wire = true
		_begin_wire_placement()
		return
	if special == "pipe":
		_prepaid_pipe = true
		_begin_pipe_placement()
		return
	_begin_prepaid_part_preview(item_id)


func _consume_inventory_pending() -> void:
	if _inventory_slot_pending < 0:
		return
	part_inventory.remove_from_slot(_inventory_slot_pending)
	_inventory_slot_pending = -1
	_update_hint_label()


func _get_part_inventory() -> PartInventory:
	return part_inventory


func _get_contracts() -> Contracts:
	return contracts


func _get_build_budget() -> BuildBudget:
	return build_budget


func _restore_save_game(data: Dictionary) -> bool:
	_cancel_preview()
	_cancel_rope_placement()
	_cancel_wire_placement()
	_cancel_power_wire_placement()
	_cancel_pipe_placement()
	_clear_selection()
	_release_seat(false)
	if computer != null and computer.is_open():
		computer.close_desktop()

	var player_data: Dictionary = data.get("player", {})
	if player != null:
		player.global_position = Vector2(
			float(player_data.get("x", player.global_position.x)),
			float(player_data.get("y", player.global_position.y)),
		)

	var wallet_data: Dictionary = data.get("wallet", {})
	player_wallet.dollars = float(wallet_data.get("dollars", player_wallet.dollars))
	player_wallet.peak_y_milestone = float(
		wallet_data.get("peak_y_milestone", player_wallet.peak_y_milestone)
	)
	_on_wallet_cash_changed(player_wallet.dollars)

	if part_inventory != null:
		part_inventory.import_state(data.get("inventory", {}))
	if contracts != null:
		contracts.import_state(data.get("contracts", {}))
	if build_budget != null:
		build_budget.import_state(data.get("budget", {}))

	_clear_world_machines()

	var machines_list: Array = data.get("machines", [])
	for entry in machines_list:
		if not entry is Dictionary:
			continue
		var machine_entry: Dictionary = entry
		var blueprint: Dictionary = machine_entry.get("blueprint", {})
		if blueprint.is_empty():
			continue
		var origin_arr: Array = machine_entry.get("origin", [0, 0])
		var origin := Vector2(float(origin_arr[0]), float(origin_arr[1]))
		var machine_state := int(machine_entry.get("state", Machine.State.CONSTRUCTION))
		var machine := _spawn_blueprint_at(blueprint, origin)
		if machine != null and machine_state >= Machine.State.ARMED:
			machine.call_deferred("arm")

	active_machine = null
	active_part = null
	_update_hint_label()
	if machines_list.is_empty():
		push_warning("Save loaded, but no machines were restored.")
	else:
		print("Save loaded — ", machines_list.size(), " machine(s) restored.")
	return true


func _clear_world_machines() -> void:
	for node in get_tree().get_nodes_in_group("machines"):
		if node is Machine:
			(node as Machine).queue_free()
	for node in get_tree().get_nodes_in_group("ropes"):
		if is_instance_valid(node):
			node.queue_free()
	for node in get_tree().get_nodes_in_group("delivery_crates"):
		if is_instance_valid(node):
			node.queue_free()
	for node in get_tree().get_nodes_in_group("parachute_drops"):
		if is_instance_valid(node):
			node.queue_free()
	active_machine = null
	active_part = null


func _export_active_blueprint() -> String:
	var machine := active_machine
	if machine == null or not is_instance_valid(machine):
		for node in get_tree().get_nodes_in_group("machines"):
			var m := node as Machine
			if m != null and m.state == Machine.State.CONSTRUCTION and not m.parts.is_empty():
				machine = m
				break
	if machine == null or machine.parts.is_empty():
		return ""
	return BuildBlueprintScript.export_machine(machine)


func _import_blueprint_code(code: String) -> bool:
	var data := BuildBlueprintScript.parse_code(code)
	if data.is_empty():
		print("Invalid build code.")
		return false

	var parts_list: Array = data.get("parts", [])
	if parts_list.is_empty():
		print("Build code has no parts.")
		return false

	_cancel_preview()
	_clear_selection()
	var machine := _spawn_blueprint_at(data, get_global_mouse_position())
	if machine == null:
		return false
	active_machine = machine
	print("Imported build with ", parts_list.size(), " parts.")
	_update_hint_label()
	return true


func _spawn_blueprint_at(data: Dictionary, spawn: Vector2) -> Machine:
	var parts_list: Array = data.get("parts", [])
	if parts_list.is_empty():
		return null

	var machine := _create_machine()
	var built: Array[BuildPart] = []

	for entry in parts_list:
		if not entry is Dictionary:
			continue
		var part_entry: Dictionary = entry
		var scene_path := str(part_entry.get("scene", ""))
		var scene := _packed_scene_for_path(scene_path)
		if scene == null:
			continue
		var part := scene.instantiate() as BuildPart
		if part == null:
			continue
		add_child(part)
		var offset_arr: Array = part_entry.get("offset", [0, 0])
		var pos := spawn + Vector2(float(offset_arr[0]), float(offset_arr[1]))
		var rot := float(part_entry.get("rot", 0.0))
		var state: Dictionary = part_entry.get("state", {})
		part.apply_placement_state(state)
		part.rotation = rot
		machine.add_part(part, built.is_empty(), null, pos, rot, true)
		built.append(part)

	for conn_entry in data.get("connections", []):
		if not conn_entry is Dictionary:
			continue
		var c: Dictionary = conn_entry
		var ia := int(c.get("a", -1))
		var ib := int(c.get("b", -1))
		if ia < 0 or ib < 0 or ia >= built.size() or ib >= built.size():
			continue
		machine.set_connection_kind(built[ia], built[ib], int(c.get("kind", 0)))

	for rope_entry in data.get("ropes", []):
		if not rope_entry is Dictionary:
			continue
		var r: Dictionary = rope_entry
		var ia := int(r.get("a", -1))
		var ib := int(r.get("b", -1))
		if ia < 0 or ib < 0 or ia >= built.size() or ib >= built.size():
			continue
		var la: Array = r.get("local_a", [0, 0])
		var lb: Array = r.get("local_b", [0, 0])
		var ep_a := {
			"part": built[ia],
			"point": built[ia].to_global(Vector2(float(la[0]), float(la[1]))),
		}
		var ep_b := {
			"part": built[ib],
			"point": built[ib].to_global(Vector2(float(lb[0]), float(lb[1]))),
		}
		var rope := RopeScript.create_between(
			self, ep_a, ep_b, machine, float(r.get("rest", 64.0))
		)
		if rope != null:
			machine.register_rope(rope)

	for wire_entry in data.get("signal_wires", []):
		if not wire_entry is Dictionary:
			continue
		var w: Dictionary = wire_entry
		var ia := int(w.get("src", -1))
		var ib := int(w.get("tgt", -1))
		if ia < 0 or ib < 0 or ia >= built.size() or ib >= built.size():
			continue
		var wire := SignalWireScript.create_between(self, built[ia], built[ib], machine)
		if wire != null and wire is SignalWire:
			(wire as SignalWire).cosmetic_color_index = int(w.get("color", 0))
			machine.register_signal_wire(wire)

	for wire_entry in data.get("power_wires", []):
		if not wire_entry is Dictionary:
			continue
		var w: Dictionary = wire_entry
		var ia := int(w.get("src", -1))
		var ib := int(w.get("tgt", -1))
		if ia < 0 or ib < 0 or ia >= built.size() or ib >= built.size():
			continue
		var wire := PowerWireScript.create_between(self, built[ia], built[ib], machine)
		if wire != null:
			machine.register_power_wire(wire)

	for pipe_entry in data.get("pipes", []):
		if not pipe_entry is Dictionary:
			continue
		var p: Dictionary = pipe_entry
		var ia := int(p.get("src", -1))
		var ib := int(p.get("tgt", -1))
		if ia < 0 or ib < 0 or ia >= built.size() or ib >= built.size():
			continue
		var pipe := PipeLinkScript.create_between(self, built[ia], built[ib], machine)
		if pipe != null:
			machine.register_pipe(pipe)

	active_machine = machine
	if contracts != null:
		contracts.bind_machine(machine)
	return machine
