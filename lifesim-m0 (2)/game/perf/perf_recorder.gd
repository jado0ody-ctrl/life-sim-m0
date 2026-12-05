class_name PerfRecorder
extends Node
## Records frame times during a measured run and builds a plain-text report.
## Results are only meaningful when produced on the real Android device (the report says so).

var active := false
var label := ""
var interrupted := false
var elapsed := 0.0
var frames := PackedFloat32Array()  # milliseconds
var stamps := PackedFloat32Array()  # seconds since start
var draw_calls := PackedFloat32Array()
var prims := PackedFloat32Array()
var _sample := 0.0
var expected_seconds := 0.0


func start(lbl: String, seconds: float) -> void:
    label = lbl
    expected_seconds = seconds
    interrupted = false
    elapsed = 0.0
    frames = PackedFloat32Array()
    stamps = PackedFloat32Array()
    draw_calls = PackedFloat32Array()
    prims = PackedFloat32Array()
    _sample = 0.0
    active = true


func _process(delta: float) -> void:
    if not active:
        return
    elapsed += delta
    frames.append(delta * 1000.0)
    stamps.append(elapsed)
    _sample += delta
    if _sample >= 1.0:
        _sample = 0.0
        draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
        prims.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))


func stop() -> String:
    active = false
    return build_report()


func _avg_fps_between(t0: float, t1: float) -> float:
    var n := 0
    var span := 0.0
    for i in range(stamps.size()):
        if stamps[i] >= t0 and stamps[i] <= t1:
            n += 1
            span += frames[i] / 1000.0
    return float(n) / span if span > 0.0 else 0.0


func _pct(sorted_ms: PackedFloat32Array, p: float) -> float:
    if sorted_ms.is_empty():
        return 0.0
    var i := clampi(int(ceil(p * sorted_ms.size())) - 1, 0, sorted_ms.size() - 1)
    return sorted_ms[i]


func _mean(a: PackedFloat32Array) -> float:
    if a.is_empty():
        return 0.0
    var s := 0.0
    for v in a:
        s += v
    return s / a.size()


func build_report() -> String:
    var on_phone := OS.get_name() == "Android"
    var n := frames.size()
    var lines: Array[String] = []
    lines.append("=== MEASURED RUN: %s ===" % label)
    lines.append("Device: %s | OS: %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()])
    lines.append("GPU: %s | Godot %s" % [RenderingServer.get_video_adapter_name(), Engine.get_version_info()["string"]])
    lines.append("Window: %s | build: %s" % [str(DisplayServer.window_get_size()), _build_id()])
    if not on_phone:
        lines.append("NOT ANDROID: these numbers do NOT count for the acceptance criteria.")
    if interrupted:
        lines.append("INVALID: the app was sent to the background during the run.")
    if n == 0:
        lines.append("No frames recorded.")
        return "\n".join(lines)
    var total := elapsed
    var sorted := frames.duplicate()
    sorted.sort()
    var over50 := 0
    var over34 := 0
    for ms in frames:
        if ms > 50.0:
            over50 += 1
        if ms > 34.0:
            over34 += 1
    var avg_fps := float(n) / total
    lines.append("Duration: %.0f s (planned %.0f s), frames: %d" % [total, expected_seconds, n])
    lines.append("Average FPS: %.1f   (target >= 29.5)" % avg_fps)
    lines.append("Frame time ms: median %.1f | p95 %.1f | p99 %.1f | worst %.1f" % [_pct(sorted, 0.5), _pct(sorted, 0.95), _pct(sorted, 0.99), sorted[sorted.size() - 1]])
    lines.append("Frames over 50 ms: %.2f %%   (target <= 2 %%)" % (100.0 * over50 / n))
    lines.append("Frames over 34 ms: %.2f %%" % (100.0 * over34 / n))
    lines.append("Draw calls/frame: avg %.0f | Primitives/frame avg %.0f" % [_mean(draw_calls), _mean(prims)])
    lines.append("Static memory: %.0f MB | Video memory: %.0f MB" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
    var drop := -1.0
    if total >= 480.0:
        var first := _avg_fps_between(0.0, 120.0)
        var last := _avg_fps_between(total - 120.0, total)
        drop = 100.0 * (first - last) / first if first > 0.0 else 0.0
        lines.append("First 2 min avg %.1f FPS | last 2 min avg %.1f FPS | drop %.1f %%   (target <= 15 %%)" % [first, last, drop])
    if on_phone and not interrupted:
        var meets := avg_fps >= 29.5 and (100.0 * over50 / n) <= 2.0
        lines.append("Measured result vs targets: " + ("MEETS the frame-rate targets in this run" if meets else "BELOW the frame-rate targets in this run"))
        lines.append("(Only the project owner's review of these numbers can mark criteria passed.)")
    return "\n".join(lines)


func _build_id() -> String:
    var f := FileAccess.open("res://build_info.txt", FileAccess.READ)
    return f.get_as_text().strip_edges() if f != null else "dev"
