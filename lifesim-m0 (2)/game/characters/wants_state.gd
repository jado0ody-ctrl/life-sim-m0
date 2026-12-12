class_name WantsState
extends RefCounted
## Wants are the things a person would like to do soon ("play with a favourite toy", "go to the park").
## At most three are active. Which ones appear depends on the life stage, the personality and the needs: a mischievous
## toddler may want to draw on the wall (harmless), a hungry child wants a favourite meal.
## Stage numbers: 0 baby, 1 toddler, 2 child, 3 teenager, 4 young adult, 5 adult.

const MAX_ACTIVE := 3
const EXPIRE_AFTER_DAYS := 10

const WANT_DEFS := {
	"eat_favorite_food": {"label": "Eat a favourite meal", "stages": [0, 1, 2, 3, 4, 5], "need": "hunger", "traits": {}},
	"take_a_nap": {"label": "Take a nap", "stages": [0, 1, 2, 5], "need": "energy", "traits": {}},
	"cuddle_with_parent": {"label": "Cuddle with a parent", "stages": [0, 1, 2], "need": "affection", "traits": {"sociability": 1.0}},
	"play_with_toy": {"label": "Play with a favourite toy", "stages": [0, 1, 2], "need": "fun", "traits": {"energy": 1.0, "creativity": 0.5}},
	"draw_on_the_wall": {"label": "Draw on the wall (harmless mischief)", "stages": [1, 2], "need": "fun", "traits": {"mischief": 2.0, "creativity": 1.0}},
	"play_with_siblings": {"label": "Play with brothers and sisters", "stages": [1, 2, 3], "need": "social", "traits": {"sociability": 1.0}},
	"go_to_the_park": {"label": "Go to the park", "stages": [1, 2, 3], "need": "fun", "traits": {"energy": 1.0}},
	"learn_something_new": {"label": "Learn something new", "stages": [2, 3, 4, 5], "need": "", "traits": {"curiosity": 1.5}},
	"have_a_friend_over": {"label": "Have a friend over", "stages": [2, 3, 4], "need": "social", "traits": {"sociability": 1.5}},
	"hang_out_with_friends": {"label": "Hang out with friends", "stages": [3, 4], "need": "social", "traits": {"sociability": 1.0}},
	"new_clothes": {"label": "Buy new clothes", "stages": [2, 3, 4, 5], "need": "comfort", "traits": {"creativity": 0.5}},
	"quiet_time_alone": {"label": "Have some quiet time", "stages": [3, 4, 5], "need": "comfort", "traits": {"sociability": -1.0}},
	"start_a_hobby": {"label": "Start a new hobby", "stages": [3, 4, 5], "need": "fun", "traits": {"creativity": 1.0}},
	"family_dinner": {"label": "Have dinner together as a family", "stages": [0, 1, 2, 3, 4, 5], "need": "affection", "traits": {}},
	"move_into_own_place": {"label": "Move into a place of my own", "stages": [4], "need": "", "traits": {"bravery": 1.0}},
	"tidy_up_the_house": {"label": "Tidy up the house", "stages": [5], "need": "comfort", "traits": {"tidiness": 1.5}},
	"date_night": {"label": "Enjoy a date night", "stages": [5], "need": "affection", "traits": {"sociability": 0.5}},
}

var active: Array = []  # each: {"id": String, "since_day": int}
var fulfilled_total: int = 0


func has_want(want_id: String) -> bool:
	for w in active:
		if str(w["id"]) == want_id:
			return true
	return false


## Removes expired / no longer suitable wants and adds new ones until MAX_ACTIVE. Call about once per game day.
func refresh(rng: RandomNumberGenerator, stage: int, traits: PersonalityTraits, needs: NeedsState, day: int) -> void:
	var i: int = active.size() - 1
	while i >= 0:
		var w: Dictionary = active[i]
		var def: Dictionary = FamilyUtil.to_dict(WANT_DEFS.get(str(w["id"]), {}))
		var suitable: bool = def.has("stages") and (def["stages"] as Array).has(stage)
		if not suitable or day - int(w["since_day"]) > EXPIRE_AFTER_DAYS:
			active.remove_at(i)
		i -= 1
	var guard: int = 0
	while active.size() < MAX_ACTIVE and guard < 10:
		guard += 1
		var ids: Array = []
		var weights: Array = []
		var keys: Array = WANT_DEFS.keys()
		keys.sort()
		for k in keys:
			var key: String = str(k)
			if has_want(key):
				continue
			var d: Dictionary = WANT_DEFS[key]
			if not (d["stages"] as Array).has(stage):
				continue
			ids.append(key)
			weights.append(_weight(d, traits, needs))
		if ids.is_empty():
			return
		var chosen: String = str(FamilyUtil.pick_weighted(rng, ids, weights))
		active.append({"id": chosen, "since_day": day})


static func _weight(def: Dictionary, traits: PersonalityTraits, needs: NeedsState) -> float:
	var w: float = 1.0
	if traits != null:
		var trait_weights: Dictionary = FamilyUtil.to_dict(def.get("traits", {}))
		for t in trait_weights:
			w += (traits.get_value(str(t)) - 0.5) * float(trait_weights[t]) * 2.0
	var need_id: String = str(def.get("need", ""))
	if need_id != "" and needs != null:
		var level: float = needs.get_value(need_id)
		if level < 20.0:
			w *= 3.0
		elif level < 40.0:
			w *= 2.0
	return maxf(w, 0.1)


## Marks a want as done and returns true if it was active.
func fulfill(want_id: String) -> bool:
	for i in range(active.size()):
		if str(active[i]["id"]) == want_id:
			active.remove_at(i)
			fulfilled_total += 1
			return true
	return false


func labels() -> Array[String]:
	var out: Array[String] = []
	for w in active:
		var def: Dictionary = FamilyUtil.to_dict(WANT_DEFS.get(str(w["id"]), {}))
		out.append(str(def.get("label", w["id"])))
	return out


func to_dict() -> Dictionary:
	var list: Array = []
	for w in active:
		list.append({"id": str(w["id"]), "since_day": int(w["since_day"])})
	return {"active": list, "fulfilled_total": fulfilled_total}


static func from_dict(d: Dictionary) -> WantsState:
	var s := WantsState.new()
	s.fulfilled_total = FamilyUtil.to_int(d.get("fulfilled_total", 0))
	var raw: Variant = d.get("active", [])
	if raw is Array:
		var arr: Array = raw
		for item in arr:
			if item is Dictionary:
				var e: Dictionary = item
				var want_id: String = FamilyUtil.to_text(e.get("id", ""))
				if WANT_DEFS.has(want_id):
					s.active.append({"id": want_id, "since_day": FamilyUtil.to_int(e.get("since_day", 0))})
	return s
