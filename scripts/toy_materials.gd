class_name ToyMaterials
extends RefCounted

## Unified material, shader, and procedural texture factory for
## Corrida dos Bichinhos (Mario Kart 8 + PAW Patrol GP toy-CG look).

const SHADER_ROAD := preload("res://shaders/road_surface.gdshader")
const SHADER_PLUSH := preload("res://shaders/plush_fur.gdshader")
const SHADER_TERRAIN := preload("res://shaders/terrain_surface.gdshader")
const SHADER_WATER := preload("res://shaders/water_surface.gdshader")
const SHADER_BOOST := preload("res://shaders/boost_pad.gdshader")
const SHADER_FOLIAGE := preload("res://shaders/foliage_canopy.gdshader")

static var _cache_tread: StandardMaterial3D
static var _cache_sidewall: StandardMaterial3D
static var _cache_cast_metal: StandardMaterial3D
static var _cache_gloss_black: StandardMaterial3D

static func paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.18
	m.metallic = 0.22
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.08
	return m

static func plush(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_PLUSH
	m.set_shader_parameter("fur_color", color)
	m.set_shader_parameter("rim_strength", 0.34)
	m.set_shader_parameter("fur_scale", 34.0)
	return m

static func chrome() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.92, 0.96)
	m.roughness = 0.10
	m.metallic = 0.94
	m.clearcoat_enabled = true
	m.clearcoat = 0.5
	m.clearcoat_roughness = 0.06
	return m

static func glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.76, 0.98, 0.42)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic = 0.12
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.04
	return m

static func tyre() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.08, 0.10)
	m.roughness = 0.90
	m.metallic = 0.0
	return m

static func glossy_eye() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.04, 0.04, 0.05)
	m.roughness = 0.05
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.04
	return m

