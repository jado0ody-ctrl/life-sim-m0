extends RefCounted
## Extra Egyptian-inspired facade and street details for the residential street.
## Everything is batched into MultiMeshes (one draw call per part), has no collision and casts no shadows, so walking,
## house entry and frame time are not affected. Building positions mirror EnvironmentPolish (same lots, same facade).

const M3CityDetails = preload("res://game/world/m3_city_details.gd")

const LOT_X := [-27.0, -9.0, 9.0, 27.0]
const HOUSE_Z := 15.0
const ROAD_HALF := 4.0
const LAMP_X: Array[float] = [-54.0, -36.0, -18.0, 18.0, 36.0, 54.0]

const SHUTTER_COLORS: Array[Color] = [
	Color(0.16, 0.56, 0.52), Color(0.24, 0.44, 0.76), Color(0.84, 0.44, 0.28), Color(0.36, 0.62, 0.36),
]
const TANK_COLORS: Array[Color] = [Color(0.17, 0.18, 0.22), Color(0.22, 0.38, 0.62)]
const SILL_COLOR := Color(0.97, 0.91, 0.80)
const ARCH_COLOR := Color(0.40, 0.32, 0.27)
const LATTICE_COLOR := Color(0.44, 0.29, 0.19)
const METAL_COLOR := Color(0.20, 0.24, 0.28)


static func apply(root: Node3D) -> void:
	var buildings := _building_transforms()
	var shutters: Array = []
	var sills: Array = []
	var arches: Array = []
	var fanlights: Array = []
	var tanks: Array = []
	var lattice: Array = []
	var upright := Basis(Vector3.RIGHT, PI * 0.5)  # lays a cylinder (axis Y) along Z, facing the street

	for bi in range(buildings.size()):
		var bt: Transform3D = buildings[bi]
		var shutter_color: Color = SHUTTER_COLORS[bi % SHUTTER_COLORS.size()]
		for floor_index in range(2):
			var y: float = 1.75 + float(floor_index) * 3.25
			for window_index in range(3):
				var wx: float = -3.0 + float(window_index) * 3.0
				for sx in [-0.95, 0.95]:
					shutters.append([bt * Transform3D(Basis(), Vector3(wx + float(sx), y, -3.66)), shutter_color])
				sills.append([bt * Transform3D(Basis(), Vector3(wx, y - 0.80, -3.69)), SILL_COLOR])
				if floor_index == 1:
					arches.append([bt * Transform3D(upright, Vector3(wx, y + 0.775, -3.57)), ARCH_COLOR])
		# arched door head and fanlight
		arches.append([bt * Transform3D(upright, Vector3(0.0, 2.455, -3.62)), ARCH_COLOR])
		fanlights.append([bt * Transform3D(upright, Vector3(0.0, 2.62, -3.72)), Color.WHITE])
		# rooftop water tank, a very common sight on Egyptian roofs
		tanks.append([bt * Transform3D(Basis(), Vector3(2.9, 7.29, 1.6)), TANK_COLORS[bi % TANK_COLORS.size()]])
		# timber lattice (mashrabiya style) across the balcony front
		for ly in [3.95, 4.18]:
			lattice.append([bt * Transform3D(Basis(), Vector3(0.0, float(ly), -4.47)), LATTICE_COLOR])

	var shutter_box := BoxMesh.new()
	shutter_box.size = Vector3(0.46, 1.45, 0.05)
	_multi(root, shutter_box, _vertex_color_material(), shutters)

	var sill_box := BoxMesh.new()
	sill_box.size = Vector3(1.75, 0.09, 0.24)
	_multi(root, sill_box, _vertex_color_material(), sills)

	var arch_disc := CylinderMesh.new()
	arch_disc.top_radius = 0.725
	arch_disc.bottom_radius = 0.725
	arch_disc.height = 0.10
	arch_disc.radial_segments = 14
	_multi(root, arch_disc, _vertex_color_material(), arches)

	var fan_disc := CylinderMesh.new()
	fan_disc.top_radius = 0.42
	fan_disc.bottom_radius = 0.42
	fan_disc.height = 0.04
	fan_disc.radial_segments = 14
	var fan_mat := _vertex_color_material()
	fan_mat.vertex_color_use_as_albedo = false
	fan_mat.albedo_color = Color(0.28, 0.48, 0.58)
	_multi(root, fan_disc, fan_mat, fanlights)

	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 0.55
	tank_mesh.bottom_radius = 0.55
	tank_mesh.height = 1.1
	tank_mesh.radial_segments = 12
	_multi(root, tank_mesh, _vertex_color_material(), tanks)

	var lattice_bar := BoxMesh.new()
	lattice_bar.size = Vector3(3.3, 0.035, 0.035)
	_multi(root, lattice_bar, _vertex_color_material(), lattice)

	_add_street_lamps(root)
	M3CityDetails.apply(root)


static func _building_transforms() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for side in [1.0, -1.0]:
		for x in LOT_X:
			var basis := Basis()
			if float(side) < 0.0:
				basis = Basis(Vector3.UP, PI)
			out.append(Transform3D(basis, Vector3(float(x), 0.0, float(side) * HOUSE_Z)))
	return out


static func _add_street_lamps(root: Node3D) -> void:
	var poles: Array = []
	var arms: Array = []
	var heads: Array = []
	for lx in LAMP_X:
		for side in [-1.0, 1.0]:
			var s: float = float(side)
			var z: float = s * (ROAD_HALF + 0.4)
			poles.append([Transform3D(Basis(), Vector3(lx, 2.2, z)), METAL_COLOR])
			arms.append([Transform3D(Basis(), Vector3(lx, 4.32, z - s * 0.45)), METAL_COLOR])
			heads.append([Transform3D(Basis(), Vector3(lx, 4.24, z - s * 0.82)), Color.WHITE])

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.07
	pole_mesh.height = 4.4
	pole_mesh.radial_segments = 8
	_multi(root, pole_mesh, _vertex_color_material(), poles)

	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.07, 0.07, 0.9)
	_multi(root, arm_mesh, _vertex_color_material(), arms)

	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.30, 0.10, 0.42)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.92, 0.70)
	head_mat.roughness = 1.0
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.85, 0.55)
	head_mat.emission_energy_multiplier = 0.0
	_multi(root, head_mesh, head_mat, heads, "street_lamp_heads")


static func _vertex_color_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	return m


## items: Array of [Transform3D, Color]. One MultiMeshInstance3D = one draw call for all of them.
static func _multi(root: Node3D, mesh: Mesh, mat: Material, items: Array, group_name: String = "") -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in range(items.size()):
		var item: Array = items[i]
		mm.set_instance_transform(i, item[0])
		mm.set_instance_color(i, item[1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if group_name != "":
		node.add_to_group(group_name)
	root.add_child(node)
	return node
