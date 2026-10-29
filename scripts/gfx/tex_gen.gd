class_name TexGen
extends RefCounted
## Procedural surface textures. Every texture in the game comes from here:
## the repo holds no image files. Output is deterministic per (kind, seed).

const KINDS: Array[StringName] = [
	&"panel_facade", &"panel_side", &"asphalt", &"pavement", &"concrete", &"grass",
	&"brick", &"garage_door", &"tracksuit", &"bark", &"leaves", &"shop_sign", &"car_paint", &"coat", &"denim", &"police_paint", &"uniform", &"panel_facade_lit", &"face",
	&"number_plate",
]
const SIGN_TEXTS: Array[String] = ["VEČERKA", "TRAFIKA", "NONSTOP", "HERNA"]

## Facade tile: 256 px = 2 floors x 2 window bays, so each cell is 128 px.
const FACADE_SIZE := 256
const FACADE_CELL := 128
## Window inside the top-left cell; the other three cells repeat it.
const FACADE_WINDOW_RECT := Rect2i(20, 34, 88, 58)

const CURTAINS: Array[Color] = [
	Color("6b4a3a"), Color("8a7a52"), Color("4f5f6a"), Color("7a3e3e"),
	Color("5c6b47"), Color("9a8f7a"), Color("3d3a4a"),
]
## Period car colours: beige, light blue, red, white, ochre, mint.
const PAINT_COLORS: Array[Color] = [
	Color("c9b48a"), Color("8fb0c8"), Color("a8322a"), Color("e0ddd2"), Color("c08a2a"), Color("9cc4a4"),
]
const COATS: Array[Color] = [Color("3a3a44"), Color("4a3a2e"), Color("3c4636"), Color("5a5a5a"), Color("6b5440")]
## Skin tones; a face seed picks one with `seed % SKINS.size()`.
const SKINS: Array[Color] = [Color("d9a989"), Color("e3b896"), Color("c99474")]
const TRACKSUITS: Array[Color] = [
	Color("2b3f8c"), Color("6a1f5c"), Color("1f6b5a"), Color("8c2b2b"),
	Color("262626"), Color("3a5c8c"),
]

## 5x7 glyphs, rows top to bottom, bit 4 is the leftmost column.
const GLYPHS := {
	"A": [14, 17, 17, 31, 17, 17, 17], "C": [14, 17, 16, 16, 16, 17, 14],
	"E": [31, 16, 16, 30, 16, 16, 31], "F": [31, 16, 16, 30, 16, 16, 16],
	"H": [17, 17, 17, 31, 17, 17, 17], "I": [14, 4, 4, 4, 4, 4, 14],
	"K": [17, 18, 20, 24, 20, 18, 17], "L": [16, 16, 16, 16, 16, 16, 31], "N": [17, 25, 21, 19, 17, 17, 17],
	"O": [14, 17, 17, 17, 17, 17, 14], "P": [30, 17, 17, 30, 16, 16, 16],
	"R": [30, 17, 17, 30, 20, 18, 17], "S": [15, 16, 16, 14, 1, 1, 30],
	"T": [31, 4, 4, 4, 4, 4, 4], "V": [17, 17, 17, 17, 17, 10, 4],
}


static func make(kind: StringName, seed: int) -> Image:
	if not kind in KINDS:
		push_error("TexGen.make: unknown kind '%s', expected one of %s" % [kind, KINDS])
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, seed])
	var img: Image
	match kind:
		&"panel_facade": img = _panel_facade(rng)
		&"panel_side": img = _panel_side(rng)
		&"asphalt": img = _speckle(rng, 128, Color("3b3b3d"), 0.08, 0.03)
		&"pavement": img = _tiles(rng, 128, 4, Color("8d877c"), Color("5e5a53"))
		&"concrete": img = _speckle(rng, 128, Color("8f8c86"), 0.07, 0.05)
		&"grass": img = _speckle(rng, 128, Color("4e6b32"), 0.12, 0.0)
		&"brick": img = _brick(rng)
		&"garage_door": img = _garage_door(rng)
		&"tracksuit": img = _tracksuit(rng)
		&"bark": img = _stripes_vertical(rng, 64, Color("4a3b2c"), 0.15)
		&"leaves": img = _leaves(rng)
		&"shop_sign": img = _shop_sign(rng, SIGN_TEXTS[seed % SIGN_TEXTS.size()])
		&"car_paint": img = _car_paint(rng, PAINT_COLORS[seed % PAINT_COLORS.size()])
		&"coat": img = _coat(rng, COATS[seed % COATS.size()])
		&"denim": img = _denim(rng)
		&"police_paint": img = _police_paint(rng)
		&"panel_facade_lit": img = _panel_facade_lit(rng)
		&"uniform": img = _speckle(rng, 64, Color("5c6650"), 0.03, 0.03)
		&"face": img = _face(rng, SKINS[seed % SKINS.size()], seed / SKINS.size() % 2 == 1)
		&"number_plate": img = _number_plate(rng)
	img.generate_mipmaps()
	return img


