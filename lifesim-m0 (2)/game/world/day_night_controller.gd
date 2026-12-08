extends Node
class_name DayNightController

var world: World


func setup(target_world: World) -> void:
    world = target_world


func apply_time(data: Dictionary) -> void:
    if world == null:
        return

    if world.sun == null or world.outdoor_environment == null:
        return

    var hour: float = float(data.get("hour", 8))
    var minute: float = float(data.get("minute", 0))
    hour += minute / 60.0

    var daylight: float = clampf(
        sin((hour - 6.0) * PI / 12.0),
        0.0,
        1.0
    )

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

    # Sun movement
    world.sun.rotation_degrees.x = lerpf(
        15.0,
        -165.0,
        clampf((hour - 6.0) / 12.0, 0.0, 1.0)
    )

    world.sun.rotation_degrees.y = -35.0

    # Sun brightness and color
    world.sun.light_energy = lerpf(0.04, 1.25, daylight)

    world.sun.light_color = Color(
        1.0, 0.58, 0.38
    ).lerp(
        Color(1.0, 0.96, 0.86),
        daylight
    )

    # Ambient outdoor lighting
    world.outdoor_environment.ambient_light_color = Color(
        0.16, 0.20, 0.38
    ).lerp(
        Color(0.62, 0.72, 0.95),
        daylight
    )

    world.outdoor_environment.ambient_light_energy = lerpf(
        0.22,
        0.8,
        daylight
    )

    # Anime sky colors
    if world.sky_material != null:
        var top: Color = Color(
            0.035, 0.055, 0.16
        ).lerp(
            Color(0.27, 0.52, 0.95),
            daylight
        )

        var horizon: Color = Color(
            0.10, 0.12, 0.25
        ).lerp(
            Color(1.0, 0.78, 0.62),
            maxf(dawn, dusk)
        )

        world.sky_material.set_shader_parameter(
            "top_color", top
        )

        world.sky_material.set_shader_parameter(
            "mid_color",
            Color(0.12, 0.18, 0.38).lerp(
                Color(0.58, 0.80, 1.0),
                daylight
            )
        )

        world.sky_material.set_shader_parameter(
            "horizon_color", horizon
        )

        world.sky_material.set_shader_parameter(
            "ground_color",
            Color(0.10, 0.13, 0.18).lerp(
                Color(0.62, 0.74, 0.58),
                daylight
            )
        )

        world.sky_material.set_shader_parameter(
            "cloud_color",
            Color(0.28, 0.31, 0.42).lerp(
                Color.WHITE,
                daylight
            )
        )
