extends Node
class_name DayNightController

var world: World
var outdoor_environment: Environment
var sky_material: ShaderMaterial
var sun: DirectionalLight3D

# 0 at night .. 1 at noon; read by SeasonController so weather and lamps follow the same day/night cycle
var daylight_amount: float = 1.0


func setup(target_world: World) -> void:
	world = target_world

	sun = world.get("sun") as DirectionalLight3D

	for child in world.get_children():
		if child is WorldEnvironment:
			var world_environment := child as WorldEnvironment
			outdoor_environment = world_environment.environment

			if outdoor_environment != null and outdoor_environment.sky != null:
				sky_material = outdoor_environment.sky.sky_material as ShaderMaterial

			break


func apply_time(data: Dictionary) -> void:
	if sun == null or outdoor_environment == null:
		return

	var hour: float = float(data.get("hour", 8))
	var minute: float = float(data.get("minute", 0))

	hour += minute / 60.0

	var daylight: float = clampf(
		sin((hour - 6.0) * PI / 12.0),
		0.0,
		1.0
	)

	daylight_amount = daylight

	var dawn: float = 1.0 - clampf(
		absf(hour - 6.0) / 2.0,
		0.0,
		1.0
	)

	var dusk: float = 1.0 - clampf(
		absf(hour - 18.0) / 2.0,
		0.0,
		1.0
	)

	var sunrise_sunset: float = maxf(dawn, dusk)

	var sun_progress: float = clampf(
		(hour - 6.0) / 12.0,
		0.0,
		1.0
	)

	sun.rotation_degrees = Vector3(
		lerpf(-15.0, -165.0, sun_progress),
		-35.0,
		0.0
	)

	sun.light_energy = lerpf(0.04, 1.25, daylight)

	sun.light_color = Color(
		1.0, 0.58, 0.38
	).lerp(
		Color(1.0, 0.96, 0.86),
		daylight
	)

	outdoor_environment.ambient_light_color = Color(
		0.16, 0.20, 0.38
	).lerp(
		Color(0.62, 0.72, 0.95),
		daylight
	)

	outdoor_environment.ambient_light_energy = lerpf(
		0.22,
		0.8,
		daylight
	)

	if sky_material == null:
		return

	var top_color: Color = Color(
		0.035, 0.055, 0.16
	).lerp(
		Color(0.27, 0.52, 0.95),
		daylight
	)

	var middle_color: Color = Color(
		0.12, 0.18, 0.38
	).lerp(
		Color(0.58, 0.80, 1.0),
		daylight
	)

	var horizon_color: Color = Color(
		0.10, 0.12, 0.25
	).lerp(
		Color(1.0, 0.78, 0.62),
		sunrise_sunset
	)

	var ground_color: Color = Color(
		0.10, 0.13, 0.18
	).lerp(
		Color(0.62, 0.74, 0.58),
		daylight
	)

	var cloud_color: Color = Color(
		0.28, 0.31, 0.42
	).lerp(
		Color.WHITE,
		daylight
	)

	sky_material.set_shader_parameter("top_color", top_color)
	sky_material.set_shader_parameter("mid_color", middle_color)
	sky_material.set_shader_parameter("horizon_color", horizon_color)
	sky_material.set_shader_parameter("ground_color", ground_color)
	sky_material.set_shader_parameter("cloud_color", cloud_color)
