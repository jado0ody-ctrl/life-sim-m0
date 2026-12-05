class_name NpcWalker
extends Node3D
## M0 neighbour: walks a fixed route. No needs/moods/AI yet (that is later milestones).

var waypoints: Array[Vector3] = []
var speed := 1.3
var _i := 0
var _anim: AnimationPlayer


func setup(model_path: String, route: Array[Vector3], start_index: int, height: float = 1.8) -> bool:
    var inst := AssetLib.instance(model_path)
    if inst == null:
        return false
    add_child(AssetLib.fit(inst, height, "y"))
    waypoints = route
    _i = start_index % route.size()
    position = route[_i]
    _anim = _find_anim(self)
    if _anim != null:
        var pick := ""
        for a in _anim.get_animation_list():
            if String(a).to_lower().contains("walk"):
                pick = String(a)
                break
        if pick == "":
            for a in _anim.get_animation_list():
                if String(a) != "RESET":
                    pick = String(a)
                    break
        if pick != "":
            _anim.get_animation(pick).loop_mode = Animation.LOOP_LINEAR
            _anim.play(pick)
    AssetLib.set_vis_range(self, 90.0)
    return true


func _find_anim(n: Node) -> AnimationPlayer:
    if n is AnimationPlayer:
        return n as AnimationPlayer
    for c in n.get_children():
        var r := _find_anim(c)
        if r != null:
            return r
    return null


func _process(delta: float) -> void:
    if waypoints.size() < 2:
        return
    var target := waypoints[_i]
    var to := target - position
    to.y = 0.0
    if to.length() < 0.3:
        _i = (_i + 1) % waypoints.size()
        return
    var dir := to.normalized()
    position += dir * speed * delta
    rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 6.0 * delta)
