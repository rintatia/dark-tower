class_name ArcadeGames
extends RefCounted
## Six arcade mini games for the tower's Arcade. Each game works in a
## 720x1280 world (play area below the header) and is drawn in pixel art.

const AREA := Rect2(0, 170, 720, 880)

const LIST := [
	{"id": "bat_swat", "name": "Bat Swat", "icon": "skull", "desc": "Tap the bats before they escape. Never tap the ghosts!"},
	{"id": "soul_catcher", "name": "Soul Catcher", "icon": "cauldron", "desc": "Drag the cauldron to catch falling souls and gems. Dodge the skulls."},
	{"id": "rune_memory", "name": "Rune Memory", "icon": "book", "desc": "Flip runes and find all the matching pairs."},
	{"id": "coffin_stack", "name": "Coffin Stack", "icon": "hammer", "desc": "Drop swinging coffins to stack the tallest tower."},
	{"id": "flappy_bat", "name": "Flappy Bat", "icon": "star", "desc": "Tap to flap through the bone pillars."},
	{"id": "grave_whack", "name": "Grave Whack", "icon": "shovel", "desc": "Bonk zombies rising from graves. Spare the little ghosts!"},
	{"id": "pipe_connect", "name": "Pipe Connect", "icon": "flask", "desc": "Tap pipes to rotate them. Connect the cauldron to the skull drain!"},
]

static func make(id: String) -> Base:
	match id:
		"bat_swat": return BatSwat.new()
		"soul_catcher": return SoulCatcher.new()
		"rune_memory": return RuneMemory.new()
		"coffin_stack": return CoffinStack.new()
		"flappy_bat": return FlappyBat.new()
		"grave_whack": return GraveWhack.new()
		"pipe_connect": return PipeConnect.new()
	return BatSwat.new()

static func info(id: String) -> Dictionary:
	for g in LIST:
		if String(g["id"]) == id:
			return g
	return LIST[0]

# ===================================================================== base
class Base extends RefCounted:
	var score: int = 0
	var time_left: float = 30.0
	var lives: int = -1
	var over: bool = false
	var t: float = 0.0
	var rng := RandomNumberGenerator.new()
	var texts: Array = []
	var pops: Array = []
	var shake: float = 0.0

	func start(seed: int) -> void:
		rng.seed = seed

	func tick(dt: float) -> void:
		t += dt
		shake = maxf(0.0, shake - dt * 3.0)
		for p in pops:
			p["life"] = float(p["life"]) - dt
		pops = pops.filter(func(p: Dictionary) -> bool: return float(p["life"]) > 0.0)
		if over:
			return
		if time_left > 0.0 and lives != -2:
			time_left -= dt
			if time_left <= 0.0:
				time_left = 0.0
				over = true
		update(dt)

	func update(_dt: float) -> void:
		pass

	func tap(_p: Vector2) -> void:
		pass

	func drag(_p: Vector2) -> void:
		pass

	func draw(_ci: CanvasItem) -> void:
		pass

	func pop(p: Vector2, s: String, col: Color) -> void:
		pops.append({"p": p, "s": s, "col": col, "life": 0.9})

	func draw_pops() -> void:
		for p in pops:
			var life := float(p["life"])
			var c: Color = p["col"]
			texts.append([p["p"] + Vector2(-100, -(0.9 - life) * 70.0), String(p["s"]), HORIZONTAL_ALIGNMENT_CENTER, 200.0, 30, Color(c.r, c.g, c.b, clampf(life * 1.5, 0.0, 1.0))])

	func bg(ci: CanvasItem, top: Color, bottom: Color) -> void:
		var bands := 10
		for i in range(bands):
			var f := float(i) / float(bands - 1)
			ci.draw_rect(Rect2(AREA.position.x, AREA.position.y + AREA.size.y * float(i) / float(bands), AREA.size.x, AREA.size.y / float(bands) + 2.0), top.lerp(bottom, f))
		for i in range(30):
			var x := fmod(float(i) * 97.0, 720.0)
			var y := AREA.position.y + fmod(float(i) * 53.0, AREA.size.y * 0.5)
			if sin(t * 2.0 + float(i)) > 0.2:
				ci.draw_rect(Rect2(x, y, 3, 3), Color(1, 0.9, 1, 0.5))

