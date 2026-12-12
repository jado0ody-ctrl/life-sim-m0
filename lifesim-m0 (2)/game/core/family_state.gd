class_name FamilyState
extends RefCounted
## The whole household: parents, children, and everyone who has moved out. Pure data (no scene nodes).
##
## Time: the family does not own a clock. Feed it the game clock's calendar data with sync_from_calendar(data) (once per
## game minute or whenever the date changes) and call advance_minutes(m) for the needs. One game year is
## days_per_year game days (360 = the calendar year of GameClock; use a smaller number to watch children grow faster).
##
## Moved-out young adults keep their profile and relationships (so the family record and messages still work) but they
## are no longer simulated and no longer appear in dashboard_entries(): their live needs and status are not visible.

const FORMAT_VERSION := 1
const DEFAULT_DAYS_PER_YEAR := 360
const MAX_EVENT_LOG := 300
const CHECK_IN_DAYS := 30
const INT_EVENT_KEYS: Array[String] = ["day", "from", "to", "age"]

const WARM_REPLIES: Array[String] = [
	"Thank you for writing, %s! I'm doing well and I miss you.",
	"Love you, %s. Come and visit soon!",
	"It was lovely to hear from you, %s. Everything is fine here.",
]
const COOL_REPLIES: Array[String] = [
	"Got your message, %s. I'll write when I have time.",
	"Thanks, %s. All fine here.",
]

static var last_error: String = ""

var family_name: String = "El-Sayed"
var player_id: String = ""
var days_per_year: int = DEFAULT_DAYS_PER_YEAR
var current_day: int = 0
var members: Dictionary = {}
var event_log: Array = []
var messages: FamilyMessages = FamilyMessages.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var seed_text: String = "0"
var next_id: int = 1


## New household. player_role is "mother" or "father": the player plays that parent and the other one becomes the NPC
## husband / wife. seed_value 0 = random family, anything else = reproducible family.
static func create_new(player_role: String = "mother", seed_value: int = 0, start_day: int = 0,
		days_per_game_year: int = DEFAULT_DAYS_PER_YEAR) -> FamilyState:
	var fam := FamilyState.new()
	if seed_value == 0:
		fam.rng.randomize()
	else:
		fam.rng.seed = seed_value
	fam.seed_text = str(fam.rng.seed)
	fam.days_per_year = maxi(1, days_per_game_year)
	fam.current_day = start_day
	fam.family_name = CharacterFactory.random_family_name(fam.rng)
	var player_is_mother: bool = player_role != "father"

	var mother := CharacterFactory.make_adult(fam._new_id(), "mother", CharacterFactory.random_name(fam.rng, "female"),
			fam.rng.randf_range(28.0, 36.0), start_day, fam.days_per_year, fam.rng, player_is_mother)
	var father := CharacterFactory.make_adult(fam._new_id(), "father", CharacterFactory.random_name(fam.rng, "male"),
			fam.rng.randf_range(30.0, 39.0), start_day, fam.days_per_year, fam.rng, not player_is_mother)
	fam.members[mother.id] = mother
	fam.members[father.id] = father
	fam.player_id = mother.id if player_is_mother else father.id
	mother.relationships.set_link(father.id, "spouse", 70.0)
	father.relationships.set_link(mother.id, "spouse", 70.0)
	fam._log({"type": "family_created", "day": start_day, "text": "The %s family begins: %s and %s" % [fam.family_name, mother.display_name, father.display_name]})
	return fam


func _new_id() -> String:
	var new_id: String = "c%03d" % next_id
	next_id += 1
	return new_id


func _log(e: Dictionary) -> void:
	event_log.append(e)
	while event_log.size() > MAX_EVENT_LOG:
		event_log.pop_front()


func _emit(out_events: Array, e: Dictionary) -> void:
	out_events.append(e)
	_log(e)


## Lookups -------------------------------------------------------------------------------------------------

func get_member(person_id: String) -> CharacterProfile:
	if not members.has(person_id):
		return null
	var p: CharacterProfile = members[person_id]
	return p


func player() -> CharacterProfile:
	return get_member(player_id)


func get_mother() -> CharacterProfile:
	return _first_with_role("mother")


func get_father() -> CharacterProfile:
	return _first_with_role("father")


