class_name PersonalityTraits
extends RefCounted
## Personality of one person: eight traits from 0.0 to 1.0 plus a few favourites. Children inherit a blend of
## their parents' traits with some random variation. Traits drive needs, wants and (later) autonomous behaviour.

const TRAIT_IDS: Array[String] = ["kindness", "energy", "curiosity", "mischief", "sociability", "tidiness", "bravery", "creativity"]
const HIGH_LABELS := {
	"kindness": "Kind", "energy": "Energetic", "curiosity": "Curious", "mischief": "Mischievous",
	"sociability": "Sociable", "tidiness": "Tidy", "bravery": "Brave", "creativity": "Creative",
}
const LOW_LABELS := {
	"kindness": "Stubborn", "energy": "Calm", "curiosity": "Cautious", "mischief": "Well-behaved",
	"sociability": "Shy", "tidiness": "Messy", "bravery": "Timid", "creativity": "Practical",
}
const FAVORITE_FOODS: Array[String] = ["koshary", "ful medames", "falafel", "molokhia", "rice pudding", "stuffed vine leaves", "grilled chicken", "fruit salad"]
const FAVORITE_ACTIVITIES: Array[String] = ["drawing", "football", "reading", "dancing", "building blocks", "cooking", "gardening", "puzzles"]
const FAVORITE_COLORS: Array[String] = ["turquoise", "yellow", "pink", "green", "orange", "blue", "purple", "red"]

var values: Dictionary = {}
var favorite_food: String = "koshary"
var favorite_activity: String = "drawing"
var favorite_color: String = "turquoise"


func _init() -> void:
	for t in TRAIT_IDS:
		values[t] = 0.5


func get_value(trait_id: String) -> float:
	return float(values.get(trait_id, 0.5))


static func generate(rng: RandomNumberGenerator, mother: PersonalityTraits = null, father: PersonalityTraits = null) -> PersonalityTraits:
	var p := PersonalityTraits.new()
	var has_parents: bool = mother != null and father != null
	for t in TRAIT_IDS:
		var base: float = 0.5
		if has_parents:
			base = (mother.get_value(t) + father.get_value(t)) * 0.5 + rng.randfn(0.0, 0.16)
		else:
			base = rng.randf()
		p.values[t] = clampf(base, 0.02, 0.98)
	p.favorite_food = _favorite(rng, FAVORITE_FOODS, mother, father, "food")
	p.favorite_activity = _favorite(rng, FAVORITE_ACTIVITIES, mother, father, "activity")
	p.favorite_color = _favorite(rng, FAVORITE_COLORS, mother, father, "color")
	return p


static func _favorite(rng: RandomNumberGenerator, pool: Array[String], mother: PersonalityTraits, father: PersonalityTraits, kind: String) -> String:
	if mother != null and father != null and rng.randf() < 0.4:
		var source: PersonalityTraits = mother if rng.randf() < 0.5 else father
		match kind:
			"food":
				return source.favorite_food
			"activity":
				return source.favorite_activity
			_:
				return source.favorite_color
	return str(FamilyUtil.pick(rng, pool))


## The most striking traits as words (for example "Mischievous", "Shy"); at most max_count.
func labels(max_count: int = 3) -> Array[String]:
	var scored: Array = []
	for t in TRAIT_IDS:
		var dev: float = get_value(t) - 0.5
		if absf(dev) >= 0.2:
			scored.append([absf(dev), t, dev > 0.0])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var out: Array[String] = []
	for s in scored:
		if out.size() >= max_count:
			break
		var trait_id: String = str(s[1])
		if bool(s[2]):
			out.append(str(HIGH_LABELS[trait_id]))
		else:
			out.append(str(LOW_LABELS[trait_id]))
	return out


func is_mischievous() -> bool:
	return get_value("mischief") >= 0.65


func to_dict() -> Dictionary:
	return {
		"values": values.duplicate(),
		"favorite_food": favorite_food,
		"favorite_activity": favorite_activity,
		"favorite_color": favorite_color,
	}


static func from_dict(d: Dictionary) -> PersonalityTraits:
	var p := PersonalityTraits.new()
	var raw: Dictionary = FamilyUtil.to_dict(d.get("values", {}))
	for t in TRAIT_IDS:
		p.values[t] = clampf(FamilyUtil.to_float(raw.get(t, 0.5), 0.5), 0.0, 1.0)
	p.favorite_food = FamilyUtil.to_text(d.get("favorite_food", "koshary"), "koshary")
	p.favorite_activity = FamilyUtil.to_text(d.get("favorite_activity", "drawing"), "drawing")
	p.favorite_color = FamilyUtil.to_text(d.get("favorite_color", "turquoise"), "turquoise")
	return p
