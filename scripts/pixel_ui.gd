class_name PixelUI
extends RefCounted
## Pixel-art UI kit: 9-slice bevel boxes generated at 3x scale and a set of
## hand-authored 10x10 bitmap icons. No image files needed.

const PX := 3

const PALETTE := {
	".": Color(0, 0, 0, 0),
	"k": Color("0c0810"), "w": Color("f4ecff"), "g": Color("8a8098"), "d": Color("4a4256"),
	"y": Color("ffd84a"), "o": Color("e08a20"), "b": Color("4aa8ff"), "B": Color("1e4a8a"),
	"r": Color("e02838"), "R": Color("7a0a18"), "G": Color("6ad06a"), "D": Color("2a6a30"),
	"p": Color("b070ff"), "P": Color("5a2a8a"), "n": Color("8a5a2a"), "N": Color("4a2a14"),
	"c": Color("7affd0"), "s": Color("c8c0d0"), "f": Color("ff7a2a"),
}

const ICONS := {
	"coin": [
		"..kkkkkk..", ".kyyyyyyk.", "kyyoyyyyok", "kyoyyyyyyk", "kyoyyyyyyk",
		"kyoyyyyyyk", "kyoyyyyyyk", "kyyyyyyyok", ".koooooook", "..kkkkkk.."],
	"shard": [
		"....kk....", "...kcck...", "..kcwcck..", ".kcwccccck", "kcccccccck",
		".kccccccBk", "..kcccBk..", "...kcBk...", "....kk....", ".........."],
	"torch": [
		"....yy....", "...yffy...", "...fyyf...", "....ff....", "...kNNk...",
		"...kNNk...", "...knnk...", "...knnk...", "...knnk...", "...kkkk..."],
	"mana": [
		"....kk....", "...kbbk...", "..kbwbbk..", ".kbwbbbbk.", "kbbbbbbbbk",
		".kbbbbbBk.", "..kbbbBk..", "...kbBk...", "....kk....", ".........."],
	"blood": [
		"....kk....", "...krrk...", "...krrk...", "..krrrrk..", ".krwrrrrk.",
		".krwrrrrk.", "krrrrrrrRk", "krrrrrrRRk", ".kRRRRRRk.", "..kkkkkk.."],
	"person": [
		"...kkkk...", "..kssssk..", "..kssssk..", "..kssssk..", "...kkkk...",
		"..kppppk..", ".kppppppk.", ".kppppppk.", ".kppppppk.", ".kkkkkkkk."],
	"hammer": [
		".kkkkkk...", "kggggggk..", "kgwwgggk..", ".kkkngkk..", "....knk...",
		"....knk...", "....knk...", "....knk...", "....knk...", "....kkk..."],
	"shovel": [
		"....kk....", "....kn....", "....kn....", "....kn....", "....kn....",
		"...kggk...", "..kgwggk..", "..kggggk..", "...kggk...", "....kk...."],
	"sword": [
		"........kk", ".......kwk", "......kwk.", ".....kwk..", "k...kwk...",
		"kk.kwk....", ".kkwk.....", "..kyk.....", ".kykkk....", "kkk......."],
	"sprout": [
		"..kk..kk..", ".kGGkkGGk.", ".kGGGGGGk.", "..kkGGkk..", "....kG....",
		"....kG....", ".kkkkkkkk.", "kNNNNNNNNk", "kNnNNnNNNk", ".kkkkkkkk."],
	"cauldron": [
		"..G..G....", "...G..G...", ".kkkkkkkk.", "kGGGGGGGGk", "kddddddddk",
		"kddddddddk", "kddddddddk", ".kddddddk.", "..kkkkkk..", ".fyf.fyf.."],
	"bag": [
		"...kkkk...", "..kn..nk..", "..kkkkkk..", ".knnnnnnk.", "knnnyynnnk",
		"knnnyynnnk", "knnnnnnnnk", "knnnnnnnnk", ".kNNNNNNk.", "..kkkkkk.."],
	"market": [
		"kkkkkkkkkk", "krwrwrwrwk", "kkkkkkkkkk", ".kn....nk.", ".kn.yy.nk.",
		".kn.yy.nk.", ".kn....nk.", "kkkkkkkkkk", "knnnnnnnnk", "kkkkkkkkkk"],
	"book": [
		"kkkkkkkkk.", "kpppkpppk.", "kpwpkpwpk.", "kpppkpppk.", "kpwpkpwpk.",
		"kpppkpppk.", "kpppkpppk.", "kPPPkPPPk.", "kkkkkkkkk.", ".........."],
	"zoom": [
		"..kkkk....", ".kwssk....", "kwsssk....", "ksssssk...", "ksssssk...",
		".kssssk...", "..kkkkkk..", "......kgk.", ".......kgk", "........kk"],
	"menu": [
		"..........", "kkkkkkkkkk", "kwwwwwwwwk", "kkkkkkkkkk", "..........",
		"kkkkkkkkkk", "kwwwwwwwwk", "kkkkkkkkkk", "kwwwwwwwwk", "kkkkkkkkkk"],
	"pumpkin": [
		"....kGk...", "...kkGkk..", ".kkoookkk.", "kooyoooyok", "kooooooooo", "kooyooyook", "koooyyoook", "kooooooooo", ".kooooook.", "..kkkkkk.."],
	"berry": [
		"....kGk...", "...kGGk...", "..kGk.k...", ".kpk.kpk..", "kpwpkkpwpk", "kpppkkpppk", ".kpk..kpk.", "..k.kpk.k.", "...kpwpk..", "....kkk..."],
	"wheat": [
		"....ky....", "...kyyk...", "..kyykyk..", "...kyyk...", "..kyykyk..", "...kyyk...", "....kGk...", "....kGk...", "....kGk...", "....kkk..."],
	"potato": [
		"..........", "..kkkkk...", ".knnnnnk..", "knnwnnnnk.", "knnnnnwnnk", "knnnnnnnnk", ".knnwnnnk.", "..knnnnk..", "...kkkk...", ".........."],
	"pepper": [
		"......kGk.", ".....kGGk.", "....kwwk..", "...kwwwk..", "..kwwwwk..", ".kwwkwwk..", ".kwwwwk...", "kwwwwk....", "kwkwk.....", ".kk......."],
	"bowl": [
		"..k.k.k...", "...k.k....", "kkkkkkkkkk", "kooooooooo", "kwkkkkkkwk", ".kwwwwwwk.", ".knnnnnnk.", "..knnnnk..", "...kkkk...", ".........."],
	"cup": [
		"...k.k....", "....k.....", ".kkkkkkk..", ".kooooookk", ".kwwwwwkwk", ".kwwwwwkwk", ".kwwwwwkk.", "..kwwwk...", ".kkkkkkk..", ".........."],
	"pie": [
		"..........", "...kkkk...", ".kkooookk.", "kooyooyook", "kooooooooo", "kwkwkwkwkk", "knnnnnnnnk", ".knnnnnnk.", "..kkkkkk..", ".........."],
	"bread": [
		"..........", "..kkkkkk..", ".kyyyyyyk.", "kyykyykyyk", "kyyyyyyyyk", "knnnnnnnnk", "knnnnnnnnk", ".kkkkkkkk.", "..........", ".........."],
	"candy": [
		"...kkkk...", "..kwwwwk..", ".kwkwwkwk.", ".kwwwwwwk.", ".kwkkkkwk.", "..kwwwwk..", "...kkkk...", "...krwk...", "...kwrk...", "...kkkk..."],
	"arcade": [
		"....kk....", "...kwrk...", "...krrk...", "....kk....", "....kk....",
		"kkkkkkkkkk", "kPPPPPPyyk", "kPrPPPPyyk", "kPPPPPPPPk", "kkkkkkkkkk"],
	"star": [
		"....kk....", "...kyyk...", "kkkkyykkkk", "kyyyyyyyyk", ".kyyyyyyk.",
		"..kyyyyk..", ".kyykkyyk.", ".kyk..kyk.", "kkk....kkk", ".........."],
	"gargoyle": [
		"k........k", "kk.kkkk.kk", ".kkggggkk.", "..kgrgrk..", "..kggggk..",
		"..kgkkgk..", ".kggggggk.", "kgg.gg.ggk", "kk..kk..kk", ".........."],
	"lift": [
		"....kk....", "...kwwk...", "..kwwwwk..", "...kwwk...", "kkkkkkkkkk",
		"kssssssssk", "...kwwk...", "..kwwwwk..", "...kwwk...", "....kk...."],
	"scroll": [
		".kkkkkkkk.", "kssssssssk", ".kwwwwwwk.", ".kwddddwk.", ".kwwwwwwk.",
		".kwddddwk.", ".kwwwwwwk.", ".kwddwwwk.", "kssssssssk", ".kkkkkkkk."],
	"skull": [
		"..kkkkkk..", ".kwwwwwwk.", "kwwwwwwwwk", "kwkkwwkkwk", "kwkkwwkkwk",
		"kwwwkkwwwk", ".kwwwwwwk.", "..kwkwkk..", "..kkkkkk..", ".........."],
	"flask": [
		"...kkkk...", "....ks....", "....ks....", "...kssk...", "..ksssssk.",
		".kpppppppk", "kpwpppppPk", "kpppppppPk", ".kPPPPPPk.", "..kkkkkk.."],
	"relic": [
		"....kk....", "...kyyk...", "..kyppyk..", ".kyppppyk.", "kyppwppPyk",
		".kyppppyk.", "..kyPPyk..", "...kyyk...", "....kk....", ".........."],
	"seed": [
		"..........", "....kk....", "...kNNk...", "..kNnnNk..", "..knnnnk..",
		"..knnnNk..", "...kNNk...", "....kk....", "..........", ".........."],
	"orb": [
		"...kkkk...", "..kppppk..", ".kpwpppPk.", "kppwppppPk", "kppppppppk",
		"kppppppPPk", ".kpppPPPk.", "..kPPPPk..", "...kkkk...", ".........."],
	"bone": [
		".kk....kk.", "kwwk..kwwk", "kwwwkkwwwk", ".kwwwwwwk.", "..kwwwwk..",
		"..kwwwwk..", ".kwwwwwwk.", "kwwwkkwwwk", "kwwk..kwwk", ".kk....kk."],
	"leaf": [
		"......kkk.", "....kkGGk.", "...kGGGGk.", "..kGGwGGk.", ".kGGwGGk..",
		".kGwGGk...", "kGwGGk....", "kwkkk.....", "kk........", ".........."],
}

