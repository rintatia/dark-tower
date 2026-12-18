class_name Races
extends RefCounted
## Every folk of the dark fantasy world, drawn by one parametric sprite
## painter: body type, skin, clothes, hair, ears, horns, wings, tail, hats...

const ALL := {
	"elf": {"name": "Elf", "body": "human", "skin": "e8d0b0", "cloth": "2a6a3a", "hair": "f0e0a0", "ears": "point"},
	"dark_elf": {"name": "Dark Elf", "body": "human", "skin": "6a5a8a", "cloth": "2a1a3a", "hair": "f0f0ff", "ears": "point", "eyes": "ff4060"},
	"high_elf": {"name": "High Elf", "body": "human", "skin": "f0e0d0", "cloth": "e0e0f0", "hair": "ffe8a0", "ears": "point", "hat": "circlet"},
	"dwarf": {"name": "Dwarf", "body": "small", "skin": "e0b090", "cloth": "6a3a2a", "hair": "c06020", "beard": "c06020", "hat": "helmet"},
	"gnome": {"name": "Gnome", "body": "small", "skin": "f0c0a0", "cloth": "3a5a9a", "hair": "f0f0f0", "beard": "f0f0f0", "hat": "pointy_red"},
	"halfling": {"name": "Halfling", "body": "small", "skin": "e8c098", "cloth": "8a6a2a", "hair": "6a3a1a"},
	"human_knight": {"name": "Knight", "body": "human", "skin": "e0b8a0", "cloth": "8a8aa0", "hair": "4a3020", "hat": "helmet"},
	"orc": {"name": "Orc", "body": "human", "skin": "5a8a3a", "cloth": "4a3a2a", "hair": "1a1a1a", "tusks": true},
	"goblin": {"name": "Goblin", "body": "small", "skin": "7aa040", "cloth": "5a4a2a", "ears": "big"},
	"hobgoblin": {"name": "Hobgoblin", "body": "human", "skin": "c06a30", "cloth": "3a2a2a", "ears": "point", "tusks": true},
	"kobold": {"name": "Kobold", "body": "small", "skin": "8a6a3a", "cloth": "4a3a2a", "tail": "lizard", "snout": true},
	"troll": {"name": "Troll", "body": "large", "skin": "6a7a6a", "cloth": "3a2a1a", "hair": "3a5a3a", "tusks": true},
	"ogre": {"name": "Ogre", "body": "large", "skin": "b09060", "cloth": "5a4a3a"},
	"cyclops": {"name": "Cyclops", "body": "large", "skin": "9a8a7a", "cloth": "5a3a2a", "cyclops": true},
	"minotaur": {"name": "Minotaur", "body": "large", "skin": "5a3a2a", "cloth": "6a1a1a", "horns": "bull", "snout": true},
	"golem": {"name": "Stone Golem", "body": "large", "skin": "7a7a8a", "cloth": "5a5a6a", "eyes": "7affd0", "glow": "7affd0"},
	"giant": {"name": "Frost Giant", "body": "large", "skin": "a0c0e0", "cloth": "3a4a6a", "hair": "f0f8ff", "beard": "f0f8ff"},
	"fairy": {"name": "Fairy", "body": "tiny", "skin": "f0d0e0", "cloth": "e07ad0", "hair": "ffd0f0", "wings": "fairy", "glow": "ff9ae0", "fly": true},
	"pixie": {"name": "Pixie", "body": "tiny", "skin": "c0f0c0", "cloth": "60d080", "hair": "a0ff80", "wings": "fairy", "glow": "a0ff90", "fly": true, "ears": "point"},
	"sprite": {"name": "Will-o-Wisp", "body": "wisp", "skin": "a0e0ff", "cloth": "a0e0ff", "glow": "a0e0ff", "fly": true},
	"dryad": {"name": "Dryad", "body": "human", "skin": "6a8a4a", "cloth": "3a6a2a", "hair": "8ad060", "leaves": true},
	"satyr": {"name": "Satyr", "body": "human", "skin": "d0a080", "cloth": "6a4a2a", "hair": "4a2a1a", "horns": "goat", "goat_legs": true},
	"centaur": {"name": "Centaur", "body": "centaur", "skin": "d0a080", "cloth": "8a5a3a", "hair": "3a2010"},
	"naga": {"name": "Naga", "body": "naga", "skin": "3a8a6a", "cloth": "c0a040", "hair": "1a3a2a"},
	"harpy": {"name": "Harpy", "body": "human", "skin": "d0b090", "cloth": "6a4a2a", "hair": "8a5a3a", "wings": "feather", "fly": true},
	"dragonborn": {"name": "Dragonborn", "body": "human", "skin": "a03020", "cloth": "3a2a1a", "horns": "back", "tail": "dragon", "snout": true},
	"dragon_whelp": {"name": "Dragon Whelp", "body": "dragon", "skin": "c03030", "cloth": "f0a040", "wings": "dragon", "fly": true},
	"wyvern": {"name": "Shadow Wyvern", "body": "dragon", "skin": "3a2a5a", "cloth": "b070ff", "wings": "dragon", "fly": true},
	"phoenix": {"name": "Phoenix", "body": "bird", "skin": "ff7a20", "cloth": "ffd040", "glow": "ff9040", "fly": true},
	"nightmare": {"name": "Nightmare Steed", "body": "horse", "skin": "1a1220", "cloth": "ff4020", "glow": "ff4020", "horn": true},
	"werewolf": {"name": "Werewolf", "body": "human", "skin": "6a5a4a", "cloth": "3a2a2a", "hair": "6a5a4a", "ears": "wolf", "tail": "wolf", "snout": true, "eyes": "ffd040"},
	"vampire": {"name": "Vampire", "body": "human", "skin": "e0e0f0", "cloth": "3a0a14", "hair": "1a1a1a", "cape": "a0101e", "eyes": "ff2030"},
	"witch": {"name": "Witch", "body": "human", "skin": "a0c080", "cloth": "2a3a2a", "hair": "4a2a5a", "hat": "witch"},
	"wizard": {"name": "Wizard", "body": "human", "skin": "e0c0a0", "cloth": "2a3a8a", "hair": "f0f0f0", "beard": "f0f0f0", "hat": "wizard"},
	"necromancer": {"name": "Necromancer", "body": "human", "skin": "c0c0b0", "cloth": "1a1a24", "hat": "hood", "eyes": "6ad0d8"},
	"cultist": {"name": "Cultist", "body": "human", "skin": "d0b0a0", "cloth": "7a1a1a", "hat": "hood", "eyes": "ffd060"},
	"ghost": {"name": "Ghost", "body": "ghost", "skin": "c8d8ff", "cloth": "c8d8ff", "glow": "b9d6ff", "fly": true},
	"banshee": {"name": "Banshee", "body": "ghost", "skin": "e0f0ff", "cloth": "a0c0ff", "hair": "f0f8ff", "glow": "d0e8ff", "fly": true},
	"skeleton": {"name": "Skeleton", "body": "skeleton", "skin": "e8dcc0", "cloth": "4a4040"},
	"zombie": {"name": "Zombie", "body": "human", "skin": "7a9a6a", "cloth": "4a4a3a", "hair": "3a3a2a", "ragged": true},
	"mummy": {"name": "Mummy", "body": "human", "skin": "d8cfa8", "cloth": "c8bf98", "wrapped": true, "eyes": "ffd040"},
	"ghoul": {"name": "Ghoul", "body": "human", "skin": "6a8a5a", "cloth": "2a2a22", "ears": "point", "eyes": "ffe060", "ragged": true},
	"lich": {"name": "Lich", "body": "skeleton", "skin": "e8dcc0", "cloth": "4a2a6a", "hat": "crown", "glow": "c49bff", "robe": true},
	"demon": {"name": "Demon", "body": "human", "skin": "a01818", "cloth": "2a0a0a", "horns": "curl", "tail": "devil", "wings": "bat", "eyes": "ffd040"},
	"imp": {"name": "Imp", "body": "tiny", "skin": "d03020", "cloth": "5a0a0a", "horns": "curl", "tail": "devil", "wings": "bat", "fly": true},
	"succubus": {"name": "Succubus", "body": "human", "skin": "c070a0", "cloth": "3a0a2a", "hair": "1a0a1a", "horns": "curl", "tail": "devil", "wings": "bat"},
	"fallen_angel": {"name": "Fallen Angel", "body": "human", "skin": "e8e0e0", "cloth": "1a1a1a", "hair": "f0f0f0", "wings": "dark_feather", "halo": true},
	"angel": {"name": "Seraph", "body": "human", "skin": "f8f0e8", "cloth": "f0f0ff", "hair": "ffe080", "wings": "feather_white", "halo": true, "glow": "fff0a0"},
	"gargoyle": {"name": "Gargoyle", "body": "small", "skin": "8a8a98", "cloth": "6a6a78", "horns": "curl", "wings": "bat", "eyes": "ff4a2a"},
	"merfolk": {"name": "Merfolk", "body": "naga", "skin": "a0d0e0", "cloth": "3a8ab0", "hair": "3a6aa0"},
	"treant": {"name": "Treant", "body": "large", "skin": "5a3a1a", "cloth": "3a2a10", "leaves": true, "eyes": "c0ff60"},
	"shade": {"name": "Shade", "body": "ghost", "skin": "1a1424", "cloth": "1a1424", "eyes": "ff2040", "glow": "5a2a8a", "fly": true},
	"bard": {"name": "Wandering Bard", "body": "human", "skin": "e0b8a0", "cloth": "8a2a6a", "hair": "c08030", "hat": "feather_cap"},
	"hunter": {"name": "Monster Hunter", "body": "human", "skin": "d0a888", "cloth": "3a3a2a", "hat": "tricorn", "cape": "3a2a1a"},
}

