class_name UiIcons
extends RefCounted

## 100% procedural anti-aliased cartoon icons (ImageTexture) so every icon
## renders sharply and identically on Web (PC & Samsung BU8000 TV), Android,
## and Windows — zero OS emoji font dependencies or tofu boxes.

static var _cache: Dictionary = {}

static func get_icon(id: String, size := 48) -> ImageTexture:
	var key := id + "_" + str(size)
	if _cache.has(key):
		return _cache[key]
	var tex := _render_icon(id, size)
	_cache[key] = tex
	return tex

static func get_shape_icon(shape_id: String, col: Color, size := 96) -> ImageTexture:
	var key := "shape_" + shape_id + "_" + col.to_html(false) + "_" + str(size)
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var s := float(size)
	var dark := Color(0.06, 0.08, 0.14, 0.96)
	var hi := Color(1, 1, 1, 0.34)
	match shape_id:
		"circle":
			_fill_circle(img, 0.50 * s, 0.50 * s, 0.44 * s, dark)
			_fill_circle(img, 0.50 * s, 0.50 * s, 0.38 * s, col)
			_fill_ellipse(img, 0.38 * s, 0.32 * s, 0.14 * s, 0.09 * s, hi)
		"square":
			_fill_round_rect(img, 0.09 * s, 0.09 * s, 0.91 * s, 0.91 * s, 0.12 * s, dark)
			_fill_round_rect(img, 0.15 * s, 0.15 * s, 0.85 * s, 0.85 * s, 0.09 * s, col)
			_fill_round_rect(img, 0.21 * s, 0.21 * s, 0.54 * s, 0.34 * s, 0.05 * s, hi)
		"triangle":
			_fill_triangle(img, Vector2(0.50 * s, 0.06 * s), Vector2(0.05 * s, 0.90 * s), Vector2(0.95 * s, 0.90 * s), dark)
			_fill_triangle(img, Vector2(0.50 * s, 0.16 * s), Vector2(0.14 * s, 0.84 * s), Vector2(0.86 * s, 0.84 * s), col)
			_fill_ellipse(img, 0.44 * s, 0.44 * s, 0.07 * s, 0.11 * s, hi)
		"star":
			_fill_star(img, 0.50 * s, 0.52 * s, 0.47 * s, 0.22 * s, dark)
			_fill_star(img, 0.50 * s, 0.52 * s, 0.40 * s, 0.18 * s, col)
			_fill_star(img, 0.50 * s, 0.52 * s, 0.22 * s, 0.10 * s, hi)
		"heart":
			_fill_circle(img, 0.33 * s, 0.37 * s, 0.24 * s, dark)
			_fill_circle(img, 0.67 * s, 0.37 * s, 0.24 * s, dark)
			_fill_triangle(img, Vector2(0.10 * s, 0.44 * s), Vector2(0.90 * s, 0.44 * s), Vector2(0.50 * s, 0.92 * s), dark)
			_fill_circle(img, 0.33 * s, 0.37 * s, 0.19 * s, col)
			_fill_circle(img, 0.67 * s, 0.37 * s, 0.19 * s, col)
			_fill_triangle(img, Vector2(0.155 * s, 0.43 * s), Vector2(0.845 * s, 0.43 * s), Vector2(0.50 * s, 0.84 * s), col)
			_fill_ellipse(img, 0.31 * s, 0.30 * s, 0.09 * s, 0.06 * s, hi)
		"diamond":
			_fill_triangle(img, Vector2(0.50 * s, 0.05 * s), Vector2(0.10 * s, 0.50 * s), Vector2(0.90 * s, 0.50 * s), dark)
			_fill_triangle(img, Vector2(0.50 * s, 0.95 * s), Vector2(0.10 * s, 0.50 * s), Vector2(0.90 * s, 0.50 * s), dark)
			_fill_triangle(img, Vector2(0.50 * s, 0.13 * s), Vector2(0.18 * s, 0.50 * s), Vector2(0.82 * s, 0.50 * s), col)
			_fill_triangle(img, Vector2(0.50 * s, 0.87 * s), Vector2(0.18 * s, 0.50 * s), Vector2(0.82 * s, 0.50 * s), col)
			_fill_triangle(img, Vector2(0.50 * s, 0.22 * s), Vector2(0.28 * s, 0.48 * s), Vector2(0.50 * s, 0.48 * s), hi)
		_:
			_fill_circle(img, 0.50 * s, 0.50 * s, 0.40 * s, col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func make_icon_rect(id: String, px := 28) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = get_icon(id, maxi(px, 32))
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

# ---------------------------------------------------------------- SDF drawing helpers

static func _blend_px(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height() or col.a <= 0.002:
		return
	var dst := img.get_pixel(x, y)
	var sa := col.a
	var da := dst.a * (1.0 - sa)
	var oa := sa + da
	if oa <= 0.0001:
		return
	var out_c := Color(
		(col.r * sa + dst.r * da) / oa,
		(col.g * sa + dst.g * da) / oa,
		(col.b * sa + dst.b * da) / oa,
		oa
	)
	img.set_pixel(x, y, out_c)

static func _aa_alpha(dist: float) -> float:
	return clampf(0.5 - dist, 0.0, 1.0)

static func _fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var x0 := maxi(0, int(floor(cx - r - 1.5)))
	var y0 := maxi(0, int(floor(cy - r - 1.5)))
	var x1 := mini(img.get_width() - 1, int(ceil(cx + r + 1.5)))
	var y1 := mini(img.get_height() - 1, int(ceil(cy + r + 1.5)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - cy).length() - r
			var a := _aa_alpha(d) * col.a
			if a > 0.002:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))

static func _fill_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var x0 := maxi(0, int(floor(cx - rx - 1.5)))
	var y0 := maxi(0, int(floor(cy - ry - 1.5)))
	var x1 := mini(img.get_width() - 1, int(ceil(cx + rx + 1.5)))
	var y1 := mini(img.get_height() - 1, int(ceil(cy + ry + 1.5)))
	var rmin := minf(rx, ry)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var nx := (float(x) + 0.5 - cx) / maxf(0.001, rx)
			var ny := (float(y) + 0.5 - cy) / maxf(0.001, ry)
			var d := (Vector2(nx, ny).length() - 1.0) * rmin
			var a := _aa_alpha(d) * col.a
			if a > 0.002:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))

