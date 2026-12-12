class_name CharacterAppearance
extends RefCounted
## The look of a person: skin tone, eye colour, hair colour / texture / style and distinguishing features.
## It is generated ONCE (at birth for children) and stored in full, so it is identical in every life stage.
## Life stages only change body proportions (see LifeStage.proportions), never these values.

const SKIN_TONES := [
	{"id": "porcelain", "color": Color(0.96, 0.84, 0.74), "weight": 0.4},
	{"id": "fair", "color": Color(0.93, 0.78, 0.64), "weight": 1.0},
	{"id": "wheat", "color": Color(0.87, 0.70, 0.52), "weight": 2.2},
	{"id": "olive", "color": Color(0.80, 0.62, 0.44), "weight": 2.6},
	{"id": "tan", "color": Color(0.72, 0.52, 0.36), "weight": 2.2},
	{"id": "caramel", "color": Color(0.62, 0.43, 0.29), "weight": 1.4},
	{"id": "brown", "color": Color(0.50, 0.34, 0.23), "weight": 0.8},
	{"id": "deep", "color": Color(0.36, 0.24, 0.17), "weight": 0.4},
]

const EYE_COLORS := [
	{"id": "dark_brown", "color": Color(0.18, 0.10, 0.06), "weight": 4.0},
	{"id": "brown", "color": Color(0.36, 0.22, 0.10), "weight": 3.0},
	{"id": "hazel", "color": Color(0.52, 0.40, 0.18), "weight": 1.2},
	{"id": "green", "color": Color(0.30, 0.50, 0.30), "weight": 0.5},
	{"id": "blue_grey", "color": Color(0.45, 0.58, 0.70), "weight": 0.4},
	{"id": "amber", "color": Color(0.65, 0.42, 0.12), "weight": 0.8},
]

const HAIR_COLORS := [
	{"id": "black", "color": Color(0.06, 0.05, 0.05), "weight": 5.0},
	{"id": "dark_brown", "color": Color(0.16, 0.10, 0.07), "weight": 3.0},
	{"id": "brown", "color": Color(0.30, 0.19, 0.11), "weight": 1.6},
	{"id": "chestnut", "color": Color(0.42, 0.24, 0.12), "weight": 0.8},
	{"id": "auburn", "color": Color(0.50, 0.20, 0.10), "weight": 0.35},
	{"id": "dark_blonde", "color": Color(0.55, 0.42, 0.22), "weight": 0.25},
	{"id": "blonde", "color": Color(0.78, 0.64, 0.36), "weight": 0.15},
]

const HAIR_TEXTURES: Array[String] = ["straight", "wavy", "curly", "coily"]
const HAIR_TEXTURE_WEIGHTS: Array[float] = [2.0, 3.0, 2.5, 0.8]

const HAIR_STYLES_FEMALE: Array[String] = ["long_loose", "ponytail", "braid", "bob", "bun", "pigtails", "short_pixie"]
const HAIR_STYLES_MALE: Array[String] = ["short_crop", "side_part", "messy", "buzz", "curly_top", "medium_swept"]

# distinguishing features and the earliest life stage at which they can be seen (0 = from birth)
const FEATURE_MIN_STAGE := {
	"freckles": 1,
	"dimples": 0,
	"beauty_mark": 0,
	"long_lashes": 0,
	"round_cheeks": 0,
	"thick_eyebrows": 1,
	"gap_toothed_smile": 1,
	"cowlick": 0,
	"button_nose": 0,
	"big_ears": 0,
}
const FEATURE_IDS: Array[String] = [
	"freckles", "dimples", "beauty_mark", "long_lashes", "round_cheeks",
	"thick_eyebrows", "gap_toothed_smile", "cowlick", "button_nose", "big_ears",
]

var skin_tone: int = 3
var skin_color: Color = Color(0.80, 0.62, 0.44)
var eye_color: int = 0
var hair_color: int = 0
var hair_texture: String = "straight"
var hair_style: String = "short_crop"
var features: Array[String] = []
var appearance_seed: String = "0"