## Which folk live in each kind of home (by base archetype).
const HOMES := {
	"cultist_cell": ["cultist", "goblin", "kobold", "hobgoblin", "orc"],
	"witch_loft": ["witch", "dryad", "gnome", "fairy", "pixie", "elf"],
	"vampire_crypt": ["vampire", "succubus", "dark_elf", "werewolf"],
	"necro_study": ["necromancer", "skeleton", "mummy", "wizard", "ghoul"],
	"wraith_hall": ["ghost", "banshee", "shade", "zombie", "sprite"],
	"lich_penthouse": ["lich", "fallen_angel", "demon", "dragonborn", "high_elf"],
}

static func ids() -> Array:
	return ALL.keys()

static func pick_for_home(base_id: String, rng: RandomNumberGenerator) -> String:
	var pool: Array = HOMES.get(base_id, [])
	if pool.is_empty():
		pool = ids()
	return String(pool[rng.randi_range(0, pool.size() - 1)])

static func pick_visitor(rng: RandomNumberGenerator) -> String:
	var keys := ids()
	return String(keys[rng.randi_range(0, keys.size() - 1)])

static func info(id: String) -> Dictionary:
	return ALL.get(id, ALL["cultist"])

# ------------------------------------------------------------------ painter
## p = feet position. s = scale. Draws a whole creature, facing left/right.
static func draw(ci: CanvasItem, id: String, p: Vector2, s: float, t: float, facing: float, walking: bool, seed: float) -> void:
	var r := info(id)
	var body := String(r.get("body", "human"))
	var skin := Color(String(r["skin"]))
	var cloth := Color(String(r["cloth"]))
	var hair := Color(String(r.get("hair", r["skin"])))
	var f := facing
	var step := sin(t * 10.0 + seed) * 2.0 if walking else 0.0
	var k := s
	if bool(r.get("fly", false)):
		p.y -= (10.0 + sin(t * 3.0 + seed) * 3.0) * s
	if r.has("glow"):
		DarkArt.glow(ci, p + Vector2(0, -14) * s, 12.0 * s, Color(String(r["glow"])), 0.35)
	match body:
		"tiny": k = s * 0.6
		"small": k = s * 0.8
		"large": k = s * 1.35
	match body:
		"ghost":
			_ghost(ci, p, s, t, skin, cloth, r, f, seed)
			return
		"wisp":
			var c := p + Vector2(0, -12) * s
			DarkArt.glow(ci, c, 10.0 * s, skin, 0.6)
			ci.draw_circle(c, 3.0 * s, Color.WHITE)
			return
		"dragon":
			_dragon(ci, p, s, t, skin, cloth, f, seed)
			return
		"bird":
			_bird(ci, p, s, t, skin, cloth, f, seed)
			return
		"horse", "centaur":
			_horse(ci, p, s, t, skin, cloth, hair, r, f, walking, seed, body == "centaur")
			return
	_wings_back(ci, r, p, k, t, f)
	if r.has("cape"):
		var cc := Color(String(r["cape"]))
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-4 * f, -20) * k, p + Vector2(4 * f, -20) * k, p + Vector2((-2 - 6) * f + step * 0.3 * f, -3) * k]), cc)
	# lower body
	if body == "naga":
		var tail_c := skin.darkened(0.15)
		for i in range(5):
			var w := 5.0 - float(i) * 0.7
			ci.draw_circle(p + Vector2((-float(i) * 3.0 - sin(t * 3.0 + float(i)) * 1.5) * f, -3.0 - float(i) * 0.4) * k, w * k, tail_c)
		ci.draw_rect(Rect2(p + Vector2(-3, -10) * k, Vector2(6, 8) * k), tail_c)
	elif bool(r.get("goat_legs", false)):
		ci.draw_line(p + Vector2(-2, -7) * k, p + Vector2(-3 + step, 0) * k, Color("5a3a2a"), 2.2 * k)
		ci.draw_line(p + Vector2(2, -7) * k, p + Vector2(3 - step, 0) * k, Color("5a3a2a"), 2.2 * k)
	elif body == "skeleton" and not bool(r.get("robe", false)):
		ci.draw_line(p + Vector2(-2, -7) * k, p + Vector2(-2 + step, 0) * k, skin, 1.2 * k)
		ci.draw_line(p + Vector2(2, -7) * k, p + Vector2(2 - step, 0) * k, skin, 1.2 * k)
	elif not bool(r.get("robe", false)):
		var leg := cloth.darkened(0.45)
		ci.draw_line(p + Vector2(-2, -7) * k, p + Vector2(-2 + step, 0) * k, leg, 2.0 * k)
		ci.draw_line(p + Vector2(2, -7) * k, p + Vector2(2 - step, 0) * k, leg, 2.0 * k)
	if r.has("tail"):
		var tc := skin.darkened(0.1) if String(r["tail"]) != "wolf" else hair
		var tp := p + Vector2(-4 * f, -8) * k
		ci.draw_line(tp, tp + Vector2(-6 * f, -2 + sin(t * 4.0 + seed) * 2.0) * k, tc, 1.6 * k)
		if String(r["tail"]) == "devil":
			var tip := tp + Vector2(-6 * f, -2 + sin(t * 4.0 + seed) * 2.0) * k
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -2) * k, tip + Vector2(-2.5 * f, 0) * k, tip + Vector2(0, 2) * k]), tc)
	# torso
	var torso_w := 6.0 if body != "large" else 7.0
	var robe_len := 7.0 if not bool(r.get("robe", false)) else 0.0
	if body == "skeleton" and not bool(r.get("robe", false)):
		ci.draw_line(p + Vector2(0, -7) * k, p + Vector2(0, -19) * k, skin, 1.4 * k)
		for i in range(3):
			ci.draw_line(p + Vector2(-3, -10 - i * 3) * k, p + Vector2(3, -10 - i * 3) * k, skin, 1.0 * k)
	else:
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-torso_w, -robe_len - 0.5) * k, p + Vector2(-torso_w + 2, -20) * k, p + Vector2(torso_w - 2, -20) * k, p + Vector2(torso_w, -robe_len - 0.5) * k]), cloth)
		if bool(r.get("wrapped", false)):
			for i in range(4):
				ci.draw_line(p + Vector2(-4, -8 - i * 3) * k, p + Vector2(4, -10 - i * 3) * k, cloth.darkened(0.25), 0.8 * k)
		if bool(r.get("ragged", false)):
			ci.draw_line(p + Vector2(-3, -12) * k, p + Vector2(1, -16) * k, cloth.darkened(0.4), 1.0 * k)
		if bool(r.get("leaves", false)):
			ci.draw_circle(p + Vector2(-3, -14) * k, 1.5 * k, Color("8ad060"))
			ci.draw_circle(p + Vector2(3, -11) * k, 1.5 * k, Color("5aa040"))
	# arm
	var swing := -step * 0.8
	ci.draw_line(p + Vector2(2 * f, -17) * k, p + Vector2((4 + swing) * f, -10) * k, skin if body != "skeleton" else skin, 1.6 * k)
	# head
	var head := p + Vector2(0, -24) * k
	var hr := 4.2 if body != "large" else 4.8
	if body == "skeleton":
		ci.draw_circle(head, hr * k, skin)
		ci.draw_circle(head + Vector2(1.5 * f - 1.2, -0.5) * k, 1.0 * k, Color.BLACK)
		ci.draw_circle(head + Vector2(1.5 * f + 1.2, -0.5) * k, 1.0 * k, Color.BLACK)
	else:
		if r.has("hair") and not r.has("hat"):
			ci.draw_circle(head + Vector2(-0.8 * f, -0.8) * k, (hr + 0.8) * k, hair)
		ci.draw_circle(head, hr * k, skin)
		if bool(r.get("snout", false)):
			ci.draw_rect(Rect2(head + Vector2((1.5 if f > 0 else -5.5), 0) * k, Vector2(4, 2.5) * k), skin.darkened(0.1))
		var eye := Color(String(r.get("eyes", "1a1418")))
		if bool(r.get("cyclops", false)):
			ci.draw_circle(head + Vector2(1.2 * f, -0.6) * k, 1.6 * k, Color.WHITE)
			ci.draw_circle(head + Vector2(1.6 * f, -0.6) * k, 0.8 * k, Color.BLACK)
		else:
			ci.draw_circle(head + Vector2(2.0 * f, -0.6) * k, 0.8 * k, eye)
			ci.draw_circle(head + Vector2(0.2 * f, -0.6) * k, 0.7 * k, eye)
		if bool(r.get("tusks", false)):
			ci.draw_line(head + Vector2(1.5 * f, 2) * k, head + Vector2(1.8 * f, 0.6) * k, Color.WHITE, 0.8 * k)
		if r.has("beard"):
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2, 1.5) * k, head + Vector2(3 * f, 1.5) * k, head + Vector2(0.5 * f, 7) * k]), Color(String(r["beard"])))
	# ears
	match String(r.get("ears", "")):
		"point":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2.5 * f, -1) * k, head + Vector2(-7 * f, -4) * k, head + Vector2(-2.5 * f, 1) * k]), skin)
		"big":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2.5 * f, -2) * k, head + Vector2(-9 * f, -3) * k, head + Vector2(-2.5 * f, 2) * k]), skin)
		"wolf":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-3, -2.5) * k, head + Vector2(-2, -7) * k, head + Vector2(0, -3.5) * k]), hair)
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(1, -3.5) * k, head + Vector2(3, -7) * k, head + Vector2(3.5, -2.5) * k]), hair)
	# horns
	match String(r.get("horns", "")):
		"curl", "back":
			ci.draw_line(head + Vector2(-2, -3) * k, head + Vector2(-4 * f - 1, -7) * k, Color("e8dcc0"), 1.2 * k)
			ci.draw_line(head + Vector2(2, -3) * k, head + Vector2(-2 * f + 3, -7.5) * k, Color("e8dcc0"), 1.2 * k)
		"bull":
			ci.draw_line(head + Vector2(-3, -2) * k, head + Vector2(-7, -6) * k, Color("e8dcc0"), 1.6 * k)
			ci.draw_line(head + Vector2(3, -2) * k, head + Vector2(7, -6) * k, Color("e8dcc0"), 1.6 * k)
		"goat":
			ci.draw_arc(head + Vector2(-1.5, -3) * k, 2.5 * k, PI, TAU, 5, Color("c8b898"), 1.2 * k)
	# hats
	match String(r.get("hat", "")):
		"witch":
			ci.draw_rect(Rect2(head + Vector2(-6, -4) * k, Vector2(12, 1.5) * k), Color("1a1a1a"))
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-3.5, -4) * k, head + Vector2(-1 * f, -13) * k, head + Vector2(3.5, -4) * k]), Color("1a1a1a"))
		"wizard":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-5, -3) * k, head + Vector2(0, -14) * k, head + Vector2(5, -3) * k]), cloth)
			ci.draw_circle(head + Vector2(0, -7) * k, 0.9 * k, Color("ffd84a"))
		"pointy_red":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-4.5, -2) * k, head + Vector2(-1 * f, -12) * k, head + Vector2(4.5, -2) * k]), Color("c02020"))
		"helmet":
			ci.draw_arc(head, (hr + 0.5) * k, PI, TAU, 8, Color("9a9aaa"), 2.0 * k)
		"hood":
			ci.draw_arc(head, (hr + 0.8) * k, PI * 0.9, TAU * 1.05, 8, cloth.darkened(0.2), 2.4 * k)
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-hr, -1) * k, head + Vector2(-1 * f, -hr - 4) * k, head + Vector2(hr, -1) * k]), cloth.darkened(0.2))
		"crown", "circlet":
			var gc := Color("e8c040") if String(r["hat"]) == "crown" else Color("d0d8f0")
			ci.draw_rect(Rect2(head + Vector2(-3.5, -5.5) * k, Vector2(7, 1.6) * k), gc)
			if String(r["hat"]) == "crown":
				for i in range(3):
					ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-3.5 + i * 2.8, -5.5) * k, head + Vector2(-2.6 + i * 2.8, -8) * k, head + Vector2(-1.8 + i * 2.8, -5.5) * k]), gc)
		"feather_cap":
			ci.draw_rect(Rect2(head + Vector2(-4, -5) * k, Vector2(8, 2.5) * k), cloth.darkened(0.2))
			ci.draw_line(head + Vector2(-2 * f, -5) * k, head + Vector2(-6 * f, -10) * k, Color("e0d040"), 1.0 * k)
		"tricorn":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-6, -3.5) * k, head + Vector2(0, -8) * k, head + Vector2(6, -3.5) * k]), Color("2a2018"))
	if bool(r.get("halo", false)):
		var hc := Color("ffe080") if id != "fallen_angel" else Color("6a6a6a")
		ci.draw_arc(head + Vector2(0, -8) * k, 3.5 * k, 0, TAU if id != "fallen_angel" else PI * 1.4, 10, hc, 1.0 * k)
	if r.has("horn"):
		ci.draw_line(head + Vector2(1 * f, -3) * k, head + Vector2(3 * f, -9) * k, Color("ffd040"), 1.2 * k)
	_wings_front(ci, r, p, k, t, f)

