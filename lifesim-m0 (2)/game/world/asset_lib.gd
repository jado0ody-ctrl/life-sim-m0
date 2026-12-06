class_name AssetLib
extends RefCounted
## Finds and prepares CC0 model files that the build downloads (assets/manifest.json).

static var _paths: Array[String] = []
static var _loaded := false


static func ensure() -> void:
    if _loaded:
        return
    _loaded = true
    var f := FileAccess.open("res://assets/manifest.json", FileAccess.READ)
    if f == null:
        return
    var data = JSON.parse_string(f.get_as_text())
    if data is Array:
        for p in data:
            _paths.append(String(p))
    _paths.sort()


static func count() -> int:
    ensure()
    return _paths.size()


static func find(pack: String, include: Array, exclude: Array = []) -> Array[String]:
    ensure()
    var out: Array[String] = []
    for p in _paths:
        if not p.contains("/" + pack + "/"):
            continue
        var nm := p.get_file().get_basename().to_lower()
        var ok := true
        for s in include:
            if not nm.contains(String(s)):
                ok = false
                break
        if ok:
            for s in exclude:
                if nm.contains(String(s)):
                    ok = false
                    break
        if ok:
            out.append(p)
    return out


static func instance(path: String) -> Node3D:
    ## Handles every resource type the project's model formats produce:
    ## glb / gltf / fbx / dae import as PackedScene, obj imports as a plain Mesh.
    ## Anything else (or a scene whose root is not a Node3D) returns null; callers report it.
    var res = load(path)
    if res is PackedScene:
        var n := (res as PackedScene).instantiate()
        if n is Node3D:
            return n as Node3D
        if n != null:
            n.free()
        return null
    if res is Mesh:
        var holder := Node3D.new()
        var mi := MeshInstance3D.new()
        mi.mesh = res as Mesh
        holder.add_child(mi)
        return holder
    return null


static func local_aabb(root: Node3D) -> AABB:
    var result := AABB()
    var first := true
    var stack: Array = [[root, Transform3D.IDENTITY]]
    while not stack.is_empty():
        var item: Array = stack.pop_back()
        var n: Node = item[0]
        var xf: Transform3D = item[1]
        if n is MeshInstance3D:
            var box: AABB = xf * (n as MeshInstance3D).get_aabb()
            if first:
                result = box
                first = false
            else:
                result = result.merge(box)
        for c in n.get_children():
            if c is Node3D:
                stack.append([c, xf * (c as Node3D).transform])
    return result


## Wraps a model so its base centre sits at the origin and its size matches target
## (mode: "xz" = longest horizontal side, "x", or "y" = height). Size stored in meta "size".
static func fit(node: Node3D, target: float, mode: String = "xz") -> Node3D:
    var box := local_aabb(node)
    var ref := maxf(box.size.x, box.size.z)
    if mode == "y":
        ref = box.size.y
    elif mode == "x":
        ref = box.size.x
    var s := 1.0
    if ref > 0.0001:
        s = target / ref
    node.scale = Vector3.ONE * s
    var c := box.get_center()
    node.position = Vector3(-c.x * s, -box.position.y * s, -c.z * s)
    var pivot := Node3D.new()
    pivot.add_child(node)
    pivot.set_meta("size", box.size * s)
    return pivot


static func set_layers(node: Node, layers: int) -> void:
    if node is VisualInstance3D:
        (node as VisualInstance3D).layers = layers
    for c in node.get_children():
        set_layers(c, layers)


static func set_vis_range(node: Node, dist: float) -> void:
    if node is GeometryInstance3D:
        (node as GeometryInstance3D).visibility_range_end = dist
    for c in node.get_children():
        set_vis_range(c, dist)
