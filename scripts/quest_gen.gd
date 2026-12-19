class_name QuestGen
extends RefCounted
## Endless, character-driven missions. Tenants of the tower ask for things in
## their own voice; objectives scale with the Tower Level.

const NPCS := [
	{"id": "morvane", "name": "Countess Morvane", "title": "Vampire Matriarch", "color": "#e0283c",
		"open": ["Darling, the night is young and my patience is thin.", "Mortal architect... I have a request.", "The blood moon whispers to me of your tower."],
		"done": ["Exquisite. You may live another century.", "Delicious work. Take this, with my thanks.", "Hm. Adequate. No... magnificent."]},
	{"id": "ilvar", "name": "Old Ilvar", "title": "Necromancer", "color": "#6ad0d8",
		"open": ["My bones creak, but my ambitions do not.", "The dead have been talking about you.", "I need a favour, and I pay in secrets."],
		"done": ["The dead approve. So do I.", "Splendid. The grave grows quieter.", "You remind me of my third apprentice. Before the incident."]},
	{"id": "grizelda", "name": "Granny Grizelda", "title": "Hedge Witch", "color": "#7fd36a",
		"open": ["Ooh, come closer, dearie. Granny needs help.", "My cauldron has been bubbling about you.", "Toad's breath! I have a job for you."],
		"done": ["Hee hee! Perfect, dearie.", "My cauldron sings tonight!", "Take this, and don't ask what's in it."]},
	{"id": "ashen", "name": "Brother Ashen", "title": "Cult Elder", "color": "#b8433a",
		"open": ["The Unseen One demands progress.", "Our flock grows restless, builder.", "A vision came to me in the smoke."],
		"done": ["Praise the Unseen One!", "The prophecy unfolds as written.", "The flock will sing of this."]},
	{"id": "gorrum", "name": "Captain Gorrum", "title": "Gargoyle Foreman", "color": "#9a9aa8",
		"open": ["Rrrrr. Stone don't stack itself, boss.", "Lads are bored. Give us work.", "Got a job. Heavy one. Good."],
		"done": ["Solid work. Like granite.", "Hrrm. Proud of you, boss.", "Lads are singing. Badly. Good sign."]},
	{"id": "mabel", "name": "Mabel Marrow", "title": "Bone Merchant", "color": "#e8dcc0",
		"open": ["Business, sweetheart, is all about bones.", "I smell profit. Do you?", "Got a deal for you. Everybody wins. Mostly me."],
		"done": ["Pleasure doing business!", "Ka-ching! As the living say.", "You're good for the market, sugar."]},
	{"id": "pip", "name": "Little Pip", "title": "Lost Ghost", "color": "#b9d6ff",
		"open": ["Um... hello? Can you help me?", "I'm not scared of the dark. Mostly.", "Mister builder, I had an idea!"],
		"done": ["Yay! You're the best!", "I'm glowing! Look!", "I'll haunt you nicely forever!"]},
	{"id": "valdrak", "name": "Valdrak the Undying", "title": "Ancient Lich", "color": "#c49bff",
		"open": ["Ten thousand years I have waited. Do not waste my time.", "Your tower amuses me. Make it worthy.", "Kneel. Then listen."],
		"done": ["Acceptable, insect.", "You may yet earn a place in my phylactery.", "The stars align. Your reward."]},
]

const CAT_LABEL := {"dwelling": "dwelling", "commerce": "shop", "leisure": "leisure", "utility": "crypt utility"}

## Fixed opening chapter, then endless generated missions.
const PROLOGUE := [
	{"npc": "gorrum", "type": "value", "stat": "top", "target": 2, "text": "Raise the tower to L2",
		"intro": "Boss! Tower's a stump. Lads want to stack another floor. Tap the sky or hit Floor+."},
	{"npc": "ashen", "type": "stat", "stat": "built_cat_dwelling", "target": 1, "text": "Build 1 dwelling",
		"intro": "Our faithful sleep on cold stone. Build them a home, builder."},
	{"npc": "grizelda", "type": "stat", "stat": "crafted", "target": 1, "text": "Brew anything at the Cauldron",
		"intro": "Dearie, toss two ingredients in the Cauldron. See what pops out! Rooms make ingredients over time."},
	{"npc": "pip", "type": "stat", "stat": "dungeon_rooms", "target": 3, "text": "Explore 3 catacomb rooms",
		"intro": "There's treasure under the tower! I saw it! Take a torch into the Dungeon... please?"},
]

static func npc(id: String) -> Dictionary:
	for n in NPCS:
		if String(n["id"]) == id:
			return n
	return NPCS[0]

