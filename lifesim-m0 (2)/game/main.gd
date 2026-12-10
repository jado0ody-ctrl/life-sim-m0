extends Node3D

const GameClockScript = preload("res://game/core/game_clock.gd")
const DayNightControllerScript = preload("res://game/world/day_night_controller.gd")
const SeasonControllerScript = preload("res://game/world/season_controller.gd")

const CYCLE := 120.0
const ENTER_AT := 80.0
const EXIT_AT := 110.0

const OUTDOOR_ROUTE: Array[Vector3] = [
	Vector3(-9.0, 0.1, 6.0),
	Vector3(-40.0, 0.1, 6.0),
	Vector3(-40.0, 0.1, -6.0),
	Vector3(40.0, 0.1, -6.0),
	Vector3(40.0, 0.1, 6.0),
]

const INDOOR_ROUTE: Array[Vector3] = [
	Vector3(-2.0, 0.1, 1.0),
	Vector3(2.5, 0.1, -0.5),
	Vector3(-2.5, 0.1, -1.5),
	Vector3(0.0, 0.1, 1.5),
]

var sim := Sim.new()

var world: World
var player: Player
var controls: TouchControls
var hud: Hud
var perf: PerfRecorder

var game_clock
var day_night
var seasons

var carrying: StaticBody3D = null

var shadows := true

var run_mode := ""
var run_time := 0.0
var run_length := 0.0

var _route_i := 0
var _entered_this_cycle := false
var _exited_this_cycle := false

var last_report := "No report yet. Start a measured run from the menu."


func _ready() -> void:
	Engine.max_fps = 30
	DisplayServer.screen_set_keep_on(true)

	world = World.new()
	add_child(world)
	world.build(sim)

	player = Player.new()
	add_child(player)
	player.teleport(world.street_spawn, PI)

	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	controls = TouchControls.new()
	layer.add_child(controls)

	hud = Hud.new()
	add_child(hud)

	game_clock = GameClockScript.new()
	add_child(game_clock)

	day_night = DayNightControllerScript.new()
	day_night.setup(world)
	add_child(day_night)

	seasons = SeasonControllerScript.new()
	add_child(seasons)
	seasons.setup(world, player, day_night)

	game_clock.time_changed.connect(_on_game_time_changed)

	_on_game_time_changed(game_clock.get_calendar_data())

	world.set_shadows(shadows)
	hud.shadows_btn.text = "Shadows: ON" if shadows else "Shadows: OFF"

	perf = PerfRecorder.new()
	add_child(perf)

	controls.use_pressed.connect(_on_use)
	controls.jump_pressed.connect(_on_jump)
	controls.menu_pressed.connect(_open_menu)

	hud.action.connect(_on_menu_action)
	sim.command_applied.connect(_on_command)

	if not world.missing.is_empty():
		hud.set_banner("MISSING ASSETS: " + ", ".join(world.missing))

	_open_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if perf != null and perf.active:
			perf.interrupted = true


func _open_menu() -> void:
	if run_mode != "":
		return

	controls.enabled = false
	controls.reset_touches()

	hud.show_menu(true)


func _build_id() -> String:
	var file := FileAccess.open("res://build_info.txt", FileAccess.READ)

	if file != null:
		return file.get_as_text().strip_edges()

	return "dev"


func _on_menu_action(act: String) -> void:
	match act:
		"resume":
			hud.show_menu(false)
			controls.enabled = true

		"walk5":
			_start_run("5-min walk test", 300.0, false)

		"soak10":
			_start_run("10-min soak test", 600.0, false)

		"uncapped":
			_start_run("Uncapped diagnostic (5 min)", 300.0, true)

		"shadows":
			shadows = not shadows
			world.set_shadows(shadows)

			hud.shadows_btn.text = "Shadows: ON" if shadows else "Shadows: OFF"

		"weather":
			var weather_label: String = seasons.cycle_weather_override()
			hud.set_weather_button(weather_label)
			seasons.request_snap()
			_on_game_time_changed(game_clock.get_calendar_data())

		"next_day":
			game_clock.advance_days(1)

		"next_season":
			seasons.request_snap()
			game_clock.advance_to_next_season()

		"report":
			hud.show_report(last_report)


func _start_run(label_text: String, seconds: float, uncapped: bool) -> void:
	if sim.player_location() != Sim.STREET:
		sim.submit({
			"type": "exit_house",
			"actor": "p1"
		})

	carrying = null

	run_mode = label_text
	run_length = seconds
	run_time = 0.0

	_entered_this_cycle = false
	_exited_this_cycle = false
	_route_i = 0

	Engine.max_fps = 0 if uncapped else 30

	hud.show_menu(false)
	controls.enabled = false

	player.teleport(OUTDOOR_ROUTE[0], PI)
	player.autowalk = true
	player.auto_target = OUTDOOR_ROUTE[0]

	perf.start(label_text, seconds)


