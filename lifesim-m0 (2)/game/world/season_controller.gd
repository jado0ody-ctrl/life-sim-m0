class_name SeasonController
extends Node
## Seasons and weather for the real world. Presentation only (game state stays in Sim and GameClock): it reads the
## calendar data that GameClock emits and changes the sky, fog, light, ground, trees, gardens, snow cover and the
## rain / snow / falling-leaf particles. Everything is created ONCE in setup(); a season or weather change only flips
## visibility or sets material and light parameters, so nothing is duplicated.
##
## Call order matters: DayNightController.apply_time(data) first, then SeasonController.apply_time(data). The day/night
## controller writes absolute sun, ambient and sky values every tick; this controller then tints those values.

const OVERRIDES: Array[String] = ["Auto", "Clear", "Cloudy", "Rain", "Snow"]

const LOOK := {
	"Spring": {
		"sun_color": Color(1.0, 0.97, 0.88), "sun_energy": 1.0,
		"ambient_tint": Color(0.95, 1.0, 0.97),
		"sky_top_mul": Color(0.96, 1.04, 1.04), "horizon": Color(1.0, 0.86, 0.82),
		"fog_color": Color(0.84, 0.94, 0.96), "fog_density": 0.0020,
		"cloud_cover": 0.38, "ground_tint": Color(1.04, 1.10, 0.96),
	},
	"Summer": {
		"sun_color": Color(1.0, 0.90, 0.72), "sun_energy": 1.12,
		"ambient_tint": Color(1.0, 0.95, 0.88),
		"sky_top_mul": Color(0.86, 1.0, 1.10), "horizon": Color(1.0, 0.82, 0.62),
		"fog_color": Color(1.0, 0.90, 0.75), "fog_density": 0.0025,
		"cloud_cover": 0.28, "ground_tint": Color(0.94, 1.0, 0.80),
	},
	"Autumn": {
		"sun_color": Color(1.0, 0.82, 0.62), "sun_energy": 0.92,
		"ambient_tint": Color(1.0, 0.90, 0.80),
		"sky_top_mul": Color(1.04, 0.96, 0.88), "horizon": Color(1.0, 0.74, 0.52),
		"fog_color": Color(0.95, 0.80, 0.62), "fog_density": 0.0030,
		"cloud_cover": 0.45, "ground_tint": Color(1.16, 0.92, 0.62),
	},
	"Winter": {
		"sun_color": Color(0.88, 0.94, 1.0), "sun_energy": 0.80,
		"ambient_tint": Color(0.80, 0.90, 1.0),
		"sky_top_mul": Color(0.92, 1.0, 1.06), "horizon": Color(0.86, 0.90, 0.98),
		"fog_color": Color(0.82, 0.90, 1.0), "fog_density": 0.0050,
		"cloud_cover": 0.50, "ground_tint": Color(0.92, 1.0, 1.08),
	},
}

# gray = how much the sky turns overcast, sun = sunlight multiplier, fog = extra fog density, cloud = extra cloud cover
const WX := {
	"Clear": {"gray": 0.0, "sun": 1.0, "fog": 0.0, "cloud": -0.12},
	"Cloudy": {"gray": 0.35, "sun": 0.72, "fog": 0.0010, "cloud": 0.35},
	"Rain": {"gray": 0.60, "sun": 0.48, "fog": 0.0060, "cloud": 0.55},
	"Snow": {"gray": 0.45, "sun": 0.62, "fog": 0.0075, "cloud": 0.50},
}

const AUTUMN_COLORS: Array[Color] = [
	Color(0.93, 0.52, 0.16), Color(0.82, 0.28, 0.18), Color(0.95, 0.76, 0.20), Color(0.60, 0.50, 0.20),
]
const FLOWER_COLORS := {
	"Spring": Color(0.98, 0.58, 0.74), "Summer": Color(1.0, 0.80, 0.18),
	"Autumn": Color(0.80, 0.40, 0.16), "Winter": Color(0.90, 0.95, 1.0),
}
const PLANT_COLORS := {
	"Spring": Color(0.34, 0.66, 0.32), "Summer": Color(0.22, 0.54, 0.26),
	"Autumn": Color(0.62, 0.50, 0.22), "Winter": Color(0.70, 0.78, 0.74),
}
const SOIL_NORMAL := Color(0.42, 0.31, 0.22)
const SOIL_SNOW := Color(0.92, 0.95, 1.0)
const ROAD_DRY := Color(1.0, 1.0, 1.0)
const ROAD_WET := Color(0.62, 0.66, 0.76)
const ROAD_SNOW := Color(0.80, 0.84, 0.92)
const WALK_DRY := Color(1.0, 1.0, 1.0)
const WALK_WET := Color(0.78, 0.80, 0.88)

