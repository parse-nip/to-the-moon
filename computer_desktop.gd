extends CanvasLayer
class_name ComputerDesktop

signal closed

const DESKTOP := Color(0.22, 0.42, 0.58)

var _wallet: Wallet
var _budget: BuildBudget
var _contracts: Contracts
var _shop: BigRainforestShop
var _email: ContractEmailApp
var _build_share: BuildShareApp
var _save_game: SaveGameApp

var _desktop_panel: PanelContainer
var _icon_grid: GridContainer
var _hint_label: Label


func setup(
	wallet: Wallet,
	budget: BuildBudget,
	contracts: Contracts,
	shop: BigRainforestShop
) -> void:
	_wallet = wallet
	_budget = budget
	_contracts = contracts
	_shop = shop
	_build_ui()
	_email = ContractEmailApp.new()
	_email.setup(_contracts, _budget)
	add_child(_email)
	_email.closed.connect(_on_email_closed)
	if _shop != null and not _shop.closed.is_connected(_on_shop_closed):
		_shop.closed.connect(_on_shop_closed)
	hide()


func setup_build_share(share_app: BuildShareApp) -> void:
	_build_share = share_app
	if _build_share != null and not _build_share.closed.is_connected(_on_share_closed):
		_build_share.closed.connect(_on_share_closed)


func setup_save_game(save_app: SaveGameApp) -> void:
	_save_game = save_app
	if _save_game != null and not _save_game.closed.is_connected(_on_save_closed):
		_save_game.closed.connect(_on_save_closed)


func open_desktop() -> void:
	show()
	_show_desktop_home()


func close_desktop() -> void:
	if _shop != null and _shop.is_open():
		_shop.close_shop()
	if _email != null and _email.is_open():
		_email.close_inbox()
	if _build_share != null and _build_share.is_open():
		_build_share.close_app()
	if _save_game != null and _save_game.is_open():
		_save_game.close_app()
	hide()
	closed.emit()


func is_open() -> bool:
	return (
		visible
		or (_shop != null and _shop.is_open())
		or (_email != null and _email.is_open())
		or (_build_share != null and _build_share.is_open())
		or (_save_game != null and _save_game.is_open())
	)


func _build_ui() -> void:
	layer = 19

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	_desktop_panel = PanelContainer.new()
	_desktop_panel.custom_minimum_size = Vector2(720, 480)
	_desktop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_desktop_panel.offset_left = -360
	_desktop_panel.offset_top = -240
	_desktop_panel.offset_right = 360
	_desktop_panel.offset_bottom = 240
	root.add_child(_desktop_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	_desktop_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "Workshop PC"
	title.add_theme_font_size_override("font_size", 24)
	header.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "Shut Down [Esc]"
	close_btn.pressed.connect(close_desktop)
	header.add_child(close_btn)

	_hint_label = Label.new()
	_hint_label.text = "Workshop mail — accept contracts here. Press [B] to shop anywhere."
	_hint_label.add_theme_font_size_override("font_size", 14)
	_hint_label.add_theme_color_override("font_color", Color(0.35, 0.35, 0.35))
	vbox.add_child(_hint_label)

	_icon_grid = GridContainer.new()
	_icon_grid.columns = 2
	_icon_grid.add_theme_constant_override("h_separation", 24)
	_icon_grid.add_theme_constant_override("v_separation", 24)
	_icon_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_icon_grid)

	_add_app_icon(
		"Mail",
		"Job offers & contracts\nRead mail, accept or decline",
		Color(0.18, 0.28, 0.52),
		_open_mail_app
	)


func _add_app_icon(app_name: String, subtitle: String, accent: Color, callback: Callable) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(300, 140)
	btn.pressed.connect(callback)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	btn.add_child(box)

	var name_lbl := Label.new()
	name_lbl.text = app_name
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", accent)
	box.add_child(name_lbl)

	var sub := Label.new()
	sub.text = subtitle
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
	box.add_child(sub)

	_icon_grid.add_child(btn)


func _show_desktop_home() -> void:
	if _desktop_panel != null:
		_desktop_panel.show()


func _hide_desktop_home() -> void:
	if _desktop_panel != null:
		_desktop_panel.hide()


func _open_shop_app() -> void:
	if _shop == null:
		return
	_hide_desktop_home()
	_shop.open_shop()


func _open_mail_app() -> void:
	if _email == null:
		return
	_hide_desktop_home()
	_email.open_inbox()


func _open_share_app() -> void:
	if _build_share == null:
		return
	_hide_desktop_home()
	_build_share.open_app()


func _open_save_app() -> void:
	if _save_game == null:
		return
	_hide_desktop_home()
	_save_game.open_app()


func _on_shop_closed() -> void:
	if visible:
		_show_desktop_home()


func _on_email_closed() -> void:
	if visible:
		_show_desktop_home()


func _on_share_closed() -> void:
	if visible:
		_show_desktop_home()


func _on_save_closed() -> void:
	if visible:
		_show_desktop_home()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _shop != null and _shop.is_open():
		return
	if _email != null and _email.is_open():
		return
	if _build_share != null and _build_share.is_open():
		return
	if _save_game != null and _save_game.is_open():
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_desktop()
