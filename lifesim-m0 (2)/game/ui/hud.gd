class_name Hud
extends CanvasLayer

signal action(name: String)

var stats: Label
var game_time_label: Label
var prompt: Label
var banner: Label

var menu: PanelContainer
var report_panel: PanelContainer
var report_label: Label
var shadows_btn: Button


func _ready() -> void:
	layer = 10

	stats = _label(Vector2(24.0, 14.0), 18, false)

	game_time_label = _label(Vector2(24.0, 42.0), 16, false)
	game_time_label.text = "08:00 | Saturday, 1 January | Winter"

	banner = _label(Vector2(24.0, 70.0), 20, false)
	banner.modulate = Color(1.0, 0.5, 0.4)

	prompt = _label(Vector2(340.0, 430.0), 26, true)

	var cross := _label(Vector2(632.0, 266.0), 28, false)
	cross.text = "+"

	_build_menu()
	_build_report()


func _label(pos: Vector2, size_px: int, centered: bool) -> Label:
	var label_node := Label.new()

	label_node.position = pos
	label_node.add_theme_font_size_override("font_size", size_px)
	label_node.add_theme_color_override("font_outline_color", Color.BLACK)
	label_node.add_theme_constant_override("outline_size", 6)
	label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if centered:
		label_node.custom_minimum_size = Vector2(600.0, 40.0)
		label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	add_child(label_node)

	return label_node


func _btn(parent: Node, button_text: String, act: String) -> Button:
	var button := Button.new()

	button.text = button_text
	button.custom_minimum_size = Vector2(480.0, 50.0)
	button.add_theme_font_size_override("font_size", 22)

	button.pressed.connect(
		func() -> void:
			action.emit(act)
	)

	parent.add_child(button)

	return button


func _build_menu() -> void:
	menu = PanelContainer.new()

	var box := VBoxContainer.new()
	menu.add_child(box)

	var title := Label.new()
	title.text = "LifeSim M0 - feasibility test"
	title.add_theme_font_size_override("font_size", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	box.add_child(title)

	_btn(box, "Resume (free walk)", "resume")
	_btn(box, "5-min walk test (measured run)", "walk5")
	_btn(box, "10-min soak test (measured run)", "soak10")
	_btn(box, "Uncapped diagnostic (5 min)", "uncapped")

	shadows_btn = _btn(box, "Shadows: OFF", "shadows")

	_btn(box, "Show last report", "report")

	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _build_report() -> void:
	report_panel = PanelContainer.new()

	var box := VBoxContainer.new()
	report_panel.add_child(box)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(1100.0, 400.0)

	box.add_child(scroll)

	report_label = Label.new()
	report_label.add_theme_font_size_override("font_size", 18)
	report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	report_label.custom_minimum_size = Vector2(1080.0, 0.0)

	scroll.add_child(report_label)

	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(200.0, 50.0)

	close.pressed.connect(
		func() -> void:
			show_menu(true)
	)

	box.add_child(close)

	add_child(report_panel)

	report_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	report_panel.visible = false


func show_menu(value: bool) -> void:
	menu.visible = value

	if value:
		report_panel.visible = false


func is_menu_open() -> bool:
	return menu.visible or report_panel.visible


func set_stats(value: String) -> void:
	stats.text = value


func set_game_time(data: Dictionary) -> void:
	var time_text: String = String(data.get("time_text", "08:00"))
	var weekday: String = String(data.get("weekday", "Saturday"))
	var day_number: int = int(data.get("day", 1))
	var month_name: String = String(data.get("month_name", "January"))
	var season: String = String(data.get("season", "Winter"))

	var weekend_text: String = ""

	if bool(data.get("is_weekend", false)):
		weekend_text = " | Weekend"

	var events: Array = data.get("events", [])
	var event_text: String = ""

	for event in events:
		event_text += " | " + str(event)

	game_time_label.text = "%s | %s, %d %s | %s%s%s" % [
		time_text,
		weekday,
		day_number,
		month_name,
		season,
		weekend_text,
		event_text
	]


func set_prompt(value: String) -> void:
	prompt.text = value


func set_banner(value: String) -> void:
	banner.text = value


func show_report(value: String) -> void:
	report_label.text = value

	menu.visible = false
	report_panel.visible = true

	report_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