## The player's husband / wife (an NPC).
func get_spouse_of_player() -> CharacterProfile:
	var me: CharacterProfile = player()
	if me == null:
		return null
	var spouses: Array[String] = me.relationships.ids_of_kind("spouse")
	if spouses.is_empty():
		return null
	return get_member(spouses[0])


func _first_with_role(role: String) -> CharacterProfile:
	var ids: Array = members.keys()
	ids.sort()
	for k in ids:
		var p: CharacterProfile = members[k]
		if p.role == role:
			return p
	return null


## All children, at home or moved out, oldest first.
func children() -> Array[CharacterProfile]:
	var out: Array[CharacterProfile] = []
	var ids: Array = members.keys()
	ids.sort()
	for k in ids:
		var p: CharacterProfile = members[k]
		if p.role == "child":
			out.append(p)
	return out


## Births ------------------------------------------------------------------------------------------------

## A new baby is born into the family now. Its appearance and personality are generated here and never change.
func add_baby() -> CharacterProfile:
	var mother: CharacterProfile = get_mother()
	var father: CharacterProfile = get_father()
	if mother == null or father == null:
		last_error = "a baby needs both parents"
		return null
	var baby: CharacterProfile = CharacterFactory.make_baby(_new_id(), mother, father, current_day, rng)
	members[baby.id] = baby
	mother.relationships.set_link(baby.id, "child", 85.0)
	father.relationships.set_link(baby.id, "child", 85.0)
	baby.relationships.set_link(mother.id, "mother", 80.0)
	baby.relationships.set_link(father.id, "father", 80.0)
	for sibling in children():
		if sibling.id != baby.id:
			sibling.relationships.set_link(baby.id, "sibling", 50.0)
			baby.relationships.set_link(sibling.id, "sibling", 50.0)
	_log({"type": "birth", "day": current_day, "id": baby.id, "name": baby.display_name,
			"text": "%s was born (%s)" % [baby.display_name, baby.appearance.describe()]})
	return baby


## Time --------------------------------------------------------------------------------------------------

## Needs and mood of everyone who lives at home move on by these game minutes.
func advance_minutes(minutes: int) -> void:
	if minutes <= 0:
		return
	for k in members:
		var p: CharacterProfile = members[k]
		if p.lives_at_home:
			p.advance_minutes(float(minutes))


static func day_index_from_calendar(data: Dictionary) -> int:
	return (FamilyUtil.to_int(data.get("year", 1), 1) - 1) * 12 * 30 \
			+ (FamilyUtil.to_int(data.get("month", 1), 1) - 1) * 30 \
			+ FamilyUtil.to_int(data.get("day", 1), 1) - 1


## Moves the family forward to the date in GameClock.get_calendar_data(). Returns the events that happened.
func sync_from_calendar(data: Dictionary) -> Array:
	return advance_to_day(day_index_from_calendar(data))


## Moves day by day to day_index (never backwards). Returns events: stage changes, birthdays, moving out, ...
func advance_to_day(day_index: int) -> Array:
	var out_events: Array = []
	var guard: int = 0
	while current_day < day_index and guard < 20000:
		current_day += 1
		_daily_update(current_day, out_events)
		guard += 1
	return out_events


func _daily_update(day: int, out_events: Array) -> void:
	var ids: Array = members.keys()
	ids.sort()
	for k in ids:
		var p: CharacterProfile = members[k]
		var years: float = p.age_years(day, days_per_year)
		if p.role == "child" and p.lives_at_home:
			var new_stage: int = LifeStage.child_stage_for_age(years)
			if new_stage != p.stage:
				var old_stage: int = p.stage
				p.stage = new_stage
				p.mood.add_event("growing_up", 8.0, 1440.0)
				_emit(out_events, {"type": "stage_changed", "day": day, "id": p.id, "name": p.display_name,
						"from": old_stage, "to": new_stage,
						"text": "%s is now a %s" % [p.display_name, LifeStage.stage_name(new_stage)]})
			var lived: int = p.age_days(day)
			if lived > 0 and lived % days_per_year == 0:
				_emit(out_events, {"type": "birthday", "day": day, "id": p.id, "name": p.display_name,
						"age": lived / days_per_year,
						"text": "%s turns %d" % [p.display_name, lived / days_per_year]})
			if years >= LifeStage.MOVE_OUT_AGE:
				_move_out(p, day, out_events)
				continue
		if p.lives_at_home:
			p.wants.refresh(rng, p.stage, p.personality, p.needs, day)
		elif p.role == "child":
			var away: int = day - p.moved_out_day
			if away > 0 and away % CHECK_IN_DAYS == 0:
				_check_in(p, day)


