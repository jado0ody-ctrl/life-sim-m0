extends RefCounted
## M3 city visual upgrade for the residential street (Egyptian-inspired).
## Adds: layered facades (plinth, pilasters, belt course, cornice, dentils, crenellated parapet, panels, planters,
## rooftop dishes / stair rooms), three small shops with Arabic signs, numbered homes, a street-name sign,
## curbs, paving joints, hedges, date palms, fuller trees, bins and planters.
##
## Performance rules: every decoration is batched into a handful of MultiMeshes (one draw call each), has no
## collision and casts no shadows. The groups and materials that SeasonController / DayNightController rely on
## (window_glass, street_lamp_heads, season_*) are never touched, so day/night, seasons and weather keep working.

const LOT_X := [-27.0, -9.0, 9.0, 27.0]
const HOUSE_Z := 15.0
const ROAD_HALF := 4.0
const LAMP_X: Array[float] = [-54.0, -36.0, -18.0, 18.0, 36.0, 54.0]
const BENCH_X: Array[float] = [-52.0, -12.0, 28.0, 52.0]
const TREE_X: Array[float] = [-35.0, -18.0, 0.0, 18.0, 35.0, 53.0]
const PALM_SPOTS: Array[Vector3] = [
    Vector3(-45.0, 0.0, 8.4), Vector3(-22.5, 0.0, -8.4), Vector3(4.5, 0.0, 8.4),
    Vector3(22.5, 0.0, -8.4), Vector3(45.0, 0.0, 8.4),
]

# same order and palette as EnvironmentPolish, so panels match the wall colour of each building
const WALL_COLORS: Array[Color] = [
    Color(0.91, 0.79, 0.64), Color(0.88, 0.84, 0.73), Color(0.83, 0.76, 0.67),
    Color(0.91, 0.86, 0.77), Color(0.79, 0.82, 0.78), Color(0.89, 0.78, 0.70),
]
const ACCENTS: Array[Color] = [
    Color(0.16, 0.56, 0.52), Color(0.80, 0.42, 0.30), Color(0.86, 0.66, 0.24),
    Color(0.42, 0.62, 0.40), Color(0.30, 0.46, 0.72), Color(0.78, 0.46, 0.52),
]
const CREAM := Color(0.95, 0.89, 0.78)
const STONE := Color(0.60, 0.54, 0.46)
const GRAY_LIGHT := Color(0.82, 0.84, 0.86)
const GRAY_DARK := Color(0.26, 0.28, 0.31)
const TERRACOTTA := Color(0.72, 0.40, 0.28)
const LEAF := Color(0.26, 0.55, 0.30)

# building index = side order of EnvironmentPolish: 0..3 south side (x -27,-9,9,27), 4..7 north side.
# building 1 is the player's home and stays residential.
const SHOPS := {
    2: {"name": "بقالة الأمل", "board": Color(0.16, 0.45, 0.40), "kind": "grocery"},
    3: {"name": "صيدلية الشفاء", "board": Color(0.12, 0.45, 0.30), "kind": "pharmacy"},
    6: {"name": "مخبز السلام", "board": Color(0.55, 0.30, 0.18), "kind": "bakery"},
}
const STREET_NAME := "شارع النيل"
const BUILDING_WORD := "عمارة"
const AR_DIGITS: Array[String] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]

static var _font: SystemFont


static func apply(root: Node3D) -> void:
    var d := {"box": [], "cyl": [], "sph": [], "glow": []}
    var buildings := _building_transforms()
    for bi in range(buildings.size()):
        _building(root, d, bi, buildings[bi])
    _street(d)
    _palms(d)
    _hedges(d)
    _fuller_trees(root, d)
    _street_name_signs(root)
    _flush(root, d)


# ---------------------------------------------------------------------------------------------------------------
# batching helpers (items are [Transform3D, Color]; unit meshes are scaled per instance)

static func _box(d: Dictionary, bt: Transform3D, pos: Vector3, size: Vector3, color: Color, rot: Basis = Basis()) -> void:
    (d["box"] as Array).append([bt * Transform3D(rot * Basis.from_scale(size), pos), color])


static func _cyl(d: Dictionary, bt: Transform3D, pos: Vector3, size: Vector3, color: Color, rot: Basis = Basis()) -> void:
    (d["cyl"] as Array).append([bt * Transform3D(rot * Basis.from_scale(size), pos), color])