## Smooth 2D value noise in [0, 1], tileable with period `cells`.
static func _value_noise(rng: RandomNumberGenerator, size: int, cells: int) -> PackedFloat32Array:
	var grid := PackedFloat32Array()
	grid.resize(cells * cells)
	for i in grid.size():
		grid[i] = rng.randf()
	var out := PackedFloat32Array()
	out.resize(size * size)
	var step := float(size) / float(cells)
	for y in size:
		for x in size:
			var fx := x / step
			var fy := y / step
			var x0 := int(fx) % cells
			var y0 := int(fy) % cells
			var x1 := (x0 + 1) % cells
			var y1 := (y0 + 1) % cells
			var tx := smoothstep(0.0, 1.0, fx - floorf(fx))
			var ty := smoothstep(0.0, 1.0, fy - floorf(fy))
			var top := lerpf(grid[y0 * cells + x0], grid[y0 * cells + x1], tx)
			var bottom := lerpf(grid[y1 * cells + x0], grid[y1 * cells + x1], tx)
			out[y * size + x] = lerpf(top, bottom, ty)
	return out


## Base colour with large blotches (`blotch`) and per-pixel grain (`grain`).
static func _speckle(rng: RandomNumberGenerator, size: int, base: Color, grain: float, blotch: float) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var noise := _value_noise(rng, size, 8)
	for y in size:
		for x in size:
			var v := (noise[y * size + x] - 0.5) * 2.0 * blotch + rng.randf_range(-grain, grain)
			img.set_pixel(x, y, Color(base.r + v, base.g + v, base.b + v))
	return img


static func _panel_facade(rng: RandomNumberGenerator) -> Image:
	var img := _speckle(rng, FACADE_SIZE, Color("b3aea3"), 0.04, 0.05)
	var joint := Color("7d796f")
	for cy in 2:
		for cx in 2:
			var origin := Vector2i(cx * FACADE_CELL, cy * FACADE_CELL)
			# Slab joints along the cell edges.
			img.fill_rect(Rect2i(origin, Vector2i(FACADE_CELL, 2)), joint)
			img.fill_rect(Rect2i(origin, Vector2i(2, FACADE_CELL)), joint)
			var win := Rect2i(FACADE_WINDOW_RECT.position + origin, FACADE_WINDOW_RECT.size)
			img.fill_rect(win.grow(3), Color("d8d4ca"))
			img.fill_rect(win, Color("1d2228"))
			# Curtains cover part of the glass; some flats have none.
			if rng.randf() < 0.75:
				var curtain := CURTAINS[rng.randi() % CURTAINS.size()].darkened(0.45)
				var w := int(win.size.x * rng.randf_range(0.25, 0.5))
				img.fill_rect(Rect2i(win.position, Vector2i(w, win.size.y)), curtain)
				img.fill_rect(Rect2i(win.end.x - w, win.position.y, w, win.size.y), curtain)
			# Window cross frame.
			img.fill_rect(Rect2i(win.position.x + win.size.x / 2 - 1, win.position.y, 3, win.size.y), Color("cfcac0"))
			img.fill_rect(Rect2i(win.position.x, win.position.y + 18, win.size.x, 3), Color("cfcac0"))
			# Rust and water streak under the sill.
			var streak_x := win.position.x + rng.randi_range(4, win.size.x - 8)
			var streak_len := rng.randi_range(8, 30)
			for s in streak_len:
				var px := Vector2i(streak_x, win.end.y + 4 + s)
				if px.y < origin.y + FACADE_CELL:
					img.set_pixelv(px, img.get_pixelv(px).darkened(0.25 * (1.0 - float(s) / streak_len)))
	return img


