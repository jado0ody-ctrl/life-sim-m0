class_name World
extends Node3D
## Builds the M0 neighbourhood, the enterable home interior and the NPC walkers.
## Pure presentation: all game state lives in Sim.

const HOUSE_WIDTH := 9.0
const ROAD_HALF := 4.0
const SIDEWALK := 2.5
const INTERIOR_ORIGIN := Vector3(0.0, 200.0, 0.0)
const ROOM_W := 8.0
const ROOM_D := 6.0
const ROOM_H := 3.0
const LOT_X := [-27.0, -9.0, 9.0, 27.0]

var sim: Sim
var missing: Array[String] = []
var street_spawn := Vector3(-9.0, 0.1, 6.0)
var interior_spawn := INTERIOR_ORIGIN + Vector3(0.0, 0.1, 2.0)
var exit_spawn := Vector3.ZERO
var exit_yaw := 0.0
var interior_env: Environment
var interior_lights: Array[OmniLight3D] = []
var chair_node: StaticBody3D
var sun: DirectionalLight3D

const FURN := [
    {"tries": [["rug"]], "size": 3.0, "mode": "xz", "pos": Vector3(0, 0, -0.4), "yaw": 0.0},
    {"tries": [["sofa"]], "size": 2.2, "mode": "xz", "pos": Vector3(0, 0, -2.3), "yaw": 0.0},
    {"tries": [["table", "coffee"], ["table"]], "size": 1.1, "mode": "xz", "pos": Vector3(0, 0, -0.5), "yaw": 0.0},
    {"tries": [["chair"]], "size": 0.75, "mode": "xz", "pos": Vector3(-1.7, 0, 0.5), "yaw": PI / 2.0},
    {"tries": [["lamp", "floor"], ["lamp"]], "size": 1.6, "mode": "y", "pos": Vector3(3.2, 0, -2.4), "yaw": 0.0},
    {"tries": [["bookcase"]], "size": 1.5, "mode": "xz", "pos": Vector3(-3.6, 0, -1.0), "yaw": PI / 2.0},
    {"tries": [["plant"]], "size": 1.1, "mode": "y", "pos": Vector3(3.3, 0, 2.2), "yaw": 0.0},
]


func build(p_sim: Sim) -> void:
    sim = p_sim
    AssetLib.ensure()
    _environment()
    _ground_and_road()
    _houses()
    _trees()
    _interior()
    _npcs()
    sim.command_applied.connect(_on_command)


func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 1.0
    return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, layer_bits: int = 1) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = layer_bits
    body.collision_mask = 0
    body.position = pos
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = mat
    body.add_child(mi)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    cs.shape = shape
    body.add_child(cs)
    parent.add_child(body)
    return body


func _trigger(parent: Node3D, size: Vector3, pos: Vector3, kind: String, iid: String, prompt: String) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = 2
    body.collision_mask = 0
    body.position = pos
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    cs.shape = shape
    body.add_child(cs)
    body.set_meta("kind", kind)
    body.set_meta("iid", iid)
    body.set_meta("prompt", prompt)
    parent.add_child(body)
    return body


func _environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sm := ProceduralSkyMaterial.new()
    sm.sky_top_color = Color(0.36, 0.60, 0.88)
    sm.sky_horizon_color = Color(0.78, 0.88, 0.96)
    sm.ground_horizon_color = Color(0.78, 0.88, 0.96)
    sm.ground_bottom_color = Color(0.45, 0.55, 0.45)
    sky.sky_material = sm
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.9
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
    sun.light_energy = 1.1
    sun.light_cull_mask = 1
    sun.shadow_enabled = false
    sun.directional_shadow_max_distance = 45.0
    add_child(sun)
    interior_env = Environment.new()
    interior_env.background_mode = Environment.BG_COLOR
    interior_env.background_color = Color(0.04, 0.04, 0.06)
    interior_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    interior_env.ambient_light_color = Color(0.9, 0.85, 0.8)
    interior_env.ambient_light_energy = 0.3