## Moving out ---------------------------------------------------------------------------------------------

## Sends a child out of the house now (this also happens by itself at LifeStage.MOVE_OUT_AGE).
func move_out(person_id: String) -> bool:
	var p: CharacterProfile = get_member(person_id)
	if p == null or p.role != "child" or not p.lives_at_home:
		return false
	var ignored: Array = []
	_move_out(p, current_day, ignored)
	return true


func _move_out(p: CharacterProfile, day: int, out_events: Array) -> void:
	p.lives_at_home = false
	p.moved_out_day = day
	p.sleeping = false
	p.wants.active.clear()
	_emit(out_events, {"type": "moved_out", "day": day, "id": p.id, "name": p.display_name,
			"text": "%s moved out to live on their own" % p.display_name})
	for parent_id in [p.mother_id, p.father_id]:
		var pid: String = str(parent_id)
		if pid != "" and members.has(pid):
			messages.send(p.id, pid, day, "I moved into my own place today. Thank you for everything, I'll write often!")


func _check_in(p: CharacterProfile, day: int) -> void:
	for parent_id in [p.mother_id, p.father_id]:
		var pid: String = str(parent_id)
		if pid == "" or not members.has(pid):
			continue
		var parent: CharacterProfile = members[pid]
		if p.personality.get_value("kindness") >= 0.5:
			messages.send(p.id, pid, day, "Hi %s, I'm doing well. I miss the family dinners! Love you." % parent.display_name)
		else:
			messages.send(p.id, pid, day, "Hi %s, just checking in. All good here." % parent.display_name)


## What the tablet may show --------------------------------------------------------------------------------

## One entry per person who LIVES AT HOME (moved-out adults are deliberately not included).
func dashboard_entries() -> Array:
	var out: Array = []
	var ids: Array = members.keys()
	ids.sort()
	for k in ids:
		var p: CharacterProfile = members[k]
		if not p.lives_at_home:
			continue
		var e: Dictionary = p.summary(current_day, days_per_year)
		var shown_needs: Dictionary = {}
		for n in NeedsState.NEED_IDS:
			shown_needs[n] = int(round(p.needs.get_value(n)))
		e["needs"] = shown_needs
		e["lowest_need"] = p.needs.lowest()
		e["mood"] = p.mood.label()
		e["mood_value"] = p.mood.value
		e["wants"] = p.wants.labels()
		out.append(e)
	return out


## Moved-out people: name, parents and when they left. No needs, mood or wants on purpose.
func moved_out_records() -> Array:
	var out: Array = []
	var ids: Array = members.keys()
	ids.sort()
	for k in ids:
		var p: CharacterProfile = members[k]
		if p.lives_at_home:
			continue
		out.append({
			"id": p.id, "name": p.display_name, "gender": p.gender,
			"moved_out_day": p.moved_out_day, "mother_id": p.mother_id, "father_id": p.father_id,
			"age_years": int(floor(p.age_years(current_day, days_per_year))),
			"can_message": true,
		})
	return out


## The family record of anyone (at home or moved out): who their parents, siblings, partner and children are.
func family_record(person_id: String) -> Dictionary:
	var p: CharacterProfile = get_member(person_id)
	if p == null:
		return {}
	var record: Dictionary = p.summary(current_day, days_per_year)
	record["lives_at_home"] = p.lives_at_home
	record["moved_out_day"] = p.moved_out_day
	record["mother_id"] = p.mother_id
	record["father_id"] = p.father_id
	record["spouse_ids"] = p.relationships.ids_of_kind("spouse")
	record["sibling_ids"] = p.relationships.ids_of_kind("sibling")
	record["child_ids"] = p.relationships.ids_of_kind("child")
	return record


## Messages ----------------------------------------------------------------------------------------------

func can_message(from_id: String, to_id: String) -> bool:
	if from_id == to_id:
		return false
	var a: CharacterProfile = get_member(from_id)
	var b: CharacterProfile = get_member(to_id)
	if a == null or b == null:
		return false
	return a.relationships.has_link(to_id) or b.relationships.has_link(from_id)