# ===================================================================== Bat Swat
class BatSwat extends Base:
	var mobs: Array = []
	var spawn: float = 0.0
	var combo: int = 0

	func start(seed: int) -> void:
		super.start(seed)
		time_left = 30.0

	func update(dt: float) -> void:
		spawn -= dt
		var rate := 0.75 - minf(0.45, (30.0 - time_left) * 0.015)
		if spawn <= 0.0:
			spawn = rate
			var left := rng.randf() < 0.5
			mobs.append({
				"ghost": rng.randf() < 0.22, "x": -40.0 if left else 760.0,
				"y": rng.randf_range(AREA.position.y + 80.0, AREA.end.y - 120.0),
				"vx": (1.0 if left else -1.0) * rng.randf_range(160.0, 300.0) * (1.0 + (30.0 - time_left) * 0.02),
				"ph": rng.randf() * TAU, "dead": false,
			})
		for m in mobs:
			m["x"] = float(m["x"]) + float(m["vx"]) * dt
		mobs = mobs.filter(func(m: Dictionary) -> bool: return not bool(m["dead"]) and float(m["x"]) > -80.0 and float(m["x"]) < 800.0)

	func _pos(m: Dictionary) -> Vector2:
		return Vector2(float(m["x"]), float(m["y"]) + sin(t * 5.0 + float(m["ph"])) * 30.0)

	func tap(p: Vector2) -> void:
		for m in mobs:
			if _pos(m).distance_to(p) < 52.0:
				m["dead"] = true
				if bool(m["ghost"]):
					score = maxi(0, score - 15)
					combo = 0
					shake = 0.6
					pop(p, "-15", Color("ff6070"))
				else:
					combo += 1
					var pts := 10 + mini(combo, 10) * 2
					score += pts
					pop(p, "+%d" % pts, Color("ffd84a"))
				return
		combo = 0

	func draw(ci: CanvasItem) -> void:
		texts.clear()
		bg(ci, Color("0c0818"), Color("2a1030"))
		DarkArt.glow(ci, Vector2(560, 320), 90.0, Color("ff3040"), 0.4)
		ci.draw_circle(Vector2(560, 320), 50.0, Color("d02030"))
		for m in mobs:
			var p := _pos(m)
			if bool(m["ghost"]):
				Races.draw(ci, "ghost", p + Vector2(0, 30), 3.2, t, signf(float(m["vx"])), false, float(m["ph"]))
			else:
				DarkArt.bat(ci, p, 4.0, t + float(m["ph"]))
				ci.draw_circle(p + Vector2(4, -4), 3.0, Color("ff3030"))
		if combo >= 3:
			texts.append([Vector2(0, AREA.position.y + 60.0), "COMBO x%d" % combo, HORIZONTAL_ALIGNMENT_CENTER, 720.0, 34, Color("ffb040")])
		draw_pops()