static func _fill_ring(img: Image, cx: float, cy: float, r_in: float, r_out: float, col: Color) -> void:
	var x0 := maxi(0, int(floor(cx - r_out - 1.5)))
	var y0 := maxi(0, int(floor(cy - r_out - 1.5)))
	var x1 := mini(img.get_width() - 1, int(ceil(cx + r_out + 1.5)))
	var y1 := mini(img.get_height() - 1, int(ceil(cy + r_out + 1.5)))
	var mid := (r_in + r_out) * 0.5
	var hw := (r_out - r_in) * 0.5
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := absf(Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - cy).length() - mid) - hw
			var a := _aa_alpha(d) * col.a
			if a > 0.002:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))

static func _fill_arc(img: Image, cx: float, cy: float, r_in: float, r_out: float, ang_start: float, ang_end: float, col: Color) -> void:
	var mid := (r_in + r_out) * 0.5
	var hw := (r_out - r_in) * 0.5
	var steps := maxi(10, int(absf(ang_end - ang_start) * mid * 1.4))
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a0 := lerpf(ang_start, ang_end, t0)
		var a1 := lerpf(ang_start, ang_end, t1)
		var p0 := Vector2(cx + cos(a0) * mid, cy + sin(a0) * mid)
		var p1 := Vector2(cx + cos(a1) * mid, cy + sin(a1) * mid)
		_fill_capsule(img, p0, p1, hw, col)

static func _fill_round_rect(img: Image, x0f: float, y0f: float, x1f: float, y1f: float, rad: float, col: Color) -> void:
	var x0 := maxi(0, int(floor(x0f - 1.5)))
	var y0 := maxi(0, int(floor(y0f - 1.5)))
	var x1 := mini(img.get_width() - 1, int(ceil(x1f + 1.5)))
	var y1 := mini(img.get_height() - 1, int(ceil(y1f + 1.5)))
	var cx := (x0f + x1f) * 0.5
	var cy := (y0f + y1f) * 0.5
	var bx := maxf(0.0, (x1f - x0f) * 0.5 - rad)
	var by := maxf(0.0, (y1f - y0f) * 0.5 - rad)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var qx := absf(float(x) + 0.5 - cx) - bx
			var qy := absf(float(y) + 0.5 - cy) - by
			var d := Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - rad
			var a := _aa_alpha(d) * col.a
			if a > 0.002:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))

static func _fill_capsule(img: Image, p0: Vector2, p1: Vector2, r: float, col: Color) -> void:
	var x0 := maxi(0, int(floor(minf(p0.x, p1.x) - r - 1.5)))
	var y0 := maxi(0, int(floor(minf(p0.y, p1.y) - r - 1.5)))
	var x1 := mini(img.get_width() - 1, int(ceil(maxf(p0.x, p1.x) + r + 1.5)))
	var y1 := mini(img.get_height() - 1, int(ceil(maxf(p0.y, p1.y) + r + 1.5)))
	var ba := p1 - p0
	var baba := maxf(0.0001, ba.dot(ba))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var pa := Vector2(float(x) + 0.5, float(y) + 0.5) - p0
			var h := clampf(pa.dot(ba) / baba, 0.0, 1.0)
			var d := (pa - ba * h).length() - r
			var a := _aa_alpha(d) * col.a
			if a > 0.002:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))

static func _sd_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> float:
	var e0 := b - a; var e1 := c - b; var e2 := a - c
	var v0 := p - a; var v1 := p - b; var v2 := p - c
	var pq0 := v0 - e0 * clampf(v0.dot(e0) / maxf(0.0001, e0.dot(e0)), 0.0, 1.0)
	var pq1 := v1 - e1 * clampf(v1.dot(e1) / maxf(0.0001, e1.dot(e1)), 0.0, 1.0)
	var pq2 := v2 - e2 * clampf(v2.dot(e2) / maxf(0.0001, e2.dot(e2)), 0.0, 1.0)
	var s := signf(e0.x * e2.y - e0.y * e2.x)
	var d0 := Vector2(pq0.dot(pq0), s * (v0.x * e0.y - v0.y * e0.x))
	var d1 := Vector2(pq1.dot(pq1), s * (v1.x * e1.y - v1.y * e1.x))
	var d2 := Vector2(pq2.dot(pq2), s * (v2.x * e2.y - v2.y * e2.x))
	var d := Vector2(minf(minf(d0.x, d1.x), d2.x), minf(minf(d0.y, d1.y), d2.y))
	return -sqrt(d.x) * signf(d.y)