static func _wings_back(ci: CanvasItem, r: Dictionary, p: Vector2, k: float, t: float, f: float) -> void:
	var w := String(r.get("wings", ""))
	if w == "":
		return
	var flap := sin(t * (14.0 if bool(r.get("fly", false)) else 2.0)) * 3.0
	var base := p + Vector2(-1 * f, -17) * k
	match w:
		"fairy":
			var c := Color(String(r.get("glow", "ffffff")))
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(-8 * f, -9 - flap) * k, base + Vector2(-5 * f, 1) * k]), Color(c.r, c.g, c.b, 0.55))
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(-7 * f, 5 + flap * 0.5) * k, base + Vector2(-2 * f, 4) * k]), Color(c.r, c.g, c.b, 0.45))
		"bat", "dragon":
			var c2 := Color(String(r["skin"])).darkened(0.35)
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(-10 * f, -8 - flap) * k, base + Vector2(-9 * f, -1) * k, base + Vector2(-6 * f, 1) * k, base + Vector2(-3 * f, 3) * k]), c2)
		"feather", "dark_feather", "feather_white":
			var col := Color("6a4a2a")
			if w == "dark_feather":
				col = Color("1a1a24")
			elif w == "feather_white":
				col = Color("f0f0ff")
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(-11 * f, -10 - flap) * k, base + Vector2(-12 * f, -2) * k, base + Vector2(-5 * f, 4) * k]), col)

