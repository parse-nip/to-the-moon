extends CanvasLayer
class_name ContractEmailApp

signal closed

const HEADER := Color(0.18, 0.28, 0.52)

var _contracts: Contracts
var _budget: BuildBudget
var _panel: PanelContainer
var _inbox_box: VBoxContainer
var _status_label: Label
var _active_label: Label


func setup(contracts: Contracts, budget: BuildBudget) -> void:
	_contracts = contracts
	_budget = budget
	layer = 20
	if _contracts != null:
		if not _contracts.contract_accepted.is_connected(_on_contracts_changed):
			_contracts.contract_accepted.connect(_on_contracts_changed)
		if not _contracts.contract_declined.is_connected(_on_contracts_changed):
			_contracts.contract_declined.connect(_on_contracts_changed)
		if not _contracts.active_contract_changed.is_connected(_on_contracts_changed):
			_contracts.active_contract_changed.connect(_on_contracts_changed)
	_build_ui()
	hide()


func open_inbox() -> void:
	show()
	_populate_inbox()
	if _status_label != null:
		_status_label.text = "Accept a contract to track it in-flight. Decline offers you do not want."


func close_inbox() -> void:
	hide()
	closed.emit()


func is_open() -> bool:
	return visible


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(680, 500)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -340
	_panel.offset_top = -250
	_panel.offset_right = 340
	_panel.offset_bottom = 250
	root.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var header_row := HBoxContainer.new()
	vbox.add_child(header_row)

	var title := Label.new()
	title.text = "Mail — Contract Inbox"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", HEADER)
	header_row.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(spacer)

	var back_btn := Button.new()
	back_btn.text = "Back to Desktop"
	back_btn.pressed.connect(close_inbox)
	header_row.add_child(back_btn)

	var active := Label.new()
	_active_label = active
	active.add_theme_font_size_override("font_size", 13)
	active.add_theme_color_override("font_color", Color(0.3, 0.45, 0.28))
	vbox.add_child(active)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 360)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_inbox_box = VBoxContainer.new()
	_inbox_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inbox_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_inbox_box)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.35, 0.35, 0.35))
	vbox.add_child(_status_label)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_inbox()


func _on_contracts_changed(_id: String = "") -> void:
	if visible:
		_populate_inbox()


func _populate_inbox() -> void:
	for child in _inbox_box.get_children():
		child.queue_free()

	var active_lbl := _active_label
	if active_lbl != null and _contracts != null:
		var accepted := _contracts.get_accepted_contract()
		if accepted.is_empty():
			active_lbl.text = "Active contract: none"
		else:
			active_lbl.text = (
				"Active contract: "
				+ str(accepted.get("title", ""))
				+ " — reward $"
				+ str(int(accepted.get("reward", 0)))
			)

	if _contracts == null:
		return

	var inbox := _contracts.inbox_contracts()
	if inbox.is_empty():
		var empty := Label.new()
		empty.text = "Inbox empty — completed or declined everything for now."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_inbox_box.add_child(empty)
		return

	for contract in inbox:
		_inbox_box.add_child(_make_email_row(contract))


func _make_email_row(contract: Dictionary) -> PanelContainer:
	var cid := str(contract.get("id", ""))
	var row := PanelContainer.new()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	row.add_child(vbox)

	var subject := Label.new()
	subject.text = str(contract.get("subject", contract.get("title", "Contract")))
	subject.add_theme_font_size_override("font_size", 16)
	vbox.add_child(subject)

	var from_lbl := Label.new()
	from_lbl.text = "From: " + str(contract.get("from", "Unknown"))
	from_lbl.add_theme_font_size_override("font_size", 12)
	from_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	vbox.add_child(from_lbl)

	var body := Label.new()
	body.text = str(contract.get("description", ""))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 13)
	vbox.add_child(body)

	var meta := Label.new()
	meta.text = (
		"Goal: "
		+ str(int(contract.get("goal_meters", 0)))
		+ " m · Max spend: $"
		+ str(int(contract.get("max_spend", 0)))
		+ " · Reward: $"
		+ str(int(contract.get("reward", 0)))
	)
	meta.add_theme_font_size_override("font_size", 12)
	meta.add_theme_color_override("font_color", Color(0.35, 0.35, 0.35))
	vbox.add_child(meta)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var accept := Button.new()
	accept.text = "Accept"
	var is_active := _contracts != null and _contracts.get_accepted_id() == cid
	if is_active:
		accept.text = "Active"
		accept.disabled = true
	else:
		accept.pressed.connect(func(): _try_accept(cid))
	btn_row.add_child(accept)

	var decline := Button.new()
	decline.text = "Decline"
	decline.pressed.connect(func(): _try_decline(cid))
	btn_row.add_child(decline)

	return row


func _try_accept(contract_id: String) -> void:
	if _contracts == null:
		return
	if _contracts.accept_contract(contract_id):
		var c := _contracts.get_contract(contract_id)
		_status_label.text = "Accepted: " + str(c.get("title", contract_id)) + " — good luck!"
		_populate_inbox()


func _try_decline(contract_id: String) -> void:
	if _contracts == null:
		return
	if _contracts.decline_contract(contract_id):
		_status_label.text = "Declined offer — removed from inbox."
		_populate_inbox()