static func icon(ci: CanvasItem, name: String, pos: Vector2, px: float = PX, tint: Color = Color.WHITE) -> void:
	var rows: Array = ICONS.get(name, ICONS["orb"])
	for y in range(rows.size()):
		var row := String(rows[y])
		for x in range(row.length()):
			var ch := row[x]
			if ch == ".":
				continue
			var c: Color = PALETTE.get(ch, Color.MAGENTA)
			if tint != Color.WHITE and ch != "k" and ch != "w":
				c = c * tint
			ci.draw_rect(Rect2(pos + Vector2(x, y) * px, Vector2(px, px)), c)

## Item icon: shape icon tinted with the item's colour plus a rarity frame.
static func item_icon(ci: CanvasItem, item: Dictionary, pos: Vector2, px: float = PX) -> void:
	var rarity := int(item.get("rarity", 0))
	var frame := Color(Alchemy.RARITY_COLORS[rarity])
	var size := 10.0 * px + px * 4.0
	ci.draw_rect(Rect2(pos, Vector2(size, size)), Color("0c0810"))
	ci.draw_rect(Rect2(pos + Vector2(px, px), Vector2(size - 2.0 * px, size - 2.0 * px)), frame.darkened(0.55))
	ci.draw_rect(Rect2(pos + Vector2(px, px), Vector2(size - 2.0 * px, px)), frame)
	ci.draw_rect(Rect2(pos + Vector2(px, px), Vector2(px, size - 2.0 * px)), frame)
	var shape := String(item.get("shape", "orb"))
	var key := shape
	match shape:
		"drop": key = "blood"
		"crystal": key = "mana"
		"dust": key = "orb"
		"ingot": key = "hammer"
		"feather": key = "leaf"
		"eye": key = "orb"
		"cloth": key = "scroll"
		"fang": key = "bone"
		"heart": key = "orb"
		"crown": key = "relic"
	var tint := Color(String(item.get("color", "#ffffff")))
	_tinted_icon(ci, key, pos + Vector2(2.0 * px, 2.0 * px), px, tint)