var world: World
var player: Player
var day_night: DayNightController
var env: Environment
var sky_material: ShaderMaterial
var sun: DirectionalLight3D

var _season := ""
var _weather := ""
var _override := "Auto"
var _snap := true
var _gray := 0.0
var _sun_mul := 1.0
var _fog_add := 0.0
var _cloud_add := 0.0

var _canopy_mats: Array[StandardMaterial3D] = []
var _canopies: Array[MeshInstance3D] = []
var _flowers: Array[Node3D] = []
var _flower_mat: StandardMaterial3D
var _plant_mat: StandardMaterial3D
var _soil_mat: StandardMaterial3D
var _window_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _ground_mat: ShaderMaterial
var _road_mat: ShaderMaterial
var _sidewalk_mat: ShaderMaterial
var _snow_mat: StandardMaterial3D
var _snow_nodes: Array[Node3D] = []

var _holder: Node3D
var _rain: GPUParticles3D
var _snow: GPUParticles3D
var _drift: GPUParticles3D
var _drift_mat: StandardMaterial3D


func setup(target_world: World, target_player: Player, controller: DayNightController) -> void:
	world = target_world
	player = target_player
	day_night = controller
	env = controller.outdoor_environment
	sky_material = controller.sky_material
	sun = controller.sun
	if env == null or sun == null:
		push_warning("SeasonController: no outdoor environment or sun, seasons disabled")
		return
	env.fog_enabled = true
	env.fog_sky_affect = 0.1
	env.fog_density = 0.003
	_tag_surfaces()
	_collect_nature()
	_collect_lights()
	_ground_mat = _unique_shader_material("season_ground")
	_road_mat = _unique_shader_material("season_road")
	_sidewalk_mat = _unique_shader_material("season_sidewalk")
	_build_snow()
	_build_particles()


## Public API -----------------------------------------------------------------------------------------------

func apply_time(data: Dictionary) -> void:
	if env == null or sun == null:
		return
	var season: String = String(data.get("season", "Spring"))
	if not LOOK.has(season):
		season = "Spring"
	var hour: int = int(data.get("hour", 8))
	var weather: String = _resolve_weather(data, season, hour)
	if season != _season:
		_season = season
		_apply_season_objects(season)
	if weather != _weather:
		_weather = weather
		_apply_weather_objects(weather)
	_apply_atmosphere(season, weather)
	_update_particles(season, weather)


func request_snap() -> void:
	_snap = true


func cycle_weather_override() -> String:
	var i: int = OVERRIDES.find(_override)
	_override = OVERRIDES[(i + 1) % OVERRIDES.size()]
	return _override


func get_override() -> String:
	return _override


func get_weather() -> String:
	return _weather


func get_weather_label() -> String:
	if _weather == "":
		return ""
	if _override != "Auto":
		return _weather + " (manual)"
	return _weather


func snow_cover_visible_count() -> int:
	var n := 0
	for s in _snow_nodes:
		if s.visible:
			n += 1
	return n


func snow_cover_total() -> int:
	return _snow_nodes.size()


func sample_canopy_color() -> Color:
	if _canopy_mats.is_empty():
		return Color.BLACK
	return _canopy_mats[0].albedo_color


func particle_state() -> Dictionary:
	if _rain == null:
		return {}
	return {"rain": _rain.emitting, "snow": _snow.emitting, "drift": _drift.emitting}


func _process(_delta: float) -> void:
	if _holder == null or player == null or player.camera == null:
		return
	_holder.global_position = player.camera.global_position
	# the interior sits far above the street: no weather indoors
	_holder.visible = player.global_position.y < 100.0


## Setup helpers ---------------------------------------------------------------------------------------------

