class_name Hud
extends CanvasLayer

signal action(name: String)

var stats: Label
var prompt: Label
var banner: Label

var date_panel: PanelContainer
var clock_label: Label
var date_label: Label
var season_label: Label

var menu: PanelContainer
var report_panel: PanelContainer
var report_label: Label
var shadows_btn: Button
var weather_btn: Button


func _ready() -> void:
	layer = 10

	stats = _label(Vector2(24.0, 14.0), 18, false)

	banner = _label(Vector2(24.0, 70.0), 20, false)
	banner.modulate = Color(1.0, 0.5, 0.4)

	prompt = _label(Vector2(340.0, 430.0), 26, true)

	var cross := _label(Vector2(632.0, 266.0), 28, false)
	cross.text = "+"

	_build_date_panel()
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


## Top-centre calendar card: time, full date (weekday, day, month, year), season and weather.
func _build_date_panel() -> void:
	date_panel = PanelContainer.new()
	date_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.12, 0.45)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	date_panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	date_panel.add_child(box)

	clock_label = _card_label(box, 28)
	date_label = _card_label(box, 18)
	season_label = _card_label(box, 16)

	clock_label.text = "08:00"
	date_label.text = "Saturday, 1 January, Year 1"
	season_label.text = "Winter"

	add_child(date_panel)
	date_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	date_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	date_panel.offset_top = 8.0


func _card_label(parent: Node, size_px: int) -> Label:
	var label_node := Label.new()

	label_node.add_theme_font_size_override("font_size", size_px)
	label_node.add_theme_color_override("font_outline_color", Color.BLACK)
	label_node.add_theme_constant_override("outline_size", 5)
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	parent.add_child(label_node)

	return label_node


func _btn(parent: Node, button_text: String, act: String) -> Button:
	var button := Button.new()

	button.text = button_text
	button.custom_minimum_size = Vector2(480.0, 44.0)
	button.add_theme_font_size_override("font_size", 20)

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

	weather_btn = _btn(box, "Weather: Auto", "weather")
	_btn(box, "Calendar: skip 1 day", "next_day")
	_btn(box, "Calendar: skip to next season", "next_season")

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


## weather is the label from SeasonController (empty until it exists). The calendar fields come straight from
## GameClock.get_calendar_data(): there is no second clock here.
func set_game_time(data: Dictionary, weather: String = "") -> void:
	var season: String = String(data.get("season", "Winter"))

	clock_label.text = String(data.get("time_text", "08:00"))
	date_label.text = String(data.get("date_text", ""))

	var line: String = "Season: %s" % season

	if weather != "":
		line += " | Weather: " + weather

	if bool(data.get("is_weekend", false)):
		line += " | Weekend"

	var events: Array = data.get("events", [])

	for event in events:
		line += " | " + str(event)

	season_label.text = line


func set_weather_button(label_text: String) -> void:
	weather_btn.text = "Weather: " + label_text


func set_prompt(value: String) -> void:
	prompt.text = value


func set_banner(value: String) -> void:
	banner.text = value


func show_report(value: String) -> void:
	report_label.text = value

	menu.visible = false
	report_panel.visible = true

	report_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