static func _tinted_icon(ci: CanvasItem, name: String, pos: Vector2, px: float, tint: Color) -> void:
	var rows: Array = ICONS.get(name, ICONS["orb"])
	for y in range(rows.size()):
		var row := String(rows[y])
		for x in range(row.length()):
			var ch := row[x]
			if ch == ".":
				continue
			var c: Color
			if ch == "k":
				c = Color("0c0810")
			elif ch == "w":
				c = tint.lightened(0.6)
			else:
				var base: Color = PALETTE.get(ch, Color.WHITE)
				c = tint.darkened(clampf(0.7 - base.get_luminance(), 0.0, 0.6))
			ci.draw_rect(Rect2(pos + Vector2(x, y) * px, Vector2(px, px)), c)

## Generates a 9-slice pixel bevel box at 3x: rounded outline, soft top
## highlight, a lighter upper band and a shaded lower lip.
static func box(fill: Color, light: Color, dark: Color, outline: Color = Color("0c0810"), margin: int = 6) -> StyleBoxTexture:
	var key := "box%s%s%s%s" % [fill.to_html(), light.to_html(), dark.to_html(), outline.to_html()]
	var tex: ImageTexture = _tex_cache.get(key)
	if tex == null:
		var n := 10
		var img := Image.create(n * PX, n * PX, false, Image.FORMAT_RGBA8)
		for y in range(n):
			for x in range(n):
				var e := mini(mini(x, y), mini(n - 1 - x, n - 1 - y))
				var c := fill
				var cx := mini(x, n - 1 - x)
				var cy := mini(y, n - 1 - y)
				if cx == 0 and cy == 0:
					c = Color(0, 0, 0, 0)
				elif (cx == 0 and cy == 1) or (cx == 1 and cy == 0):
					c = outline
				elif e == 0:
					c = outline
				elif cx == 1 and cy == 1:
					c = light if y < n / 2 else dark
				elif y == 1:
					c = light
				elif y == n - 2:
					c = dark
				elif x == 1 or x == n - 2:
					c = light.lerp(fill, 0.5) if y < n / 2 else dark.lerp(fill, 0.4)
				elif y == 2:
					c = fill.lerp(light, 0.35)
				elif y == 3:
					c = fill.lerp(light, 0.15)
				elif y == n - 3:
					c = fill.lerp(dark, 0.35)
				img.fill_rect(Rect2i(x * PX, y * PX, PX, PX), c)
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.set_texture_margin(SIDE_LEFT, 3 * PX)
	sb.set_texture_margin(SIDE_RIGHT, 3 * PX)
	sb.set_texture_margin(SIDE_TOP, 4 * PX)
	sb.set_texture_margin(SIDE_BOTTOM, 3 * PX)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sb.set_content_margin(side, margin)
	return sb

