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
