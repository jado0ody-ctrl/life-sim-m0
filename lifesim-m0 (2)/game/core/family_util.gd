class_name FamilyUtil
extends RefCounted
## Small pure helpers shared by the family / character scripts.


static func pick_weighted(rng: RandomNumberGenerator, items: Array, weights: Array) -> Variant:
	if items.is_empty():
		return null
	var total := 0.0
	for w in weights:
		total += maxf(0.0, float(w))
	if total <= 0.0:
		return items[rng.randi() % items.size()]
	var roll: float = rng.randf() * total
	for i in range(items.size()):
		roll -= maxf(0.0, float(weights[i]))
		if roll <= 0.0:
			return items[i]
	return items[items.size() - 1]


static func pick(rng: RandomNumberGenerator, items: Array) -> Variant:
	if items.is_empty():
		return null
	return items[rng.randi() % items.size()]


static func color_to_hex(c: Color) -> String:
	return c.to_html(false)


static func hex_to_color(h: String, fallback: Color) -> Color:
	if h != "" and Color.html_is_valid(h):
		return Color.html(h)
	return fallback


static func to_int(v: Variant, fallback: int = 0) -> int:
	var t: int = typeof(v)
	if t == TYPE_INT:
		var i: int = v
		return i
	if t == TYPE_FLOAT:
		var f: float = v
		return int(f)
	if t == TYPE_STRING:
		var s: String = v
		return s.to_int()
	return fallback


static func to_float(v: Variant, fallback: float = 0.0) -> float:
	var t: int = typeof(v)
	if t == TYPE_FLOAT:
		var f: float = v
		return f
	if t == TYPE_INT:
		var i: int = v
		return float(i)
	if t == TYPE_STRING:
		var s: String = v
		return s.to_float()
	return fallback


static func to_text(v: Variant, fallback: String = "") -> String:
	if typeof(v) == TYPE_STRING:
		var s: String = v
		return s
	if v == null:
		return fallback
	return str(v)


static func to_string_list(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		var arr: Array = v
		for item in arr:
			out.append(str(item))
	return out


static func to_dict(v: Variant) -> Dictionary:
	if v is Dictionary:
		var d: Dictionary = v
		return d
	return {}
