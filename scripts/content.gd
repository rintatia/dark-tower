class_name DarkContent
extends RefCounted
## Procedural content: building tiers unlocked by Tower Level, and the
## level/XP curve. Every generated building gets its own name, stats and look.

const MAX_TIER := 5
const TIER_PREFIX := ["", "Grand", "Cursed", "Ancient", "Infernal"]
const TIER_ROMAN := ["I", "II", "III", "IV", "V"]
const TIER_TINT := ["#000000", "#3a1f4a", "#4a1018", "#10303a", "#2a2410"]
const TIER_EXTRA_PROPS := [
	[],
	[["skull", 0.05, 1.0]],
	[["chains", 0.95, 0.22]],
	[["crystal", 0.05, 0.62]],
	[["candle", 0.95, 1.0]],
]
const TIER_LEVEL_STEP := 6

## Tower Level at which each hand-made building opens.
const BASE_UNLOCK := {
	"cultist_cell": 1, "apothecary": 1, "tavern": 1, "shadow_garden": 1, "mana_well": 1, "blood_cistern": 1,
	"witch_loft": 2, "raven_post": 2,
	"chapel_ash": 3, "cursed_smithy": 3, "gargoyle_roost": 3,
	"vampire_crypt": 4, "bone_market": 4,
	"blood_bath": 5, "warding_circle": 5, "hall_relics": 5,
	"grimoire_shop": 6, "necro_study": 6, "soul_forge": 6, "ossuary_pump": 6, "catacomb_gate": 6,
	"fighting_pit": 7, "alchemy_lab": 7,
	"bard_hall": 8, "wraith_hall": 8,
	"soul_bank": 9,
	"lich_penthouse": 10,
	"throne_bones": 12,
	"sky_crypt_pool": 18,
	"blood_moon_altar": 25,
}

static func xp_needed(level: int) -> float:
	return roundf(120.0 * pow(1.32, float(level - 1)))

static func generate_tiers(base: Array) -> Array:
	var out: Array = []
	for entry in base:
		var d: Dictionary = entry
		var cat := String(d["cat"])
		if cat == "landmark":
			continue
		var base_unlock := int(BASE_UNLOCK.get(String(d["id"]), 1))
		for tier in range(2, MAX_TIER + 1):
			out.append(make_tier(d, tier, base_unlock))
	return out

static func make_tier(d: Dictionary, tier: int, base_unlock: int) -> Dictionary:
	var k := float(tier - 1)
	var n: Dictionary = d.duplicate(true)
	n["id"] = "%s_t%d" % [String(d["id"]), tier]
	n["base"] = String(d["id"])
	n["tier"] = tier
	n["name"] = "%s %s" % [TIER_PREFIX[tier - 1], String(d["name"])]
	n["unlock"] = base_unlock + TIER_LEVEL_STEP * (tier - 1) + (String(d["id"]).length() % 3)
	n["cost"] = roundf(float(d["cost"]) * pow(5.5, k))
	n["time"] = roundf(float(d["time"]) * (1.0 + 0.6 * k))
	for f in ["income", "rent"]:
		if d.has(f):
			n[f] = snappedf(float(d[f]) * pow(3.2, k), 0.1)
	if d.has("residents"):
		n["residents"] = int(d["residents"]) + tier - 1
	for f in ["mana_prod", "blood_prod"]:
		if d.has(f):
			n[f] = roundf(float(d[f]) * pow(3.0, k))
	for f in ["mana", "blood"]:
		if d.has(f) and float(d[f]) > 0.0:
			n[f] = roundf(float(d[f]) * (1.0 + 0.7 * k))
	if d.has("happy"):
		n["happy"] = int(d["happy"]) + 5 * (tier - 1)
	if d.has("ward"):
		n["ward"] = float(d["ward"]) + 0.05 * k
	var wall := Color(String(d["wall"])).lerp(Color(TIER_TINT[tier - 1]), 0.35)
	var accent := Color(String(d["accent"]))
	accent.h = fmod(accent.h + 0.07 * k, 1.0)
	accent = accent.lightened(0.05 * k)
	n["wall"] = "#" + wall.to_html(false)
	n["accent"] = "#" + accent.to_html(false)
	var props: Array = (d["props"] as Array).duplicate(true)
	for t in range(1, tier):
		for extra in TIER_EXTRA_PROPS[t]:
			props.append(extra)
	n["props"] = props
	n["desc"] = "Tier %s %s: bigger, darker and far more profitable." % [TIER_ROMAN[tier - 1], String(d["name"])]
	return n