static func _fill_triangle(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var x0 := maxi(0, int(floor(minf(minf(a.x, b.x), c.x) - 1.5)))
	var y0 := maxi(0, int(floor(minf(minf(a.y, b.y), c.y) - 1.5)))
	var x1 := mini(img.get_width() - 1, int(ceil(maxf(maxf(a.x, b.x), c.x) + 1.5)))
	var y1 := mini(img.get_height() - 1, int(ceil(maxf(maxf(a.y, b.y), c.y) + 1.5)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := _sd_triangle(Vector2(float(x) + 0.5, float(y) + 0.5), a, b, c)
			var al := _aa_alpha(d) * col.a
			if al > 0.002:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, al))

static func _fill_star(img: Image, cx: float, cy: float, r_out: float, r_in: float, col: Color) -> void:
	var center := Vector2(cx, cy)
	var pts: Array[Vector2] = []
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * PI / 5.0
		var r := r_out if i % 2 == 0 else r_in
		pts.append(center + Vector2(cos(ang) * r, sin(ang) * r))
	for i in range(10):
		_fill_triangle(img, center, pts[i], pts[(i + 1) % 10], col)

# ---------------------------------------------------------------- Icon catalog

static func _render_icon(id: String, size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var s := float(size)
	var dark := Color(0.06, 0.08, 0.14, 0.96)
	var white := Color(1, 1, 1, 1)

	if id.begins_with("animal_"):
		_draw_animal(img, s, id.substr(7))
	else:
		match id:
			"flag":
				_fill_capsule(img, Vector2(0.22 * s, 0.16 * s), Vector2(0.22 * s, 0.88 * s), 0.065 * s, dark)
				_fill_capsule(img, Vector2(0.22 * s, 0.16 * s), Vector2(0.22 * s, 0.88 * s), 0.04 * s, Color(0.92, 0.94, 0.98))
				_fill_circle(img, 0.22 * s, 0.14 * s, 0.065 * s, Color(1.0, 0.84, 0.16))
				_fill_round_rect(img, 0.24 * s, 0.14 * s, 0.88 * s, 0.60 * s, 0.05 * s, dark)
				var cols := 4
				var rows := 3
				var fx0 := 0.27 * s; var fy0 := 0.17 * s
				var cw := (0.58 * s) / float(cols)
				var ch := (0.40 * s) / float(rows)
				for r in range(rows):
					for c in range(cols):
						var is_w := (r + c) % 2 == 0
						var fc := white if is_w else Color(0.10, 0.12, 0.18)
						_fill_round_rect(img, fx0 + c * cw, fy0 + r * ch, fx0 + (c + 1) * cw, fy0 + (r + 1) * ch, 0.0, fc)
			"palm":
				_fill_circle(img, 0.76 * s, 0.24 * s, 0.14 * s, Color(1.0, 0.84, 0.16))
				_fill_capsule(img, Vector2(0.46 * s, 0.86 * s), Vector2(0.50 * s, 0.42 * s), 0.08 * s, Color(0.56, 0.36, 0.18))
				_fill_capsule(img, Vector2(0.46 * s, 0.86 * s), Vector2(0.50 * s, 0.42 * s), 0.055 * s, Color(0.68, 0.45, 0.24))
				var leaf_c := Color(0.24, 0.78, 0.26)
				var leaf_d := Color(0.14, 0.56, 0.18)
				var top := Vector2(0.50 * s, 0.40 * s)
				for pair in [[0.14, 0.34], [0.22, 0.56], [0.84, 0.34], [0.76, 0.56], [0.46, 0.14]]:
					var tip := Vector2(pair[0] * s, pair[1] * s)
					_fill_capsule(img, top, tip, 0.085 * s, leaf_d)
					_fill_capsule(img, top, tip, 0.058 * s, leaf_c)
				_fill_circle(img, 0.44 * s, 0.45 * s, 0.055 * s, Color(0.44, 0.26, 0.12))
				_fill_circle(img, 0.56 * s, 0.45 * s, 0.055 * s, Color(0.44, 0.26, 0.12))
			"snow":
				var c := Vector2(0.5 * s, 0.5 * s)
				for i in range(3):
					var ang := float(i) * PI / 3.0
					var dir := Vector2(cos(ang), sin(ang))
					_fill_capsule(img, c - dir * 0.36 * s, c + dir * 0.36 * s, 0.075 * s, Color(0.26, 0.66, 0.96))
					_fill_capsule(img, c - dir * 0.36 * s, c + dir * 0.36 * s, 0.045 * s, Color(0.92, 0.98, 1.0))
				for i in range(6):
					var ang := float(i) * PI / 3.0
					var dir := Vector2(cos(ang), sin(ang))
					var tip := c + dir * 0.24 * s
					var a1 := Vector2(cos(ang + 0.7), sin(ang + 0.7)) * 0.11 * s
					var a2 := Vector2(cos(ang - 0.7), sin(ang - 0.7)) * 0.11 * s
					_fill_capsule(img, tip, tip + a1, 0.032 * s, Color(0.88, 0.97, 1.0))
					_fill_capsule(img, tip, tip + a2, 0.032 * s, Color(0.88, 0.97, 1.0))
				_fill_circle(img, 0.5 * s, 0.5 * s, 0.095 * s, Color(0.95, 0.99, 1.0))
			"kart_classic":
				_fill_round_rect(img, 0.12 * s, 0.42 * s, 0.88 * s, 0.68 * s, 0.09 * s, dark)
				_fill_round_rect(img, 0.15 * s, 0.45 * s, 0.85 * s, 0.65 * s, 0.07 * s, Color(0.92, 0.18, 0.14))
				_fill_round_rect(img, 0.30 * s, 0.26 * s, 0.62 * s, 0.48 * s, 0.08 * s, Color(1.0, 0.84, 0.16))
				_fill_round_rect(img, 0.50 * s, 0.30 * s, 0.60 * s, 0.44 * s, 0.04 * s, Color(0.62, 0.88, 1.0))
				for wx in [0.28, 0.72]:
					_fill_circle(img, wx * s, 0.68 * s, 0.15 * s, Color(0.10, 0.11, 0.15))
					_fill_circle(img, wx * s, 0.68 * s, 0.075 * s, Color(1.0, 0.84, 0.16))
			"kart_buggy":
				_fill_circle(img, 0.50 * s, 0.52 * s, 0.28 * s, dark)
				_fill_ellipse(img, 0.50 * s, 0.50 * s, 0.27 * s, 0.22 * s, Color(0.20, 0.60, 0.98))
				_fill_ellipse(img, 0.50 * s, 0.36 * s, 0.16 * s, 0.11 * s, Color(0.76, 0.92, 1.0))
				_fill_circle(img, 0.73 * s, 0.48 * s, 0.07 * s, Color(1.0, 0.94, 0.45))
				for wx in [0.27, 0.73]:
					_fill_circle(img, wx * s, 0.68 * s, 0.15 * s, Color(0.10, 0.11, 0.15))
					_fill_circle(img, wx * s, 0.68 * s, 0.075 * s, Color(1.0, 0.84, 0.16))
			"play":
				_fill_triangle(img, Vector2(0.22 * s, 0.12 * s), Vector2(0.22 * s, 0.88 * s), Vector2(0.88 * s, 0.50 * s), dark)
				_fill_triangle(img, Vector2(0.27 * s, 0.20 * s), Vector2(0.27 * s, 0.80 * s), Vector2(0.79 * s, 0.50 * s), white)
			"watch":
				for ex in [0.30, 0.70]:
					_fill_ellipse(img, ex * s, 0.50 * s, 0.20 * s, 0.26 * s, dark)
					_fill_ellipse(img, ex * s, 0.50 * s, 0.165 * s, 0.22 * s, white)
					_fill_circle(img, (ex + 0.03) * s, 0.52 * s, 0.09 * s, Color(0.16, 0.46, 0.88))
					_fill_circle(img, (ex + 0.03) * s, 0.52 * s, 0.055 * s, dark)
					_fill_circle(img, (ex - 0.01) * s, 0.46 * s, 0.032 * s, white)
			"steer":
				_fill_ring(img, 0.5 * s, 0.5 * s, 0.26 * s, 0.44 * s, dark)
				_fill_ring(img, 0.5 * s, 0.5 * s, 0.29 * s, 0.41 * s, white)
				_fill_capsule(img, Vector2(0.20 * s, 0.50 * s), Vector2(0.80 * s, 0.50 * s), 0.05 * s, white)
				_fill_capsule(img, Vector2(0.50 * s, 0.50 * s), Vector2(0.50 * s, 0.82 * s), 0.05 * s, white)
				_fill_circle(img, 0.5 * s, 0.5 * s, 0.11 * s, Color(1.0, 0.84, 0.18))
			"pause":
				for bx in [0.22, 0.56]:
					_fill_round_rect(img, bx * s, 0.14 * s, (bx + 0.22) * s, 0.86 * s, 0.06 * s, dark)
					_fill_round_rect(img, (bx + 0.035) * s, 0.18 * s, (bx + 0.185) * s, 0.82 * s, 0.045 * s, white)
			"sound_on":
				_fill_round_rect(img, 0.12 * s, 0.36 * s, 0.32 * s, 0.64 * s, 0.05 * s, white)
				_fill_triangle(img, Vector2(0.26 * s, 0.38 * s), Vector2(0.52 * s, 0.16 * s), Vector2(0.52 * s, 0.84 * s), white)
				_fill_triangle(img, Vector2(0.26 * s, 0.62 * s), Vector2(0.52 * s, 0.16 * s), Vector2(0.52 * s, 0.84 * s), white)
				_fill_arc(img, 0.50 * s, 0.50 * s, 0.12 * s, 0.20 * s, -0.85, 0.85, Color(0.62, 0.92, 1.0))
				_fill_arc(img, 0.50 * s, 0.50 * s, 0.26 * s, 0.34 * s, -0.88, 0.88, white)
			"sound_off":
				_fill_round_rect(img, 0.12 * s, 0.36 * s, 0.32 * s, 0.64 * s, 0.05 * s, Color(0.84, 0.86, 0.92))
				_fill_triangle(img, Vector2(0.26 * s, 0.38 * s), Vector2(0.50 * s, 0.18 * s), Vector2(0.50 * s, 0.82 * s), Color(0.84, 0.86, 0.92))
				_fill_triangle(img, Vector2(0.26 * s, 0.62 * s), Vector2(0.50 * s, 0.18 * s), Vector2(0.50 * s, 0.82 * s), Color(0.84, 0.86, 0.92))
				_fill_capsule(img, Vector2(0.60 * s, 0.34 * s), Vector2(0.86 * s, 0.66 * s), 0.055 * s, Color(1.0, 0.30, 0.28))
				_fill_capsule(img, Vector2(0.86 * s, 0.34 * s), Vector2(0.60 * s, 0.66 * s), 0.055 * s, Color(1.0, 0.30, 0.28))
			"fullscreen":
				var r := 0.055 * s
				# Top-left
				_fill_capsule(img, Vector2(0.18 * s, 0.18 * s), Vector2(0.40 * s, 0.18 * s), r, white)
				_fill_capsule(img, Vector2(0.18 * s, 0.18 * s), Vector2(0.18 * s, 0.40 * s), r, white)
				# Top-right
				_fill_capsule(img, Vector2(0.82 * s, 0.18 * s), Vector2(0.60 * s, 0.18 * s), r, white)
				_fill_capsule(img, Vector2(0.82 * s, 0.18 * s), Vector2(0.82 * s, 0.40 * s), r, white)
				# Bottom-left
				_fill_capsule(img, Vector2(0.18 * s, 0.82 * s), Vector2(0.40 * s, 0.82 * s), r, white)
				_fill_capsule(img, Vector2(0.18 * s, 0.82 * s), Vector2(0.18 * s, 0.60 * s), r, white)
				# Bottom-right
				_fill_capsule(img, Vector2(0.82 * s, 0.82 * s), Vector2(0.60 * s, 0.82 * s), r, white)
				_fill_capsule(img, Vector2(0.82 * s, 0.82 * s), Vector2(0.82 * s, 0.60 * s), r, white)
			"trophy":
				var gold := Color(1.0, 0.82, 0.14)
				var gold_d := Color(0.82, 0.56, 0.06)
				_fill_arc(img, 0.26 * s, 0.34 * s, 0.10 * s, 0.16 * s, PI * 0.5, PI * 1.5, gold)
				_fill_arc(img, 0.74 * s, 0.34 * s, 0.10 * s, 0.16 * s, -PI * 0.5, PI * 0.5, gold)
				_fill_round_rect(img, 0.26 * s, 0.14 * s, 0.74 * s, 0.56 * s, 0.14 * s, dark)
				_fill_round_rect(img, 0.29 * s, 0.17 * s, 0.71 * s, 0.53 * s, 0.12 * s, gold)
				_fill_round_rect(img, 0.34 * s, 0.20 * s, 0.42 * s, 0.46 * s, 0.04 * s, Color(1.0, 0.96, 0.65, 0.85))
				_fill_round_rect(img, 0.43 * s, 0.52 * s, 0.57 * s, 0.72 * s, 0.03 * s, gold_d)
				_fill_round_rect(img, 0.26 * s, 0.70 * s, 0.74 * s, 0.86 * s, 0.05 * s, dark)
				_fill_round_rect(img, 0.29 * s, 0.73 * s, 0.71 * s, 0.83 * s, 0.04 * s, gold_d)
			"medal_1", "medal_2", "medal_3":
				var mc := Color(1.0, 0.82, 0.16)
				var md := Color(0.80, 0.54, 0.06)
				var rib := Color(0.92, 0.22, 0.22)
				if id == "medal_2":
					mc = Color(0.84, 0.88, 0.94); md = Color(0.54, 0.60, 0.70); rib = Color(0.20, 0.54, 0.94)
				elif id == "medal_3":
					mc = Color(0.86, 0.52, 0.24); md = Color(0.58, 0.32, 0.12); rib = Color(0.22, 0.72, 0.36)
				_fill_capsule(img, Vector2(0.32 * s, 0.12 * s), Vector2(0.48 * s, 0.44 * s), 0.09 * s, rib)
				_fill_capsule(img, Vector2(0.68 * s, 0.12 * s), Vector2(0.52 * s, 0.44 * s), 0.09 * s, rib.lightened(0.10))
				_fill_circle(img, 0.50 * s, 0.60 * s, 0.30 * s, dark)
				_fill_circle(img, 0.50 * s, 0.60 * s, 0.26 * s, mc)
				_fill_ring(img, 0.50 * s, 0.60 * s, 0.19 * s, 0.24 * s, md)
				_fill_star(img, 0.50 * s, 0.60 * s, 0.14 * s, 0.06 * s, white)
			"retry":
				_fill_arc(img, 0.50 * s, 0.50 * s, 0.22 * s, 0.36 * s, -0.4, PI * 1.45, white)
				_fill_triangle(img, Vector2(0.66 * s, 0.14 * s), Vector2(0.86 * s, 0.34 * s), Vector2(0.56 * s, 0.40 * s), white)
			"paw":
				_fill_ellipse(img, 0.50 * s, 0.62 * s, 0.24 * s, 0.19 * s, dark)
				_fill_ellipse(img, 0.50 * s, 0.62 * s, 0.20 * s, 0.155 * s, white)
				for toe in [[0.24, 0.42], [0.40, 0.26], [0.60, 0.26], [0.76, 0.42]]:
					_fill_circle(img, toe[0] * s, toe[1] * s, 0.115 * s, dark)
					_fill_circle(img, toe[0] * s, toe[1] * s, 0.085 * s, white)
			"home":
				_fill_triangle(img, Vector2(0.50 * s, 0.12 * s), Vector2(0.10 * s, 0.48 * s), Vector2(0.90 * s, 0.48 * s), Color(0.96, 0.34, 0.28))
				_fill_round_rect(img, 0.22 * s, 0.44 * s, 0.78 * s, 0.86 * s, 0.05 * s, white)
				_fill_round_rect(img, 0.42 * s, 0.58 * s, 0.58 * s, 0.86 * s, 0.04 * s, Color(0.58, 0.36, 0.18))
			"bell":
				var g := Color(1.0, 0.84, 0.18)
				_fill_circle(img, 0.50 * s, 0.16 * s, 0.07 * s, g)
				_fill_circle(img, 0.50 * s, 0.42 * s, 0.24 * s, g)
				_fill_round_rect(img, 0.26 * s, 0.42 * s, 0.74 * s, 0.68 * s, 0.04 * s, g)
				_fill_round_rect(img, 0.18 * s, 0.64 * s, 0.82 * s, 0.74 * s, 0.05 * s, Color(0.90, 0.66, 0.08))
				_fill_circle(img, 0.50 * s, 0.80 * s, 0.085 * s, Color(0.88, 0.62, 0.06))
			"music":
				var mc := Color(0.45, 0.90, 1.0)
				_fill_capsule(img, Vector2(0.36 * s, 0.24 * s), Vector2(0.36 * s, 0.70 * s), 0.05 * s, mc)
				_fill_capsule(img, Vector2(0.76 * s, 0.16 * s), Vector2(0.76 * s, 0.62 * s), 0.05 * s, mc)
				_fill_capsule(img, Vector2(0.36 * s, 0.24 * s), Vector2(0.76 * s, 0.16 * s), 0.065 * s, mc)
				_fill_ellipse(img, 0.28 * s, 0.74 * s, 0.13 * s, 0.10 * s, mc)
				_fill_ellipse(img, 0.68 * s, 0.66 * s, 0.13 * s, 0.10 * s, mc)
			"heart":
				var hc := Color(1.0, 0.84, 0.22)
				_fill_circle(img, 0.34 * s, 0.38 * s, 0.20 * s, hc)
				_fill_circle(img, 0.66 * s, 0.38 * s, 0.20 * s, hc)
				_fill_triangle(img, Vector2(0.155 * s, 0.44 * s), Vector2(0.845 * s, 0.44 * s), Vector2(0.50 * s, 0.86 * s), hc)
			"star":
				_fill_star(img, 0.50 * s, 0.52 * s, 0.46 * s, 0.21 * s, dark)
				_fill_star(img, 0.50 * s, 0.52 * s, 0.39 * s, 0.175 * s, Color(1.0, 0.84, 0.16))
				_fill_star(img, 0.50 * s, 0.52 * s, 0.24 * s, 0.11 * s, Color(1.0, 0.96, 0.62, 0.85))
			"super_star":
				_fill_circle(img, 0.50 * s, 0.50 * s, 0.46 * s, Color(1.0, 0.92, 0.25, 0.38))
				_fill_star(img, 0.50 * s, 0.50 * s, 0.46 * s, 0.20 * s, Color(1.0, 0.52, 0.12))
				_fill_star(img, 0.50 * s, 0.50 * s, 0.39 * s, 0.17 * s, Color(1.0, 0.90, 0.18))
				_fill_star(img, 0.50 * s, 0.50 * s, 0.22 * s, 0.10 * s, white)
			"bolt":
				var bc := Color(1.0, 0.90, 0.18)
				_fill_triangle(img, Vector2(0.58 * s, 0.08 * s), Vector2(0.22 * s, 0.55 * s), Vector2(0.54 * s, 0.55 * s), dark)
				_fill_triangle(img, Vector2(0.46 * s, 0.45 * s), Vector2(0.78 * s, 0.45 * s), Vector2(0.42 * s, 0.92 * s), dark)
				_fill_triangle(img, Vector2(0.56 * s, 0.15 * s), Vector2(0.28 * s, 0.52 * s), Vector2(0.55 * s, 0.52 * s), bc)
				_fill_triangle(img, Vector2(0.45 * s, 0.48 * s), Vector2(0.72 * s, 0.48 * s), Vector2(0.44 * s, 0.85 * s), bc)
			"arrow_left":
				_fill_triangle(img, Vector2(0.14 * s, 0.50 * s), Vector2(0.54 * s, 0.18 * s), Vector2(0.54 * s, 0.82 * s), white)
				_fill_round_rect(img, 0.48 * s, 0.36 * s, 0.86 * s, 0.64 * s, 0.05 * s, white)
			"arrow_right":
				_fill_triangle(img, Vector2(0.86 * s, 0.50 * s), Vector2(0.46 * s, 0.18 * s), Vector2(0.46 * s, 0.82 * s), white)
				_fill_round_rect(img, 0.14 * s, 0.36 * s, 0.52 * s, 0.64 * s, 0.05 * s, white)
			"horn":
				var g := Color(1.0, 0.84, 0.18)
				_fill_triangle(img, Vector2(0.22 * s, 0.48 * s), Vector2(0.66 * s, 0.20 * s), Vector2(0.66 * s, 0.76 * s), dark)
				_fill_triangle(img, Vector2(0.26 * s, 0.48 * s), Vector2(0.63 * s, 0.25 * s), Vector2(0.63 * s, 0.71 * s), g)
				_fill_circle(img, 0.20 * s, 0.48 * s, 0.11 * s, Color(0.95, 0.32, 0.24))
				_fill_ellipse(img, 0.65 * s, 0.48 * s, 0.07 * s, 0.24 * s, Color(0.96, 0.68, 0.08))
				_fill_arc(img, 0.68 * s, 0.48 * s, 0.11 * s, 0.17 * s, -0.75, 0.75, white)
			"shapes":
				_fill_circle(img, 0.32 * s, 0.38 * s, 0.24 * s, dark)
				_fill_circle(img, 0.32 * s, 0.38 * s, 0.20 * s, Color(0.95, 0.26, 0.24))
				_fill_triangle(img, Vector2(0.66 * s, 0.14 * s), Vector2(0.42 * s, 0.58 * s), Vector2(0.90 * s, 0.58 * s), dark)
				_fill_triangle(img, Vector2(0.66 * s, 0.21 * s), Vector2(0.48 * s, 0.54 * s), Vector2(0.84 * s, 0.54 * s), Color(0.24, 0.78, 0.34))
				_fill_star(img, 0.50 * s, 0.68 * s, 0.29 * s, 0.13 * s, dark)
				_fill_star(img, 0.50 * s, 0.68 * s, 0.24 * s, 0.105 * s, Color(1.0, 0.84, 0.16))
			"cards":
				_fill_round_rect(img, 0.12 * s, 0.18 * s, 0.58 * s, 0.82 * s, 0.08 * s, dark)
				_fill_round_rect(img, 0.16 * s, 0.22 * s, 0.54 * s, 0.78 * s, 0.06 * s, Color(0.22, 0.56, 0.96))
				_fill_round_rect(img, 0.38 * s, 0.14 * s, 0.88 * s, 0.86 * s, 0.08 * s, dark)
				_fill_round_rect(img, 0.42 * s, 0.18 * s, 0.84 * s, 0.82 * s, 0.06 * s, white)
				_fill_star(img, 0.63 * s, 0.50 * s, 0.18 * s, 0.08 * s, Color(1.0, 0.80, 0.14))
			"xylophone":
				var cols := [
					Color(0.95, 0.28, 0.28),
					Color(1.0, 0.76, 0.14),
					Color(0.26, 0.78, 0.34),
					Color(0.24, 0.58, 0.96),
				]
				for bi in range(4):
					var bx := 0.10 + float(bi) * 0.21
					var bh := 0.74 - float(bi) * 0.09
					_fill_round_rect(img, bx * s, 0.18 * s, (bx + 0.17) * s, (0.18 + bh) * s, 0.05 * s, dark)
					_fill_round_rect(img, (bx + 0.025) * s, 0.205 * s, (bx + 0.145) * s, (0.155 + bh) * s, 0.04 * s, cols[bi])
					_fill_circle(img, (bx + 0.085) * s, 0.28 * s, 0.03 * s, white)
					_fill_circle(img, (bx + 0.085) * s, (0.10 + bh) * s, 0.03 * s, white)
				_fill_capsule(img, Vector2(0.18 * s, 0.86 * s), Vector2(0.76 * s, 0.30 * s), 0.04 * s, Color(0.92, 0.78, 0.56))
				_fill_circle(img, 0.78 * s, 0.28 * s, 0.095 * s, dark)
				_fill_circle(img, 0.78 * s, 0.28 * s, 0.072 * s, Color(0.96, 0.96, 0.98))
			"card_back":
				_fill_round_rect(img, 0.08 * s, 0.06 * s, 0.92 * s, 0.94 * s, 0.12 * s, Color(1.0, 0.88, 0.24))
				_fill_round_rect(img, 0.14 * s, 0.12 * s, 0.86 * s, 0.88 * s, 0.09 * s, Color(0.14, 0.38, 0.78))
				_fill_ring(img, 0.50 * s, 0.50 * s, 0.24 * s, 0.29 * s, Color(0.45, 0.78, 1.0, 0.65))
				_fill_star(img, 0.50 * s, 0.50 * s, 0.22 * s, 0.10 * s, Color(1.0, 0.86, 0.22))
			"bulb":
				_fill_circle(img, 0.50 * s, 0.40 * s, 0.34 * s, Color(1.0, 0.92, 0.28, 0.36))
				_fill_circle(img, 0.50 * s, 0.38 * s, 0.26 * s, dark)
				_fill_circle(img, 0.50 * s, 0.38 * s, 0.22 * s, Color(1.0, 0.86, 0.18))
				_fill_round_rect(img, 0.36 * s, 0.54 * s, 0.64 * s, 0.72 * s, 0.04 * s, Color(1.0, 0.86, 0.18))
				_fill_round_rect(img, 0.36 * s, 0.68 * s, 0.64 * s, 0.84 * s, 0.05 * s, Color(0.76, 0.80, 0.86))
				_fill_ellipse(img, 0.42 * s, 0.30 * s, 0.07 * s, 0.05 * s, Color(1, 1, 1, 0.75))
			"back":
				_fill_triangle(img, Vector2(0.12 * s, 0.50 * s), Vector2(0.50 * s, 0.18 * s), Vector2(0.50 * s, 0.82 * s), dark)
				_fill_round_rect(img, 0.42 * s, 0.34 * s, 0.88 * s, 0.66 * s, 0.06 * s, dark)
				_fill_triangle(img, Vector2(0.19 * s, 0.50 * s), Vector2(0.49 * s, 0.25 * s), Vector2(0.49 * s, 0.75 * s), white)
				_fill_round_rect(img, 0.43 * s, 0.39 * s, 0.83 * s, 0.61 * s, 0.045 * s, white)
			"rotate_phone":
				# Cute horizontal smartphone body + curved rotation arrow
				_fill_round_rect(img, 0.10 * s, 0.42 * s, 0.76 * s, 0.82 * s, 0.08 * s, dark)
				_fill_round_rect(img, 0.14 * s, 0.46 * s, 0.72 * s, 0.78 * s, 0.06 * s, white)
				_fill_round_rect(img, 0.20 * s, 0.50 * s, 0.64 * s, 0.74 * s, 0.03 * s, Color(0.24, 0.68, 0.98))
				_fill_circle(img, 0.68 * s, 0.62 * s, 0.03 * s, dark)
				_fill_arc(img, 0.56 * s, 0.40 * s, 0.20 * s, 0.29 * s, -PI * 0.92, -0.15, Color(1.0, 0.88, 0.20))
				_fill_triangle(img, Vector2(0.84 * s, 0.26 * s), Vector2(0.90 * s, 0.45 * s), Vector2(0.68 * s, 0.41 * s), Color(1.0, 0.88, 0.20))
			_:
				_fill_circle(img, 0.5 * s, 0.5 * s, 0.36 * s, white)

	return ImageTexture.create_from_image(img)

static func _draw_animal(img: Image, s: float, animal: String) -> void:
	var dark := Color(0.08, 0.09, 0.14, 0.96)
	var white := Color(1, 1, 1, 1)
	var pink := Color(1.0, 0.64, 0.72)

	var fur := Color(0.76, 0.52, 0.25)
	var belly := Color(0.97, 0.85, 0.66)
	var bg := Color(0.88, 0.16, 0.12)
	match animal:
		"cat":    fur = Color(0.96, 0.64, 0.26); belly = Color(1.0, 0.92, 0.78); bg = Color(0.96, 0.48, 0.10)
		"sheep":  fur = Color(0.97, 0.97, 0.96); belly = Color(0.28, 0.25, 0.24); bg = Color(0.18, 0.58, 0.94)
		"bunny":  fur = Color(0.98, 0.96, 0.99); belly = Color(1.0, 0.86, 0.92); bg = Color(0.94, 0.34, 0.62)
		"fox":    fur = Color(0.92, 0.44, 0.14); belly = Color(1.0, 0.92, 0.84); bg = Color(0.20, 0.68, 0.24)
		"panda":  fur = Color(0.96, 0.96, 0.96); belly = Color(0.96, 0.96, 0.96); bg = Color(0.24, 0.28, 0.36)
		"turtle": fur = Color(0.36, 0.76, 0.36); belly = Color(0.96, 0.90, 0.60); bg = Color(0.16, 0.62, 0.28)
		"monkey": fur = Color(0.60, 0.40, 0.22); belly = Color(0.96, 0.82, 0.64); bg = Color(0.58, 0.28, 0.84)

	# Circular colored badge backing
	_fill_circle(img, 0.50 * s, 0.50 * s, 0.48 * s, dark)
	_fill_circle(img, 0.50 * s, 0.50 * s, 0.43 * s, bg.lightened(0.22))

	# Ears behind head
	match animal:
		"dog":
			_fill_ellipse(img, 0.21 * s, 0.58 * s, 0.12 * s, 0.22 * s, Color(0.46, 0.28, 0.12))
			_fill_ellipse(img, 0.79 * s, 0.58 * s, 0.12 * s, 0.22 * s, Color(0.46, 0.28, 0.12))
		"cat", "fox":
			_fill_triangle(img, Vector2(0.18 * s, 0.44 * s), Vector2(0.24 * s, 0.12 * s), Vector2(0.44 * s, 0.32 * s), fur)
			_fill_triangle(img, Vector2(0.82 * s, 0.44 * s), Vector2(0.76 * s, 0.12 * s), Vector2(0.56 * s, 0.32 * s), fur)
			var inner_c := pink if animal == "cat" else white
			_fill_triangle(img, Vector2(0.23 * s, 0.39 * s), Vector2(0.26 * s, 0.20 * s), Vector2(0.39 * s, 0.33 * s), inner_c)
			_fill_triangle(img, Vector2(0.77 * s, 0.39 * s), Vector2(0.74 * s, 0.20 * s), Vector2(0.61 * s, 0.33 * s), inner_c)
		"bunny":
			_fill_ellipse(img, 0.34 * s, 0.26 * s, 0.095 * s, 0.22 * s, fur)
			_fill_ellipse(img, 0.66 * s, 0.26 * s, 0.095 * s, 0.22 * s, fur)
			_fill_ellipse(img, 0.34 * s, 0.26 * s, 0.05 * s, 0.15 * s, pink)
			_fill_ellipse(img, 0.66 * s, 0.26 * s, 0.05 * s, 0.15 * s, pink)
		"panda":
			_fill_circle(img, 0.25 * s, 0.28 * s, 0.12 * s, dark)
			_fill_circle(img, 0.75 * s, 0.28 * s, 0.12 * s, dark)
		"monkey":
			_fill_circle(img, 0.18 * s, 0.50 * s, 0.13 * s, Color(0.42, 0.26, 0.14))
			_fill_circle(img, 0.82 * s, 0.50 * s, 0.13 * s, Color(0.42, 0.26, 0.14))
			_fill_circle(img, 0.18 * s, 0.50 * s, 0.075 * s, belly)
			_fill_circle(img, 0.82 * s, 0.50 * s, 0.075 * s, belly)
		"sheep":
			for a in range(8):
				var ang := TAU * float(a) / 8.0
				_fill_circle(img, (0.50 + cos(ang) * 0.27) * s, (0.50 + sin(ang) * 0.24) * s, 0.14 * s, white)

	# Head
	if animal == "sheep":
		_fill_ellipse(img, 0.50 * s, 0.56 * s, 0.24 * s, 0.22 * s, belly)
	else:
		_fill_circle(img, 0.50 * s, 0.54 * s, 0.30 * s, fur)
		if animal == "panda":
			_fill_ellipse(img, 0.37 * s, 0.52 * s, 0.095 * s, 0.12 * s, dark)
			_fill_ellipse(img, 0.63 * s, 0.52 * s, 0.095 * s, 0.12 * s, dark)
		if animal == "monkey":
			_fill_ellipse(img, 0.50 * s, 0.60 * s, 0.23 * s, 0.19 * s, belly)
		else:
			_fill_ellipse(img, 0.50 * s, 0.63 * s, 0.16 * s, 0.11 * s, belly)

	# Expressive cartoon eyes + nose
	for ex in [0.38, 0.62]:
		_fill_circle(img, ex * s, 0.50 * s, 0.068 * s, white)
		_fill_circle(img, ex * s, 0.50 * s, 0.044 * s, dark)
		_fill_circle(img, (ex - 0.016) * s, 0.48 * s, 0.018 * s, white)
	_fill_ellipse(img, 0.50 * s, 0.61 * s, 0.065 * s, 0.045 * s, dark if animal != "bunny" else pink)
	if animal == "sheep":
		_fill_ellipse(img, 0.34 * s, 0.60 * s, 0.045 * s, 0.03 * s, pink)
		_fill_ellipse(img, 0.66 * s, 0.60 * s, 0.045 * s, 0.03 * s, pink)
