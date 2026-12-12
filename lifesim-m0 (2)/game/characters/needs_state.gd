class_name NeedsState
extends RefCounted
## Needs of one person, each from 0 (desperate) to 100 (fully satisfied). They decay with game time; the rate depends
## on the life stage (a baby gets hungry and dirty fast) and on personality (an energetic child gets bored faster).
## Sleeping restores energy and slows every other need.

const NEED_IDS: Array[String] = ["hunger", "energy", "hygiene", "fun", "social", "affection", "comfort"]
const BASE_DECAY_PER_HOUR := {
	"hunger": 5.0, "energy": 3.5, "hygiene": 2.5, "fun": 4.0, "social": 3.0, "affection": 2.0, "comfort": 2.0,
}
# per life stage multipliers (0 baby, 1 toddler, 2 child, 3 teenager, 4 young adult, 5 adult); missing = 1.0
const STAGE_MULTIPLIER := {
	0: {"hunger": 1.6, "energy": 0.7, "hygiene": 1.8, "fun": 0.6, "social": 0.4, "affection": 1.8, "comfort": 1.6},
	1: {"hunger": 1.4, "hygiene": 1.5, "fun": 1.3, "social": 0.8, "affection": 1.5, "comfort": 1.3},
	2: {"hunger": 1.2, "fun": 1.2, "affection": 1.2},
	3: {"social": 1.3, "affection": 0.7},
	4: {"affection": 0.5},
	5: {"affection": 0.5},
}
const SLEEP_ENERGY_GAIN_PER_HOUR := 12.0
const SLEEP_OTHER_RATE := 0.35
const CRITICAL_LEVEL := 25.0

var values: Dictionary = {}


func _init() -> void:
	for n in NEED_IDS:
		values[n] = 80.0


func get_value(need_id: String) -> float:
	return float(values.get(need_id, 0.0))


func set_value(need_id: String, amount: float) -> void:
	if NEED_IDS.has(need_id):
		values[need_id] = clampf(amount, 0.0, 100.0)


## Raises a need (eating, sleeping, playing, cuddling ...). Returns the new value.
func satisfy(need_id: String, amount: float) -> float:
	if not NEED_IDS.has(need_id):
		return 0.0
	values[need_id] = clampf(get_value(need_id) + amount, 0.0, 100.0)
	return get_value(need_id)


func tick(minutes: float, stage: int, traits: PersonalityTraits, sleeping: bool) -> void:
	if minutes <= 0.0:
		return
	var hours: float = minutes / 60.0
	var stage_mul: Dictionary = FamilyUtil.to_dict(STAGE_MULTIPLIER.get(stage, {}))
	for n in NEED_IDS:
		var rate: float = float(BASE_DECAY_PER_HOUR[n]) * float(stage_mul.get(n, 1.0))
		if traits != null:
			if n == "fun":
				rate *= 0.8 + traits.get_value("energy") * 0.6
			elif n == "social":
				rate *= 0.6 + traits.get_value("sociability") * 0.9
			elif n == "hygiene":
				rate *= 0.8 + traits.get_value("tidiness") * 0.5
		if sleeping:
			if n == "energy":
				rate = -SLEEP_ENERGY_GAIN_PER_HOUR
			else:
				rate *= SLEEP_OTHER_RATE
		values[n] = clampf(get_value(n) - rate * hours, 0.0, 100.0)


func average() -> float:
	var total: float = 0.0
	for n in NEED_IDS:
		total += get_value(n)
	return total / float(NEED_IDS.size())


func lowest() -> String:
	var worst: String = NEED_IDS[0]
	for n in NEED_IDS:
		if get_value(n) < get_value(worst):
			worst = n
	return worst


func critical_list() -> Array[String]:
	var out: Array[String] = []
	for n in NEED_IDS:
		if get_value(n) < CRITICAL_LEVEL:
			out.append(n)
	return out


func to_dict() -> Dictionary:
	return {"values": values.duplicate()}


static func from_dict(d: Dictionary) -> NeedsState:
	var s := NeedsState.new()
	var raw: Dictionary = FamilyUtil.to_dict(d.get("values", {}))
	for n in NEED_IDS:
		s.values[n] = clampf(FamilyUtil.to_float(raw.get(n, 80.0), 80.0), 0.0, 100.0)
	return s