static func _wings_front(_ci: CanvasItem, _r: Dictionary, _p: Vector2, _k: float, _t: float, _f: float) -> void:
	pass

static func _ghost(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, cloth: Color, r: Dictionary, f: float, seed: float) -> void:
	var c := p + Vector2(0, -16) * s
	var col := Color(cloth.r, cloth.g, cloth.b, 0.6)
	ci.draw_circle(c + Vector2(0, -4) * s, 5.5 * s, col)
	var pts := PackedVector2Array([c + Vector2(-5.5, -4) * s, c + Vector2(5.5, -4) * s, c + Vector2(5.5, 6) * s])
	for i in range(4):
		pts.append(c + Vector2(5.5 - float(i + 1) * 2.75, 6.0 + (2.0 if i % 2 == 0 else 0.0) + sin(t * 4.0 + float(i) + seed)) * s)
	ci.draw_colored_polygon(pts, col)
	var eye := Color(String(r.get("eyes", "101020")))
	ci.draw_circle(c + Vector2(1.8 * f - 1.5, -4.5) * s, 1.1 * s, eye)
	ci.draw_circle(c + Vector2(1.8 * f + 1.5, -4.5) * s, 1.1 * s, eye)
	if r.has("hair"):
		ci.draw_line(c + Vector2(-5, -8) * s, c + Vector2(-8 * f, 2) * s, Color(String(r["hair"]), 0.6), 1.5 * s)