## Works for people who moved out too. When the PLAYER writes to an NPC family member, that person answers.
## Returns {"ok": bool, "error": String, "message": Dictionary, "reply": Dictionary (optional)}.
func send_message(from_id: String, to_id: String, text: String) -> Dictionary:
	var clean: String = text.strip_edges()
	if clean == "":
		return {"ok": false, "error": "empty message"}
	if not can_message(from_id, to_id):
		return {"ok": false, "error": "these two people are not related"}
	var result: Dictionary = {"ok": true, "message": messages.send(from_id, to_id, current_day, clean)}
	var sender: CharacterProfile = get_member(from_id)
	var receiver: CharacterProfile = get_member(to_id)
	if sender != null and receiver != null and sender.is_player and not receiver.is_player:
		result["reply"] = messages.send(to_id, from_id, current_day, _reply_text(receiver, sender))
	return result


func _reply_text(receiver: CharacterProfile, sender: CharacterProfile) -> String:
	var pool: Array[String] = WARM_REPLIES if receiver.personality.get_value("kindness") >= 0.5 else COOL_REPLIES
	var index: int = absi(hash(receiver.id + str(messages.next_id))) % pool.size()
	return pool[index] % sender.display_name


## Save / load data ----------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var saved_members: Dictionary = {}
	for k in members:
		var p: CharacterProfile = members[k]
		saved_members[str(k)] = p.to_dict()
	return {
		"format_version": FORMAT_VERSION,
		"family_name": family_name,
		"player_id": player_id,
		"days_per_year": days_per_year,
		"current_day": current_day,
		"next_id": next_id,
		"seed": seed_text,
		"rng_seed": str(rng.seed),
		"rng_state": str(rng.state),
		"members": saved_members,
		"messages": messages.to_dict(),
		"event_log": event_log.duplicate(true),
	}


## Returns null (and sets FamilyState.last_error) when the data is not a usable family.
static func from_dict(d: Dictionary) -> FamilyState:
	last_error = ""
	var version: int = FamilyUtil.to_int(d.get("format_version", 0))
	if version < 1 or version > FORMAT_VERSION:
		last_error = "unsupported save version %d" % version
		return null
	var raw_members: Dictionary = FamilyUtil.to_dict(d.get("members", {}))
	if raw_members.is_empty():
		last_error = "the save contains no family members"
		return null
	var fam := FamilyState.new()
	fam.family_name = FamilyUtil.to_text(d.get("family_name", "Family"), "Family")
	fam.days_per_year = maxi(1, FamilyUtil.to_int(d.get("days_per_year", DEFAULT_DAYS_PER_YEAR), DEFAULT_DAYS_PER_YEAR))
	fam.current_day = FamilyUtil.to_int(d.get("current_day", 0))
	fam.next_id = maxi(1, FamilyUtil.to_int(d.get("next_id", 1), 1))
	fam.seed_text = FamilyUtil.to_text(d.get("seed", "0"), "0")
	for k in raw_members:
		var p: CharacterProfile = CharacterProfile.from_dict(FamilyUtil.to_dict(raw_members[k]))
		if p.id == "":
			p.id = str(k)
		fam.members[p.id] = p
	fam.player_id = FamilyUtil.to_text(d.get("player_id", ""))
	if not fam.members.has(fam.player_id):
		last_error = "the save has no valid player character"
		return null
	fam.rng.seed = FamilyUtil.to_int(d.get("rng_seed", "0"))
	fam.rng.state = FamilyUtil.to_int(d.get("rng_state", "0"))
	fam.messages = FamilyMessages.from_dict(FamilyUtil.to_dict(d.get("messages", {})))
	var raw_log: Variant = d.get("event_log", [])
	if raw_log is Array:
		var entries: Array = raw_log
		for item in entries:
			if item is Dictionary:
				fam.event_log.append(_normalize_event(item))
	return fam


static func _normalize_event(e: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in e:
		var key: String = str(k)
		if INT_EVENT_KEYS.has(key):
			out[key] = FamilyUtil.to_int(e[k])
		else:
			out[key] = FamilyUtil.to_text(e[k])
	return out
