class_name ToonStyle
extends RefCounted
## Converts the materials of a node tree to the shared toon shader (keeps colour, texture and UV scale).
## Unshaded materials (glass, window light) and transparent materials are left untouched.

const SHADER_PATH := "res://game/style/toon.gdshader"

static var _shader: Shader
static var _shader_double: Shader
static var _cache: Dictionary = {}


static func _shader_for(double_sided: bool) -> Shader:
    if _shader == null:
        _shader = load(SHADER_PATH) as Shader
        _shader_double = Shader.new()
        _shader_double.code = _shader.code.replace("render_mode specular_disabled;", "render_mode specular_disabled, cull_disabled;")
    return _shader_double if double_sided else _shader


static func make_material(src: Material, tint: Color = Color.WHITE) -> Material:
    if src is ShaderMaterial:
        return src
    var color := Color.WHITE
    var tex: Texture2D = null
    var uv := Vector3.ONE
    var double_sided := false
    var vcol := false
    if src is BaseMaterial3D:
        var bm := src as BaseMaterial3D
        if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
            return src
        if bm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
            return src
        color = bm.albedo_color
        tex = bm.albedo_texture
        uv = bm.uv1_scale
        double_sided = bm.cull_mode == BaseMaterial3D.CULL_DISABLED
        vcol = bm.vertex_color_use_as_albedo
    var tex_id := 0
    if tex != null:
        tex_id = tex.get_instance_id()
    var key := "%d|%s|%s|%s|%s|%s" % [tex_id, color.to_html(true), tint.to_html(true), str(uv), str(double_sided), str(vcol)]
    if _cache.has(key):
        return _cache[key]
    var m := ShaderMaterial.new()
    m.shader = _shader_for(double_sided)
    m.set_shader_parameter("albedo", color)
    m.set_shader_parameter("tint", tint)
    m.set_shader_parameter("use_tex", tex != null)
    if tex != null:
        m.set_shader_parameter("albedo_tex", tex)
    m.set_shader_parameter("use_vertex_color", vcol)
    m.set_shader_parameter("uv_scale", Vector2(uv.x, uv.y))
    _cache[key] = m
    return m


static func apply(root: Node, tint: Color = Color.WHITE) -> void:
    if root is MeshInstance3D:
        var mi := root as MeshInstance3D
        if mi.mesh != null:
            if mi.material_override != null:
                mi.material_override = make_material(mi.material_override, tint)
            else:
                for s in range(mi.mesh.get_surface_count()):
                    var src: Material = mi.get_active_material(s)
                    mi.set_surface_override_material(s, make_material(src, tint))
    for child in root.get_children():
        apply(child, tint)