static func _sph(d: Dictionary, bt: Transform3D, pos: Vector3, size: Vector3, color: Color) -> void:
    (d["sph"] as Array).append([bt * Transform3D(Basis.from_scale(size), pos), color])


static func _glow(d: Dictionary, bt: Transform3D, pos: Vector3, size: Vector3, color: Color) -> void:
    (d["glow"] as Array).append([bt * Transform3D(Basis.from_scale(size), pos), color])


static func _vertex_color_material() -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.vertex_color_use_as_albedo = true
    m.roughness = 1.0
    return m


static func _multi(root: Node3D, mesh: Mesh, mat: Material, items: Array) -> MultiMeshInstance3D:
    if items.is_empty():
        return null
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
    root.add_child(node)
    return node


static func _flush(root: Node3D, d: Dictionary) -> void:
    var mat := _vertex_color_material()
    var box := BoxMesh.new()
    box.size = Vector3.ONE
    _multi(root, box, mat, d["box"])
    var cyl := CylinderMesh.new()
    cyl.top_radius = 0.5
    cyl.bottom_radius = 0.5
    cyl.height = 1.0
    cyl.radial_segments = 10
    cyl.rings = 1
    _multi(root, cyl, mat, d["cyl"])
    var sph := SphereMesh.new()
    sph.radius = 0.5
    sph.height = 1.0
    sph.radial_segments = 8
    sph.rings = 4
    _multi(root, sph, mat, d["sph"])
    var glow_mat := StandardMaterial3D.new()
    glow_mat.vertex_color_use_as_albedo = true
    glow_mat.roughness = 1.0
    glow_mat.emission_enabled = true
    glow_mat.emission = Color(0.35, 1.0, 0.55)
    glow_mat.emission_energy_multiplier = 1.1
    _multi(root, box, glow_mat, d["glow"])


static func _building_transforms() -> Array[Transform3D]:
    var out: Array[Transform3D] = []
    for side in [1.0, -1.0]:
        for x in LOT_X:
            var basis := Basis()
            if float(side) < 0.0:
                basis = Basis(Vector3.UP, PI)
            out.append(Transform3D(basis, Vector3(float(x), 0.0, float(side) * HOUSE_Z)))
    return out


static func _hash01(i: int) -> float:
    return fposmod(sin(float(i) * 12.9898 + 4.1414) * 43758.5453, 1.0)


# ---------------------------------------------------------------------------------------------------------------
# Arabic text

static func _arabic_font() -> Font:
    if _font == null:
        _font = SystemFont.new()
        _font.font_names = PackedStringArray([
            "Noto Naskh Arabic", "Noto Sans Arabic", "Droid Arabic Naskh", "Tajawal", "Cairo",
            "Arial", "DejaVu Sans", "sans-serif",
        ])
        _font.font_weight = 700
        _font.allow_system_fallback = true
    return _font


static func _ar_number(n: int) -> String:
    var s := ""
    for ch in str(n):
        s += AR_DIGITS[int(ch)]
    return s


## xf is a transform in World space (World sits at the origin). The label faces its local +Z.
static func _label(root: Node3D, text: String, xf: Transform3D, font_px: int, pixel: float, color: Color, outline: Color) -> void:
    var l := Label3D.new()
    l.text = text
    l.font = _arabic_font()
    l.font_size = font_px
    l.pixel_size = pixel
    l.modulate = color
    l.outline_modulate = outline
    l.outline_size = 10
    l.shaded = false
    l.double_sided = false
    l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    l.language = "ar"
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    l.transform = xf
    root.add_child(l)


# ---------------------------------------------------------------------------------------------------------------
# buildings (local space: the street-facing facade is at z = -3.5, up is +y, x runs along the street)