## Ornate panel frame: violet double trim with gold corner studs set with a
## gem, like a fantasy inventory window.
static func frame(fill: Color = Color("15102a"), trim: Color = Color("8a5ad8"), gem: Color = Color("d890ff"), margin: int = 14) -> StyleBoxTexture:
	var key := "frame%s%s%s" % [fill.to_html(), trim.to_html(), gem.to_html()]
	var tex: ImageTexture = _tex_cache.get(key)
	if tex == null:
		var n := 16
		var ol := Color("080512")
		var gold := Color("f0c050")
		var gold_d := Color("8a5a1a")
		var img := Image.create(n * PX, n * PX, false, Image.FORMAT_RGBA8)
		for y in range(n):
			for x in range(n):
				var cx := mini(x, n - 1 - x)
				var cy := mini(y, n - 1 - y)
				var e := mini(cx, cy)
				var c := fill
				if e == 0:
					c = ol
				elif e == 1:
					c = trim.lightened(0.25) if (y < n / 2 and cy <= cx) or (x < n / 2 and cx <= cy) else trim.darkened(0.35)
				elif e == 2:
					c = trim.darkened(0.15)
				elif e == 3:
					c = ol
				elif e == 4:
					c = fill.lightened(0.08)
				# corner stud: gold disc with a gem
				var d := Vector2(float(cx) - 2.0, float(cy) - 2.0).length()
				if cx <= 5 and cy <= 5:
					if d <= 1.0:
						c = gem if (cx + cy) % 2 == 0 else gem.lightened(0.4)
					elif d <= 2.2:
						c = gold if (x < n / 2) == (y < n / 2) or y < n / 2 else gold_d
					elif d <= 3.0:
						c = ol
				if cx == 0 and cy == 0:
					c = Color(0, 0, 0, 0)
				img.fill_rect(Rect2i(x * PX, y * PX, PX, PX), c)
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sb.set_texture_margin(side, 6 * PX)
		sb.set_content_margin(side, margin)
	return sb

