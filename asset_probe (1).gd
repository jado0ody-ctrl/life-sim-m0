extends SceneTree
## CI PROBE: loads the real downloaded models with Godot and reports what actually came out.
## Linux import check only. It says nothing about Android rendering or phone performance.
## Every check uses load() on the real res:// path, i.e. the imported resource, not the source file.

const PACKS := ["city-kit-suburban", "furniture-kit", "blocky-characters"]
const CATEGORIES := {
    "rug": [["rug"]],
    "sofa": [["sofa"]],
    "table": [["table", "coffee"], ["table"]],
    "chair": [["chair"]],
    "lamp": [["lamp", "floor"], ["lamp"]],
    "bookcase": [["bookcase"]],
    "plant": [["plant"]],
}

var failed := false


func _initialize() -> void:
    AssetLib.ensure()
    print("PROBE manifest total: %d models" % AssetLib.count())
    _check_all_models()
    for cat in CATEGORIES:
        _check_category(String(cat), CATEGORIES[cat])
    quit(1 if failed else 0)


func _result(test_name: String, ok: bool, detail: String) -> void:
    print("TEST_RESULT %s %s %s" % [test_name, "PASS" if ok else "FAIL", detail])
    if not ok:
        failed = true


func _new_stats() -> Dictionary:
    return {"meshes": 0, "surfaces": 0, "with_material": 0, "textured": 0, "verts": 0}


func _ext_counts(paths: Array[String]) -> Dictionary:
    var d := {}
    for p in paths:
        var e := p.get_extension().to_lower()
        d[e] = int(d.get(e, 0)) + 1
    return d


## Every model of every pack: must load as a type AssetLib.instance() supports and contain meshes.
func _check_all_models() -> void:
    for pack in PACKS:
        var paths := AssetLib.find(String(pack), [])
        var loaded_as := {}
        var bad := PackedStringArray()
        var no_mesh := PackedStringArray()
        var textured_models := 0
        for p in paths:
            var res = load(p)
            var cls := "NULL"
            if res != null:
                cls = (res as Object).get_class()
            loaded_as[cls] = int(loaded_as.get(cls, 0)) + 1
            if not (res is PackedScene or res is Mesh):
                if bad.size() < 10:
                    bad.append(p.get_file() + " (" + cls + ")")
                continue
            var inst := AssetLib.instance(p)
            if inst == null:
                if bad.size() < 10:
                    bad.append(p.get_file() + " (no Node3D root)")
                continue
            var st := _new_stats()
            var colors: Array[String] = []
            _walk(inst, st, colors)
            inst.free()
            if int(st["meshes"]) == 0 and no_mesh.size() < 10:
                no_mesh.append(p.get_file())
            if int(st["textured"]) > 0:
                textured_models += 1
        print("PROBE %s: %d models | file types %s | Godot loaded them as %s | models with a textured material: %d" % [pack, paths.size(), _ext_counts(paths), loaded_as, textured_models])
        _result("probe_types_" + String(pack), (not paths.is_empty()) and bad.is_empty(), "unsupported or failed to load: " + ", ".join(bad))
        _result("probe_meshes_" + String(pack), no_mesh.is_empty(), "models without any mesh: " + ", ".join(no_mesh))
        if textured_models == 0:
            print("PROBE_WARN %s: no model has a textured material (colours only, or textures were lost)" % pack)


## The furniture categories the game places: the model the game would pick must load and have geometry.
func _check_category(cat: String, tries: Array) -> void:
    var found: Array[String] = []
    for t in tries:
        found = AssetLib.find("furniture-kit", t)
        if not found.is_empty():
            break
    if found.is_empty():
        _result("probe_furniture_" + cat, false, "0 models match " + str(tries))
        return
    var path := found[0]
    var inst := AssetLib.instance(path)
    if inst == null:
        _result("probe_furniture_" + cat, false, "could not instantiate " + path)
        return
    var st := _new_stats()
    var colors: Array[String] = []
    _walk(inst, st, colors)
    var box := AssetLib.local_aabb(inst)
    inst.free()
    var biggest := maxf(box.size.x, maxf(box.size.y, box.size.z))
    var ok: bool = int(st["meshes"]) > 0 and biggest > 0.01
    var detail := "%d candidates, first=%s | meshes=%d surfaces=%d with_material=%d textured=%d verts=%d size=(%.2f, %.2f, %.2f)" % [
        found.size(), path.get_file(), st["meshes"], st["surfaces"], st["with_material"], st["textured"], st["verts"],
        box.size.x, box.size.y, box.size.z,
    ]
    _result("probe_furniture_" + cat, ok, detail)
    if int(st["with_material"]) < int(st["surfaces"]):
        print("PROBE_WARN %s: some surfaces have no material (would render plain white)" % cat)
    if int(st["textured"]) == 0:
        print("PROBE_WARN %s: no textures; albedo colours: %s" % [cat, ", ".join(colors)])


func _walk(n: Node, st: Dictionary, colors: Array[String]) -> void:
    if n is MeshInstance3D:
        var mi := n as MeshInstance3D
        if mi.mesh != null:
            st["meshes"] += 1
            for s in range(mi.mesh.get_surface_count()):
                st["surfaces"] += 1
                var arr := mi.mesh.surface_get_arrays(s)
                if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
                    st["verts"] += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
                var m := mi.get_active_material(s)
                if m != null:
                    st["with_material"] += 1
                    if m is BaseMaterial3D:
                        var bm := m as BaseMaterial3D
                        if bm.albedo_texture != null:
                            st["textured"] += 1
                        var col := "#" + bm.albedo_color.to_html(false)
                        if not colors.has(col) and colors.size() < 4:
                            colors.append(col)
    for child in n.get_children():
        _walk(child, st, colors)