static func _building(root: Node3D, d: Dictionary, bi: int, bt: Transform3D) -> void:
    var wall: Color = WALL_COLORS[bi % WALL_COLORS.size()]
    var accent: Color = ACCENTS[bi % ACCENTS.size()]
    var shop: Dictionary = {}
    if SHOPS.has(bi):
        shop = SHOPS[bi]
    var is_shop: bool = not shop.is_empty()
    var variant: int = bi % 3

    # grounding: stone plinth with a coloured stripe, door step
    _box(d, bt, Vector3(0.0, 0.24, -3.60), Vector3(9.5, 0.48, 0.24), STONE)
    _box(d, bt, Vector3(0.0, 0.62, -3.58), Vector3(9.3, 0.10, 0.08), accent)
    _box(d, bt, Vector3(0.0, 0.05, -3.95), Vector3(2.0, 0.10, 0.65), STONE.lightened(0.15))

    # corner pilasters with base and capital: gives the facade real depth
    for sx in [-4.5, 4.5]:
        var px: float = float(sx)
        _box(d, bt, Vector3(px, 3.40, -3.62), Vector3(0.40, 6.80, 0.30), CREAM)
        _box(d, bt, Vector3(px, 0.72, -3.66), Vector3(0.56, 0.22, 0.40), CREAM.darkened(0.06))
        _box(d, bt, Vector3(px, 6.80, -3.66), Vector3(0.56, 0.22, 0.40), CREAM.darkened(0.06))

    # belt course between the floors, cornice with dentils, crenellated parapet cap
    _box(d, bt, Vector3(0.0, 3.38, -3.64), Vector3(9.5, 0.20, 0.26), CREAM)
    _box(d, bt, Vector3(0.0, 6.42, -3.70), Vector3(9.6, 0.22, 0.40), CREAM)
    for i in range(21):
        _box(d, bt, Vector3(-4.2 + float(i) * 0.42, 6.24, -3.60), Vector3(0.20, 0.14, 0.20), STONE.lightened(0.1))
    _box(d, bt, Vector3(0.0, 7.45, -3.58), Vector3(9.7, 0.12, 0.34), CREAM)
    for i in range(12):
        _box(d, bt, Vector3(-4.4 + float(i) * 0.8, 7.66, -3.55), Vector3(0.40, 0.30, 0.20), CREAM.darkened(0.04))

    # framed panels in the wall between the windows (not on the shop front)
    for fy in [1.75, 5.0]:
        if is_shop and float(fy) < 3.0:
            continue
        for sx in [-1.5, 1.5]:
            _box(d, bt, Vector3(float(sx), float(fy), -3.525), Vector3(0.50, 2.30, 0.05), wall.lightened(0.10))

    if is_shop:
        _shop(root, d, bi, bt, shop, accent)
    else:
        # door columns, balcony corbels and flower planters, number plaque
        for sx in [-0.82, 0.82]:
            _cyl(d, bt, Vector3(float(sx), 1.2, -3.78), Vector3(0.20, 2.4, 0.20), CREAM)
        for sx in [-1.4, 1.4]:
            _box(d, bt, Vector3(float(sx), 3.50, -4.00), Vector3(0.18, 0.30, 0.70), CREAM.darkened(0.05))
        _plaque(root, d, bi, bt, accent)

    # balcony planters with greenery sit on the rail
    for sx in [-1.2, 0.0, 1.2]:
        var bx: float = float(sx)
        _box(d, bt, Vector3(bx, 4.78, -4.45), Vector3(0.90, 0.20, 0.28), TERRACOTTA)
        _sph(d, bt, Vector3(bx, 5.00, -4.45), Vector3(0.85, 0.42, 0.34), LEAF.lightened(0.04 * float(variant)))

    # variety: wall-mounted air conditioners, awnings, rooftop dish or stair room
    if not is_shop and variant != 1:
        _box(d, bt, Vector3(-3.0, 3.0, -3.68), Vector3(0.75, 0.50, 0.35), GRAY_LIGHT)
        _box(d, bt, Vector3(-3.0, 3.0, -3.87), Vector3(0.55, 0.30, 0.02), GRAY_DARK)
        if bi % 2 == 0:
            _box(d, bt, Vector3(3.0, 3.0, -3.68), Vector3(0.75, 0.50, 0.35), GRAY_LIGHT)
            _box(d, bt, Vector3(3.0, 3.0, -3.87), Vector3(0.55, 0.30, 0.02), GRAY_DARK)
    if not is_shop and variant == 1:
        for sx in [-3.0, 3.0]:
            _box(d, bt, Vector3(float(sx), 2.62, -3.98), Vector3(1.7, 0.06, 0.9), accent, Basis(Vector3.RIGHT, -0.32))
    if variant != 2:
        _cyl(d, bt, Vector3(-3.3, 7.45, -2.0), Vector3(0.9, 0.06, 0.9), GRAY_LIGHT, Basis(Vector3.RIGHT, -0.9))
        _cyl(d, bt, Vector3(-3.3, 7.00, -2.0), Vector3(0.07, 0.70, 0.07), GRAY_DARK)
    else:
        # rooftop stair room, very typical of Egyptian apartment buildings
        _box(d, bt, Vector3(-2.6, 7.98, -0.8), Vector3(2.4, 2.5, 2.3), wall.lightened(0.05))
        _box(d, bt, Vector3(-2.6, 7.55, -1.98), Vector3(0.70, 1.6, 0.05), Color(0.39, 0.24, 0.16))
        _box(d, bt, Vector3(-2.6, 9.28, -0.8), Vector3(2.7, 0.12, 2.6), CREAM)