# ===================================================================== Soul Catcher
class SoulCatcher extends Base:
	var cx: float = 360.0
	var items: Array = []
	var spawn: float = 0.0

	func start(seed: int) -> void:
		super.start(seed)
		time_left = 45.0
		lives = 3

	func update(dt: float) -> void:
		spawn -= dt
		var speed := 260.0 + (45.0 - time_left) * 9.0
		if spawn <= 0.0:
			spawn = maxf(0.28, 0.7 - (45.0 - time_left) * 0.01)
			var roll := rng.randf()
			var kind := "soul" if roll < 0.62 else ("gem" if roll < 0.74 else "skull")
			items.append({"k": kind, "x": rng.randf_range(60.0, 660.0), "y": AREA.position.y + 10.0, "v": speed * rng.randf_range(0.85, 1.2)})
		var cy := AREA.end.y - 90.0
		for it in items:
			it["y"] = float(it["y"]) + float(it["v"]) * dt
			if absf(float(it["y"]) - cy) < 30.0 and absf(float(it["x"]) - cx) < 70.0 and not it.has("got"):
				it["got"] = true
				match String(it["k"]):
					"soul":
						score += 5
						pop(Vector2(cx, cy - 60.0), "+5", Color("7affd0"))
					"gem":
						score += 25
						pop(Vector2(cx, cy - 60.0), "+25", Color("ffd84a"))
					"skull":
						lives -= 1
						shake = 0.8
						pop(Vector2(cx, cy - 60.0), "OUCH", Color("ff6070"))
						if lives <= 0:
							over = true
		items = items.filter(func(it: Dictionary) -> bool: return not it.has("got") and float(it["y"]) < AREA.end.y + 40.0)

	func tap(p: Vector2) -> void:
		cx = clampf(p.x, 70.0, 650.0)

	func drag(p: Vector2) -> void:
		cx = clampf(p.x, 70.0, 650.0)

	func draw(ci: CanvasItem) -> void:
		texts.clear()
		bg(ci, Color("081018"), Color("1a2a28"))
		for it in items:
			var p := Vector2(float(it["x"]), float(it["y"]))
			match String(it["k"]):
				"soul":
					DarkArt.glow(ci, p, 26.0, Color("7affd0"), 0.5)
					ci.draw_circle(p, 10.0, Color("c0fff0"))
					ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 2), p + Vector2(0, 26), p + Vector2(8, 2)]), Color(0.5, 1.0, 0.85, 0.6))
				"gem":
					DarkArt.glow(ci, p, 26.0, Color("ffd84a"), 0.5)
					ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -16), p + Vector2(14, 0), p + Vector2(0, 16), p + Vector2(-14, 0)]), Color("ffd84a"))
				"skull":
					DarkArt.prop(ci, "skull", p + Vector2(0, 12), 3.0, t, Color.WHITE, 0.0)
		var cy := AREA.end.y - 60.0
		DarkArt.prop(ci, "cauldron", Vector2(cx, cy), 3.2, t, Color("7affd0"), 1.0)
		for i in range(maxi(lives, 0)):
			PixelUI.icon(ci, "blood", Vector2(20 + i * 40, AREA.position.y + 14.0), 3.0)
		draw_pops()