func _finish_run() -> void:
	last_report = perf.stop()

	player.autowalk = false

	Engine.max_fps = 30
	run_mode = ""

	DisplayServer.screen_set_keep_on(true)

	var file := FileAccess.open("user://last_report.txt", FileAccess.WRITE)

	if file != null:
		file.store_string(last_report)

	print(last_report)

	hud.show_report(last_report)


func _on_command(cmd: Dictionary) -> void:
	match String(cmd["type"]):
		"enter_house":
			player.teleport(world.interior_spawn, 0.0)
			player.camera.environment = world.interior_env

		"exit_house":
			player.teleport(world.exit_spawn, world.exit_yaw)
			player.camera.environment = null


func _on_jump() -> void:
	if run_mode != "":
		return

	player.request_jump()


func _on_use() -> void:
	if run_mode != "":
		return

	if carrying != null:
		_place_chair()
		return

	var target := player.target()

	if target == null:
		return

	match String(target.get_meta("kind")):
		"door_enter":
			sim.submit({
				"type": "enter_house",
				"actor": "p1",
				"house": "house_1"
			})

		"door_exit":
			sim.submit({
				"type": "exit_house",
				"actor": "p1"
			})

		"switch":
			sim.submit({
				"type": "toggle_light",
				"actor": "p1",
				"id": "lamp_1"
			})

		"movable":
			carrying = target as StaticBody3D
			carrying.collision_layer = 0


func _place_chair() -> void:
	var local_position := carrying.global_position - World.INTERIOR_ORIGIN

	carrying.collision_layer = 3

	sim.submit({
		"type": "move_object",
		"actor": "p1",
		"id": "chair_1",
		"pos": [
			local_position.x,
			0.0,
			local_position.z
		],
		"rot": carrying.rotation.y
	})

	world.sync_chair()
	carrying = null


func _process(delta: float) -> void:
	if controls.enabled and run_mode == "":
		player.move_input = controls.move_vec
		player.add_look(controls.look_accum)
		controls.look_accum = Vector2.ZERO

	elif run_mode == "":
		player.move_input = Vector2.ZERO
		controls.look_accum = Vector2.ZERO

	if carrying != null:
		var forward := -player.camera.global_basis.z
		forward.y = 0.0
		forward = forward.normalized()

		var position := player.global_position + forward * 1.6

		position.x = clampf(position.x, -3.5, 3.5)
		position.z = clampf(position.z, -2.5, 2.4)

		carrying.global_position = Vector3(
			position.x,
			World.INTERIOR_ORIGIN.y,
			position.z
		)

		carrying.rotation.y = player.yaw

	if run_mode != "":
		_run_step(delta)

	_update_hud()


func _run_step(delta: float) -> void:
	run_time += delta

	if run_time >= run_length:
		_finish_run()
		return

	var phase := fmod(run_time, CYCLE)

	if phase < ENTER_AT:
		_entered_this_cycle = false
		_exited_this_cycle = false

	if phase >= ENTER_AT:
		if not _entered_this_cycle and sim.player_location() == Sim.STREET:
			_entered_this_cycle = true

			sim.submit({
				"type": "enter_house",
				"actor": "p1",
				"house": "house_1"
			})

			_route_i = 0

	if phase >= EXIT_AT:
		if not _exited_this_cycle and sim.player_location() != Sim.STREET:
			_exited_this_cycle = true

			sim.submit({
				"type": "exit_house",
				"actor": "p1"
			})

			_route_i = 0

	var inside := sim.player_location() != Sim.STREET

	var route: Array[Vector3] = INDOOR_ROUTE if inside else OUTDOOR_ROUTE

	var waypoint := route[_route_i % route.size()]

	if inside:
		waypoint += World.INTERIOR_ORIGIN

	player.auto_target = waypoint

	if player.at_target():
		_route_i += 1


func _on_game_time_changed(data: Dictionary) -> void:
	# order matters: the day/night controller writes absolute values, the season controller then tints them
	if day_night != null:
		day_night.apply_time(data)

	var weather_text := ""

	if seasons != null:
		seasons.apply_time(data)
		weather_text = seasons.get_weather_label()

	if hud != null:
		hud.set_game_time(data, weather_text)


func _update_hud() -> void:
	var fps := Engine.get_frames_per_second()

	var stats_text := "FPS %d | %.1f ms | draws %d | build %s" % [
		fps,
		1000.0 / maxf(1.0, float(fps)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		_build_id()
	]

	if run_mode != "":
		stats_text += "\nMEASURED RUN: %s  %d / %d s" % [
			run_mode,
			int(run_time),
			int(run_length)
		]

	hud.set_stats(stats_text)

	if run_mode != "" or hud.is_menu_open():
		hud.set_prompt("")

	elif carrying != null:
		hud.set_prompt("Tap USE to put the chair down")

	else:
		var target := player.target()

		if target != null:
			hud.set_prompt(String(target.get_meta("prompt")))
		else:
			hud.set_prompt("")
