extends RefCounted
## Egyptian-inspired residential neighbourhood.
## Procedural architecture and lightweight decorations for mobile devices.

const NeighbourhoodDetails = preload("res://game/world/neighbourhood_details.gd")

const LOT_X := [-27.0, -9.0, 9.0, 27.0]
const HOUSE_Z := 15.0


static func apply(root: Node3D) -> void:
	_hide_old_houses_and_trees(root)
	_add_residential_buildings(root)
	_add_neighbourhood_trees(root)
	_add_gardens(root)
	_add_crosswalk(root)
	_add_benches(root)
	_add_road_details(root)
	NeighbourhoodDetails.apply(root)


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3,
		material: Material, group_name: String = "") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size

	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if group_name != "":
		node.add_to_group(group_name)

	parent.add_child(node)
	return node


static func _cylinder(parent: Node3D, radius: float, height: float,
		pos: Vector3, material: Material) -> MeshInstance3D:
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
	parent.add_child(node)
	return node


static func _hide_old_houses_and_trees(root: Node3D) -> void:
	for child in root.get_children():
		if not child is Node3D:
			continue

		var p: Vector3 = child.position

		for x in LOT_X:
			if is_equal_approx(p.x, float(x)) and absf(p.z) > 14.9 and absf(p.z) < 15.1:
				child.visible = false

			var old_tree_a: float = float(x) + 6.5
			var old_tree_b: float = float(x) - 5.5

			if is_equal_approx(p.x, old_tree_a) or is_equal_approx(p.x, old_tree_b):
				if absf(p.z) > 9.9 and absf(p.z) < 21.1:
					child.visible = false


static func _add_residential_buildings(root: Node3D) -> void:
	var wall_colors := [
		Color(0.91, 0.79, 0.64),
		Color(0.88, 0.84, 0.73),
		Color(0.83, 0.76, 0.67),
		Color(0.91, 0.86, 0.77),
		Color(0.79, 0.82, 0.78),
		Color(0.89, 0.78, 0.70)
	]

	var trim := _mat(Color(0.97, 0.91, 0.80))
	var dark_trim := _mat(Color(0.40, 0.32, 0.27))
	var glass := _mat(Color(0.28, 0.48, 0.58))
	var balcony_metal := _mat(Color(0.20, 0.25, 0.28))
	var door_mat := _mat(Color(0.39, 0.24, 0.16))
	var roof_mat := _mat(Color(0.70, 0.62, 0.52))

	var index: int = 0

	for side in [1.0, -1.0]:
		for x in LOT_X:
			var building := Node3D.new()
			building.position = Vector3(float(x), 0.0, side * HOUSE_Z)

			if side < 0.0:
				building.rotation.y = PI

			root.add_child(building)

			var wall := _mat(wall_colors[index % wall_colors.size()])
			index += 1

			_box(building, Vector3(9.2, 6.6, 7.0),
				Vector3(0.0, 3.3, 0.0), wall)

			_box(building, Vector3(9.55, 0.22, 7.35),
				Vector3(0.0, 6.62, 0.0), roof_mat, "season_roofs")

			_box(building, Vector3(9.5, 0.75, 0.18),
				Vector3(0.0, 7.0, -3.55), trim, "season_roofs")
			_box(building, Vector3(9.5, 0.75, 0.18),
				Vector3(0.0, 7.0, 3.55), trim, "season_roofs")
			_box(building, Vector3(0.18, 0.75, 7.1),
				Vector3(-4.65, 7.0, 0.0), trim, "season_roofs")
			_box(building, Vector3(0.18, 0.75, 7.1),
				Vector3(4.65, 7.0, 0.0), trim, "season_roofs")

			_box(building, Vector3(9.35, 0.16, 0.16),
				Vector3(0.0, 3.35, -3.58), trim)

			for floor_index in range(2):
				var y: float = 1.75 + float(floor_index) * 3.25

				for window_index in range(3):
					var wx: float = -3.0 + float(window_index) * 3.0

					_box(building, Vector3(1.45, 1.55, 0.10),
						Vector3(wx, y, -3.57), dark_trim)

					_box(building, Vector3(1.22, 1.32, 0.055),
						Vector3(wx, y, -3.64), glass, "window_glass")

					_box(building, Vector3(0.07, 1.42, 0.06),
						Vector3(wx, y, -3.69), trim)

					_box(building, Vector3(1.32, 0.07, 0.06),
						Vector3(wx, y, -3.69), trim)

					_box(building, Vector3(1.32, 0.07, 0.06),
						Vector3(wx, y - 0.70, -3.69), trim)

					_box(building, Vector3(0.06, 1.32, 0.06),
						Vector3(wx, y, -3.69), trim)

			_box(building, Vector3(3.4, 0.16, 1.0),
				Vector3(0.0, 3.75, -4.0), roof_mat, "season_ledges")

			_box(building, Vector3(3.4, 0.12, 0.10),
				Vector3(0.0, 4.35, -4.45), balcony_metal)

			for rail_x in range(7):
				_box(building, Vector3(0.07, 0.58, 0.07),
					Vector3(-1.55 + float(rail_x) * 0.52, 4.05, -4.45),
					balcony_metal)

			_box(building, Vector3(3.55, 0.10, 0.10),
				Vector3(0.0, 4.62, -4.45), balcony_metal)

			_box(building, Vector3(1.35, 2.45, 0.12),
				Vector3(0.0, 1.23, -3.62), dark_trim)

			_box(building, Vector3(1.10, 2.20, 0.06),
				Vector3(0.0, 1.15, -3.70), door_mat)

			_box(building, Vector3(0.10, 0.10, 0.08),
				Vector3(0.40, 1.15, -3.76), trim)

			_box(building, Vector3(2.0, 0.14, 0.85),
				Vector3(0.0, 2.58, -3.95), dark_trim, "season_ledges")

			for lamp_x in [-3.9, 3.9]:
				_box(building, Vector3(0.20, 0.34, 0.12),
					Vector3(lamp_x, 2.1, -3.65), trim)

			for floor_index in range(2):
				var wy: float = 1.8 + float(floor_index) * 3.2
				_box(building, Vector3(0.10, 1.15, 1.5),
					Vector3(-4.62, wy, 0.7), glass, "window_glass")
				_box(building, Vector3(0.10, 1.15, 1.5),
					Vector3(4.62, wy, 0.7), glass, "window_glass")