# ===================================================================== Rune Memory
class RuneMemory extends Base:
	const RUNES := ["skull", "shard", "mana", "blood", "star", "cauldron", "bone", "relic"]
	var cards: Array = []
	var open: Array = []
	var wait: float = 0.0
	var pairs: int = 0

	func start(seed: int) -> void:
		super.start(seed)
		time_left = 60.0
		var deck: Array = []
		for r in RUNES:
			deck.append(r)
			deck.append(r)
		for i in range(deck.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = deck[i]
			deck[i] = deck[j]
			deck[j] = tmp
		for i in range(16):
			cards.append({"r": String(deck[i]), "up": false, "done": false})

	func _rect(i: int) -> Rect2:
		var col := i % 4
		var row := i / 4
		return Rect2(60.0 + float(col) * 155.0, AREA.position.y + 90.0 + float(row) * 180.0, 135.0, 160.0)

	func update(dt: float) -> void:
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0:
				for i in open:
					cards[i]["up"] = false
				open.clear()

	func tap(p: Vector2) -> void:
		if wait > 0.0:
			return
		for i in range(cards.size()):
			var c: Dictionary = cards[i]
			if _rect(i).has_point(p) and not bool(c["up"]) and not bool(c["done"]):
				c["up"] = true
				open.append(i)
				if open.size() == 2:
					var a: Dictionary = cards[open[0]]
					var b: Dictionary = cards[open[1]]
					if String(a["r"]) == String(b["r"]):
						a["done"] = true
						b["done"] = true
						score += 20
						pairs += 1
						pop(_rect(i).get_center(), "+20", Color("ffd84a"))
						open.clear()
						if pairs == 8:
							score += int(time_left) * 3
							pop(Vector2(360, 600), "CLEAR! +%d" % (int(time_left) * 3), Color("7affd0"))
							over = true
					else:
						wait = 0.7
				return

	func draw(ci: CanvasItem) -> void:
		texts.clear()
		bg(ci, Color("140c20"), Color("2a1a40"))
		for i in range(cards.size()):
			var c: Dictionary = cards[i]
			var r := _rect(i)
			ci.draw_rect(r.grow(4.0), Color("0c0810"))
			if bool(c["up"]) or bool(c["done"]):
				ci.draw_rect(r, Color("3a2a58") if not bool(c["done"]) else Color("2a5a3a"))
				PixelUI.icon(ci, String(c["r"]), r.get_center() - Vector2(40, 40), 8.0)
			else:
				ci.draw_rect(r, Color("5a2a7a"))
				ci.draw_rect(r.grow(-10.0), Color("3a1a50"))
				var c2 := r.get_center()
				ci.draw_arc(c2, 30.0, 0.0, TAU, 12, Color("b070ff"), 4.0)
				ci.draw_line(c2 + Vector2(0, -30), c2 + Vector2(0, 30), Color("b070ff"), 4.0)
		draw_pops()

# ===================================================================== Coffin Stack
class CoffinStack extends Base:
	var stack: Array = []
	var cur_x: float = 0.0
	var cur_w: float = 300.0
	var dir: float = 1.0
	var speed: float = 260.0
	var cam_y: float = 0.0
	const H := 44.0

	func start(seed: int) -> void:
		super.start(seed)
		time_left = 999.0
		lives = -2
		stack.append({"x": 210.0, "w": 300.0})
		cur_x = 0.0

	func update(dt: float) -> void:
		cur_x += dir * speed * dt
		if cur_x + cur_w > 720.0:
			cur_x = 720.0 - cur_w
			dir = -1.0
		elif cur_x < 0.0:
			cur_x = 0.0
			dir = 1.0
		var target := maxf(0.0, float(stack.size()) * H - 520.0)
		cam_y = lerpf(cam_y, target, dt * 4.0)

	func _base_y() -> float:
		return AREA.end.y - 40.0 + cam_y

	func tap(_p: Vector2) -> void:
		var top: Dictionary = stack[stack.size() - 1]
		var l := maxf(cur_x, float(top["x"]))
		var r := minf(cur_x + cur_w, float(top["x"]) + float(top["w"]))
		var y := _base_y() - float(stack.size() + 1) * H
		if r - l <= 4.0:
			over = true
			shake = 1.0
			pop(Vector2(360, y), "CRASH!", Color("ff6070"))
			return
		var perfect := absf(cur_x - float(top["x"])) < 8.0
		if perfect:
			l = float(top["x"])
			r = l + float(top["w"])
			score += 15
			pop(Vector2(l + (r - l) * 0.5, y), "PERFECT +15", Color("7affd0"))
		else:
			score += 10
			pop(Vector2(l + (r - l) * 0.5, y), "+10", Color("ffd84a"))
		stack.append({"x": l, "w": r - l})
		cur_w = r - l
		speed = minf(620.0, speed + 18.0)
		cur_x = 0.0 if dir < 0.0 else 720.0 - cur_w

	func _coffin(ci: CanvasItem, x: float, y: float, w: float, col: Color) -> void:
		ci.draw_rect(Rect2(x, y, w, H - 4.0), Color("0c0810"))
		ci.draw_rect(Rect2(x + 3.0, y + 3.0, w - 6.0, H - 10.0), col)
		ci.draw_rect(Rect2(x + 3.0, y + 3.0, w - 6.0, 4.0), col.lightened(0.25))
		if w > 40.0:
			var cx := x + w * 0.5
			ci.draw_rect(Rect2(cx - 3.0, y + 8.0, 6.0, H - 20.0), Color("c8a040"))
			ci.draw_rect(Rect2(cx - 10.0, y + 15.0, 20.0, 5.0), Color("c8a040"))

	func draw(ci: CanvasItem) -> void:
		texts.clear()
		bg(ci, Color("0a0814"), Color("2a1420"))
		var by := _base_y()
		ci.draw_rect(Rect2(0, by, 720, 200), Color("1a1012"))
		for i in range(stack.size()):
			var s: Dictionary = stack[i]
			var col := Color("5a3a24").lerp(Color("7a2a3a"), fmod(float(i) * 0.37, 1.0))
			_coffin(ci, float(s["x"]), by - float(i + 1) * H, float(s["w"]), col)
		if not over:
			_coffin(ci, cur_x, by - float(stack.size() + 1) * H, cur_w, Color("8a5a2a"))
		texts.append([Vector2(0, AREA.position.y + 50.0), "Height %d" % (stack.size() - 1), HORIZONTAL_ALIGNMENT_CENTER, 720.0, 30, Color("e8d8ff")])
		draw_pops()

# ===================================================================== Flappy Bat
class FlappyBat extends Base:
	var y: float = 600.0
	var vy: float = 0.0
	var pillars: Array = []
	var spawn: float = 0.0
	var started: bool = false
	const BX := 200.0
	const GAP := 270.0

	func start(seed: int) -> void:
		super.start(seed)
		time_left = 999.0
		lives = -2
		y = AREA.position.y + AREA.size.y * 0.45

	func update(dt: float) -> void:
		if not started:
			y = AREA.position.y + AREA.size.y * 0.45 + sin(t * 3.0) * 12.0
			return
		vy += 1500.0 * dt
		y += vy * dt
		spawn -= dt
		if spawn <= 0.0:
			spawn = 1.55
			pillars.append({"x": 780.0, "gy": rng.randf_range(AREA.position.y + 160.0, AREA.end.y - 160.0 - GAP * 0.5), "passed": false})
		var spd := 240.0 + float(score) * 4.0
		for p in pillars:
			p["x"] = float(p["x"]) - spd * dt
			if not bool(p["passed"]) and float(p["x"]) + 40.0 < BX:
				p["passed"] = true
				score += 1
				pop(Vector2(BX, y - 40.0), "+1", Color("ffd84a"))
			if absf(float(p["x"]) - BX) < 60.0 and absf(y - float(p["gy"])) > GAP * 0.5 - 22.0:
				_die()
		pillars = pillars.filter(func(p: Dictionary) -> bool: return float(p["x"]) > -100.0)
		if y < AREA.position.y or y > AREA.end.y - 20.0:
			_die()

	func _die() -> void:
		over = true
		shake = 1.0

	func tap(_p: Vector2) -> void:
		started = true
		vy = -520.0

	func draw(ci: CanvasItem) -> void:
		texts.clear()
		bg(ci, Color("120a22"), Color("3a1430"))
		for i in range(8):
			var x := fmod(float(i) * 140.0 - t * 30.0, 900.0) - 60.0
			ci.draw_rect(Rect2(x, AREA.end.y - 140.0 - float(i % 3) * 40.0, 70.0, 200.0), Color("0e0814"))
		for p in pillars:
			var x := float(p["x"])
			var gy := float(p["gy"])
			for seg in [[AREA.position.y, gy - GAP * 0.5], [gy + GAP * 0.5, AREA.end.y]]:
				var top: float = seg[0]
				var bot: float = seg[1]
				ci.draw_rect(Rect2(x - 40.0, top, 80.0, bot - top), DarkArt.BONE.darkened(0.25))
				ci.draw_rect(Rect2(x - 40.0, top, 12.0, bot - top), DarkArt.BONE)
				var yy := top
				while yy < bot:
					ci.draw_rect(Rect2(x - 46.0, yy, 92.0, 8.0), DarkArt.BONE.darkened(0.45))
					yy += 60.0
		ci.draw_rect(Rect2(0, AREA.end.y - 20.0, 720.0, 20.0), Color("1a1012"))
		var tilt := clampf(vy / 900.0, -0.6, 0.8)
		DarkArt.bat(ci, Vector2(BX, y), 5.0, t * (2.0 if vy < 0.0 else 1.0) + tilt)
		ci.draw_circle(Vector2(BX + 6.0, y - 4.0), 3.0, Color("ff3030"))
		if not started:
			texts.append([Vector2(0, AREA.position.y + 200.0), "Tap to flap!", HORIZONTAL_ALIGNMENT_CENTER, 720.0, 40, Color("e8d8ff")])
		texts.append([Vector2(0, AREA.position.y + 70.0), str(score), HORIZONTAL_ALIGNMENT_CENTER, 720.0, 56, Color("ffd84a")])
		draw_pops()

# ===================================================================== Grave Whack
class GraveWhack extends Base:
	var holes: Array = []
	var spawn: float = 0.0

	func start(seed: int) -> void:
		super.start(seed)
		time_left = 30.0
		for i in range(9):
			holes.append({"who": "", "up": 0.0, "stay": 0.0, "hit": 0.0})

	func _pos(i: int) -> Vector2:
		return Vector2(140.0 + float(i % 3) * 220.0, AREA.position.y + 260.0 + float(i / 3) * 240.0)

	func update(dt: float) -> void:
		spawn -= dt
		if spawn <= 0.0:
			spawn = maxf(0.35, 0.8 - (30.0 - time_left) * 0.015)
			var free: Array = []
			for i in range(holes.size()):
				if String(holes[i]["who"]) == "":
					free.append(i)
			if not free.is_empty():
				var h: Dictionary = holes[free[rng.randi_range(0, free.size() - 1)]]
				h["who"] = "ghost" if rng.randf() < 0.2 else ("ghoul" if rng.randf() < 0.3 else "zombie")
				h["up"] = 0.0
				h["stay"] = rng.randf_range(0.7, 1.3) - (30.0 - time_left) * 0.01
		for h in holes:
			if String(h["who"]) != "":
				h["up"] = minf(1.0, float(h["up"]) + dt * 6.0)
				h["stay"] = float(h["stay"]) - dt
				if float(h["stay"]) <= 0.0:
					h["who"] = ""
			h["hit"] = maxf(0.0, float(h["hit"]) - dt)

	func tap(p: Vector2) -> void:
		for i in range(holes.size()):
			var h: Dictionary = holes[i]
			if String(h["who"]) != "" and p.distance_to(_pos(i) + Vector2(0, -50)) < 90.0:
				h["hit"] = 0.3
				if String(h["who"]) == "ghost":
					score = maxi(0, score - 20)
					shake = 0.6
					pop(_pos(i) + Vector2(0, -120), "-20", Color("ff6070"))
				else:
					var pts := 15 if String(h["who"]) == "ghoul" else 10
					score += pts
					pop(_pos(i) + Vector2(0, -120), "+%d" % pts, Color("ffd84a"))
				h["who"] = ""
				return

	func draw(ci: CanvasItem) -> void:
		texts.clear()
		bg(ci, Color("0a0c14"), Color("1a2014"))
		for i in range(holes.size()):
			var c := _pos(i)
			var h: Dictionary = holes[i]
			ci.draw_rect(Rect2(c + Vector2(-50, -150), Vector2(100, 70)), Color("4a4652"))
			ci.draw_circle(c + Vector2(0, -150), 50.0, Color("4a4652"))
			ci.draw_rect(Rect2(c + Vector2(-6, -170), Vector2(12, 50)), Color("2a2730"))
			ci.draw_rect(Rect2(c + Vector2(-22, -155), Vector2(44, 10)), Color("2a2730"))
			if String(h["who"]) != "":
				var rise := float(h["up"])
				var race := "zombie" if String(h["who"]) == "zombie" else ("ghoul" if String(h["who"]) == "ghoul" else "ghost")
				Races.draw(ci, race, c + Vector2(0, 40.0 - rise * 40.0), 3.6, t, 1.0, false, float(i))
			ci.draw_rect(Rect2(c + Vector2(-90, -10), Vector2(180, 40)), Color("2a1a12"))
			ci.draw_rect(Rect2(c + Vector2(-90, -10), Vector2(180, 8)), Color("4a3020"))
			if float(h["hit"]) > 0.0:
				ci.draw_rect(Rect2(c + Vector2(-20, -140), Vector2(40, 16)), Color("ffe060"))
		draw_pops()

# ===================================================================== Pipe Connect
class PipeConnect extends Base:
	## Bits: N=1, E=2, S=4, W=8. Source enters the left of (0, src_row),
	## the drain sits right of (COLS-1, dst_row).
	const COLS := 6
	const ROWS := 7
	const CELL := 100.0
	const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var grid: Array = []
	var src_row: int = 0
	var dst_row: int = 0
	var flow: Dictionary = {}
	var solved: int = 0
	var spin: Dictionary = {}
	var win_wait: float = 0.0

	func start(seed: int) -> void:
		super.start(seed)
		time_left = 90.0
		_new_puzzle()

	static func rot(m: int) -> int:
		return ((m << 1) | (m >> 3)) & 15

	func _origin() -> Vector2:
		return Vector2(360.0 - CELL * COLS * 0.5, AREA.position.y + 120.0)

	func _new_puzzle() -> void:
		grid.clear()
		for i in range(COLS * ROWS):
			grid.append(0)
		src_row = rng.randi_range(0, ROWS - 1)
		var path := _walk()
		dst_row = path[path.size() - 1].y
		for i in range(path.size()):
			var c: Vector2i = path[i]
			var m := 0
			m |= _dir_bit(path[i - 1] - c) if i > 0 else 8
			m |= _dir_bit(path[i + 1] - c) if i < path.size() - 1 else 2
			grid[c.y * COLS + c.x] = m
		var shapes := [5, 10, 3, 6, 12, 9, 7, 11, 13, 14]
		for i in range(grid.size()):
			if int(grid[i]) == 0:
				grid[i] = shapes[rng.randi_range(0, shapes.size() - 1)]
			for k in range(rng.randi_range(1, 3)):
				grid[i] = rot(int(grid[i]))
		_update_flow()
		if flow.has(-1):
			grid[src_row * COLS] = rot(int(grid[src_row * COLS]))
			_update_flow()

	func _dir_bit(d: Vector2i) -> int:
		for k in range(4):
			if DIRS[k] == d:
				return 1 << k
		return 0

	## Random self-avoiding walk from the left column to the right column.
	func _walk() -> Array:
		for attempt in range(200):
			var path: Array = [Vector2i(0, src_row)]
			var seen := {Vector2i(0, src_row): true}
			var ok := false
			for step in range(60):
				var cur: Vector2i = path[path.size() - 1]
				if cur.x == COLS - 1 and rng.randf() < 0.5:
					ok = true
					break
				var opts: Array = []
				for d in DIRS:
					var n: Vector2i = cur + d
					if n.x >= 0 and n.x < COLS and n.y >= 0 and n.y < ROWS and not seen.has(n):
						opts.append(n)
						if d.x == 1:
							opts.append(n)
				if opts.is_empty():
					break
				var nxt: Vector2i = opts[rng.randi_range(0, opts.size() - 1)]
				path.append(nxt)
				seen[nxt] = true
			if ok or (path[path.size() - 1] as Vector2i).x == COLS - 1:
				return path
		var line: Array = []
		for x in range(COLS):
			line.append(Vector2i(x, src_row))
		return line

	func _update_flow() -> void:
		flow.clear()
		if int(grid[src_row * COLS]) & 8 == 0:
			return
		var queue: Array = [Vector2i(0, src_row)]
		flow[src_row * COLS] = 0
		while not queue.is_empty():
			var c: Vector2i = queue.pop_front()
			var m := int(grid[c.y * COLS + c.x])
			for k in range(4):
				if m & (1 << k) == 0:
					continue
				var n: Vector2i = c + DIRS[k]
				if c.x == COLS - 1 and k == 1 and c.y == dst_row:
					flow[-1] = true
					continue
				if n.x < 0 or n.x >= COLS or n.y < 0 or n.y >= ROWS:
					continue
				var nm := int(grid[n.y * COLS + n.x])
				if nm & (1 << ((k + 2) % 4)) == 0:
					continue
				var idx := n.y * COLS + n.x
				if not flow.has(idx):
					flow[idx] = int(flow[c.y * COLS + c.x]) + 1
					queue.append(n)

	func update(dt: float) -> void:
		for k in spin.keys():
			spin[k] = maxf(0.0, float(spin[k]) - dt * 8.0)
		if win_wait > 0.0:
			win_wait -= dt
			if win_wait <= 0.0:
				_new_puzzle()

	func tap(p: Vector2) -> void:
		if win_wait > 0.0:
			return
		var local := p - _origin()
		var cx := int(floorf(local.x / CELL))
		var cy := int(floorf(local.y / CELL))
		if cx < 0 or cx >= COLS or cy < 0 or cy >= ROWS:
			return
		var i := cy * COLS + cx
		grid[i] = rot(int(grid[i]))
		spin[i] = 1.0
		_update_flow()
		if flow.has(-1):
			solved += 1
			var pts := 50 + int(time_left)
			score += pts
			time_left += 8.0
			pop(Vector2(360, _origin().y - 40.0), "CONNECTED! +%d" % pts, Color("7affd0"))
			win_wait = 1.1

	func _pipe(ci: CanvasItem, c: Vector2, m: int, col: Color, w: float) -> void:
		for k in range(4):
			if m & (1 << k) != 0:
				var d := Vector2(DIRS[k])
				var a := c - Vector2(w, w) * 0.5
				var r := Rect2(a, Vector2(w, w))
				r = r.expand(c + d * CELL * 0.5 - Vector2(w * 0.5, w * 0.5) * Vector2(absf(d.y), absf(d.x)))
				r = r.expand(c + d * CELL * 0.5 + Vector2(w * 0.5, w * 0.5) * Vector2(absf(d.y), absf(d.x)))
				ci.draw_rect(r, col)

	func draw(ci: CanvasItem) -> void:
		texts.clear()
		bg(ci, Color("0a0c12"), Color("16201a"))
		var o := _origin()
		var board := Rect2(o, Vector2(COLS * CELL, ROWS * CELL))
		ci.draw_rect(board.grow(10.0), Color("0c0810"))
		for y in range(ROWS):
			for x in range(COLS):
				var i := y * COLS + x
				var r := Rect2(o + Vector2(x, y) * CELL, Vector2(CELL, CELL))
				ci.draw_rect(r, Color("0c0810"))
				ci.draw_rect(r.grow(-3.0), Color("3a3248") if (x + y) % 2 == 0 else Color("332c40"))
				ci.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(CELL - 6.0, 4.0)), Color("4a4260"))
				var c := r.get_center() + Vector2(0, -float(spin.get(i, 0.0)) * 6.0)
				var m := int(grid[i])
				var wet := flow.has(i)
				_pipe(ci, c, m, Color("0c0810"), 32.0)
				_pipe(ci, c, m, Color("c88a4a") if not wet else Color("2aa07a"), 22.0)
				_pipe(ci, c, m, Color("e8b070") if not wet else Color("5ae0b0"), 6.0)
				if wet:
					var pulse := 0.5 + 0.5 * sin(t * 6.0 - float(flow[i]) * 0.8)
					_pipe(ci, c, m, Color(0.48, 1.0, 0.82, 0.55 + 0.4 * pulse), 10.0)
				ci.draw_rect(Rect2(c - Vector2(14, 14), Vector2(28, 28)), Color("0c0810"))
				ci.draw_rect(Rect2(c - Vector2(10, 10), Vector2(20, 20)), Color("a06a30") if not wet else Color("7affd0"))
		var sp := o + Vector2(-8.0, (float(src_row) + 0.5) * CELL)
		ci.draw_rect(Rect2(sp + Vector2(-40, -12), Vector2(48, 24)), Color("2a8a6a"))
		DarkArt.prop(ci, "cauldron", sp + Vector2(-22, 36), 1.6, t, Color("7affd0"), 0.0)
		var dp := o + Vector2(COLS * CELL + 8.0, (float(dst_row) + 0.5) * CELL)
		ci.draw_rect(Rect2(dp + Vector2(-8, -12), Vector2(48, 24)), Color("2a8a6a") if flow.has(-1) else Color("6a5a48"))
		DarkArt.prop(ci, "skull", dp + Vector2(26, 18), 2.0, t, Color.WHITE, 0.0)
		if flow.has(-1):
			DarkArt.glow(ci, dp + Vector2(26, 0), 50.0, Color("7affd0"), 0.6)
		texts.append([Vector2(0, AREA.position.y + 50.0), "Solved %d" % solved, HORIZONTAL_ALIGNMENT_CENTER, 720.0, 30, Color("e8d8ff")])
		draw_pops()
