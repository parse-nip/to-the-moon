extends CanvasLayer
class_name ContractEmailApp

signal closed

const C_BLACK := Color(0.0, 0.0, 0.0)
const C_WHITE := Color(1.0, 1.0, 1.0)
const C_GRAY := Color(0.4, 0.4, 0.4)
const C_DIM := Color(0.55, 0.55, 0.55)

var _contracts: Contracts
var _budget: BuildBudget
var _panel: PanelContainer
var _inbox_list: VBoxContainer
var _read_body: VBoxContainer
var _status_label: Label
var _active_label: Label
var _selected_id := ""
var _row_buttons: Dictionary = {}
var _row_labels: Dictionary = {}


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
		_status_label.text = "One offer at a time — accept to start, decline to pass."


func close_inbox() -> void:
	hide()
	_selected_id = ""
	closed.emit()


func is_open() -> bool:
	return visible


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(820, 540)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -410
	_panel.offset_top = -270
	_panel.offset_right = 410
	_panel.offset_bottom = 270
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = C_WHITE
	panel_style.border_color = C_BLACK
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(0)
	_panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	_panel.add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	margin.add_child(outer)

	var header_row := HBoxContainer.new()
	outer.add_child(header_row)

	var title := Label.new()
	title.text = "Mail"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", C_BLACK)
	header_row.add_child(title)

	var sub := Label.new()
	sub.text = "  ·  Inbox"
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", C_GRAY)
	header_row.add_child(sub)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(spacer)

	var back_btn := Button.new()
	back_btn.text = "Back"
	_style_bw_button(back_btn)
	back_btn.pressed.connect(close_inbox)
	header_row.add_child(back_btn)

	_active_label = Label.new()
	_active_label.add_theme_font_size_override("font_size", 12)
	_active_label.add_theme_color_override("font_color", C_BLACK)
	outer.add_child(_active_label)

	var ladder := Label.new()
	ladder.name = "CareerLadder"
	ladder.add_theme_font_size_override("font_size", 11)
	ladder.add_theme_color_override("font_color", C_GRAY)
	outer.add_child(ladder)

	var split := HSplitContainer.new()
	split.custom_minimum_size = Vector2(0, 400)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(split)

	var inbox_panel := PanelContainer.new()
	inbox_panel.custom_minimum_size = Vector2(240, 0)
	_apply_panel_frame(inbox_panel, true)
	split.add_child(inbox_panel)

	var inbox_margin := MarginContainer.new()
	inbox_margin.add_theme_constant_override("margin_left", 8)
	inbox_margin.add_theme_constant_override("margin_top", 8)
	inbox_margin.add_theme_constant_override("margin_right", 8)
	inbox_margin.add_theme_constant_override("margin_bottom", 8)
	inbox_panel.add_child(inbox_margin)

	var inbox_vbox := VBoxContainer.new()
	inbox_vbox.add_theme_constant_override("separation", 6)
	inbox_margin.add_child(inbox_vbox)

	var inbox_hdr := Label.new()
	inbox_hdr.text = "INBOX (1)"
	inbox_hdr.add_theme_font_size_override("font_size", 11)
	inbox_hdr.add_theme_color_override("font_color", C_GRAY)
	inbox_vbox.add_child(inbox_hdr)

	var inbox_scroll := ScrollContainer.new()
	inbox_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inbox_vbox.add_child(inbox_scroll)

	_inbox_list = VBoxContainer.new()
	_inbox_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inbox_list.add_theme_constant_override("separation", 4)
	inbox_scroll.add_child(_inbox_list)

	var read_panel := PanelContainer.new()
	read_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_panel_frame(read_panel, false)
	split.add_child(read_panel)

	var read_margin := MarginContainer.new()
	read_margin.add_theme_constant_override("margin_left", 14)
	read_margin.add_theme_constant_override("margin_top", 10)
	read_margin.add_theme_constant_override("margin_right", 14)
	read_margin.add_theme_constant_override("margin_bottom", 10)
	read_panel.add_child(read_margin)

	var read_scroll := ScrollContainer.new()
	read_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	read_margin.add_child(read_scroll)

	_read_body = VBoxContainer.new()
	_read_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_read_body.add_theme_constant_override("separation", 6)
	read_scroll.add_child(_read_body)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.add_theme_color_override("font_color", C_GRAY)
	outer.add_child(_status_label)


