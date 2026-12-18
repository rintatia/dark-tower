class_name Alchemy
extends RefCounted
## Combine any two items into something new. The same pair always yields the
## same discovery (seeded by the pair), so players build a codex of recipes.
## Rarity rises when the ingredients are strong and matched.

const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary", "Mythic"]
const RARITY_COLORS := ["#c8c0d0", "#4aa8ff", "#b070ff", "#ffb040", "#ff3a5a"]
const ADJ := ["Dull", "Gleaming", "Haunted", "Sovereign", "Abyssal"]
const MAT_NOUN := ["Salt", "Ichor", "Shard", "Resin", "Bloom", "Cinder", "Marrow"]
const RELIC_NOUN := ["Censer", "Idol", "Sigil", "Reliquary", "Lantern", "Totem", "Phylactery"]
const RELIC_JOIN := ["-bound", "-forged", "-touched", "-woven", "-sworn"]
const BUILD_NOUN := {
	"dwelling": ["Manor", "Sanctum", "Roost", "Hollow", "Vault"],
	"commerce": ["Emporium", "Bazaar", "Exchange", "Atelier", "Den"],
	"leisure": ["Grotto", "Theatre", "Spa", "Gardens", "Hall"],
}
const PROP_POOL := ["candle", "banner", "cauldron", "potion_shelf", "coffin", "candelabra", "bookshelf",
	"skull", "chains", "ghost", "crystal", "barrel", "table", "anvil", "fire", "weapon_rack", "bones",
	"cage", "raven", "vault", "plant", "statue", "altar", "lute", "relic_case", "torch", "gargoyle"]
const POTION_EFFECTS := ["income", "build", "hero_atk", "hero_hp", "luck"]
const RELIC_EFFECTS := ["income_dwelling", "income_commerce", "income_leisure", "mana", "blood", "ward", "hero_atk", "torches"]

static func pair_key(a: String, b: String) -> String:
	return a + "+" + b if a < b else b + "+" + a

static func craft_cost(a: Dictionary, b: Dictionary) -> int:
	var r := int(a["rarity"]) + int(b["rarity"]) + 1
	return 40 * r * r