## Lets a finger drag scroll a list even when it starts on a card or button:
## children pass touches up to the ScrollContainer, which cancels the button
## press once the drag passes its deadzone.
static func touch_scroll(node: Node) -> void:
	for c in node.get_children():
		if c is Control:
			var ctl := c as Control
			if ctl.mouse_filter == Control.MOUSE_FILTER_STOP and not (ctl is ScrollContainer):
				ctl.mouse_filter = Control.MOUSE_FILTER_PASS
		touch_scroll(c)

## Screen cut-outs (camera hole, notch) and gesture bar, in this viewport's
## units: Vector2(top, bottom). On phones we keep at least a small margin.
static func safe_insets(node: Node) -> Vector2:
	var vis := node.get_viewport().get_visible_rect().size
	var win := Vector2(DisplayServer.window_get_size())
	if win.y <= 0.0:
		return Vector2.ZERO
	var k := vis.y / win.y
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var top := maxf(0.0, safe.position.y) * k
	var bottom := maxf(0.0, win.y - safe.end.y) * k
	if safe.size.y <= 0.0:
		top = 0.0
		bottom = 0.0
	if OS.has_feature("mobile"):
		top = maxf(top, 34.0)
		bottom = maxf(bottom, 6.0)
	return Vector2(top, bottom)

static var _tex_cache: Dictionary = {}

## Bitmap icon baked into a texture (for Buttons and TextureRects).
static func icon_texture(name: String, px: int = PX) -> ImageTexture:
	var key := "%s@%d" % [name, px]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var rows: Array = ICONS.get(name, ICONS["orb"])
	var img := Image.create(10 * px, 10 * px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(rows.size()):
		var row := String(rows[y])
		for x in range(row.length()):
			var ch := row[x]
			if ch == ".":
				continue
			img.fill_rect(Rect2i(x * px, y * px, px, px), PALETTE.get(ch, Color.MAGENTA))
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

## Replaces a button's text/icon with a centred group (icon + label), so the
## content sits exactly in the middle of the box, horizontally and vertically.
static func center_content(b: Button, text: String, icon_tex: Texture2D, font_size: int, vertical: bool = false) -> void:
	b.text = ""
	b.icon = null
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2 if vertical else 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_tex != null:
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(tr)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = text != ""
	box.add_child(l)
	cc.add_child(box)
	b.add_child(cc)
	b.set_meta("content_label", l)
	b.draw.connect(func() -> void:
		var want := box.get_combined_minimum_size() + Vector2(24, 14)
		if b.custom_minimum_size.x < want.x or b.custom_minimum_size.y < want.y:
			b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, want.x), maxf(b.custom_minimum_size.y, want.y))
		var col := b.get_theme_color("font_disabled_color") if b.disabled else b.get_theme_color("font_color")
		if b.has_theme_color_override("font_color") and not b.disabled:
			col = b.get_theme_color("font_color")
		l.add_theme_color_override("font_color", col)
		cc.modulate = Color(1, 1, 1, 0.55) if b.disabled else Color.WHITE)

static func set_button_text(b: Button, text: String) -> void:
	if b.has_meta("content_label"):
		var l: Label = b.get_meta("content_label")
		l.text = text
		l.visible = text != ""
	else:
		b.text = text