func _apply_panel_frame(panel: PanelContainer, dark_border: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = C_WHITE
	style.border_color = C_BLACK
	style.set_border_width_all(1 if dark_border else 0)
	panel.add_theme_stylebox_override("panel", style)


func _style_bw_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = C_WHITE
	normal.border_color = C_BLACK
	normal.set_border_width_all(1)
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = C_BLACK
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", C_BLACK)
	btn.add_theme_color_override("font_hover_color", C_WHITE)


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
	for child in _inbox_list.get_children():
		child.queue_free()
	_row_buttons.clear()
	_row_labels.clear()

	if _active_label != null and _contracts != null:
		var accepted := _contracts.get_accepted_contract()
		if accepted.is_empty():
			_active_label.text = "No active contract."
		else:
			_active_label.text = (
				"ACTIVE: "
				+ str(accepted.get("subject", accepted.get("title", "")))
			)
		var ladder_lbl := _panel.find_child("CareerLadder", true, false) as Label
		if ladder_lbl != null:
			ladder_lbl.text = _contracts.career_summary()

	if _contracts == null:
		_show_read_placeholder("No contract system.")
		return

	var inbox := _contracts.inbox_contracts()

	if inbox.is_empty():
		_selected_id = ""
		var waiting := Label.new()
		waiting.text = "(waiting)"
		waiting.add_theme_color_override("font_color", C_DIM)
		_inbox_list.add_child(waiting)
		if not _contracts.get_accepted_id().is_empty():
			_show_read_placeholder(
				"Finish your active contract.\nThe next offer lands when you complete it."
			)
		else:
			_show_read_placeholder(
				"No new offers right now.\n"
				+ "Complete prior jobs or check back after declining."
			)
		return

	var contract: Dictionary = inbox[0]
	var cid := str(contract.get("id", ""))
	_selected_id = cid
	_inbox_list.add_child(_make_inbox_row(contract))
	_refresh_inbox_selection()
	_render_reading_pane()


func _make_inbox_row(contract: Dictionary) -> Control:
	var cid := str(contract.get("id", ""))
	var btn := Button.new()
	btn.flat = true
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 64)
	btn.pressed.connect(func(): _select_message(cid))

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_right", 6)
	pad.add_theme_constant_override("margin_bottom", 6)
	btn.add_child(pad)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	pad.add_child(col)

	var labels: Array[Label] = []

	var from_lbl := Label.new()
	from_lbl.text = _short_from(str(contract.get("from", "")))
	from_lbl.add_theme_font_size_override("font_size", 12)
	labels.append(from_lbl)
	col.add_child(from_lbl)

	var subj := Label.new()
	subj.text = str(contract.get("subject", contract.get("title", "")))
	subj.add_theme_font_size_override("font_size", 11)
	labels.append(subj)
	col.add_child(subj)

	var diff := _contracts.difficulty_label(contract) if _contracts != null else ""
	if not diff.is_empty():
		var diff_lbl := Label.new()
		diff_lbl.text = "[" + diff + "]"
		diff_lbl.add_theme_font_size_override("font_size", 10)
		labels.append(diff_lbl)
		col.add_child(diff_lbl)

	var date_lbl := Label.new()
	date_lbl.text = str(contract.get("date", ""))
	date_lbl.add_theme_font_size_override("font_size", 10)
	labels.append(date_lbl)
	col.add_child(date_lbl)

	_row_buttons[cid] = btn
	_row_labels[cid] = labels
	return btn


