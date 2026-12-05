class_name Sim
extends RefCounted
## Authoritative game state + command pipeline. Pure data, no scene nodes.
## Multiplayer-ready by design: a future server would own one Sim and clients
## would only send commands. M0 contains NO networking code.

signal command_applied(cmd: Dictionary)

const STREET := "street"

var state: Dictionary = {}
var command_log: Array = []


func _init() -> void:
    reset()


func reset() -> void:
    state = {
        "version": 1,
        "players": {"p1": {"location": STREET}},
        "lights": {"lamp_1": true},
        "objects": {"chair_1": {"pos": [0.0, 0.0, 0.0], "rot": 0.0, "placed": false}},
    }
    command_log = []


func player_location(actor: String = "p1") -> String:
    return String(state["players"][actor]["location"])


func submit(cmd: Dictionary) -> bool:
    if not validate(cmd):
        return false
    _apply(cmd)
    command_log.append(cmd.duplicate(true))
    command_applied.emit(cmd)
    return true


func validate(cmd: Dictionary) -> bool:
    var actor := String(cmd.get("actor", ""))
    if not state["players"].has(actor):
        return false
    match String(cmd.get("type", "")):
        "enter_house":
            return player_location(actor) == STREET and String(cmd.get("house", "")) == "house_1"
        "exit_house":
            return player_location(actor) != STREET
        "toggle_light":
            return state["lights"].has(String(cmd.get("id", "")))
        "move_object":
            var pos = cmd.get("pos", [])
            if not state["objects"].has(String(cmd.get("id", ""))):
                return false
            if not (pos is Array) or (pos as Array).size() != 3:
                return false
            return absf(float(pos[0])) < 10.0 and absf(float(pos[2])) < 10.0
    return false


func _apply(cmd: Dictionary) -> void:
    var actor := String(cmd["actor"])
    match String(cmd["type"]):
        "enter_house":
            state["players"][actor]["location"] = String(cmd["house"])
        "exit_house":
            state["players"][actor]["location"] = STREET
        "toggle_light":
            var lid := String(cmd["id"])
            state["lights"][lid] = not bool(state["lights"][lid])
        "move_object":
            var obj: Dictionary = state["objects"][String(cmd["id"])]
            obj["pos"] = (cmd["pos"] as Array).duplicate()
            obj["rot"] = float(cmd.get("rot", 0.0))
            obj["placed"] = true


func state_hash() -> int:
    return JSON.stringify(state, "", true).hash()


static func replay(log: Array) -> Sim:
    var s := Sim.new()
    for c in log:
        s.submit(c)
    return s
