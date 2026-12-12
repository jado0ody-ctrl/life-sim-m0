class_name FamilyMessages
extends RefCounted
## Simple message box for the family (later shown in the tablet). Messages stay available after someone moves out:
## that is how a grown-up child keeps in touch with their parents.

const MAX_MESSAGES := 500

var messages: Array = []  # each: {"id": int, "from": String, "to": String, "day": int, "text": String, "read": bool}
var next_id: int = 1


func send(from_id: String, to_id: String, day: int, text: String) -> Dictionary:
	var m: Dictionary = {"id": next_id, "from": from_id, "to": to_id, "day": day, "text": text, "read": false}
	next_id += 1
	messages.append(m)
	while messages.size() > MAX_MESSAGES:
		messages.pop_front()
	return m


func inbox(person_id: String) -> Array:
	var out: Array = []
	for m in messages:
		if str(m["to"]) == person_id:
			out.append(m)
	return out


func thread(a: String, b: String) -> Array:
	var out: Array = []
	for m in messages:
		var f: String = str(m["from"])
		var t: String = str(m["to"])
		if (f == a and t == b) or (f == b and t == a):
			out.append(m)
	return out


func unread_count(person_id: String) -> int:
	var n: int = 0
	for m in messages:
		if str(m["to"]) == person_id and not bool(m["read"]):
			n += 1
	return n


func mark_read(message_id: int) -> bool:
	for m in messages:
		if int(m["id"]) == message_id:
			m["read"] = true
			return true
	return false


func to_dict() -> Dictionary:
	var list: Array = []
	for m in messages:
		list.append({"id": int(m["id"]), "from": str(m["from"]), "to": str(m["to"]), "day": int(m["day"]), "text": str(m["text"]), "read": bool(m["read"])})
	return {"next_id": next_id, "messages": list}


static func from_dict(d: Dictionary) -> FamilyMessages:
	var fm := FamilyMessages.new()
	fm.next_id = maxi(1, FamilyUtil.to_int(d.get("next_id", 1), 1))
	var raw: Variant = d.get("messages", [])
	if raw is Array:
		var arr: Array = raw
		for item in arr:
			if item is Dictionary:
				var e: Dictionary = item
				fm.messages.append({
					"id": FamilyUtil.to_int(e.get("id", 0)),
					"from": FamilyUtil.to_text(e.get("from", "")),
					"to": FamilyUtil.to_text(e.get("to", "")),
					"day": FamilyUtil.to_int(e.get("day", 0)),
					"text": FamilyUtil.to_text(e.get("text", "")),
					"read": bool(e.get("read", false)),
				})
	return fm
