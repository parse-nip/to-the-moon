extends CanvasLayer
class_name BigRainforestShop

signal order_placed(item_id: String)
signal closed

const HEADER := Color(0.12, 0.38, 0.22)
const TAB_ON := Color(0.18, 0.52, 0.32)
const TAB_OFF := Color(0.88, 0.9, 0.86)
const TAB_TEXT_ON := Color(1, 1, 1)
const TAB_TEXT_OFF := Color(0.25, 0.3, 0.28)

var _wallet: Wallet
var _budget: BuildBudget
var _active_tab := "structure"
var _panel: PanelContainer
var _cash_label: Label
var _spend_label: Label
var _items_box: VBoxContainer
var _status_label: Label
var _tab_buttons: Dictionary = {}


func setup(wallet: Wallet, budget: BuildBudget) -> void:
	_wallet = wallet
	_budget = budget
	if _budget != null and not _budget.spend_changed.is_connected(_on_spend_changed):
		_budget.spend_changed.connect(_on_spend_changed)
	_build_ui()
	_refresh_cash()
	_refresh_spend()
	_set_tab("structure")
	hide()


func open_shop() -> void:
	show()
	_refresh_cash()
	_refresh_spend()
	_set_tab(_active_tab)
	_status_label.text = "Prime delivery — parachute drop at the pad."


func close_shop() -> void:
	hide()
	closed.emit()


func is_open() -> bool:
	return visible


func _build_ui() -> void:
	layer = 20

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(700, 520)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -350
	_panel.offset_top = -260
	_panel.offset_right = 350
	_panel.offset_bottom = 260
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
	title.text = "Big Rainforest — Parts & Fuel"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", HEADER)
	header_row.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(spacer)

	_cash_label = Label.new()
	_cash_label.add_theme_font_size_override("font_size", 16)
	header_row.add_child(_cash_label)

	var close_btn := Button.new()
	close_btn.text = "Back to Desktop [Esc]"
	close_btn.pressed.connect(close_shop)
	header_row.add_child(close_btn)

	_spend_label = Label.new()
	_spend_label.add_theme_font_size_override("font_size", 14)
	_spend_label.add_theme_color_override("font_color", Color(0.35, 0.35, 0.35))
	vbox.add_child(_spend_label)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	vbox.add_child(tabs)

	for tab_def in PartCatalog.SHOP_TABS:
		var tab_id := str(tab_def.get("id", ""))
		var tab_btn := Button.new()
		tab_btn.text = str(tab_def.get("label", tab_id))
		tab_btn.custom_minimum_size = Vector2(0, 32)
		tab_btn.pressed.connect(func(): _set_tab(tab_id))
		tabs.add_child(tab_btn)
		_tab_buttons[tab_id] = tab_btn

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 360)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_items_box = VBoxContainer.new()
	_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_items_box)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.25, 0.25, 0.25))
	vbox.add_child(_status_label)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_shop()


func _set_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_refresh_tab_styles()
	_populate_items()


func _refresh_tab_styles() -> void:
	for tab_id: String in _tab_buttons:
		var btn: Button = _tab_buttons[tab_id]
		var on: bool = tab_id == _active_tab
		var bg: Color = TAB_ON if on else TAB_OFF
		var fg: Color = TAB_TEXT_ON if on else TAB_TEXT_OFF
		var style := StyleBoxFlat.new()
		style.bg_color = bg
		style.set_corner_radius_all(6)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		btn.add_theme_color_override("font_color", fg)
		btn.add_theme_color_override("font_hover_color", fg)
		btn.add_theme_color_override("font_pressed_color", fg)


func _populate_items() -> void:
	for child in _items_box.get_children():
		child.queue_free()

	var items := PartCatalog.items_in_shop_tab(_active_tab)
	if items.is_empty():
		var empty := Label.new()
		empty.text = "Nothing in this tab yet."
		_items_box.add_child(empty)
		return

	for item in items:
		_items_box.add_child(_make_item_row(item))


func _make_item_row(item: Dictionary) -> PanelContainer:
	var row := PanelContainer.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	row.add_child(h)

	var thumb_wrap := PanelContainer.new()
	thumb_wrap.custom_minimum_size = Vector2(72, 72)
	h.add_child(thumb_wrap)

	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(64, 64)
	thumb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var preview := PartCatalog.preview_texture_for_item(item)
	if preview != null:
		thumb.texture = preview
	thumb_wrap.add_child(thumb)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)

	var name_lbl := Label.new()
	name_lbl.text = str(item.get("name", "Item"))
	name_lbl.add_theme_font_size_override("font_size", 16)
	info.add_child(name_lbl)

	var blurb := Label.new()
	blurb.text = str(item.get("blurb", ""))
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.add_theme_font_size_override("font_size", 12)
	blurb.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
	info.add_child(blurb)

	var price := float(item.get("price", 0.0))
	var buy := Button.new()
	buy.custom_minimum_size = Vector2(88, 40)
	buy.text = "$" + str(snapped(price, 0.01))
	buy.pressed.connect(func(): _try_order(str(item.get("id", ""))))
	h.add_child(buy)
	return row


func _try_order(item_id: String) -> void:
	var item := PartCatalog.get_item(item_id)
	if item.is_empty():
		return
	var price := float(item.get("price", 0.0))
	if _wallet == null:
		_status_label.text = "No wallet linked."
		return
	if _wallet.dollars < price:
		_status_label.text = "Insufficient funds — earn altitude cash or pick a cheaper part."
		return
	order_placed.emit(item_id)
	_status_label.text = "Ordered " + str(item.get("name", item_id)) + " — en route by parachute."


func _refresh_cash() -> void:
	if _cash_label == null or _wallet == null:
		return
	_cash_label.text = "Cash: $" + str(snapped(_wallet.dollars, 0.1))


func _refresh_spend() -> void:
	if _spend_label == null or _budget == null:
		return
	_spend_label.text = "Build spend this session: " + _budget.format_dollars(_budget.session_spend)


func _on_spend_changed(_total: float) -> void:
	_refresh_spend()