func set_shadows(on: bool) -> void:
    sun.shadow_enabled = on


func _road_texture() -> ImageTexture:
    var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
    img.fill(Color(0.22, 0.23, 0.26))
    for y in range(30, 34):
        for x in range(8, 40):
            img.set_pixel(x, y, Color(0.95, 0.80, 0.20))
    return ImageTexture.create_from_image(img)


func _ground_and_road() -> void:
    _box(self, Vector3(260.0, 0.2, 260.0), Vector3(0.0, -0.1, 0.0), _mat(Color(0.47, 0.70, 0.36)))
    _box(self, Vector3(140.0, 0.04, ROAD_HALF * 2.0), Vector3(0.0, 0.02, 0.0), _mat(Color(0.22, 0.23, 0.26)))
    # lane markings: a plane (UVs span 0-1) carrying a small repeating texture
    var road_mat := StandardMaterial3D.new()
    road_mat.albedo_texture = _road_texture()
    road_mat.uv1_scale = Vector3(35.0, 1.0, 1.0)
    road_mat.roughness = 1.0
    var plane := PlaneMesh.new()
    plane.size = Vector2(140.0, ROAD_HALF * 2.0)
    var road_top := MeshInstance3D.new()
    road_top.mesh = plane
    road_top.material_override = road_mat
    road_top.position = Vector3(0.0, 0.043, 0.0)
    add_child(road_top)
    var walk_mat := _mat(Color(0.78, 0.78, 0.76))
    for side in [-1.0, 1.0]:
        _box(self, Vector3(140.0, 0.12, SIDEWALK), Vector3(0.0, 0.06, side * (ROAD_HALF + SIDEWALK * 0.5)), walk_mat)


func _houses() -> void:
    var models := AssetLib.find("city-kit-suburban", ["building-type"])
    var fences := AssetLib.find("city-kit-suburban", ["fence"])
    if models.is_empty():
        missing.append("suburban houses (building-type*)")
        return
    if fences.is_empty():
        missing.append("suburban fences")
    var idx := 0
    for side in [1.0, -1.0]:
        for x in LOT_X:
            var inst := AssetLib.instance(models[idx % models.size()])
            idx += 1
            if inst == null:
                missing.append("house model failed to load")
                continue
            var h := AssetLib.fit(inst, HOUSE_WIDTH, "xz")
            var sz: Vector3 = h.get_meta("size")
            h.position = Vector3(x, 0.0, side * 15.0)
            h.rotation.y = PI if side > 0.0 else 0.0
            add_child(h)
            var col := StaticBody3D.new()
            col.collision_layer = 1
            col.collision_mask = 0
            var cs := CollisionShape3D.new()
            var shape := BoxShape3D.new()
            shape.size = Vector3(sz.x * 0.95, sz.y, sz.z * 0.95)
            cs.shape = shape
            cs.position = Vector3(0.0, sz.y * 0.5, 0.0)
            col.add_child(cs)
            h.add_child(col)
            if side > 0.0 and is_equal_approx(x, -9.0):
                var front := Vector3(0.0, 0.0, -side)
                var door_world: Vector3 = h.position + front * (sz.z * 0.5)
                _trigger(self, Vector3(2.0, 2.4, 1.2), door_world + Vector3(0.0, 1.2, 0.0) + front * 0.1, "door_enter", "house_1", "Enter home")
                exit_spawn = door_world + front * 2.2
                exit_yaw = atan2(front.x, front.z)
            _fence_line(fences, x, side)


func _fence_line(fences: Array[String], x: float, side: float) -> void:
    if fences.is_empty():
        return
    var z := side * (ROAD_HALF + SIDEWALK + 0.4)
    var px := x - 7.0
    while px <= x + 7.0:
        if absf(px - x) >= 1.6:
            var inst := AssetLib.instance(fences[0])
            if inst != null:
                var f := AssetLib.fit(inst, 2.0, "xz")
                var fs: Vector3 = f.get_meta("size")
                f.position = Vector3(px, 0.0, z)
                if fs.z > fs.x:
                    f.rotation.y = PI / 2.0
                AssetLib.set_vis_range(f, 80.0)
                add_child(f)
        px += 2.0