## Returns a brand-new item definition for the pair.
static func combine(a: Dictionary, b: Dictionary, luck: float) -> Dictionary:
	var key := pair_key(String(a["id"]), String(b["id"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var ra := int(a["rarity"])
	var rb := int(b["rarity"])
	var rarity := maxi(ra, rb)
	var up_chance := (0.5 if ra == rb else 0.18) + luck
	if rng.randf() < up_chance:
		rarity += 1
	# rare second jump for matched high-tier pairs
	if ra == rb and ra >= 2 and rng.randf() < 0.15 + luck * 0.5:
		rarity += 1
	rarity = clampi(rarity, 0, 4)
	var e1 := String(a["essence"])
	var e2 := String(b["essence"])
	if e1 == e2:
		e2 = MAT_NOUN[rng.randi_range(0, MAT_NOUN.size() - 1)]
	var ca := Color(String(a["color"]))
	var cb := Color(String(b["color"]))
	var col := ca.lerp(cb, 0.5)
	col.s = minf(1.0, col.s + 0.15 * float(rarity))
	var kinds := ["material", "potion", "relic"]
	var weights := [0.38, 0.34, 0.28]
	if rarity >= 2:
		kinds.append("blueprint")
		weights.append(0.16 + 0.04 * float(rarity))
	var kind := String(kinds[_pick(rng, weights)])
	var item := {
		"id": "c_%x" % (hash(key) & 0x7fffffff),
		"rarity": rarity,
		"kind": kind,
		"essence": e1 if rng.randf() < 0.5 else e2,
		"color": "#" + col.to_html(false),
		"parents": [String(a["id"]), String(b["id"])],
	}
	var power: float = [1.0, 1.8, 3.0, 5.0, 8.0][rarity]
	match kind:
		"material":
			item["name"] = "%s %s %s" % [ADJ[rarity], e1, MAT_NOUN[rng.randi_range(0, MAT_NOUN.size() - 1)]]
			item["shape"] = "orb"
			item["desc"] = "A new reagent. Combine it again to climb the rarity ladder."
		"potion":
			var eff := String(POTION_EFFECTS[rng.randi_range(0, POTION_EFFECTS.size() - 1)])
			var val := snappedf(0.08 * power * rng.randf_range(0.8, 1.25), 0.01)
			if eff == "luck":
				val = snappedf(0.03 * power, 0.01)
			var dur := roundf(240.0 + 120.0 * float(rarity))
			item["name"] = "%s Elixir of %s and %s" % [ADJ[rarity], e1, e2]
			item["shape"] = "flask"
			item["effect"] = {"stat": eff, "value": val, "duration": dur}
			item["desc"] = _effect_text(eff, val) + " for %d min." % int(dur / 60.0)
		"relic":
			var eff2 := String(RELIC_EFFECTS[rng.randi_range(0, RELIC_EFFECTS.size() - 1)])
			var val2 := snappedf(0.04 * power * rng.randf_range(0.8, 1.25), 0.01)
			match eff2:
				"mana", "blood": val2 = snappedf(0.06 * power, 0.01)
				"ward": val2 = snappedf(0.025 * power, 0.005)
				"hero_atk": val2 = roundf(2.0 * power)
				"torches": val2 = float(maxi(1, rarity))
			item["name"] = "%s%s %s" % [e1, RELIC_JOIN[rng.randi_range(0, RELIC_JOIN.size() - 1)], RELIC_NOUN[rng.randi_range(0, RELIC_NOUN.size() - 1)]]
			item["shape"] = "relic"
			item["effect"] = {"stat": eff2, "value": val2}
			item["desc"] = "Equipped: " + _effect_text(eff2, val2) + "."
		"blueprint":
			item["shape"] = "scroll"
			var room := _blueprint_room(item, e1, e2, ca, cb, rng)
			item["room"] = room
			item["name"] = "Blueprint: " + String(room["name"])
			item["desc"] = "Learn to unlock a one-of-a-kind building: %s." % String(room["desc"])
	return item

static func _pick(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := rng.randf() * total
	for i in range(weights.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return weights.size() - 1

static func _effect_text(stat: String, v: float) -> String:
	match stat:
		"income": return "+%d%% all income" % int(v * 100.0)
		"build": return "+%d%% build speed" % int(v * 100.0)
		"hero_atk":
			return "+%d hero attack" % int(v) if v >= 1.0 else "+%d%% hero attack" % int(v * 100.0)
		"hero_hp": return "+%d%% hero health" % int(v * 100.0)
		"luck": return "+%d%% alchemy luck" % int(v * 100.0)
		"income_dwelling": return "+%d%% rent" % int(v * 100.0)
		"income_commerce": return "+%d%% shop income" % int(v * 100.0)
		"income_leisure": return "+%d%% leisure income" % int(v * 100.0)
		"mana": return "+%d%% Mana output" % int(v * 100.0)
		"blood": return "+%d%% Blood output" % int(v * 100.0)
		"ward": return "+%d%% curse ward" % int(v * 100.0)
		"torches": return "+%d max torches" % int(v)
	return stat

static func effect_text(stat: String, v: float) -> String:
	return _effect_text(stat, v)

static func _blueprint_room(item: Dictionary, e1: String, e2: String, ca: Color, cb: Color, rng: RandomNumberGenerator) -> Dictionary:
	var r := int(item["rarity"])
	var cats := ["dwelling", "commerce", "leisure"]
	var cat := String(cats[rng.randi_range(0, 2)])
	var nouns: Array = BUILD_NOUN[cat]
	var name := "%s %s %s" % [e1, e2, String(nouns[rng.randi_range(0, nouns.size() - 1)])]
	var mult := pow(4.0, float(r - 2))
	var props: Array = []
	var picks := PROP_POOL.duplicate()
	for i in range(3):
		var idx := rng.randi_range(0, picks.size() - 1)
		props.append([String(picks[idx]), [0.2, 0.5, 0.8][i], 1.0])
		picks.remove_at(idx)
	var wall := ca.lerp(cb, 0.5).darkened(0.72)
	var accent := (ca if ca.v > cb.v else cb).lightened(0.1)
	var room := {
		"id": "bp_" + String(item["id"]),
		"name": name, "cat": cat, "zone": "above", "unlock": 1, "blueprint": true,
		"cost": roundf(6000.0 * mult), "time": roundf(30.0 + 15.0 * float(r)),
		"mana": 2 + r, "blood": 1 + r,
		"wall": "#" + wall.to_html(false), "accent": "#" + accent.to_html(false),
		"props": props, "likes": [], "yields": item["parents"],
	}
	match cat:
		"dwelling":
			room["residents"] = 3 + r
			room["rent"] = snappedf(5.0 * mult, 0.1)
			room["desc"] = "Alchemical %s home for %d tenants" % [RARITY_NAMES[r].to_lower(), 3 + r]
		"commerce":
			room["income"] = snappedf(24.0 * mult, 0.1)
			room["desc"] = "Alchemical %s shop" % RARITY_NAMES[r].to_lower()
		"leisure":
			room["income"] = snappedf(8.0 * mult, 0.1)
			room["happy"] = 20 + 6 * r
			room["desc"] = "Alchemical %s leisure hall (+%d happiness)" % [RARITY_NAMES[r].to_lower(), 20 + 6 * r]
	return room
