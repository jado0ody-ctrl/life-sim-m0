class_name CharacterFactory
extends RefCounted
## Creates parents and babies. Everything random goes through the RandomNumberGenerator that is passed in, so a family
## created from the same seed is always the same family.

const FEMALE_NAMES: Array[String] = ["Mariam", "Nour", "Salma", "Laila", "Hana", "Jana", "Farida", "Aya", "Habiba", "Yasmin", "Malak", "Reem"]
const MALE_NAMES: Array[String] = ["Omar", "Youssef", "Ahmed", "Karim", "Mostafa", "Hassan", "Ali", "Adam", "Khaled", "Tarek", "Ziad", "Amr"]
const FAMILY_NAMES: Array[String] = ["El-Sayed", "Mansour", "Farouk", "Nasser", "Abdelrahman", "Salem", "Zaki", "Hegazy", "Fahmy", "Soliman"]


static func random_name(rng: RandomNumberGenerator, gender: String) -> String:
	var pool: Array[String] = FEMALE_NAMES if gender == "female" else MALE_NAMES
	return str(FamilyUtil.pick(rng, pool))


static func random_family_name(rng: RandomNumberGenerator) -> String:
	return str(FamilyUtil.pick(rng, FAMILY_NAMES))


## A mother or father. age_years is the age at game start; birth_day goes negative accordingly.
static func make_adult(new_id: String, role: String, display_name: String, age_years: float, day_index: int,
		days_per_year: int, rng: RandomNumberGenerator, is_player: bool) -> CharacterProfile:
	var p := CharacterProfile.new()
	p.id = new_id
	p.display_name = display_name
	p.role = role
	p.gender = "female" if role == "mother" else "male"
	p.birth_day = day_index - int(age_years * float(days_per_year))
	p.stage = LifeStage.ADULT
	p.is_player = is_player
	p.appearance = CharacterAppearance.generate(rng, p.gender)
	p.personality = PersonalityTraits.generate(rng)
	_randomise_needs(p, rng, 60.0, 90.0)
	p.mood.update(p.needs, p.personality)
	p.wants.refresh(rng, p.stage, p.personality, p.needs, day_index)
	return p


## A newborn. Look and personality are drawn now from the parents; they never change afterwards.
static func make_baby(new_id: String, mother: CharacterProfile, father: CharacterProfile, day_index: int,
		rng: RandomNumberGenerator) -> CharacterProfile:
	var p := CharacterProfile.new()
	p.id = new_id
	p.role = "child"
	p.gender = "female" if rng.randf() < 0.5 else "male"
	p.display_name = random_name(rng, p.gender)
	p.birth_day = day_index
	p.stage = LifeStage.BABY
	p.mother_id = mother.id
	p.father_id = father.id
	p.appearance = CharacterAppearance.generate(rng, p.gender, mother.appearance, father.appearance)
	p.personality = PersonalityTraits.generate(rng, mother.personality, father.personality)
	_randomise_needs(p, rng, 75.0, 100.0)
	p.mood.update(p.needs, p.personality)
	p.wants.refresh(rng, p.stage, p.personality, p.needs, day_index)
	return p


static func _randomise_needs(p: CharacterProfile, rng: RandomNumberGenerator, low: float, high: float) -> void:
	for n in NeedsState.NEED_IDS:
		p.needs.set_value(n, rng.randf_range(low, high))