func _short_from(from_field: String) -> String:
	var lt := from_field.find("<")
	if lt > 0:
		return from_field.substr(0, lt).strip_edges()
	return from_field


func _select_message(contract_id: String) -> void:
	_selected_id = contract_id
	_refresh_inbox_selection()
	_render_reading_pane()


func _refresh_inbox_selection() -> void:
	for cid in _row_buttons:
		var btn: Button = _row_buttons[cid]
		if btn == null:
			continue
		var selected: bool = str(cid) == _selected_id
		var style := StyleBoxFlat.new()
		style.bg_color = C_BLACK if selected else C_WHITE
		style.border_color = C_BLACK
		style.set_border_width_all(1)
		style.set_corner_radius_all(0)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		var labels: Array = _row_labels.get(cid, [])
		for lbl in labels:
			if lbl is Label:
				(lbl as Label).add_theme_color_override("font_color", C_WHITE if selected else C_BLACK)


func _show_read_placeholder(text: String) -> void:
	for child in _read_body.get_children():
		child.queue_free()
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", C_GRAY)
	_read_body.add_child(lbl)


func _render_reading_pane() -> void:
	for child in _read_body.get_children():
		child.queue_free()

	if _selected_id.is_empty() or _contracts == null:
		_show_read_placeholder("No message selected.")
		return

	var contract := _contracts.get_contract(_selected_id)
	if contract.is_empty():
		_show_read_placeholder("Message not found.")
		return

	var subject := Label.new()
	subject.text = str(contract.get("subject", ""))
	subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subject.add_theme_font_size_override("font_size", 18)
	subject.add_theme_color_override("font_color", C_BLACK)
	_read_body.add_child(subject)

	_read_body.add_child(_bw_separator())

	_add_header_line("From:", str(contract.get("from", "")))
	_add_header_line("To:", "You <" + Contracts.PLAYER_EMAIL + ">")
	_add_header_line("Date:", str(contract.get("date", "")))
	_add_header_line("Subject:", str(contract.get("subject", "")))

	_read_body.add_child(_bw_separator())

	var body := Label.new()
	body.text = _contracts.formatted_email(contract, false)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_color_override("font_color", C_BLACK)
	_read_body.add_child(body)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	_read_body.add_child(btn_row)

	var accept := Button.new()
	var is_active := _contracts.get_accepted_id() == _selected_id
	accept.text = "Accept Job" if not is_active else "Active"
	accept.disabled = is_active
	_style_bw_button(accept)
	if not is_active:
		accept.pressed.connect(func(): _try_accept(_selected_id))
	btn_row.add_child(accept)

	var decline := Button.new()
	decline.text = "Decline"
	_style_bw_button(decline)
	decline.pressed.connect(func(): _try_decline(_selected_id))
	btn_row.add_child(decline)


func _bw_separator() -> HSeparator:
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 8)
	return sep


func _add_header_line(label_text: String, value_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var key := Label.new()
	key.text = label_text
	key.custom_minimum_size.x = 52
	key.add_theme_font_size_override("font_size", 12)
	key.add_theme_color_override("font_color", C_GRAY)
	row.add_child(key)
	var val := Label.new()
	val.text = value_text
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	val.add_theme_font_size_override("font_size", 12)
	val.add_theme_color_override("font_color", C_BLACK)
	row.add_child(val)
	_read_body.add_child(row)


func _try_accept(contract_id: String) -> void:
	if _contracts == null:
		return
	if _contracts.accept_contract(contract_id):
		var c := _contracts.get_contract(contract_id)
		_status_label.text = "Accepted: " + str(c.get("subject", contract_id))
		_populate_inbox()


func _try_decline(contract_id: String) -> void:
	if _contracts == null:
		return
	if _contracts.decline_contract(contract_id):
		_status_label.text = "Declined. Next offer will appear when available."
		_populate_inbox()
