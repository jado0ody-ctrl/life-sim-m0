class_name MoodState
extends RefCounted
## Mood from -100 (miserable) to +100 (delighted). It follows the needs (a hungry, tired person is unhappy) plus
## short-lived events such as "got a hug" or "was told off", which fade away with game time.

const MAX_EVENTS := 12

var events: Array = []  # each: {"id": String, "amount": float, "remaining": float (game minutes)}
var value: float = 0.0


## The same event id refreshes instead of stacking.
func add_event(event_id: String, amount: float, duration_minutes: float) -> void:
	for e in events:
		if str(e["id"]) == event_id:
			e["amount"] = amount
			e["remaining"] = duration_minutes
			return
	events.append({"id": event_id, "amount": amount, "remaining": duration_minutes})
	while events.size() > MAX_EVENTS:
		events.pop_front()


func tick(minutes: float) -> void:
	var i: int = events.size() - 1
	while i >= 0:
		var e: Dictionary = events[i]
		e["remaining"] = float(e["remaining"]) - minutes
		if float(e["remaining"]) <= 0.0:
			events.remove_at(i)
		i -= 1


func update(needs: NeedsState, traits: PersonalityTraits) -> float:
	var v: float = (needs.average() - 55.0) * 1.3
	v -= 8.0 * float(needs.critical_list().size())
	for e in events:
		v += float(e["amount"])
	if traits != null:
		v += (traits.get_value("kindness") - 0.5) * 6.0
	value = clampf(v, -100.0, 100.0)
	return value


static func label_for(v: float) -> String:
	if v >= 60.0:
		return "Delighted"
	if v >= 30.0:
		return "Happy"
	if v >= 10.0:
		return "Content"
	if v >= -10.0:
		return "Neutral"
	if v >= -35.0:
		return "Annoyed"
	if v >= -60.0:
		return "Sad"
	return "Miserable"


func label() -> String:
	return label_for(value)


func to_dict() -> Dictionary:
	var list: Array = []
	for e in events:
		list.append({"id": str(e["id"]), "amount": float(e["amount"]), "remaining": float(e["remaining"])})
	return {"value": value, "events": list}


static func from_dict(d: Dictionary) -> MoodState:
	var m := MoodState.new()
	m.value = clampf(FamilyUtil.to_float(d.get("value", 0.0)), -100.0, 100.0)
	var raw: Variant = d.get("events", [])
	if raw is Array:
		var arr: Array = raw
		for item in arr:
			if item is Dictionary:
				var e: Dictionary = item
				m.events.append({
					"id": FamilyUtil.to_text(e.get("id", "")),
					"amount": FamilyUtil.to_float(e.get("amount", 0.0)),
					"remaining": FamilyUtil.to_float(e.get("remaining", 0.0)),
				})
	return m
