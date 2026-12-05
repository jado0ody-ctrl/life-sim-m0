extends SceneTree
## LINUX AUTOMATED CHECKS. These say nothing about Android or phone performance.
 
var results: Array = []
 
 
func _initialize() -> void:
    _t_replay()
    _t_no_network()
    _t_sim_is_pure_data()
    _t_assets_and_world()
    var failed := false
    for r in results:
        print("TEST_RESULT %s %s %s" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
        if not r[1]:
            failed = true
    quit(1 if failed else 0)
 
 
func _check(test_name: String, ok: bool, detail: String = "") -> void:
    results.append([test_name, ok, detail])
 
 
func _script_cmds() -> Array:
    return [
        {"type": "enter_house", "actor": "p1", "house": "house_1"},
        {"type": "toggle_light", "actor": "p1", "id": "lamp_1"},
        {"type": "move_object", "actor": "p1", "id": "chair_1", "pos": [1.0, 0.0, -0.5], "rot": 1.57},
        {"type": "toggle_light", "actor": "p1", "id": "lamp_1"},
        {"type": "exit_house", "actor": "p1"},
    ]
 
 
func _t_replay() -> void:
    var a := Sim.new()
    var all_ok := true
    for c in _script_cmds():
        if not a.submit(c):
            all_ok = false
    _check("commands_accepted", all_ok)
    var b := Sim.replay(a.command_log)
    _check("replay_gives_identical_state", a.state_hash() == b.state_hash(), "hash=%d" % a.state_hash())
    var s := Sim.new()
    var rejected := not s.submit({"type": "exit_house", "actor": "p1"})
    rejected = rejected and not s.submit({"type": "toggle_light", "actor": "p1", "id": "nope"})
    rejected = rejected and not s.submit({"type": "move_object", "actor": "p1", "id": "chair_1", "pos": [99.0, 0.0, 0.0]})
    _check("invalid_commands_rejected", rejected and s.command_log.is_empty())
 
 
func _t_sim_is_pure_data() -> void:
    var s := Sim.new()
    # Check through a Variant: GDScript rejects "s is Node" at parse time because
    # s is statically a Sim (RefCounted) and can never be a Node.
    var v: Variant = s
    _check("sim_has_no_scene_nodes", v is RefCounted and not (v is Node), "native base: " + s.get_class())
 
 
func _scan(path: String, out: Array) -> void:
    for f in DirAccess.get_files_at(path):
        if f.ends_with(".gd"):
            out.append(path.path_join(f))
    for d in DirAccess.get_directories_at(path):
        _scan(path.path_join(d), out)
 
 
func _t_no_network() -> void:
    var files: Array = []
    _scan("res://game", files)
    var forbidden := ["MultiplayerAPI", "ENetMultiplayer", "WebSocket", "HTTPRequest", "TCPServer", "StreamPeerTCP", "PacketPeer", "UDPServer", "multiplayer.", "@rpc"]
    var hits: Array[String] = []
    for p in files:
        var fa := FileAccess.open(p, FileAccess.READ)
        var text := fa.get_as_text()
        for tok in forbidden:
            if text.contains(tok):
                hits.append("%s uses %s" % [p, tok])
    _check("no_networking_code", hits.is_empty(), "; ".join(hits) + " (scanned %d files)" % files.size())
 
 
func _count_nodes(n: Node, acc: Dictionary) -> void:
    acc["nodes"] += 1
    if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
        acc["meshes"] += 1
        var m: Mesh = (n as MeshInstance3D).mesh
        for i in range(m.get_surface_count()):
            var arr := m.surface_get_arrays(i)
            if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
                acc["vertices"] += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
    for c in n.get_children():
        _count_nodes(c, acc)
 
 
func _t_assets_and_world() -> void:
    AssetLib.ensure()
    _check("asset_manifest_present", AssetLib.count() > 0, "%d glb files" % AssetLib.count())
    var cats := {
        "houses": ["city-kit-suburban", ["building-type"]],
        "fences": ["city-kit-suburban", ["fence"]],
        "trees": ["city-kit-suburban", ["tree"]],
        "characters": ["blocky-characters", ["character"]],
        "sofa": ["furniture-kit", ["sofa"]],
        "table": ["furniture-kit", ["table"]],
        "chair": ["furniture-kit", ["chair"]],
        "lamp": ["furniture-kit", ["lamp"]],
        "bookcase": ["furniture-kit", ["bookcase"]],
        "plant": ["furniture-kit", ["plant"]],
        "rug": ["furniture-kit", ["rug"]],
    }
    for k in cats:
        var found := AssetLib.find(cats[k][0], cats[k][1])
        _check("asset_category_" + k, not found.is_empty(), "%d models, e.g. %s" % [found.size(), found[0].get_file() if not found.is_empty() else "NONE"])
    var sim := Sim.new()
    var w := World.new()
    root.add_child(w)
    w.build(sim)
    _check("world_builds_without_missing_assets", w.missing.is_empty(), ", ".join(w.missing))
    var acc := {"nodes": 0, "meshes": 0, "vertices": 0}
    _count_nodes(w, acc)
    print("STATIC_STATS nodes=%d meshes=%d vertices=%d (static scene size, NOT a performance measurement)" % [acc["nodes"], acc["meshes"], acc["vertices"]])
    _check("scene_has_content", acc["meshes"] > 50, "%d meshes" % acc["meshes"])
 