static func _panel_side(rng: RandomNumberGenerator) -> Image:
	var img := _speckle(rng, 128, Color("aaa59a"), 0.04, 0.06)
	var joint := Color("7d796f")
	for i in range(0, 128, 64):
		img.fill_rect(Rect2i(0, i, 128, 2), joint)
		img.fill_rect(Rect2i(i, 0, 2, 128), joint)
	return img


static func _tiles(rng: RandomNumberGenerator, size: int, count: int, base: Color, gap: Color) -> Image:
	var img := _speckle(rng, size, base, 0.05, 0.04)
	var step := size / count
	for i in count:
		img.fill_rect(Rect2i(0, i * step, size, 2), gap)
		img.fill_rect(Rect2i(i * step, 0, 2, size), gap)
	return img


static func _brick(rng: RandomNumberGenerator) -> Image:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	img.fill(Color("8f8a80"))
	var rows := 16
	var h := 128 / rows
	for r in rows:
		var offset := 8 if r % 2 == 1 else 0
		for c in range(-1, 8):
			var tone := Color("8a4a32").lightened(rng.randf_range(-0.1, 0.12))
			img.fill_rect(Rect2i(c * 16 + offset + 1, r * h + 1, 14, h - 2), tone)
	return img


static func _garage_door(rng: RandomNumberGenerator) -> Image:
	var paint: Color = [Color("4f6b4a"), Color("6b5a3a"), Color("4a5a6b"), Color("7a7a72")][rng.randi() % 4]
	var img := _speckle(rng, 128, paint, 0.03, 0.04)
	for y in range(0, 128, 8):
		img.fill_rect(Rect2i(0, y, 128, 2), paint.darkened(0.3))
	# Rust creeping up from the bottom edge.
	for x in 128:
		var height := rng.randi_range(0, 18)
		for y in range(128 - height, 128):
			img.set_pixel(x, y, Color("7a4a2a").lightened(rng.randf_range(-0.1, 0.1)))
	return img


static func _tracksuit(rng: RandomNumberGenerator) -> Image:
	var base := TRACKSUITS[rng.randi() % TRACKSUITS.size()]
	var img := _speckle(rng, 64, base, 0.03, 0.03)
	var stripe := Color("e8e8e8") if rng.randf() < 0.7 else Color("d8b830")
	# Two stripes of unequal width: three equal stripes is a real trademark.
	img.fill_rect(Rect2i(6, 0, 4, 64), stripe)
	img.fill_rect(Rect2i(13, 0, 1, 64), stripe)
	return img


static func _stripes_vertical(rng: RandomNumberGenerator, size: int, base: Color, amount: float) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for x in size:
		var v := rng.randf_range(-amount, amount)
		for y in size:
			var g := v + rng.randf_range(-0.04, 0.04)
			img.set_pixel(x, y, Color(base.r + g, base.g + g, base.b + g))
	return img


## A leaf cluster for crossed tree cards: opaque leaves on a clear background,
## densest in the middle so the card's edge never shows as a straight line.
static func _leaves(rng: RandomNumberGenerator) -> Image:
	var size := 128
	var base := Color("4b6c2e").lightened(rng.randf_range(-0.08, 0.08))
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	# Clear pixels keep the leaf colour so mipmaps don't fringe the edges dark.
	img.fill(Color(base, 0.0))
	for i in 900:
		var r := sqrt(rng.randf()) * size * 0.46
		var at := Vector2(size, size) / 2.0 + Vector2.from_angle(rng.randf() * TAU) * r
		var along := Vector2.from_angle(rng.randf() * TAU)
		# Lit leaves on top of the cluster, shaded ones below and towards the rim.
		var tone := base.lightened(0.25 * (1.0 - at.y / size)).darkened(0.35 * r / (size * 0.46) + rng.randf_range(0.0, 0.15))
		for t in range(-4, 5):
			for w in range(-1, 2):
				var px := Vector2i((at + along * t + along.orthogonal() * w * (1.0 - absf(t) / 5.0)).round())
				if px.x >= 0 and px.y >= 0 and px.x < size and px.y < size:
					img.set_pixelv(px, tone)
	return img


