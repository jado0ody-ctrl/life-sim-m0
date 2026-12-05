class_name Hud
extends CanvasLayer
## Stats, prompt, banner, pause menu and report screen.

signal action(name: String)

var stats: Label
var prompt: Label
var banner: Label
var menu: PanelContainer
var report_panel: PanelContainer
var report_label: Label
var shadows_btn: Button


func _ready() -> void:
    layer = 10
    stats = _label(Vector2(24.0, 14.0), 18, false)
    banner = _label(Vector2(24.0, 70.0), 20, false)
    banner.modulate = Color(1.0, 0.5, 0.4)
    prompt = _label(Vector2(340.0, 430.0), 26, true)
    var cross := _label(Vector2(632.0, 266.0), 28, false)
    cross.text = "+"
    _build_menu()
    _build_report()


func _label(pos: Vector2, size_px: int, centered: bool) -> Label:
    var l := Label.new()
    l.position = pos
    l.add_theme_font_size_override("font_size", size_px)
    l.add_theme_color_override("font_outline_color", Color.BLACK)
    l.add_theme_constant_override("outline_size", 6)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if centered:
        l.custom_minimum_size = Vector2(600.0, 40.0)
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(l)
    return l


func _btn(parent: Node, text: String, act: String) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(480.0, 50.0)
    b.add_theme_font_size_override("font_size", 22)
    b.pressed.connect(func() -> void: action.emit(act))
    parent.add_child(b)
    return b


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
    close.pressed.connect(func() -> void: report_panel.visible = false)
    box.add_child(close)
    add_child(report_panel)
    report_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    report_panel.visible = false


func show_menu(v: bool) -> void:
    menu.visible = v
    if v:
        report_panel.visible = false


func is_menu_open() -> bool:
    return menu.visible or report_panel.visible


func set_stats(t: String) -> void:
    stats.text = t


func set_prompt(t: String) -> void:
    prompt.text = t


func set_banner(t: String) -> void:
    banner.text = t


func show_report(t: String) -> void:
    report_label.text = t
    menu.visible = false
    report_panel.visible = true
    report_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