static func _add_neighbourhood_trees(root: Node3D) -> void:
	var trunk_mat := _mat(Color(0.38, 0.24, 0.15))
	var leaf_colors := [
		Color(0.28, 0.57, 0.30),
		Color(0.38, 0.66, 0.35),
		Color(0.25, 0.49, 0.29)
	]

	var index: int = 0

	for side in [-1.0, 1.0]:
		for x in [-35.0, -18.0, 0.0, 18.0, 35.0, 53.0]:
			var tree := Node3D.new()
			tree.position = Vector3(x, 0.0, side * 9.7)
			root.add_child(tree)

			_cylinder(tree, 0.22, 3.2,
				Vector3(0.0, 1.6, 0.0), trunk_mat)

			var leaves := _mat(leaf_colors[index % leaf_colors.size()])
			index += 1

			var crown := SphereMesh.new()
			crown.radius = 1.55
			crown.height = 2.8
			crown.radial_segments = 10
			crown.rings = 6

			var top := MeshInstance3D.new()
			top.mesh = crown
			top.material_override = leaves
			top.position = Vector3(0.0, 3.65, 0.0)
			top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			top.add_to_group("season_tree_canopies")
			tree.add_child(top)

			var side_crown := SphereMesh.new()
			side_crown.radius = 1.0
			side_crown.height = 1.8
			side_crown.radial_segments = 8
			side_crown.rings = 5

			for offset in [-0.85, 0.85]:
				var cluster := MeshInstance3D.new()
				cluster.mesh = side_crown
				cluster.material_override = leaves
				cluster.position = Vector3(offset, 3.2, 0.0)
				cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cluster.add_to_group("season_tree_canopies")
				tree.add_child(cluster)


static func _add_gardens(root: Node3D) -> void:
	var soil := _mat(Color(0.42, 0.31, 0.22))
	var stone := _mat(Color(0.76, 0.69, 0.58))
	var green := _mat(Color(0.25, 0.52, 0.28))
	var flower := _mat(Color(0.92, 0.55, 0.65))

	for side in [-1.0, 1.0]:
		for x in LOT_X:
			var z: float = side * 10.3

			_box(root, Vector3(4.2, 0.12, 1.4),
				Vector3(float(x), 0.12, z), soil, "season_soil")

			_box(root, Vector3(4.3, 0.18, 0.12),
				Vector3(float(x), 0.20, z - side * 0.7), stone)

			for plant_x in [-1.35, -0.45, 0.45, 1.35]:
				var plant := _cylinder(root, 0.12, 0.48,
					Vector3(float(x) + plant_x, 0.38, z), green)
				plant.add_to_group("season_plants")

				var bloom := _cylinder(root, 0.055, 0.12,
					Vector3(float(x) + plant_x, 0.68, z), flower)
				bloom.add_to_group("season_flowers")


static func _add_crosswalk(root: Node3D) -> void:
	var white := _mat(Color(0.94, 0.93, 0.86))

	for i in range(8):
		var x: float = -2.8 + float(i) * 0.8
		_box(root, Vector3(0.42, 0.025, 7.2),
			Vector3(x, 0.052, 0.0), white)


static func _add_benches(root: Node3D) -> void:
	var wood := _mat(Color(0.53, 0.32, 0.21))
	var metal := _mat(Color(0.19, 0.25, 0.29))

	for x in [-52.0, -12.0, 28.0, 52.0]:
		for side in [-1.0, 1.0]:
			var z: float = float(side) * 7.45

			_box(root, Vector3(1.65, 0.12, 0.48),
				Vector3(x, 0.58, z), wood, "season_ledges")

			_box(root, Vector3(1.65, 0.12, 0.12),
				Vector3(x, 0.95, z + side * 0.18), wood)

			for leg in [-1.0, 1.0]:
				_box(root, Vector3(0.10, 0.55, 0.10),
					Vector3(x + leg * 0.62, 0.29, z), metal)


static func _add_road_details(root: Node3D) -> void:
	var drain := _mat(Color(0.23, 0.27, 0.29))
	var sign_post := _mat(Color(0.24, 0.29, 0.33))
	var sign_face := _mat(Color(0.22, 0.48, 0.57))

	for x in [-58.0, -30.0, 30.0, 58.0]:
		for side in [-1.0, 1.0]:
			_box(root, Vector3(0.9, 0.018, 0.20),
				Vector3(x, 0.145, side * 3.88), drain)

	for x in [-64.0, 64.0]:
		var z: float = -7.6 if x < 0.0 else 7.6

		_box(root, Vector3(0.10, 2.2, 0.10),
			Vector3(x, 1.1, z), sign_post)

		_box(root, Vector3(1.45, 0.62, 0.12),
			Vector3(x, 2.05, z), sign_face)