static func _shop_sign(rng: RandomNumberGenerator, text: String) -> Image:
	var bg: Color = [Color("1f3a6b"), Color("6b1f1f"), Color("2a2a2a"), Color("1f5a3a")][rng.randi() % 4]
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	img.fill(bg)
	var letters := text.replace("Č", "C")
	var scale := 4
	var advance := 6 * scale
	var x := (256 - letters.length() * advance) / 2
	var y := 128 - 7 * scale / 2
	for i in letters.length():
		var rows: Array = GLYPHS[letters[i]]
		for r in 7:
			for c in 5:
				if rows[r] & (16 >> c):
					img.fill_rect(Rect2i(x + c * scale, y + r * scale, scale, scale), Color("f2ead8"))
		# The hacek over the C in VEČERKA.
		if text[i] == "Č":
			img.fill_rect(Rect2i(x + scale, y - 3 * scale, scale, scale), Color("f2ead8"))
			img.fill_rect(Rect2i(x + 2 * scale, y - 2 * scale, scale, scale), Color("f2ead8"))
			img.fill_rect(Rect2i(x + 3 * scale, y - 3 * scale, scale, scale), Color("f2ead8"))
		x += advance
	return img


static func _car_paint(rng: RandomNumberGenerator, base: Color) -> Image:
	var img := _speckle(rng, 128, base, 0.025, 0.03)
	# Rust and road dirt along the sills.
	for x in 128:
		for y in range(116, 128):
			if rng.randf() < float(y - 112) / 16.0:
				img.set_pixel(x, y, Color("6e4a2e").lightened(rng.randf_range(-0.1, 0.1)))
	return img


static func _coat(rng: RandomNumberGenerator, base: Color) -> Image:
	var img := _speckle(rng, 64, base, 0.04, 0.03)
	# Front opening with buttons.
	img.fill_rect(Rect2i(31, 0, 2, 64), base.darkened(0.35))
	for y in range(6, 64, 14):
		img.fill_rect(Rect2i(34, y, 3, 3), Color("2a2622"))
	return img


static func _denim(rng: RandomNumberGenerator) -> Image:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var base := Color("3e5a80")
	for y in 64:
		for x in 64:
			# Diagonal twill weave.
			var v := 0.05 if (x + y) % 4 < 2 else -0.04
			v += rng.randf_range(-0.03, 0.03)
			img.set_pixel(x, y, Color(base.r + v, base.g + v, base.b + v))
	return img


## Off-white with a green band and the word POLICIE across it.
static func _police_paint(rng: RandomNumberGenerator) -> Image:
	var img := _speckle(rng, 256, Color("e4e2d8"), 0.02, 0.02)
	var green := Color("2f6b3a")
	var band_y := int(256 * 0.55) - 14
	img.fill_rect(Rect2i(0, band_y, 256, 28), green)
	var scale := 3
	var text := "POLICIE"
	var x := (256 - text.length() * 6 * scale) / 2
	for ch in text:
		var rows: Array = GLYPHS[ch]
		for r in 7:
			for c in 5:
				if rows[r] & (16 >> c):
					img.fill_rect(Rect2i(x + c * scale, band_y + 3 + r * scale, scale, scale), Color("e4e2d8"))
		x += 6 * scale
	return img


## Emission mask for facades: LIT_CELLS x LIT_CELLS windows, about a third of them
## glowing at night. It spans more windows than the 2 x 2 facade tile (the facade maps
## it through UV2), so the lit pattern neither repeats every second bay nor lights most windows.
const LIT_WINDOW_SHARE := 0.35
const LIT_CELLS := 8


## Window (cx, cy) of the lit mask, in pixels.
static func lit_window(cx: int, cy: int) -> Rect2i:
	var cell := FACADE_SIZE / LIT_CELLS
	var origin := Vector2i(cx * cell, cy * cell)
	return Rect2i(origin + FACADE_WINDOW_RECT.position * cell / FACADE_CELL, FACADE_WINDOW_RECT.size * cell / FACADE_CELL)


static func _panel_facade_lit(rng: RandomNumberGenerator) -> Image:
	var img := Image.create(FACADE_SIZE, FACADE_SIZE, false, Image.FORMAT_RGB8)
	img.fill(Color.BLACK)
	for cy in LIT_CELLS:
		for cx in LIT_CELLS:
			if rng.randf() < LIT_WINDOW_SHARE:
				img.fill_rect(lit_window(cx, cy), Color("ffd27a").darkened(rng.randf_range(0.0, 0.35)))
	return img


