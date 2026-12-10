class_name TouchControls
extends Control
## Left side: floating virtual stick (move). Right side: drag to look. Round USE and JUMP buttons, MENU button.
## Every touch index is tracked separately so move + look + use work at the same time.

signal use_pressed
signal jump_pressed
signal menu_pressed

const STICK_R := 90.0
const USE_R := 58.0
const JUMP_R := 50.0

var enabled := true
var move_vec := Vector2.ZERO  # x right, y forward
var look_accum := Vector2.ZERO
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _look_id := -1
var _use_id := -1
var _use_center := Vector2.ZERO
var _jump_id := -1
var _jump_center := Vector2.ZERO
var _menu_rect := Rect2()


func _ready() -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    get_viewport().size_changed.connect(_layout)
    _layout()


func _layout() -> void:
    var s := get_viewport_rect().size
    _use_center = Vector2(s.x - 130.0, s.y - 120.0)
    _jump_center = Vector2(s.x - 285.0, s.y - 100.0)  # left of USE, same thumb; hit circles never overlap
    _menu_rect = Rect2(s.x - 120.0, 22.0, 96.0, 54.0)
    queue_redraw()


func reset_touches() -> void:
    _stick_id = -1
    _look_id = -1
    _use_id = -1
    _jump_id = -1
    move_vec = Vector2.ZERO
    look_accum = Vector2.ZERO
    queue_redraw()


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
        reset_touches()


func _input(event: InputEvent) -> void:
    if not enabled or not visible:
        return
    var width := get_viewport_rect().size.x
    if event is InputEventScreenTouch:
        var p: Vector2 = event.position
        if event.pressed:
            if _menu_rect.has_point(p):
                menu_pressed.emit()
            elif p.distance_to(_use_center) <= USE_R * 1.3 and _use_id == -1:
                _use_id = event.index
                use_pressed.emit()
            elif p.distance_to(_jump_center) <= JUMP_R * 1.3 and _jump_id == -1:
                _jump_id = event.index
                jump_pressed.emit()
            elif p.x < width * 0.4 and _stick_id == -1:
                _stick_id = event.index
                _stick_origin = p
                _stick_pos = p
            elif p.x >= width * 0.4 and _look_id == -1:
                _look_id = event.index
        else:
            if event.index == _stick_id:
                _stick_id = -1
                move_vec = Vector2.ZERO
            elif event.index == _look_id:
                _look_id = -1
            elif event.index == _use_id:
                _use_id = -1
            elif event.index == _jump_id:
                _jump_id = -1
        queue_redraw()
    elif event is InputEventScreenDrag:
        if event.index == _stick_id:
            var off: Vector2 = event.position - _stick_origin
            if off.length() > STICK_R:
                off = off.normalized() * STICK_R
            _stick_pos = _stick_origin + off
            move_vec = Vector2(off.x, -off.y) / STICK_R
            queue_redraw()
        elif event.index == _look_id:
            look_accum += event.relative


func _draw() -> void:
    var s := get_viewport_rect().size
    var base := _stick_origin if _stick_id != -1 else Vector2(170.0, s.y - 130.0)
    var knob := _stick_pos if _stick_id != -1 else base
    draw_circle(base, STICK_R, Color(1, 1, 1, 0.10))
    draw_arc(base, STICK_R, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
    draw_circle(knob, 34.0, Color(1, 1, 1, 0.35))
    draw_circle(_use_center, USE_R, Color(1, 1, 1, 0.18 if _use_id == -1 else 0.4))
    draw_arc(_use_center, USE_R, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 3.0)
    draw_circle(_jump_center, JUMP_R, Color(1, 1, 1, 0.18 if _jump_id == -1 else 0.4))
    draw_arc(_jump_center, JUMP_R, 0.0, TAU, 36, Color(1, 1, 1, 0.5), 3.0)
    var font := ThemeDB.fallback_font
    draw_string(font, _jump_center + Vector2(-26.0, 8.0), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.9))
    draw_string(font, _use_center + Vector2(-26.0, 9.0), "USE", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.9))
    draw_rect(_menu_rect, Color(0, 0, 0, 0.35), true)
    draw_rect(_menu_rect, Color(1, 1, 1, 0.5), false, 2.0)
    draw_string(font, _menu_rect.position + Vector2(10.0, 36.0), "MENU", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, 0.9))