## Builds a new appearance. With both parents the child inherits a mix (skin tone between theirs, eye / hair colour
## from one of them most of the time, some of their features); otherwise everything is random but weighted so the
## tones fit an Egyptian neighbourhood. The result is complete: nothing is left to be decided later.
static func generate(rng: RandomNumberGenerator, gender: String,
		mother: CharacterAppearance = null, father: CharacterAppearance = null) -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.appearance_seed = str(rng.randi())
	var has_parents: bool = mother != null and father != null

	# skin tone
	if has_parents:
		var blend: float = lerpf(float(mother.skin_tone), float(father.skin_tone), rng.randf_range(0.25, 0.75))
		a.skin_tone = clampi(int(round(blend)) + rng.randi_range(-1, 1), 0, SKIN_TONES.size() - 1)
	else:
		a.skin_tone = _weighted_index(rng, SKIN_TONES)
	a.skin_color = _palette_color(SKIN_TONES, a.skin_tone)

	# eye and hair colour: from mother, from father, or a fresh random one
	if has_parents:
		a.eye_color = _inherit_index(rng, mother.eye_color, father.eye_color, EYE_COLORS)
		a.hair_color = _inherit_index(rng, mother.hair_color, father.hair_color, HAIR_COLORS)
		a.hair_texture = _inherit_texture(rng, mother.hair_texture, father.hair_texture)
	else:
		a.eye_color = _weighted_index(rng, EYE_COLORS)
		a.hair_color = _weighted_index(rng, HAIR_COLORS)
		a.hair_texture = str(FamilyUtil.pick_weighted(rng, HAIR_TEXTURES, HAIR_TEXTURE_WEIGHTS))

	var styles: Array[String] = HAIR_STYLES_FEMALE if gender == "female" else HAIR_STYLES_MALE
	a.hair_style = str(FamilyUtil.pick(rng, styles))

	# distinguishing features: a few inherited ones plus random ones, 1 to 3 in total
	var picked: Array[String] = []
	if has_parents:
		for parent_features in [mother.features, father.features]:
			for f in parent_features:
				if rng.randf() < 0.35 and not picked.has(f):
					picked.append(f)
	var target: int = rng.randi_range(1, 3)
	var guard := 0
	while picked.size() < target and guard < 40:
		var candidate: String = str(FamilyUtil.pick(rng, FEATURE_IDS))
		if not picked.has(candidate):
			picked.append(candidate)
		guard += 1
	while picked.size() > 3:
		picked.pop_back()
	a.features = picked
	return a


static func _weighted_index(rng: RandomNumberGenerator, palette: Array) -> int:
	var idx: Array = []
	var weights: Array = []
	for i in range(palette.size()):
		idx.append(i)
		weights.append(float(palette[i]["weight"]))
	return int(FamilyUtil.pick_weighted(rng, idx, weights))


static func _inherit_index(rng: RandomNumberGenerator, from_mother: int, from_father: int, palette: Array) -> int:
	var roll: float = rng.randf()
	if roll < 0.45:
		return from_mother
	if roll < 0.90:
		return from_father
	return _weighted_index(rng, palette)


static func _inherit_texture(rng: RandomNumberGenerator, from_mother: String, from_father: String) -> String:
	var roll: float = rng.randf()
	if roll < 0.40:
		return from_mother
	if roll < 0.80:
		return from_father
	return str(FamilyUtil.pick_weighted(rng, HAIR_TEXTURES, HAIR_TEXTURE_WEIGHTS))


static func _palette_color(palette: Array, index: int) -> Color:
	var i: int = clampi(index, 0, palette.size() - 1)
	var c: Color = palette[i]["color"]
	return c


func eye_color_value() -> Color:
	return _palette_color(EYE_COLORS, eye_color)


func hair_color_value() -> Color:
	return _palette_color(HAIR_COLORS, hair_color)


func skin_id() -> String:
	return str(SKIN_TONES[clampi(skin_tone, 0, SKIN_TONES.size() - 1)]["id"])


func eye_id() -> String:
	return str(EYE_COLORS[clampi(eye_color, 0, EYE_COLORS.size() - 1)]["id"])


func hair_id() -> String:
	return str(HAIR_COLORS[clampi(hair_color, 0, HAIR_COLORS.size() - 1)]["id"])


## Features that can be seen in a given life stage (the record itself always keeps all of them).
func visible_features(stage: int) -> Array[String]:
	var out: Array[String] = []
	for f in features:
		if stage >= int(FEATURE_MIN_STAGE.get(f, 0)):
			out.append(f)
	return out


## Stable text identity of the look. Equal strings mean an identical appearance (used by tests and the tablet).
func fingerprint() -> String:
	return "%s|%s|%s|%s|%s|%s|%s" % [skin_id(), eye_id(), hair_id(), hair_texture, hair_style, ",".join(features), FamilyUtil.color_to_hex(skin_color)]


func describe() -> String:
	return "%s skin, %s eyes, %s %s hair (%s)" % [skin_id(), eye_id(), hair_id(), hair_texture, hair_style]


func to_dict() -> Dictionary:
	return {
		"skin_tone": skin_tone,
		"skin_color": FamilyUtil.color_to_hex(skin_color),
		"eye_color": eye_color,
		"hair_color": hair_color,
		"hair_texture": hair_texture,
		"hair_style": hair_style,
		"features": features.duplicate(),
		"seed": appearance_seed,
	}


static func from_dict(d: Dictionary) -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.skin_tone = clampi(FamilyUtil.to_int(d.get("skin_tone", 3)), 0, SKIN_TONES.size() - 1)
	a.skin_color = FamilyUtil.hex_to_color(FamilyUtil.to_text(d.get("skin_color", "")), _palette_color(SKIN_TONES, a.skin_tone))
	a.eye_color = clampi(FamilyUtil.to_int(d.get("eye_color", 0)), 0, EYE_COLORS.size() - 1)
	a.hair_color = clampi(FamilyUtil.to_int(d.get("hair_color", 0)), 0, HAIR_COLORS.size() - 1)
	a.hair_texture = FamilyUtil.to_text(d.get("hair_texture", "straight"), "straight")
	a.hair_style = FamilyUtil.to_text(d.get("hair_style", "short_crop"), "short_crop")
	a.features = FamilyUtil.to_string_list(d.get("features", []))
	a.appearance_seed = FamilyUtil.to_text(d.get("seed", "0"), "0")
	return a