static func _plaque(root: Node3D, d: Dictionary, bi: int, bt: Transform3D, accent: Color) -> void:
    _box(d, bt, Vector3(1.55, 1.75, -3.64), Vector3(0.66, 0.36, 0.05), Color(0.93, 0.93, 0.89))
    _box(d, bt, Vector3(1.55, 1.75, -3.625), Vector3(0.72, 0.42, 0.03), accent)
    var xf := bt * Transform3D(Basis(Vector3.UP, PI), Vector3(1.55, 1.75, -3.69))
    _label(root, BUILDING_WORD + " " + _ar_number(bi + 1), xf, 40, 0.0036, Color(0.15, 0.15, 0.17), Color(1, 1, 1, 0.0))


static func _shop(root: Node3D, d: Dictionary, bi: int, bt: Transform3D, shop: Dictionary, accent: Color) -> void:
    var board: Color = shop["board"]
    var kind: String = shop["kind"]
    # sign board with a light frame, Arabic name on it
    _box(d, bt, Vector3(0.0, 3.22, -3.80), Vector3(4.7, 0.84, 0.10), CREAM)
    _box(d, bt, Vector3(0.0, 3.22, -3.84), Vector3(4.5, 0.66, 0.08), board)
    var xf := bt * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 3.22, -3.905))
    _label(root, String(shop["name"]), xf, 64, 0.0062, Color(0.99, 0.96, 0.86), board.darkened(0.55))
    # striped awnings over the two ground-floor windows
    for sx in [-3.0, 3.0]:
        for k in range(4):
            var stripe := accent
            if k % 2 == 1:
                stripe = Color(0.97, 0.95, 0.90)
            _box(d, bt, Vector3(float(sx) - 0.75 + float(k) * 0.5, 2.50, -4.05), Vector3(0.50, 0.05, 0.95), stripe, Basis(Vector3.RIGHT, -0.35))
    # door step already added; shop door gets simple columns too
    for sx in [-0.82, 0.82]:
        _cyl(d, bt, Vector3(float(sx), 1.2, -3.78), Vector3(0.20, 2.4, 0.20), CREAM)
    match kind:
        "grocery":
            var tops: Array[Color] = [Color(0.95, 0.55, 0.15), Color(0.85, 0.22, 0.18), Color(0.45, 0.70, 0.25), Color(0.96, 0.80, 0.20)]
            var spots: Array[float] = [-3.7, -2.9, 2.9, 3.7]
            for i in range(spots.size()):
                _box(d, bt, Vector3(spots[i], 0.20, -4.30), Vector3(0.70, 0.40, 0.50), Color(0.58, 0.40, 0.24))
                _box(d, bt, Vector3(spots[i], 0.46, -4.30), Vector3(0.62, 0.12, 0.42), tops[i])
        "pharmacy":
            _glow(d, bt, Vector3(-2.95, 3.22, -3.93), Vector3(0.52, 0.15, 0.08), Color(0.3, 1.0, 0.5))
            _glow(d, bt, Vector3(-2.95, 3.22, -3.93), Vector3(0.15, 0.52, 0.08), Color(0.3, 1.0, 0.5))
        "bakery":
            _box(d, bt, Vector3(-2.4, 7.85, 0.6), Vector3(0.70, 2.2, 0.70), Color(0.62, 0.36, 0.28))
            _box(d, bt, Vector3(-2.4, 9.02, 0.6), Vector3(0.92, 0.12, 0.92), CREAM.darkened(0.1))
            for i in range(3):
                _box(d, bt, Vector3(-0.9 + float(i) * 0.9, 0.55, -4.30), Vector3(0.7, 0.10, 0.45), Color(0.80, 0.60, 0.32))


