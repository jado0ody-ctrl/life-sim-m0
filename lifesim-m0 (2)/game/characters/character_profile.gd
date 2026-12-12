class_name CharacterProfile
extends RefCounted
## Everything that makes one person: identity, look, personality, needs, mood, wants and relationships.
## A profile is plain data (no scene nodes), so it can be saved as JSON and later drawn by any character model.

var id: String = ""
var display_name: String = ""
var gender: String = "female"  # "female" or "male"
var role: String = "child"  # "mother", "father" or "child"
var birth_day: int = 0  # absolute game-day index; negative for parents who were born before the game started
var stage: int = LifeStage.ADULT
var appearance: CharacterAppearance = CharacterAppearance.new()
var personality: PersonalityTraits = PersonalityTraits.new()
var needs: NeedsState = NeedsState.new()
var mood: MoodState = MoodState.new()
var wants: WantsState = WantsState.new()
var relationships: RelationshipBook = RelationshipBook.new()
var mother_id: String = ""
var father_id: String = ""
var is_player: bool = false
var lives_at_home: bool = true
var moved_out_day: int = -1
var sleeping: bool = false


func age_days(day_index: int) -> int:
	return maxi(0, day_index - birth_day)


func age_years(day_index: int, days_per_year: int) -> float:
	return float(age_days(day_index)) / float(maxi(1, days_per_year))


func is_adult_role() -> bool:
	return role == "mother" or role == "father"


## Advances needs and mood by game minutes (call with the minutes of the game clock that just passed).
func advance_minutes(minutes: float) -> void:
	if minutes <= 0.0:
		return
	needs.tick(minutes, stage, personality, sleeping)
	mood.tick(minutes)
	mood.update(needs, personality)


## Small readable record: used by the family dashboard (at home) and by the family record (moved out).
func summary(day_index: int, days_per_year: int) -> Dictionary:
	return {
		"id": id,
		"name": display_name,
		"gender": gender,
		"role": role,
		"stage": stage,
		"stage_name": LifeStage.stage_name(stage),
		"age_years": int(floor(age_years(day_index, days_per_year))),
		"is_player": is_player,
		"traits": personality.labels(),
		"look": appearance.describe(),
	}


func to_dict() -> Dictionary:
	return {
		"id": id,
		"name": display_name,
		"gender": gender,
		"role": role,
		"birth_day": birth_day,
		"stage": stage,
		"appearance": appearance.to_dict(),
		"personality": personality.to_dict(),
		"needs": needs.to_dict(),
		"mood": mood.to_dict(),
		"wants": wants.to_dict(),
		"relationships": relationships.to_dict(),
		"mother_id": mother_id,
		"father_id": father_id,
		"is_player": is_player,
		"lives_at_home": lives_at_home,
		"moved_out_day": moved_out_day,
		"sleeping": sleeping,
	}


static func from_dict(d: Dictionary) -> CharacterProfile:
	var p := CharacterProfile.new()
	p.id = FamilyUtil.to_text(d.get("id", ""))
	p.display_name = FamilyUtil.to_text(d.get("name", ""))
	p.gender = FamilyUtil.to_text(d.get("gender", "female"), "female")
	p.role = FamilyUtil.to_text(d.get("role", "child"), "child")
	p.birth_day = FamilyUtil.to_int(d.get("birth_day", 0))
	p.stage = clampi(FamilyUtil.to_int(d.get("stage", LifeStage.ADULT)), LifeStage.BABY, LifeStage.ADULT)
	p.appearance = CharacterAppearance.from_dict(FamilyUtil.to_dict(d.get("appearance", {})))
	p.personality = PersonalityTraits.from_dict(FamilyUtil.to_dict(d.get("personality", {})))
	p.needs = NeedsState.from_dict(FamilyUtil.to_dict(d.get("needs", {})))
	p.mood = MoodState.from_dict(FamilyUtil.to_dict(d.get("mood", {})))
	p.wants = WantsState.from_dict(FamilyUtil.to_dict(d.get("wants", {})))
	p.relationships = RelationshipBook.from_dict(FamilyUtil.to_dict(d.get("relationships", {})))
	p.mother_id = FamilyUtil.to_text(d.get("mother_id", ""))
	p.father_id = FamilyUtil.to_text(d.get("father_id", ""))
	p.is_player = bool(d.get("is_player", false))
	p.lives_at_home = bool(d.get("lives_at_home", true))
	p.moved_out_day = FamilyUtil.to_int(d.get("moved_out_day", -1), -1)
	p.sleeping = bool(d.get("sleeping", false))
	return p