static func from_prologue(index: int, g: Node) -> Dictionary:
	var p: Dictionary = PROLOGUE[index]
	var q := {
		"npc": String(p["npc"]), "type": String(p["type"]), "stat": String(p["stat"]),
		"target": float(p["target"]), "text": String(p["text"]), "intro": String(p["intro"]),
		"base": 0.0,
	}
	if q["type"] == "stat":
		q["base"] = float(g.stat_value(String(q["stat"])))
	_reward(q, g, 1.0)
	return q

static func generate(g: Node, rng: RandomNumberGenerator, avoid: Array) -> Dictionary:
	var lvl: int = g.tower_level
	var options: Array = ["build_cat", "build_id", "floor", "residents", "income", "collect", "craft", "dungeon", "repair", "upgrade", "arcade", "harvest"]
	if lvl >= 3:
		options.append_array(["depth", "boss", "respond", "craft_rare", "rent", "sell"])
	if lvl >= 2:
		options.append_array(["cook", "cook"])
	# difficulty grows with tower level and quests already done (capped so it
	# never becomes a wall); rewards grow with it
	var done: int = int(g.quests_done)
	var diff := clampf(1.0 + float(lvl) * 0.12 + float(done) * 0.03, 1.0, 8.0)
	var kind := ""
	for i in range(12):
		kind = String(options[rng.randi_range(0, options.size() - 1)])
		if not avoid.has(kind):
			break
	var n: Dictionary = NPCS[rng.randi_range(0, NPCS.size() - 1)]
	var q := {"npc": String(n["id"]), "kind": kind, "base": 0.0}
	var scale := 1.0 + float(lvl) * 0.25
	match kind:
		"build_cat":
			var cats := ["dwelling", "commerce", "leisure", "utility"]
			var cat := String(cats[rng.randi_range(0, 3)])
			var c := clampi(1 + int(float(lvl) / 4.0), 1, 6)
			_stat(q, g, "built_cat_" + cat, c, "Build %d %s room%s" % [c, CAT_LABEL[cat], "s" if c > 1 else ""])
			q["flavor"] = ["We need more %s space. The tower must grow." % CAT_LABEL[cat], "Imagine it: another %s, glowing in the dark." % CAT_LABEL[cat]][rng.randi_range(0, 1)]
		"build_id":
			var pool: Array = g.unlocked_room_ids(false)
			var id := String(pool[rng.randi_range(0, pool.size() - 1)])
			var nm := String(g.room_def(id)["name"])
			_stat(q, g, "built_" + id, 1, "Build a %s" % nm)
			q["flavor"] = "I dream of a %s in this tower. Make it real." % nm
		"floor":
			var t: int = g.top + 1 + rng.randi_range(0, 1 + int(lvl / 6))
			_value(q, "top", t, "Raise the tower to L%d" % t)
			q["flavor"] = "Higher! The view from the top is to die for. Literally."
		"depth":
			var d: int = -g.bottom + 1
			_value(q, "depth", d, "Dig down to B%d" % d)
			q["flavor"] = "Something ancient sleeps deeper. Dig, and let us meet it."
		"residents":
			var r: int = maxi(g.residents + 4 + int(diff), int(float(g.residents) * 1.2))
			_value(q, "residents", r, "House %d residents" % r)
			q["flavor"] = "More souls, more coin, more company in the dark."
		"income":
			var inc: float = maxf((g.income_rate + g.rent_rate) * (1.2 + 0.03 * diff), 5.0 * scale)
			inc = ceilf(inc)
			_value(q, "income", inc, "Earn %d gold/sec" % int(inc))
			q["flavor"] = "Gold flows like blood. Make it flow faster."
		"collect":
			var c2 := clampi(int(4.0 + 3.0 * diff), 4, 80)
			_stat(q, g, "collected", c2, "Gather %d materials" % c2)
			q["flavor"] = "My shelves are empty. Your rooms produce all sorts of grim treasures."
		"craft":
			var c3 := clampi(int(1.0 + diff * 0.6), 1, 6)
			_stat(q, g, "crafted", c3, "Brew %d item%s at the Cauldron" % [c3, "s" if c3 > 1 else ""])
			q["flavor"] = "Mix things, darling. Mix everything. See what is born."
		"craft_rare":
			var rr := clampi(1 + int(float(lvl) / 10.0), 1, 4)
			_stat(q, g, "crafted_r%d" % rr, 1, "Brew a %s+ item" % Alchemy.RARITY_NAMES[rr])
			q["flavor"] = "Common trinkets bore me. Bring me something %s." % Alchemy.RARITY_NAMES[rr].to_lower()
		"dungeon":
			var c4 := clampi(int(3.0 + diff * 3.0), 4, 60)
			_stat(q, g, "dungeon_rooms", c4, "Explore %d catacomb rooms" % c4)
			q["flavor"] = "The catacombs hold old gold and older things. Go look."
		"boss":
			var cb := clampi(1 + int(float(lvl) / 15.0), 1, 4)
			_stat(q, g, "bosses", cb, "Slay a catacomb boss" if cb == 1 else "Slay %d catacomb bosses" % cb)
			q["flavor"] = "A guardian stirs below. It has been rude to my ancestors."
		"repair":
			var c5 := clampi(1 + int(float(lvl) / 6.0), 1, 6)
			_stat(q, g, "repairs", c5, "Cleanse %d cursed room%s" % [c5, "s" if c5 > 1 else ""])
			q["flavor"] = "The walls are weeping again. Cleanse them."
		"upgrade":
			var c6 := clampi(1 + int(float(lvl) / 5.0), 1, 8)
			_stat(q, g, "upgrades", c6, "Upgrade %d room%s" % [c6, "s" if c6 > 1 else ""])
			q["flavor"] = "Bigger. Better. More skulls. You understand."
		"respond":
			var ce := clampi(1 + int(float(lvl) / 8.0), 1, 5)
			_stat(q, g, "responds", ce, "Handle %d emergenc%s" % [ce, "y" if ce == 1 else "ies"])
			q["flavor"] = "Chaos is coming. When it does, be there."
		"cook":
			var dishes: Array = []
			for did in g.recipes():
				if g.recipe_reachable(String(did)):
					dishes.append(did)
			if dishes.is_empty():
				dishes = ["witch_bread"]
			var dish := String(dishes[rng.randi_range(0, dishes.size() - 1)])
			var cd := clampi(int(1.0 + diff * 0.35), 1, 5)
			var dname := String(g.item_def(dish)["name"])
			_stat(q, g, "cooked_" + dish, cd, "Cook %d %s" % [cd, dname] if cd > 1 else "Cook %s" % dname)
			q["flavor"] = "My stomach growls like a ghoul. Plant, harvest, and cook for me!"
		"arcade":
			var ca := clampi(int(1.0 + diff * 0.5), 1, 6)
			_stat(q, g, "arcade", ca, "Play %d arcade game%s" % [ca, "s" if ca > 1 else ""])
			q["flavor"] = "Bored, little builder? The Arcade hums in the dark."
		"harvest":
			var ch := clampi(int(1.0 + diff * 0.8), 2, 12)
			_stat(q, g, "harvested", ch, "Harvest %d crops" % ch)
			q["flavor"] = "The garden whispers. Its fruit is ripe and hungry."
		"rent":
			var cr := ceilf(maxf(200.0, (g.rent_rate) * 240.0 * (1.0 + diff * 0.1)))
			_stat(q, g, "rent_paid", int(cr), "Collect %d gold in rent" % int(cr))
			q["flavor"] = "Tenants owe us. Let the coin roll in."
		"sell":
			var cs := clampi(int(2.0 + diff), 3, 20)
			_stat(q, g, "sold", cs, "Sell %d items at the Black Market" % cs)
			q["flavor"] = "My stalls are bare. Sell, sell, sell!"
	var opener: Array = n["open"]
	q["intro"] = "%s %s" % [String(opener[rng.randi_range(0, opener.size() - 1)]), String(q.get("flavor", ""))]
	_reward(q, g, (1.0 + rng.randf() * 0.4) * (1.0 + (diff - 1.0) * 0.08))
	return q

static func _stat(q: Dictionary, g: Node, stat: String, n: int, text: String) -> void:
	q["type"] = "stat"
	q["stat"] = stat
	q["base"] = float(g.stat_value(stat))
	q["target"] = float(n)
	q["text"] = text

static func _value(q: Dictionary, stat: String, target: float, text: String) -> void:
	q["type"] = "value"
	q["stat"] = stat
	q["target"] = target
	q["text"] = text

static func _reward(q: Dictionary, g: Node, mult: float) -> void:
	var lvl: int = g.tower_level
	q["gold"] = roundf((300.0 + (g.income_rate + g.rent_rate) * 45.0) * mult * (1.0 + 0.15 * float(lvl)))
	q["xp"] = roundf(DarkContent.xp_needed(lvl) * 0.12 * minf(mult, 1.6))
	q["shards"] = 1 if (hash(String(q["text"])) % 3 == 0) else 0

static func done_line(q: Dictionary) -> String:
	var n := npc(String(q["npc"]))
	var lines: Array = n["done"]
	return String(lines[absi(hash(String(q["text"]))) % lines.size()])