func _tag_surfaces() -> void:
	# World builds these as plain meshes; identify them by shape so world.gd stays untouched.
	var stack: Array[Node] = [world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		if mi.mesh is PlaneMesh:
			var ps: Vector2 = (mi.mesh as PlaneMesh).size
			if ps.is_equal_approx(Vector2(260.0, 260.0)):
				mi.add_to_group("season_ground")
			elif ps.is_equal_approx(Vector2(140.0, World.ROAD_HALF * 2.0)):
				mi.add_to_group("season_road")
		elif mi.mesh is BoxMesh:
			var bs: Vector3 = (mi.mesh as BoxMesh).size
			if bs.is_equal_approx(Vector3(140.0, 0.12, World.SIDEWALK)):
				mi.add_to_group("season_sidewalk")


func _collect_nature() -> void:
	for n in get_tree().get_nodes_in_group("season_tree_canopies"):
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		_canopies.append(mi)
		var m := mi.material_override as StandardMaterial3D
		if m != null and not _canopy_mats.has(m):
			_canopy_mats.append(m)
	for n in get_tree().get_nodes_in_group("season_flowers"):
		var f := n as Node3D
		if f != null:
			_flowers.append(f)
	_flower_mat = _first_standard_material("season_flowers")
	_plant_mat = _first_standard_material("season_plants")
	_soil_mat = _first_standard_material("season_soil")


func _collect_lights() -> void:
	_window_mat = _first_standard_material("window_glass")
	if _window_mat != null:
		_window_mat.emission_enabled = true
		_window_mat.emission = Color(1.0, 0.80, 0.50)
		_window_mat.emission_energy_multiplier = 0.0
	_lamp_mat = _first_standard_material("street_lamp_heads")
	if _lamp_mat != null:
		_lamp_mat.emission_enabled = true
		_lamp_mat.emission = Color(1.0, 0.85, 0.55)
		_lamp_mat.emission_energy_multiplier = 0.0


func _first_standard_material(group_name: String) -> StandardMaterial3D:
	var nodes := get_tree().get_nodes_in_group(group_name)
	if nodes.is_empty():
		return null
	var gi := nodes[0] as GeometryInstance3D
	if gi == null:
		return null
	return gi.material_override as StandardMaterial3D


## Gives every mesh in the group one private copy of its toon material, so tinting it cannot touch other objects.
func _unique_shader_material(group_name: String) -> ShaderMaterial:
	var nodes := get_tree().get_nodes_in_group(group_name)
	if nodes.is_empty():
		return null
	var first := nodes[0] as MeshInstance3D
	if first == null or not (first.material_override is ShaderMaterial):
		return null
	var copy := (first.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	for n in nodes:
		var mi := n as MeshInstance3D
		if mi != null:
			mi.material_override = copy
	return copy


func _build_snow() -> void:
	_snow_mat = StandardMaterial3D.new()
	_snow_mat.albedo_color = Color(0.95, 0.97, 1.0)
	_snow_mat.roughness = 1.0
	# ground cover sits above the grass but below the road, sidewalks, paths and garden beds, which stay visible
	_snow_plane(Vector2(260.0, 260.0), Vector3(0.0, 0.03, 0.0))
	for side in [-1.0, 1.0]:
		var z: float = float(side) * (World.ROAD_HALF + World.SIDEWALK * 0.5)
		_snow_plane(Vector2(140.0, World.SIDEWALK - 0.3), Vector3(0.0, 0.135, z))
	# snow caps on flat surfaces that can hold snow: only the wide roof slab, plus balcony slabs, canopies, bench seats
	for n in get_tree().get_nodes_in_group("season_roofs"):
		_add_cap(n as MeshInstance3D, 3.0)
	for n in get_tree().get_nodes_in_group("season_ledges"):
		_add_cap(n as MeshInstance3D, 0.0)


func _snow_plane(plane_size: Vector2, pos: Vector3) -> void:
	var pm := PlaneMesh.new()
	pm.size = plane_size
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = _snow_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.visible = false
	mi.add_to_group("snow_cover")
	world.add_child(mi)
	_snow_nodes.append(mi)


func _add_cap(mi: MeshInstance3D, min_span: float) -> void:
	if mi == null or not (mi.mesh is BoxMesh):
		return
	var box_size: Vector3 = (mi.mesh as BoxMesh).size
	if box_size.x < min_span or box_size.z < min_span:
		return
	var cap := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(box_size.x + 0.06, 0.07, box_size.z + 0.06)
	cap.mesh = bm
	cap.material_override = _snow_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.position = Vector3(0.0, box_size.y * 0.5 + 0.03, 0.0)
	cap.visible = false
	cap.add_to_group("snow_cover")
	mi.add_child(cap)
	_snow_nodes.append(cap)


func _build_particles() -> void:
	_holder = Node3D.new()
	_holder.name = "WeatherParticles"
	world.add_child(_holder)

	var drop := BoxMesh.new()
	drop.size = Vector3(0.018, 0.55, 0.018)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.albedo_color = Color(0.75, 0.86, 1.0, 0.55)
	drop.material = drop_mat
	_rain = _emitter(600, 0.8, Vector3(11.0, 0.2, 11.0), 13.0, 16.0, Vector3(0.0, -4.0, 0.0), drop)

	var flake := SphereMesh.new()
	flake.radius = 0.04
	flake.height = 0.08
	flake.radial_segments = 4
	flake.rings = 2
	var flake_mat := StandardMaterial3D.new()
	flake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_mat.albedo_color = Color(1.0, 1.0, 1.0)
	flake.material = flake_mat
	_snow = _emitter(380, 9.0, Vector3(9.0, 0.2, 9.0), 0.7, 1.2, Vector3(0.25, -0.2, 0.1), flake)

	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.10, 0.012, 0.07)
	_drift_mat = StandardMaterial3D.new()
	_drift_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drift_mat.albedo_color = Color(0.92, 0.50, 0.15)
	leaf.material = _drift_mat
	_drift = _emitter(70, 8.0, Vector3(12.0, 0.2, 12.0), 0.5, 1.0, Vector3(0.6, -0.4, 0.3), leaf)
	var dpm := _drift.process_material as ParticleProcessMaterial
	dpm.angular_velocity_min = -180.0
	dpm.angular_velocity_max = 180.0


func _emitter(amount: int, life: float, extents: Vector3, vel_min: float, vel_max: float,
		gravity: Vector3, mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.emitting = false
	p.position = Vector3(0.0, 8.0, 0.0)
	p.visibility_aabb = AABB(Vector3(-16.0, -14.0, -16.0), Vector3(32.0, 28.0, 32.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 4.0
	pm.initial_velocity_min = vel_min
	pm.initial_velocity_max = vel_max
	pm.gravity = gravity
	p.process_material = pm
	p.draw_pass_1 = mesh
	_holder.add_child(p)
	return p


## Per-tick logic --------------------------------------------------------------------------------------------

func _resolve_weather(data: Dictionary, season: String, hour: int) -> String:
	if _override != "Auto":
		return _override
	return WeatherModel.weather_for(int(data.get("year", 1)), int(data.get("month", 1)),
			int(data.get("day", 1)), hour, season)


func _canopy_color(season: String, index: int) -> Color:
	match season:
		"Spring":
			if index % 3 == 0:
				return Color(0.98, 0.74, 0.84)  # blossom
			return Color(0.46, 0.80, 0.38)
		"Summer":
			if index % 2 == 0:
				return Color(0.20, 0.56, 0.26)
			return Color(0.26, 0.62, 0.30)
		"Autumn":
			return AUTUMN_COLORS[index % AUTUMN_COLORS.size()]
		_:
			return Color(0.90, 0.94, 0.98)  # snow-laden


## Runs only when the season changes.
func _apply_season_objects(season: String) -> void:
	for i in range(_canopy_mats.size()):
		_canopy_mats[i].albedo_color = _canopy_color(season, i)
	var canopy_scale: float = 0.92 if season == "Winter" else 1.0
	for c in _canopies:
		c.scale = Vector3.ONE * canopy_scale
	var flowers_visible: bool = season != "Winter"
	for f in _flowers:
		f.visible = flowers_visible
	if _flower_mat != null:
		_flower_mat.albedo_color = FLOWER_COLORS[season]
	if _plant_mat != null:
		_plant_mat.albedo_color = PLANT_COLORS[season]
	if _soil_mat != null:
		_soil_mat.albedo_color = SOIL_SNOW if season == "Winter" else SOIL_NORMAL
	var snowy: bool = season == "Winter"
	for s in _snow_nodes:
		s.visible = snowy
	_refresh_ground()


## Runs only when the weather changes.
func _apply_weather_objects(weather: String) -> void:
	if _road_mat != null:
		var road_tint: Color = ROAD_DRY
		if weather == WeatherModel.RAIN:
			road_tint = ROAD_WET
		elif weather == WeatherModel.SNOW:
			road_tint = ROAD_SNOW
		_road_mat.set_shader_parameter("tint", road_tint)
	if _sidewalk_mat != null:
		var walk_tint: Color = WALK_WET if weather == WeatherModel.RAIN else WALK_DRY
		_sidewalk_mat.set_shader_parameter("tint", walk_tint)
	_refresh_ground()


func _refresh_ground() -> void:
	if _ground_mat == null or _season == "":
		return
	var look: Dictionary = LOOK[_season]
	var tint: Color = look["ground_tint"]
	if _weather == WeatherModel.RAIN:
		tint = tint * 0.88
	_ground_mat.set_shader_parameter("tint", tint)


func _sky_color(param: String, fallback: Color) -> Color:
	var v: Variant = sky_material.get_shader_parameter(param)
	if v is Color:
		var c: Color = v
		return c
	return fallback


## Runs every tick, right after DayNightController.apply_time wrote its absolute values.
func _apply_atmosphere(season: String, weather: String) -> void:
	var look: Dictionary = LOOK[season]
	var wx: Dictionary = WX[weather]
	var daylight: float = day_night.daylight_amount
	var k: float = 0.15
	if _snap:
		k = 1.0
	_snap = false
	_gray = lerpf(_gray, float(wx["gray"]), k)
	_sun_mul = lerpf(_sun_mul, float(wx["sun"]), k)
	_fog_add = lerpf(_fog_add, float(wx["fog"]), k)
	_cloud_add = lerpf(_cloud_add, float(wx["cloud"]), k)

	var sun_col: Color = look["sun_color"]
	sun.light_energy = sun.light_energy * float(look["sun_energy"]) * _sun_mul
	sun.light_color = sun.light_color.lerp(sun_col, 0.55 * daylight)
	var amb_tint: Color = look["ambient_tint"]
	env.ambient_light_color = env.ambient_light_color * amb_tint.lerp(Color.WHITE, 1.0 - daylight)
	env.ambient_light_energy = env.ambient_light_energy * (1.0 + 0.2 * _gray)

	var fog_day: Color = look["fog_color"]
	fog_day = fog_day.lerp(Color(0.62, 0.65, 0.70), _gray * 0.6)
	env.fog_light_color = fog_day.lerp(Color(0.05, 0.07, 0.14), 1.0 - daylight)
	env.fog_density = float(look["fog_density"]) + _fog_add

	if sky_material != null:
		var dark: float = 0.25 + 0.75 * daylight
		var overcast: Color = Color(0.60, 0.63, 0.68) * dark
		var top_mul: Color = look["sky_top_mul"]
		var horizon_look: Color = look["horizon"]
		var top: Color = _sky_color("top_color", Color(0.27, 0.52, 0.95)) * top_mul
		var mid: Color = _sky_color("mid_color", Color(0.58, 0.80, 1.0)) * top_mul
		var horizon: Color = _sky_color("horizon_color", Color(1.0, 0.78, 0.62))
		horizon = horizon.lerp(horizon_look, 0.30 * daylight)
		var ground: Color = _sky_color("ground_color", Color(0.62, 0.74, 0.58))
		var cloud: Color = _sky_color("cloud_color", Color.WHITE)
		var g: float = _gray * 0.8
		top = top.lerp(overcast, g)
		mid = mid.lerp(overcast, g)
		horizon = horizon.lerp(overcast, g * 0.9)
		ground = ground.lerp(overcast, g * 0.5)
		cloud = cloud.lerp(overcast, _gray * 0.9)
		sky_material.set_shader_parameter("top_color", top)
		sky_material.set_shader_parameter("mid_color", mid)
		sky_material.set_shader_parameter("horizon_color", horizon)
		sky_material.set_shader_parameter("ground_color", ground)
		sky_material.set_shader_parameter("cloud_color", cloud)
		sky_material.set_shader_parameter("cloud_shade", cloud * 0.82)
		sky_material.set_shader_parameter("cloud_cover",
				clampf(float(look["cloud_cover"]) + _cloud_add, 0.1, 0.95))

	# windows and street lamps glow when it is dark (or very overcast)
	var night: float = 1.0 - smoothstep(0.0, 0.35, daylight)
	var glow: float = clampf(night + _gray * 0.25, 0.0, 1.0)
	if _window_mat != null:
		_window_mat.emission_energy_multiplier = 1.6 * glow
	if _lamp_mat != null:
		_lamp_mat.emission_energy_multiplier = 2.2 * glow


func _update_particles(season: String, weather: String) -> void:
	if _rain == null:
		return
	var precipitation: bool = WeatherModel.is_precipitation(weather)
	_set_emitting(_rain, weather == WeatherModel.RAIN)
	_set_emitting(_snow, weather == WeatherModel.SNOW)
	var drifting: bool = (season == "Autumn" or season == "Spring") and not precipitation
	if drifting:
		_drift_mat.albedo_color = Color(0.92, 0.50, 0.15) if season == "Autumn" else Color(0.99, 0.78, 0.86)
	_set_emitting(_drift, drifting)


func _set_emitting(p: GPUParticles3D, want: bool) -> void:
	if p.emitting != want:
		p.emitting = want