# ---------------------------------------------------------------------------------------------------------------
# street: curbs, paving joints, edge lines, manholes, lamp bases, planters, bins

static func _street(d: Dictionary) -> void:
    var bt := Transform3D()
    for side in [-1.0, 1.0]:
        var s: float = float(side)
        _box(d, bt, Vector3(0.0, 0.145, s * 4.10), Vector3(140.0, 0.05, 0.20), Color(0.86, 0.85, 0.82))
        _box(d, bt, Vector3(0.0, 0.047, s * 3.62), Vector3(140.0, 0.006, 0.12), Color(0.95, 0.94, 0.88))
        for i in range(100):
            _box(d, bt, Vector3(-69.3 + float(i) * 1.4, 0.1225, s * 5.25), Vector3(0.04, 0.005, 2.5), Color(0.64, 0.64, 0.62))
        for lx in LAMP_X:
            _cyl(d, bt, Vector3(lx, 0.22, s * (ROAD_HALF + 0.4)), Vector3(0.34, 0.20, 0.34), GRAY_DARK)
            # planter beside each lamp: terracotta pot, bush, a few flowers
            var px: float = lx + 1.3
            var pz: float = s * 6.1
            _cyl(d, bt, Vector3(px, 0.40, pz), Vector3(0.62, 0.56, 0.62), TERRACOTTA)
            _sph(d, bt, Vector3(px, 0.92, pz), Vector3(0.78, 0.62, 0.78), LEAF)
            _sph(d, bt, Vector3(px + 0.14, 1.12, pz + 0.08), Vector3(0.18, 0.18, 0.18), Color(0.98, 0.62, 0.74))
            _sph(d, bt, Vector3(px - 0.16, 1.06, pz - 0.06), Vector3(0.18, 0.18, 0.18), Color(1.0, 0.86, 0.30))
        for bx in BENCH_X:
            _cyl(d, bt, Vector3(bx + 1.4, 0.40, s * 7.45), Vector3(0.42, 0.80, 0.42), Color(0.20, 0.42, 0.34))
            _cyl(d, bt, Vector3(bx + 1.4, 0.82, s * 7.45), Vector3(0.48, 0.06, 0.48), Color(0.14, 0.30, 0.25))
    for p in [Vector2(-22.0, 1.6), Vector2(14.0, -1.6), Vector2(40.0, 1.6), Vector2(-46.0, -1.6)]:
        _cyl(d, bt, Vector3(p.x, 0.048, p.y), Vector3(0.85, 0.012, 0.85), Color(0.20, 0.21, 0.24))


# ---------------------------------------------------------------------------------------------------------------
# hedges behind the benches, date palms

static func _hedges(d: Dictionary) -> void:
    var bt := Transform3D()
    var n := 0
    for side in [-1.0, 1.0]:
        var s: float = float(side)
        var x := -62.0
        while x <= 62.0:
            if _hedge_free(x):
                var g: float = _hash01(n)
                var col := LEAF.darkened(0.12).lerp(LEAF.lightened(0.10), g)
                _sph(d, bt, Vector3(x, 0.42, s * 8.15), Vector3(1.35, 0.95, 0.95), col)
                n += 1
            x += 1.1


static func _hedge_free(x: float) -> bool:
    for lx in LOT_X:
        if absf(x - float(lx)) < 1.4:
            return false
    for bx in BENCH_X:
        if absf(x - bx) < 1.5:
            return false
    for tx in TREE_X:
        if absf(x - tx) < 2.0:
            return false
    for p in PALM_SPOTS:
        if absf(x - p.x) < 1.2:
            return false
    return true


