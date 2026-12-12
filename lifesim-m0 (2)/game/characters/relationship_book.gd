class_name RelationshipBook
extends RefCounted
## What one person knows about the others: how they are related and how well they get on (-100 to +100).
## Links stay even after someone moves out, which is what keeps the family record and the messages possible.

var links: Dictionary = {}  # other id -> {"kind": String, "affinity": float}


func set_link(other_id: String, kind: String, affinity: float = 50.0) -> void:
	links[other_id] = {"kind": kind, "affinity": clampf(affinity, -100.0, 100.0)}


func has_link(other_id: String) -> bool:
	return links.has(other_id)


func kind_of(other_id: String) -> String:
	if not links.has(other_id):
		return ""
	return str(links[other_id]["kind"])


func affinity_of(other_id: String) -> float:
	if not links.has(other_id):
		return 0.0
	return float(links[other_id]["affinity"])


func adjust(other_id: String, delta: float) -> void:
	if not links.has(other_id):
		return
	var entry: Dictionary = links[other_id]
	entry["affinity"] = clampf(float(entry["affinity"]) + delta, -100.0, 100.0)


func ids_of_kind(kind: String) -> Array[String]:
	var out: Array[String] = []
	var keys: Array = links.keys()
	keys.sort()
	for k in keys:
		if str(links[k]["kind"]) == kind:
			out.append(str(k))
	return out


func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for k in links:
		out[str(k)] = {"kind": str(links[k]["kind"]), "affinity": float(links[k]["affinity"])}
	return out


static func from_dict(d: Dictionary) -> RelationshipBook:
	var b := RelationshipBook.new()
	for k in d:
		var entry: Dictionary = FamilyUtil.to_dict(d[k])
		b.links[str(k)] = {
			"kind": FamilyUtil.to_text(entry.get("kind", "")),
			"affinity": clampf(FamilyUtil.to_float(entry.get("affinity", 0.0)), -100.0, 100.0),
		}
	return b