func _trees() -> void:
    var trees := AssetLib.find("city-kit-suburban", ["tree"])
    if trees.is_empty():
        missing.append("suburban trees")
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    var n := 0
    for side in [1.0, -1.0]:
        for x in LOT_X:
            for spot in [Vector3(x + 6.5, 0.0, side * 10.0), Vector3(x - 5.5, 0.0, side * 21.0)]:
                var inst := AssetLib.instance(trees[n % trees.size()])
                n += 1
                if inst == null:
                    continue
                var t := AssetLib.fit(inst, rng.randf_range(5.0, 7.5), "y")
                t.position = spot
                t.rotation.y = rng.randf() * TAU
                AssetLib.set_vis_range(t, 85.0)
                add_child(t)
                var col := StaticBody3D.new()
                col.collision_layer = 1
                col.collision_mask = 0
                var cs := CollisionShape3D.new()
                var cyl := CylinderShape3D.new()
                cyl.radius = 0.35
                cyl.height = 3.0
                cs.shape = cyl
                cs.position = Vector3(0.0, 1.5, 0.0)
                col.add_child(cs)
                t.add_child(col)


func _interior() -> void:
    var room := Node3D.new()
    room.position = INTERIOR_ORIGIN
    add_child(room)
    var floor_mat := _mat(Color(0.62, 0.45, 0.30))
    var wall_mat := _mat(Color(0.93, 0.90, 0.84))
    var ceil_mat := _mat(Color(0.97, 0.97, 0.97))
    _box(room, Vector3(ROOM_W + 0.4, 0.2, ROOM_D + 0.4), Vector3(0.0, -0.1, 0.0), floor_mat)
    _box(room, Vector3(ROOM_W + 0.4, 0.2, ROOM_D + 0.4), Vector3(0.0, ROOM_H + 0.1, 0.0), ceil_mat)
    _box(room, Vector3(ROOM_W + 0.4, ROOM_H, 0.2), Vector3(0.0, ROOM_H * 0.5, -ROOM_D * 0.5 - 0.1), wall_mat)
    _box(room, Vector3(ROOM_W + 0.4, ROOM_H, 0.2), Vector3(0.0, ROOM_H * 0.5, ROOM_D * 0.5 + 0.1), wall_mat)
    _box(room, Vector3(0.2, ROOM_H, ROOM_D + 0.4), Vector3(-ROOM_W * 0.5 - 0.1, ROOM_H * 0.5, 0.0), wall_mat)
    _box(room, Vector3(0.2, ROOM_H, ROOM_D + 0.4), Vector3(ROOM_W * 0.5 + 0.1, ROOM_H * 0.5, 0.0), wall_mat)
    # door (exit) and light switch on the entrance wall
    var door_mesh := MeshInstance3D.new()
    var dm := BoxMesh.new()
    dm.size = Vector3(1.0, 2.1, 0.06)
    door_mesh.mesh = dm
    door_mesh.material_override = _mat(Color(0.55, 0.36, 0.22))
    door_mesh.position = Vector3(-1.4, 1.05, ROOM_D * 0.5 - 0.03)
    room.add_child(door_mesh)
    _trigger(room, Vector3(1.4, 2.2, 1.0), Vector3(-1.4, 1.1, ROOM_D * 0.5 - 0.4), "door_exit", "house_1", "Go outside")
    var sw := MeshInstance3D.new()
    var swm := BoxMesh.new()
    swm.size = Vector3(0.12, 0.18, 0.03)
    sw.mesh = swm
    sw.material_override = _mat(Color(0.98, 0.98, 0.95))
    sw.position = Vector3(1.4, 1.3, ROOM_D * 0.5 - 0.015)
    room.add_child(sw)
    _trigger(room, Vector3(0.6, 0.6, 0.6), Vector3(1.4, 1.3, ROOM_D * 0.5 - 0.3), "switch", "lamp_1", "Light switch")
    # furniture
    for entry in FURN:
        _place_furniture(room, entry)
    _place_chair(room)
    # lights (interior-only via cull mask)
    var lamp := OmniLight3D.new()
    lamp.position = Vector3(3.0, 1.7, -2.2)
    lamp.omni_range = 8.0
    lamp.light_energy = 1.4
    lamp.light_color = Color(1.0, 0.88, 0.7)
    lamp.light_cull_mask = 2
    room.add_child(lamp)
    var ceiling := OmniLight3D.new()
    ceiling.position = Vector3(0.0, 2.7, 0.0)
    ceiling.omni_range = 9.0
    ceiling.light_energy = 0.7
    ceiling.light_color = Color(1.0, 0.93, 0.82)
    ceiling.light_cull_mask = 2
    room.add_child(ceiling)
    interior_lights = [lamp, ceiling]
    AssetLib.set_layers(room, 2)