static func _dragon(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, belly: Color, f: float, seed: float) -> void:
	var c := p + Vector2(0, -14) * s
	var flap := sin(t * 9.0 + seed) * 5.0
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-2 * f, -2) * s, c + Vector2(-9 * f, -12 - flap) * s, c + Vector2(-4 * f, 1) * s]), skin.darkened(0.3))
	ci.draw_circle(c, 5.0 * s, skin)
	ci.draw_rect(Rect2(c + Vector2(-3, 1) * s, Vector2(6, 2.5) * s), belly)
	ci.draw_line(c + Vector2(-4 * f, 1) * s, c + Vector2(-11 * f, 3 + sin(t * 3.0) * 2.0) * s, skin, 1.8 * s)
	var head := c + Vector2(6 * f, -4) * s
	ci.draw_circle(head, 3.2 * s, skin)
	ci.draw_rect(Rect2(head + Vector2((1.0 if f > 0 else -5.0), -0.5) * s, Vector2(4, 2) * s), skin)
	ci.draw_circle(head + Vector2(1 * f, -1) * s, 0.8 * s, Color("ffd040"))
	ci.draw_line(head + Vector2(-1 * f, -2.5) * s, head + Vector2(-3 * f, -6) * s, Color("e8dcc0"), 1.0 * s)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(1 * f, -2) * s, c + Vector2(8 * f, -13 - flap) * s, c + Vector2(4 * f, 0) * s]), skin.darkened(0.15))

