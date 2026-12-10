extends SceneTree
## LINUX AUTOMATED CHECKS. These say nothing about Android or phone performance.
 
var results: Array = []
 
 
func _initialize() -> void:
    _t_replay()
    _t_no_network()
    _t_sim_is_pure_data()
    _t_assets_and_world()
    _t_weather_model()
    _t_calendar()
    _t_controls_api()
    _t_seasons_in_world()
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
 
 
func _t_weather_model() -> void:
    var seasons := ["Spring", "Summer", "Autumn", "Winter"]
    var valid := true
    var deterministic := true
    var winter_rain := false
    var summer_snow := false
    var summer_clear := 0
    var summer_total := 0
    var winter_snow := 0
    for season in seasons:
        for m in range(1, 13):
            for d in range(1, 31):
                for hour in [2, 10, 18]:
                    var a := WeatherModel.weather_for(1, m, d, hour, season)
                    var b := WeatherModel.weather_for(1, m, d, hour, season)
                    if a != b:
                        deterministic = false
                    if not (a in ["Clear", "Cloudy", "Rain", "Snow"]):
                        valid = false
                    if season == "Winter":
                        if a == "Rain":
                            winter_rain = true
                        if a == "Snow":
                            winter_snow += 1
                    if season == "Summer":
                        summer_total += 1
                        if a == "Clear":
                            summer_clear += 1
                        if a == "Snow":
                            summer_snow = true
    _check("weather_values_valid", valid)
    _check("weather_is_deterministic", deterministic)
    _check("weather_winter_never_rain_but_snows", not winter_rain and winter_snow > 0, "winter snow samples: %d" % winter_snow)
    _check("weather_summer_never_snows_mostly_clear", not summer_snow and summer_clear * 2 > summer_total, "%d of %d clear" % [summer_clear, summer_total])


func _t_calendar() -> void:
    var c := GameClock.new()
    var d0 := c.get_calendar_data()
    _check("calendar_starts_winter_day1", d0["season"] == "Winter" and d0["day"] == 1 and d0["month"] == 1 and d0["year"] == 1, d0["date_text"])
    c.advance_days(31)
    var d1 := c.get_calendar_data()
    _check("calendar_advance_days", d1["month"] == 2 and d1["day"] == 2 and d1["minute"] == 0 and d1["hour"] == 8, d1["date_text"])
    _check("calendar_weekday_advances", d0["weekday"] != d1["weekday"], "%s -> %s" % [d0["weekday"], d1["weekday"]])
    c.advance_to_next_season()
    var d2 := c.get_calendar_data()
    _check("calendar_next_season_is_spring_march_1", d2["season"] == "Spring" and d2["month"] == 3 and d2["day"] == 1, d2["date_text"])
    var wanted := {1: "Winter", 2: "Winter", 3: "Spring", 5: "Spring", 6: "Summer", 8: "Summer", 9: "Autumn", 11: "Autumn", 12: "Winter"}
    var seasons_ok := true
    for m in wanted:
        var probe := GameClock.new()
        probe.month = int(m)
        if probe.get_calendar_data()["season"] != wanted[m]:
            seasons_ok = false
        probe.free()
    _check("calendar_month_to_season_map", seasons_ok)
    var year_clock := GameClock.new()
    year_clock.advance_days(360)
    var yd := year_clock.get_calendar_data()
    _check("calendar_year_rolls_over", yd["year"] == 2 and yd["month"] == 1 and yd["day"] == 1, yd["date_text"])
    c.free()
    year_clock.free()


func _t_controls_api() -> void:
    var tc := TouchControls.new()
    _check("touch_controls_have_jump_signal", tc.has_signal("jump_pressed") and tc.has_signal("use_pressed") and tc.has_signal("menu_pressed"))
    tc.free()
    var p := Player.new()
    _check("player_has_jump_api", p.has_method("request_jump"))
    p.free()


func _t_seasons_in_world() -> void:
    var sim := Sim.new()
    var w := World.new()
    root.add_child(w)
    w.build(sim)
    var player := Player.new()
    root.add_child(player)
    var dn := DayNightController.new()
    dn.setup(w)
    root.add_child(dn)
    var sc := SeasonController.new()
    root.add_child(sc)
    sc.setup(w, player, dn)
    var clock := GameClock.new()
    var base := {"nodes": 0, "meshes": 0, "vertices": 0}
    _count_nodes(w, base)
    var cycle_ok := true
    var canopy_colors := {}
    var snow_by_season := {}
    for pass_index in range(2):
        for m in [4, 7, 10, 1]:
            clock.month = m
            clock.day = 12
            for forced in ["Auto", "Clear", "Cloudy", "Rain", "Snow"]:
                while sc.get_override() != forced:
                    sc.cycle_weather_override()
                for hr in [3, 13, 22]:
                    clock.minute_of_day = hr * 60
                    var data := clock.get_calendar_data()
                    dn.apply_time(data)
                    sc.apply_time(data)
            var season: String = clock.get_calendar_data()["season"]
            while sc.get_override() != "Auto":
                sc.cycle_weather_override()
            clock.minute_of_day = 13 * 60
            var final_data := clock.get_calendar_data()
            dn.apply_time(final_data)
            sc.apply_time(final_data)
            canopy_colors[season] = sc.sample_canopy_color().to_html()
            snow_by_season[season] = sc.snow_cover_visible_count()
    var after := {"nodes": 0, "meshes": 0, "vertices": 0}
    _count_nodes(w, after)
    _check("seasons_create_no_duplicate_objects", after["nodes"] == base["nodes"], "nodes %d -> %d after 2 full season/weather cycles" % [base["nodes"], after["nodes"]])
    _check("seasons_have_snow_cover_objects", sc.snow_cover_total() >= 10, "%d snow objects, built once" % sc.snow_cover_total())
    _check("snow_only_in_winter", int(snow_by_season["Winter"]) == sc.snow_cover_total() and int(snow_by_season["Summer"]) == 0 and int(snow_by_season["Spring"]) == 0 and int(snow_by_season["Autumn"]) == 0, str(snow_by_season))
    var distinct := {}
    for k in canopy_colors:
        distinct[canopy_colors[k]] = true
    _check("tree_colour_changes_with_season", distinct.size() == 4, str(canopy_colors))
    while sc.get_override() != "Snow":
        sc.cycle_weather_override()
    sc.apply_time(clock.get_calendar_data())
    var ps := sc.particle_state()
    _check("snow_weather_emits_snow_only", ps.get("snow", false) == true and ps.get("rain", true) == false, str(ps))
    while sc.get_override() != "Rain":
        sc.cycle_weather_override()
    sc.apply_time(clock.get_calendar_data())
    ps = sc.particle_state()
    _check("rain_weather_emits_rain_only", ps.get("rain", false) == true and ps.get("snow", true) == false, str(ps))
    clock.free()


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
 
