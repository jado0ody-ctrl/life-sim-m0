class_name LifeStage
extends RefCounted
## Life stages of a family member. Children pass BABY -> TODDLER -> CHILD -> TEENAGER -> YOUNG_ADULT.
## ADULT is used for the parents. Ages are in years; FamilyState converts game days to years.

const BABY := 0
const TODDLER := 1
const CHILD := 2
const TEENAGER := 3
const YOUNG_ADULT := 4
const ADULT := 5

const TODDLER_AGE := 2.0
const CHILD_AGE := 5.0
const TEEN_AGE := 13.0
const YOUNG_ADULT_AGE := 18.0
const MOVE_OUT_AGE := 21.0

const CHILD_STAGES: Array[int] = [0, 1, 2, 3, 4]

# anchor tables used to blend height and head size smoothly with age
const AGE_ANCHORS: Array[float] = [0.0, 1.0, 2.0, 4.0, 7.0, 12.0, 15.0, 18.0]
const HEIGHT_ANCHORS: Array[float] = [0.50, 0.75, 0.85, 1.02, 1.22, 1.50, 1.68, 1.72]
const HEAD_ANCHORS: Array[float] = [2.0, 1.9, 1.75, 1.6, 1.45, 1.25, 1.1, 1.0]


## Stage of a child of the family for a given age in years (parents use ADULT directly).
static func child_stage_for_age(age_years: float) -> int:
	if age_years < TODDLER_AGE:
		return BABY
	if age_years < CHILD_AGE:
		return TODDLER
	if age_years < TEEN_AGE:
		return CHILD
	if age_years < YOUNG_ADULT_AGE:
		return TEENAGER
	return YOUNG_ADULT


static func stage_name(stage: int) -> String:
	match stage:
		BABY:
			return "Baby"
		TODDLER:
			return "Toddler"
		CHILD:
			return "Child"
		TEENAGER:
			return "Teenager"
		YOUNG_ADULT:
			return "Young Adult"
		ADULT:
			return "Adult"
		_:
			return "Unknown"


## The stage after this one (a young adult or adult has no further stage).
static func next_stage(stage: int) -> int:
	if stage >= YOUNG_ADULT:
		return stage
	return stage + 1


## Youngest age (in years) at which a child is in the given stage.
static func min_age_of(stage: int) -> float:
	match stage:
		TODDLER:
			return TODDLER_AGE
		CHILD:
			return CHILD_AGE
		TEENAGER:
			return TEEN_AGE
		YOUNG_ADULT:
			return YOUNG_ADULT_AGE
		_:
			return 0.0


static func abilities(stage: int) -> Dictionary:
	return {
		"walks": stage >= TODDLER,
		"talks": stage >= TODDLER,
		"needs_carer": stage == BABY or stage == TODDLER,
		"goes_to_school": stage == CHILD or stage == TEENAGER,
		"can_work": stage >= YOUNG_ADULT,
	}


static func lerp_table(xs: Array[float], ys: Array[float], x: float) -> float:
	if x <= xs[0]:
		return ys[0]
	for i in range(1, xs.size()):
		if x <= xs[i]:
			var t: float = (x - xs[i - 1]) / (xs[i] - xs[i - 1])
			return lerpf(ys[i - 1], ys[i], t)
	return ys[ys.size() - 1]


## Body proportions for rendering later: height in metres and a head-size multiplier (bigger head = cuter, younger).
## The appearance (skin, eyes, hair, features) is NOT part of this: it never changes with age.
static func proportions(age_years: float, gender: String) -> Dictionary:
	var height: float = lerp_table(AGE_ANCHORS, HEIGHT_ANCHORS, age_years)
	if gender == "female" and age_years >= 12.0:
		height *= 0.97
	if age_years >= YOUNG_ADULT_AGE:
		height = 1.78 if gender == "male" else 1.66
	return {
		"height_m": height,
		"head_scale": lerp_table(AGE_ANCHORS, HEAD_ANCHORS, age_years),
	}
