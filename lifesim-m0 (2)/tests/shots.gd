extends Node
## CI screenshot tool. Renders fixed viewpoints with Linux SOFTWARE rendering (xvfb + Mesa).
## These images show how the scene looks; they say NOTHING about phone performance or Android rendering.
## PNGs go to $SHOT_DIR (CI) or user://shots.


func _ready() -> void:
    await _run()
    get_tree().quit()


func _yaw_to(from: Vector3, to: Vector3) -> float:
    return atan2(-(to.x - from.x), -(to.z - from.z))


func _run() -> void:
    var out := OS.get_environment("SHOT_DIR")
    if out == "":
        out = "user://shots"
    DirAccess.make_dir_recursive_absolute(out)
    var sim := Sim.new()
    var world := World.new()
    add_child(world)
    world.build(sim)
    var player := Player.new()
    add_child(player)
    world.set_shadows(true)
    var day_night := DayNightController.new()
    day_night.setup(world)
    add_child(day_night)
    var seasons := SeasonController.new()
    add_child(seasons)
    seasons.setup(world, player, day_night)
    var org := World.INTERIOR_ORIGIN
    var views := [
        {"name": "01_street_from_spawn", "pos": world.street_spawn, "yaw": PI, "inside": false},
        {"name": "02_street_down_the_road", "pos": Vector3(-42.0, 0.1, 5.4), "yaw": -PI / 2.0, "inside": false},
        {"name": "03_home_front_door", "pos": world.exit_spawn, "yaw": world.exit_yaw, "inside": false},
        {"name": "04_interior_entrance", "pos": world.interior_spawn, "yaw": 0.0, "inside": true},
        {"name": "05_interior_window", "pos": org + Vector3(-1.5, 0.1, 1.2), "yaw": _yaw_to(org + Vector3(-1.5, 0.1, 1.2), org + Vector3(2.2, 0.1, -3.0)), "inside": true},
        {"name": "06_interior_bookcase", "pos": org + Vector3(2.4, 0.1, 1.0), "yaw": _yaw_to(org + Vector3(2.4, 0.1, 1.0), org + Vector3(-3.6, 0.1, -1.0)), "inside": true},
    ]
    # Season / weather views: the real calendar data drives the real controllers, exactly like in the game.
    var clock := GameClock.new()
    var looks := [
        {"name": "07_spring_clear", "month": 4, "hour": 12, "weather": "Clear"},
        {"name": "08_summer_clear", "month": 7, "hour": 12, "weather": "Clear"},
        {"name": "09_autumn_clear", "month": 10, "hour": 12, "weather": "Clear"},
        {"name": "10_winter_snow", "month": 1, "hour": 12, "weather": "Snow"},
        {"name": "11_rain_spring", "month": 4, "hour": 12, "weather": "Rain"},
        {"name": "12_winter_night", "month": 1, "hour": 21, "weather": "Clear"},
    ]
    var street_view: Dictionary = views[0]
    for look in looks:
        clock.month = int(look["month"])
        clock.day = 12
        clock.minute_of_day = int(look["hour"]) * 60
        while seasons.get_override() != String(look["weather"]):
            seasons.cycle_weather_override()
        seasons.request_snap()
        var data := clock.get_calendar_data()
        day_night.apply_time(data)
        seasons.apply_time(data)
        player.teleport(street_view["pos"], float(street_view["yaw"]))
        player.camera.environment = null
        for i in range(40):
            await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var simg := get_viewport().get_texture().get_image()
        var spath := out.path_join(String(look["name"]) + ".png")
        var serr := simg.save_png(spath)
        print("SHOT %s -> %s (error code %d, size %s)" % [look["name"], spath, serr, str(simg.get_size())])
    # back to the default look for the original views
    clock.month = 1
    clock.minute_of_day = 8 * 60
    while seasons.get_override() != "Auto":
        seasons.cycle_weather_override()
    seasons.request_snap()
    var base_data := clock.get_calendar_data()
    day_night.apply_time(base_data)
    seasons.apply_time(base_data)
    for v in views:
        player.teleport(v["pos"], float(v["yaw"]))
        if bool(v["inside"]):
            player.camera.environment = world.interior_env
        else:
            player.camera.environment = null
        for i in range(6):
            await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        var path := out.path_join(String(v["name"]) + ".png")
        var err := img.save_png(path)
        print("SHOT %s -> %s (error code %d, size %s)" % [v["name"], path, err, str(img.get_size())])
