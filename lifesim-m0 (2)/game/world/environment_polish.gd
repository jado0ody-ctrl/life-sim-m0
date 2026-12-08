
extends RefCounted
## Mobile-friendly decorative details for the M1 neighbourhood.

static func apply(root: Node3D) -> void:
    _add_street_lamps(root)
    _add_planters(root)


static func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 1.0
    return m


static func _add(root: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> void:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = mat
    node.position = pos
    root.add_child(node)


static func _box(size: Vector3) -> BoxMesh:
    var m := BoxMesh.new()
    m.size = size
    return m


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
    var m := CylinderMesh.new()
    m.top_radius = top
    m.bottom_radius = bottom
    m.height = height
    m.radial_segments = 8
    return m


static func _add_street_lamps(root: Node3D) -> void:
    var pole := _mat(Color(0.18, 0.23, 0.31))
    var base := _mat(Color(0.30, 0.36, 0.44))

    var bulb := StandardMaterial3D.new()
    bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    bulb.albedo_color = Color(1.0, 0.86, 0.58)
    bulb.emission_enabled = true
    bulb.emission = Color(1.0, 0.72, 0.34)
    bulb.emission_energy_multiplier = 1.2

    for x in [-45.0, -25.0, -5.0, 15.0, 35.0, 55.0]:
        for side in [-1.0, 1.0]:
            var z: float = float(side) * 6.55

            _add(root, _cylinder(0.16, 0.22, 0.32), base,
                Vector3(float(x), 0.16, z))

            _add(root, _cylinder(0.055, 0.09, 3.75), pole,
                Vector3(float(x), 2.05, z))

            _add(root, _box(Vector3(0.72, 0.09, 0.09)), pole,
                Vector3(float(x) + 0.27, 3.86, z))

            _add(root, _cylinder(0.18, 0.18, 0.10), base,
                Vector3(float(x) + 0.55, 3.78, z))

            var sphere := SphereMesh.new()
            sphere.radius = 0.13
            sphere.height = 0.26
            sphere.radial_segments = 8
            sphere.rings = 4

            _add(root, sphere, bulb,
                Vector3(float(x) + 0.55, 3.63, z))


static func _add_planters(root: Node3D) -> void:
    var pot := _mat(Color(0.86, 0.54, 0.36))
    var soil := _mat(Color(0.24, 0.16, 0.10))

    var leaves := [
        _mat(Color(0.24, 0.62, 0.30)),
        _mat(Color(0.34, 0.72, 0.36))
    ]

    var flowers := [
        _mat(Color(1.0, 0.48, 0.62)),
        _mat(Color(1.0, 0.78, 0.28)),
        _mat(Color(0.72, 0.58, 1.0)),
        _mat(Color(1.0, 0.92, 0.78))
    ]

    var rng := RandomNumberGenerator.new()
    rng.seed = 812

    for x in [-34.0, -14.0, 6.0, 26.0, 46.0]:
        for side in [-1.0, 1.0]:
            var z: float = float(side) * 7.45

            _add(root, _box(Vector3(2.2, 0.42, 0.72)), pot,
                Vector3(float(x), 0.22, z))

            _add(root, _box(Vector3(2.0, 0.08, 0.56)), soil,
                Vector3(float(x), 0.47, z))

            for i in range(5):
                var fx: float = float(x) - 0.78 + float(i) * 0.39
                var fy: float = 0.67 + rng.randf_range(0.0, 0.12)
                var fz: float = z + rng.randf_range(-0.16, 0.16)

                var leaf_index: int = rng.randi_range(0, leaves.size() - 1)
                _add(root, _cylinder(0.025, 0.035, 0.34),
                    leaves[leaf_index],
                    Vector3(fx, fy - 0.13, fz))

                var bloom := SphereMesh.new()
                bloom.radius = 0.13
                bloom.height = 0.18
                bloom.radial_segments = 7
                bloom.rings = 4

                var flower_index: int = rng.randi_range(0, flowers.size() - 1)
                _add(root, bloom, flowers[flower_index],
                    Vector3(fx, fy + 0.08, fz))