func _first_model(pack: String, tries: Array) -> String:
    for t in tries:
        var found := AssetLib.find(pack, t)
        if not found.is_empty():
            return found[0]
    return ""


func _place_furniture(room: Node3D, entry: Dictionary) -> void:
    var path := _first_model("furniture-kit", entry["tries"])
    if path == "":
        missing.append("furniture: " + str(entry["tries"][0]))
        return
    var inst := AssetLib.instance(path)
    if inst == null:
        missing.append("furniture failed to load: " + path)
        return
    var f := AssetLib.fit(inst, float(entry["size"]), String(entry["mode"]))
    f.position = entry["pos"]
    f.rotation.y = float(entry["yaw"])
    room.add_child(f)


func _place_chair(room: Node3D) -> void:
    var path := _first_model("furniture-kit", [["chair"]])
    if path == "":
        missing.append("furniture: chair")
        return
    var inst := AssetLib.instance(path)
    if inst == null:
        return
    chair_node = StaticBody3D.new()
    chair_node.collision_layer = 3
    chair_node.collision_mask = 0
    chair_node.position = Vector3(1.7, 0.0, 0.5)
    chair_node.rotation.y = -PI / 2.0
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.7, 0.9, 0.7)
    cs.shape = shape
    cs.position = Vector3(0.0, 0.45, 0.0)
    chair_node.add_child(cs)
    chair_node.add_child(AssetLib.fit(inst, 0.75, "xz"))
    chair_node.set_meta("kind", "movable")
    chair_node.set_meta("iid", "chair_1")
    chair_node.set_meta("prompt", "Pick up chair")
    room.add_child(chair_node)


func sync_chair() -> void:
    if chair_node == null:
        return
    var o: Dictionary = sim.state["objects"]["chair_1"]
    if bool(o["placed"]):
        var p: Array = o["pos"]
        chair_node.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
        chair_node.rotation.y = float(o["rot"])


func _npcs() -> void:
    var chars := AssetLib.find("blocky-characters", ["character"])
    if chars.is_empty():
        missing.append("blocky characters (character*)")
        return
    for k in range(5):
        var z := 5.25 if k % 2 == 0 else -5.25
        var route: Array[Vector3] = [Vector3(-55.0, 0.1, z), Vector3(55.0, 0.1, z)]
        var npc := NpcWalker.new()
        add_child(npc)
        if not npc.setup(chars[k % chars.size()], route, k % 2, 1.8):
            missing.append("npc model failed to load")
        else:
            npc.position.x = -40.0 + 20.0 * k
            npc.speed = 1.1 + 0.15 * k


func _on_command(cmd: Dictionary) -> void:
    match String(cmd["type"]):
        "toggle_light":
            var on := bool(sim.state["lights"]["lamp_1"])
            for l in interior_lights:
                l.visible = on
        "move_object":
            sync_chair()
