
extends RefCounted
## Egyptian-inspired neighbourhood streetscape.
## Lightweight decorative meshes, designed for mobile performance.

static func apply(root: Node3D) -> void:
	_add_crosswalk(root)
	_add_pavement(root)
	_add_shopfronts(root)
	_add_benches(root)
	_add_road_details(root)


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m


static func _box(root: Node3D, size: Vector3, pos: Vector3,
		material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


static func _cylinder(root: Node3D, radius: float, height: float,
		pos: Vector3, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


static func _add_crosswalk(root: Node3D) -> void:
	var white := _mat(Color(0.94, 0.93, 0.86))
	var yellow := _mat(Color(0.95, 0.77, 0.28))

	for i in range(8):
		var x := -2.8 + float(i) * 0.8
		_box(root, Vector3(0.42, 0.025, 7.2),
			Vector3(x, 0.052, 0.0), white)

	_box(root, Vector3(0.14, 0.025, 7.5),
		Vector3(-3.5, 0.052, 0.0), yellow)
	_box(root, Vector3(0.14, 0.025, 7.5),
		Vector3(3.5, 0.052, 0.0), yellow)


static func _add_pavement(root: Node3D) -> void:
	var curb := _mat(Color(0.55, 0.57, 0.57))
	var tile_a := _mat(Color(0.80, 0.79, 0.74))
	var tile_b := _mat(Color(0.70, 0.73, 0.72))
	var tactile := _mat(Color(0.91, 0.70, 0.30))

	for side in [-1.0, 1.0]:
		var s := float(side)
		_box(root, Vector3(140.0, 0.18, 0.22),
			Vector3(0.0, 0.13, s * 4.08), curb)

		for x in range(-68, 69, 4):
			_box(root, Vector3(0.045, 0.012, 2.2),
				Vector3(float(x), 0.135, s * 6.5), tile_b)

		_box(root, Vector3(1.2, 0.018, 0.9),
			Vector3(-1.4, 0.14, s * 8.05), tactile)
		_box(root, Vector3(1.2, 0.018, 0.9),
			Vector3(1.4, 0.14, s * 8.05), tactile)

	for x in [-60.0, -40.0, -20.0, 20.0, 40.0, 60.0]:
		for side in [-1.0, 1.0]:
			_box(root, Vector3(2.2, 0.025, 1.9),
				Vector3(x, 0.135, side * 7.1), tile_a)


static func _add_shopfronts(root: Node3D) -> void:
	var colors := [
		Color(0.88, 0.38, 0.30),
		Color(0.28, 0.57, 0.66),
		Color(0.88, 0.68, 0.32),
		Color(0.43, 0.62, 0.43)
	]
	var cream := _mat(Color(0.95, 0.89, 0.76))
	var dark := _mat(Color(0.19, 0.24, 0.28))
	var glass := _mat(Color(0.30, 0.53, 0.63))

	var locations := [
		Vector3(-27.0, 0.0, 10.1),
		Vector3(9.0, 0.0, 10.1),
		Vector3(27.0, 0.0, -10.1),
		Vector3(-27.0, 0.0, -10.1)
	]

	for i in range(locations.size()):
		var p: Vector3 = locations[i]
		var shop := Node3D.new()
		shop.position = p
		shop.rotation.y = 0.0 if p.z > 0.0 else PI
		root.add_child(shop)

		_box(shop, Vector3(3.2, 1.15, 0.12),
			Vector3(0.0, 1.55, 0.0), cream)
		_box(shop, Vector3(2.65, 0.72, 0.055),
			Vector3(0.0, 1.47, -0.075), glass)
		_box(shop, Vector3(3.55, 0.16, 0.9),
			Vector3(0.0, 2.22, -0.36), _mat(colors[i]))
		_box(shop, Vector3(3.55, 0.12, 0.12),
			Vector3(0.0, 2.12, -0.76), dark)
		_box(shop, Vector3(3.0, 0.42, 0.12),
			Vector3(0.0, 2.75, 0.0), dark)
		_box(shop, Vector3(2.78, 0.25, 0.035),
			Vector3(0.0, 2.75, -0.075), _mat(colors[i]))

		for side in [-1.0, 1.0]:
			_box(shop, Vector3(0.12, 2.1, 0.14),
				Vector3(side * 1.48, 1.05, -0.08), cream)


static func _add_benches(root: Node3D) -> void:
	var wood := _mat(Color(0.53, 0.32, 0.21))
	var metal := _mat(Color(0.19, 0.25, 0.29))
	var bin := _mat(Color(0.25, 0.43, 0.47))

	for x in [-52.0, -12.0, 28.0, 52.0]:
		for side in [-1.0, 1.0]:
			var z := float(side) * 7.45
			_box(root, Vector3(1.65, 0.12, 0.48),
				Vector3(x, 0.58, z), wood)
			_box(root, Vector3(1.65, 0.12, 0.12),
				Vector3(x, 0.95, z + side * 0.18), wood)

			for leg in [-1.0, 1.0]:
				_box(root, Vector3(0.10, 0.55, 0.10),
					Vector3(x + leg * 0.62, 0.29, z), metal)

	for x in [-36.0, 16.0, 44.0]:
		for side in [-1.0, 1.0]:
			_cylinder(root, 0.25, 0.72,
				Vector3(x, 0.48, side * 8.0), bin)
			_cylinder(root, 0.27, 0.07,
				Vector3(x, 0.86, side * 8.0), metal)


static func _add_road_details(root: Node3D) -> void:
	var drain := _mat(Color(0.23, 0.27, 0.29))
	var sign_post := _mat(Color(0.24, 0.29, 0.33))
	var sign_face := _mat(Color(0.22, 0.48, 0.57))

	for x in [-58.0, -30.0, 30.0, 58.0]:
		for side in [-1.0, 1.0]:
			_box(root, Vector3(0.9, 0.018, 0.20),
				Vector3(x, 0.145, side * 3.88), drain)

	for x in [-64.0, 64.0]:
		var z := -7.6 if x < 0.0 else 7.6
		_box(root, Vector3(0.10, 2.2, 0.10),
			Vector3(x, 1.1, z), sign_post)
		_box(root, Vector3(1.45, 0.62, 0.12),
			Vector3(x, 2.05, z), sign_face)