## Wraps the head ellipsoid: u runs once around with the nose at u = 0.5, v runs
## top to bottom, so the eye line sits just above the middle.
static func _face(rng: RandomNumberGenerator, skin: Color, stubble: bool) -> Image:
	var size := 128
	var img := _speckle(rng, size, skin, 0.015, 0.02)
	var px := func(u: float, v: float) -> Vector2i: return Vector2i(roundi(u * size), roundi(v * size))
	var blend := func(at: Vector2i, c: Color, a: float) -> void:
		if at.x >= 0 and at.y >= 0 and at.x < size and at.y < size:
			img.set_pixelv(at, img.get_pixelv(at).lerp(c, a))
	for y in size:
		for x in size:
			var u := float(x) / size
			var v := float(y) / size
			var front := clampf(1.0 - absf(u - 0.5) / 0.2, 0.0, 1.0)
			# Cheeks warmer, eye sockets and the underside of the jaw darker.
			blend.call(Vector2i(x, y), Color("c46a5a"), 0.18 * front * _bump(v, 0.56, 0.06) * _bump(absf(u - 0.5), 0.075, 0.03))
			blend.call(Vector2i(x, y), skin.darkened(0.3), 0.35 * _bump(v, 0.455, 0.025) * _bump(absf(u - 0.5), 0.06, 0.03))
			blend.call(Vector2i(x, y), skin.darkened(0.35), 0.5 * smoothstep(0.72, 0.95, v))
			if stubble and v > 0.6 and front > 0.2 and rng.randf() < 0.5:
				blend.call(Vector2i(x, y), Color("3a2c24"), 0.35 * front)
	for side: float in [-1.0, 1.0]:
		var eye: Vector2i = px.call(0.5 + side * 0.062, 0.465)
		img.fill_rect(Rect2i(eye.x - 3, eye.y - 1, 6, 3), Color("e8e2d8"))
		img.fill_rect(Rect2i(eye.x - 1, eye.y - 1, 3, 3), Color("3a3028"))
		img.fill_rect(Rect2i(eye.x - 3, eye.y - 2, 6, 1), skin.darkened(0.45))
		var brow: Vector2i = px.call(0.5 + side * 0.064, 0.43)
		img.fill_rect(Rect2i(brow.x - 4, brow.y - 1, 8, 2), Color("3a2a20"))
	var mouth: Vector2i = px.call(0.5, 0.635)
	img.fill_rect(Rect2i(mouth.x - 5, mouth.y, 10, 1), Color("7a3a34"))
	img.fill_rect(Rect2i(mouth.x - 4, mouth.y + 1, 8, 1), skin.darkened(0.2).lerp(Color("a85a50"), 0.5))
	return img


## 1 at `centre`, falling linearly to 0 at `centre` +- `width`.
static func _bump(x: float, centre: float, width: float) -> float:
	return maxf(0.0, 1.0 - absf(x - centre) / width)


## 5x7 digits and the dash for number plates, in the GLYPHS format.
const PLATE_GLYPHS := {
	"0": [14, 17, 19, 21, 25, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14], "2": [14, 17, 1, 2, 4, 8, 31],
	"3": [31, 2, 4, 2, 1, 17, 14], "4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 30, 1, 1, 17, 14],
	"6": [6, 8, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8], "8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 2, 12], "-": [0, 0, 0, 31, 0, 0, 0],
}
const PLATE_SIZE := Vector2i(128, 32)


## A period plate, 4:1: white "ABC 12-34" on black inside a thin white border.
static func _number_plate(rng: RandomNumberGenerator) -> Image:
	var ink := Color("e8e6dc")
	var img := Image.create(PLATE_SIZE.x, PLATE_SIZE.y, false, Image.FORMAT_RGB8)
	img.fill(ink)
	img.fill_rect(Rect2i(2, 2, PLATE_SIZE.x - 4, PLATE_SIZE.y - 4), Color("181818"))
	var letters: Array = GLYPHS.keys()
	var text := ""
	for i in 3:
		text += letters[rng.randi() % letters.size()]
	text += " %02d-%02d" % [rng.randi_range(10, 99), rng.randi_range(0, 99)]
	var scale := 2
	var advance := 6 * scale
	var x := (PLATE_SIZE.x - text.length() * advance + scale) / 2
	var y := (PLATE_SIZE.y - 7 * scale) / 2
	for ch in text:
		if ch == " ":
			x += advance
			continue
		var rows: Array = GLYPHS[ch] if GLYPHS.has(ch) else PLATE_GLYPHS[ch]
		for r in 7:
			for c in 5:
				if rows[r] & (16 >> c):
					img.fill_rect(Rect2i(x + c * scale, y + r * scale, scale, scale), ink)
		x += advance
	return img