static func _bird(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, tail: Color, f: float, seed: float) -> void:
	var c := p + Vector2(0, -14) * s
	var flap := sin(t * 10.0 + seed) * 6.0
	for i in range(3):
		ci.draw_line(c + Vector2(-3 * f, 1) * s, c + Vector2((-10 - i * 2) * f, 4 + i * 2) * s, tail if i % 2 == 0 else skin, 1.5 * s)
	ci.draw_circle(c, 4.0 * s, skin)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-1 * f, -1) * s, c + Vector2(-8 * f, -10 - flap) * s, c + Vector2(3 * f, -2) * s]), tail)
	ci.draw_circle(c + Vector2(4 * f, -3) * s, 2.4 * s, skin)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(6 * f, -3.5) * s, c + Vector2(8.5 * f, -2.5) * s, c + Vector2(6 * f, -1.8) * s]), Color("ffd040"))
	DarkArt.flame(ci, c + Vector2(-2 * f, -4) * s, s * 0.6, t, seed, Color("ff8030"))

static func _horse(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, cloth: Color, hair: Color, r: Dictionary, f: float, walking: bool, seed: float, centaur: bool) -> void:
	var step := sin(t * 10.0 + seed) * 2.0 if walking else 0.0
	var body_c := p + Vector2(-2 * f, -10) * s
	var coat := skin if not centaur else cloth
	for lx in [-6.0, -3.0, 3.0, 6.0]:
		var ph := step if lx < 0 else -step
		ci.draw_line(body_c + Vector2(lx, 2) * s, p + Vector2(-2 * f + lx + ph, 0) * s, coat.darkened(0.2), 1.6 * s)
	ci.draw_rect(Rect2(body_c + Vector2(-8, -3) * s, Vector2(16, 6) * s), coat)
	ci.draw_line(body_c + Vector2(-8 * f, -2) * s, body_c + Vector2(-12 * f, 3) * s, hair if centaur else Color(String(r["cloth"])), 1.6 * s)
	if centaur:
		var tp := body_c + Vector2(6 * f, -3) * s
		ci.draw_colored_polygon(PackedVector2Array([tp + Vector2(-3, 0) * s, tp + Vector2(-2.5, -9) * s, tp + Vector2(2.5, -9) * s, tp + Vector2(3, 0) * s]), Color("5a3a2a"))
		ci.draw_circle(tp + Vector2(0, -12) * s, 3.4 * s, skin)
		ci.draw_circle(tp + Vector2(-0.5 * f, -12.8) * s, 3.8 * s, hair)
		ci.draw_circle(tp + Vector2(0.6 * f, -12) * s, 3.0 * s, skin)
		ci.draw_circle(tp + Vector2(1.8 * f, -12.4) * s, 0.7 * s, Color.BLACK)
		ci.draw_line(tp + Vector2(1 * f, -7) * s, tp + Vector2(5 * f, -15) * s, Color("8a6a3a"), 1.0 * s)
	else:
		var neck := body_c + Vector2(7 * f, -2) * s
		ci.draw_line(neck, neck + Vector2(3 * f, -7) * s, coat, 3.0 * s)
		var head := neck + Vector2(4.5 * f, -8) * s
		ci.draw_rect(Rect2(head + Vector2((0.0 if f > 0 else -6.0), -1.5) * s, Vector2(6, 3) * s), coat)
		ci.draw_circle(head + Vector2(1.5 * f, -1) * s, 0.8 * s, Color(String(r.get("glow", "ffffff"))))
		DarkArt.flame(ci, neck + Vector2(0, -4) * s, s * 0.7, t, seed, Color(String(r["cloth"])))
		if r.has("horn"):
			ci.draw_line(head + Vector2(1 * f, -1.5) * s, head + Vector2(3 * f, -6) * s, Color("c49bff"), 1.0 * s)