static func road_asphalt(use_world_uv := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_ROAD
	m.set_shader_parameter("surface_mode", 0)
	m.set_shader_parameter("use_world_uv", use_world_uv)
	m.set_shader_parameter("base_color", Color(0.22, 0.23, 0.26))
	m.set_shader_parameter("edge_color", Color(0.96, 0.80, 0.14))
	m.set_shader_parameter("line_enabled", 1.0)
	return m

static func road_ice() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_ROAD
	m.set_shader_parameter("surface_mode", 1)
	m.set_shader_parameter("use_world_uv", false)
	m.set_shader_parameter("base_color", Color(0.14, 0.42, 0.82))
	m.set_shader_parameter("edge_color", Color(0.92, 0.97, 1.0))
	m.set_shader_parameter("line_enabled", 1.0)
	return m

static func terrain(biome: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_TERRAIN
	m.set_shader_parameter("biome", biome)
	return m

static func water() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_WATER
	return m

static func boost_pad() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_BOOST
	return m

static func foliage(top_col: Color, bot_col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_FOLIAGE
	m.set_shader_parameter("top_color", top_col)
	m.set_shader_parameter("bottom_color", bot_col)
	m.set_shader_parameter("sway_amp", 0.06)
	return m

static func kerb_striped(col_a: Color, col_b: Color) -> StandardMaterial3D:
	var img := Image.create(64, 256, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for y in range(256):
		var stripe_on := (y / 128) % 2 == 0
		var base := col_a if stripe_on else col_b
		for x in range(64):
			var n := rng.randf_range(-0.025, 0.025)
			# Subtle bevel darkening at the inner/outer kerb edge
			var edge := 1.0 - 0.12 * pow(absf(float(x) / 63.0 - 0.5) * 2.0, 3.0)
			img.set_pixel(x, y, Color(
				clampf(base.r * edge + n, 0.0, 1.0),
				clampf(base.g * edge + n, 0.0, 1.0),
				clampf(base.b * edge + n, 0.0, 1.0)
			))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.62
	m.metallic = 0.02
	return m

static func shoulder(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1)
	m.albedo_texture = _noise_texture(color, 0.06)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.92
	return m

static func wood(color: Color) -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for y in range(128):
		for x in range(128):
			var grain := 0.05 * sin(float(y) * 0.45 + sin(float(x) * 0.12) * 2.2) + rng.randf_range(-0.025, 0.025)
			img.set_pixel(x, y, Color(
				clampf(color.r + grain, 0.0, 1.0),
				clampf(color.g + grain * 0.8, 0.0, 1.0),
				clampf(color.b + grain * 0.6, 0.0, 1.0)
			))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.82
	return m

static func roof_tiles(color: Color) -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6260
	for y in range(128):
		var row := y / 16
		var row_y := y % 16
		var shadow := 0.72 if row_y < 2 else (1.06 if row_y < 5 else 1.0)
		for x in range(128):
			var col_off := (x + (row % 2) * 8) % 16
			var seam := 0.85 if col_off == 0 else 1.0
			var n := rng.randf_range(-0.03, 0.03)
			var k := shadow * seam
			img.set_pixel(x, y, Color(
				clampf(color.r * k + n, 0.0, 1.0),
				clampf(color.g * k + n, 0.0, 1.0),
				clampf(color.b * k + n, 0.0, 1.0)
			))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.76
	return m

static func contact_shadow() -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var dx := (float(x) / 63.5) - 1.0
			var dy := (float(y) / 63.5) - 1.0
			var r := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.25, 0.98, r), 0.0, 1.0) * 0.44
			img.set_pixel(x, y, Color(0.03, 0.04, 0.08, a))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m

static func billboard_material(_title: String, bg: Color, stripe: Color, accent: Color) -> StandardMaterial3D:
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for y in range(128):
		for x in range(256):
			var col := bg
			# Checkered top & bottom borders
			if y < 14 or y >= 114:
				var chk := ((x / 16) + (y / 7)) % 2 == 0
				col = Color(0.98, 0.98, 0.98) if chk else Color(0.10, 0.12, 0.18)
			else:
				# Diagonal racing stripes on left and right edges
				var diag := float(x) + float(y) * 0.65
				if (diag > 25.0 and diag < 48.0) or (diag > 240.0 and diag < 268.0):
					col = stripe
				elif diag >= 54.0 and diag <= 64.0:
					col = accent
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.42
	m.metallic = 0.08
	return m

static func tyre_tread() -> StandardMaterial3D:
	if _cache_tread != null:
		return _cache_tread
	const N := 256
	var h := PackedFloat32Array()
	h.resize(N * N)
	for y in range(N):
		var v := float(y) / float(N - 1)
		var dv := absf(v - 0.5)
		for x in range(N):
			var u := float(x) / float(N)
			# Deep center groove + outer chevron tread lugs
			var center_groove := 1.0 if dv < 0.055 else 0.0
			var side_groove := 1.0 if absf(dv - 0.25) < 0.032 else 0.0
			var phase := u * 10.0 + dv * 3.8
			var diag_groove := 1.0 if absf(fposmod(phase, 1.0) - 0.5) > 0.38 else 0.0
			var shoulder_cut := 1.0 if (dv > 0.36 and absf(fposmod(u * 10.0 + 0.25, 1.0) - 0.5) > 0.35) else 0.0
			var groove := maxf(maxf(center_groove, side_groove), maxf(diag_groove, shoulder_cut))
			h[y * N + x] = 0.12 if groove > 0.5 else 0.92

	var alb := Image.create(N, N, false, Image.FORMAT_RGB8)
	var nrm := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in range(N):
		for x in range(N):
			var val := h[y * N + x]
			var lum := 0.035 if val < 0.5 else 0.115
			alb.set_pixel(x, y, Color(lum, lum * 1.02, lum * 1.08))
			var hx0 := h[y * N + ((x - 1 + N) % N)]
			var hx1 := h[y * N + ((x + 1) % N)]
			var hy0 := h[clampi(y - 1, 0, N - 1) * N + x]
			var hy1 := h[clampi(y + 1, 0, N - 1) * N + x]
			var dx := (hx1 - hx0) * 1.8
			var dy := (hy1 - hy0) * 1.8
			var vn := Vector3(-dx, -dy, 1.0).normalized()
			nrm.set_pixel(x, y, Color(vn.x * 0.5 + 0.5, vn.y * 0.5 + 0.5, vn.z * 0.5 + 0.5))
	alb.generate_mipmaps()
	nrm.generate_mipmaps()

	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(alb)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(nrm)
	m.normal_scale = 2.4
	m.roughness = 0.86
	m.metallic_specular = 0.25
	m.uv1_scale = Vector3(3.0, 1.0, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_tread = m
	return m

static func tyre_sidewall() -> StandardMaterial3D:
	if _cache_sidewall != null:
		return _cache_sidewall
	const N := 256
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in range(N):
		var dy := (float(y) / 127.5) - 1.0
		for x in range(N):
			var dx := (float(x) / 127.5) - 1.0
			var r := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			var col := Color(0.085, 0.088, 0.095)
			if r > 0.88:
				col = Color(0.06, 0.062, 0.068)
			elif r > 0.72 and r < 0.83 and absf(sin(ang)) > 0.42:
				# Crisp white racing sidewall lettering dashes along top & bottom arcs
				var letter_pulse := cos(ang * 28.0)
				if letter_pulse > -0.05:
					col = Color(0.95, 0.96, 0.98)
			elif r > 0.62 and r < 0.65:
				col = Color(0.14, 0.145, 0.16)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.82
	m.metallic_specular = 0.22
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_sidewall = m
	return m

static func cast_metal() -> StandardMaterial3D:
	if _cache_cast_metal != null:
		return _cache_cast_metal
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1)
	m.albedo_texture = _noise_texture(Color(0.68, 0.72, 0.76), 0.05)
	m.metallic = 0.74
	m.roughness = 0.34
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_cast_metal = m
	return m

static func gloss_black() -> StandardMaterial3D:
	if _cache_gloss_black != null:
		return _cache_gloss_black
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.055, 0.06, 0.075)
	m.roughness = 0.12
	m.metallic = 0.18
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.05
	_cache_gloss_black = m
	return m

static func emblem_disc(animal: String, accent: Color) -> StandardMaterial3D:
	const N := 256
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var icon_col := accent.darkened(0.15)
	for y in range(N):
		var py := (float(y) / 127.5) - 1.0
		for x in range(N):
			var px := (float(x) / 127.5) - 1.0
			var r := sqrt(px * px + py * py)
			var col := Color(0.98, 0.98, 0.99)
			if r > 0.93:
				col = Color(0.15, 0.17, 0.22)
			elif r > 0.80:
				col = accent
			else:
				var hit := false
				if animal == "cat":
					# Sleek cat head + triangular ears
					var head := Vector2(px, py - 0.12).length() < 0.36
					var ear_l := (py < -0.08 and py > -0.56 and absf(px + 0.24 - (py + 0.08) * 0.25) < (-0.08 - py) * 0.45)
					var ear_r := (py < -0.08 and py > -0.56 and absf(px - 0.24 + (py + 0.08) * 0.25) < (-0.08 - py) * 0.45)
					hit = head or ear_l or ear_r
				elif animal == "sheep" or animal == "bunny":
					# Cute fluffy cloud icon
					hit = Vector2(px, py - 0.05).length() < 0.30 or Vector2(px - 0.26, py + 0.04).length() < 0.22 or Vector2(px + 0.26, py + 0.04).length() < 0.22 or Vector2(px, py + 0.20).length() < 0.24
				elif animal == "turtle":
					# Bold turtle shell badge
					hit = Vector2(px * 1.15, py).length() < 0.48
					if hit and (absf(px) < 0.04 or absf(py) < 0.04):
						hit = false
				else:
					# Bold paw print (dog, fox, panda, monkey)
					var pad := Vector2(px * 0.9, (py - 0.18) * 1.15).length() < 0.27
					var t0 := Vector2(px + 0.34, py + 0.12).length() < 0.13
					var t1 := Vector2(px + 0.12, py + 0.30).length() < 0.13
					var t2 := Vector2(px - 0.12, py + 0.30).length() < 0.13
					var t3 := Vector2(px - 0.34, py + 0.12).length() < 0.13
					hit = pad or t0 or t1 or t2 or t3
				if hit:
					col = icon_col
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.18
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.06
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

static func _noise_texture(base: Color, amount: float) -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for y in range(128):
		for x in range(128):
			var n := rng.randf_range(-amount, amount)
			img.set_pixel(x, y, Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func asphalt_texture() -> Texture2D:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var block: Array = []
	for by in range(32):
		var row: Array = []
		for bx in range(32):
			row.append(rng.randf_range(-0.02, 0.02))
		block.append(row)
	for y in range(256):
		for x in range(256):
			var v := 0.26 + float(block[y / 8][x / 8]) + rng.randf_range(-0.03, 0.03)
			var across := float(x) / 256.0
			if (across > 0.22 and across < 0.38) or (across > 0.62 and across < 0.78):
				v -= 0.03
			img.set_pixel(x, y, Color(v, v, v + 0.012))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func grass_texture() -> Texture2D:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for y in range(256):
		for x in range(256):
			var patch := 0.05 * sin(float(x) * 0.11) * cos(float(y) * 0.09)
			var blade := rng.randf_range(-0.06, 0.06)
			var g := 0.58 + patch + blade
			img.set_pixel(x, y, Color(0.30 * g / 0.58 + blade * 0.3, g, 0.26 * g / 0.58))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