static func _palms(d: Dictionary) -> void:
    var trunk_col := Color(0.55, 0.40, 0.26)
    var frond_col := Color(0.30, 0.56, 0.28)
    for pi in range(PALM_SPOTS.size()):
        var bt := Transform3D(Basis(), PALM_SPOTS[pi])
        _cyl(d, bt, Vector3(0.0, 1.3, 0.0), Vector3(0.44, 2.6, 0.44), trunk_col)
        _cyl(d, bt, Vector3(0.06, 3.9, 0.0), Vector3(0.34, 2.6, 0.34), trunk_col.darkened(0.08))
        _cyl(d, bt, Vector3(0.0, 0.05, 0.0), Vector3(1.3, 0.10, 1.3), Color(0.38, 0.28, 0.20))
        var crown := Vector3(0.1, 5.25, 0.0)
        _sph(d, bt, crown, Vector3(0.75, 0.55, 0.75), Color(0.38, 0.30, 0.20))
        for k in range(9):
            var yaw: float = float(k) * TAU / 9.0 + float(pi) * 0.4
            var dir: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, -0.38, 1.0)).normalized()
            var rot: Basis = Basis.looking_at(dir, Vector3.UP)
            _box(d, bt, crown + dir * 1.15, Vector3(0.34, 0.04, 2.4), frond_col.lightened(0.05 * float(k % 3)), rot)
        for k in range(3):
            var a: float = float(k) * TAU / 3.0
            _sph(d, bt, crown + Vector3(cos(a) * 0.35, -0.38, sin(a) * 0.35), Vector3(0.26, 0.30, 0.26), Color(0.88, 0.55, 0.15))


# ---------------------------------------------------------------------------------------------------------------
# fuller trees: extra foliage lobes share each tree's own leaf material, so the seasonal colours still apply

static func _fuller_trees(root: Node3D, d: Dictionary) -> void:
    var trees: Dictionary = {}  # tree node -> leaf material
    var stack: Array[Node] = [root]
    while not stack.is_empty():
        var n: Node = stack.pop_back()
        for c in n.get_children():
            stack.append(c)
        if n.is_in_group("season_tree_canopies"):
            var mi := n as MeshInstance3D
            var parent := n.get_parent() as Node3D
            if mi != null and parent != null and not trees.has(parent):
                trees[parent] = mi.material_override
    var lobe_mesh := SphereMesh.new()
    lobe_mesh.radius = 0.5
    lobe_mesh.height = 1.0
    lobe_mesh.radial_segments = 10
    lobe_mesh.rings = 6
    for t in trees:
        var tree := t as Node3D
        var mat := trees[t] as Material
        if tree == null or mat == null:
            continue
        var base: Vector3 = tree.position
        var items: Array = [
            [Transform3D(Basis.from_scale(Vector3(2.0, 1.7, 2.0)), base + Vector3(0.0, 4.55, 0.1)), Color.WHITE],
            [Transform3D(Basis.from_scale(Vector3(1.9, 1.5, 1.9)), base + Vector3(0.1, 3.25, 0.95)), Color.WHITE],
            [Transform3D(Basis.from_scale(Vector3(1.8, 1.5, 1.8)), base + Vector3(-0.1, 3.3, -0.95)), Color.WHITE],
            [Transform3D(Basis.from_scale(Vector3(1.6, 1.3, 1.6)), base + Vector3(1.05, 4.05, -0.3)), Color.WHITE],
        ]
        _multi(root, lobe_mesh, mat, items)
        # mulch ring and two branches into the crown
        _cyl(d, Transform3D(), base + Vector3(0.0, 0.05, 0.0), Vector3(1.3, 0.08, 1.3), Color(0.38, 0.28, 0.20))
        _cyl(d, Transform3D(), base + Vector3(0.35, 2.9, 0.0), Vector3(0.12, 1.2, 0.12), Color(0.36, 0.23, 0.15), Basis(Vector3.BACK, -0.6))
        _cyl(d, Transform3D(), base + Vector3(-0.35, 2.9, 0.0), Vector3(0.12, 1.2, 0.12), Color(0.36, 0.23, 0.15), Basis(Vector3.BACK, 0.6))


# ---------------------------------------------------------------------------------------------------------------
# street-name signs: put the Arabic name on both faces of the two existing road signs (x = -64 and x = 64)

static func _street_name_signs(root: Node3D) -> void:
    var teal_dark := Color(0.05, 0.20, 0.26)
    for x in [-64.0, 64.0]:
        var z: float = -7.6 if float(x) < 0.0 else 7.6
        var front := Transform3D(Basis(), Vector3(float(x), 2.05, z + 0.07))
        var back := Transform3D(Basis(Vector3.UP, PI), Vector3(float(x), 2.05, z - 0.07))
        _label(root, STREET_NAME, front, 56, 0.0048, Color(0.98, 0.96, 0.88), teal_dark)
        _label(root, STREET_NAME, back, 56, 0.0048, Color(0.98, 0.96, 0.88), teal_dark)
