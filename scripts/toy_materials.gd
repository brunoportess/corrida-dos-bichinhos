class_name ToyMaterials
extends RefCounted

## Shared "toy" materials — the graphics jump for the Paw Patrol
## style round. The old look was flat because every material was a
## plain colour with roughness 0.6-1.0 and no specular response:
## nothing caught the light, so karts, trees and houses all read as
## matte paper. These materials give each surface a different light
## response, the way a real toy does:
##   - paint: glossy satin car paint — low roughness + clearcoat, so
##     the kart body gets a bright specular highlight from the sun.
##   - plush: fur with a fine noise texture, so the animal's head is
##     soft and warm instead of a smooth plastic ball.
##   - chrome / glass: bright trim and a see-through windshield.
##   - tyre: matte rubber with a white-wall ring (see kart_factory).
##   - asphalt / grass: generated textures with fine speckle + wear,
##     low-frequency enough not to shimmer, detailed enough not to
##     read as a flat colour slab.
##
## External models were evaluated and NOT used: Kenney's Toy Car /
## Car Kit downloads are blocked from this machine (403 on the
## download endpoint) and the cars are closed toy cars with no seat
## for a driver; Quaternius animals are quadrupeds, not seated
## drivers, and their packs come via Google Drive / itch.io. The
## jump here is therefore made in-engine, with these materials,
## SSAO/SSIL, softer shadows and richer scenery (see main.gd /
## world.gd). No copyrighted characters or assets are used.

static func paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.22
	m.metallic = 0.15
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.12
	return m

static func plush(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic = 0.0
	m.albedo_texture = _noise_texture(color, 0.12)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

static func chrome() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.88, 0.9, 0.93)
	m.roughness = 0.12
	m.metallic = 0.9
	return m

static func glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.75, 0.95, 0.38)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.06
	m.metallic = 0.1
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	return m

static func tyre() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.07, 0.07, 0.08)
	m.roughness = 0.95
	m.metallic = 0.0
	return m

static func glossy_eye() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.06)
	m.roughness = 0.08
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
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
	# Fine speckle + a few dark cracks + tyre wear bands. The speckle
	# is per-pixel but SMALL (±0.03) and the image is mipmapped, so
	# it reads as texture up close and as a flat tone far away —
	# detail without shimmer.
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
	# a few thin dark cracks along the length
	for i in range(14):
		var cx := rng.randi_range(0, 255)
		var cy := rng.randi_range(0, 200)
		for k in range(40):
			var px := clampi(cx + rng.randi_range(-2, 2), 0, 255)
			var py := clampi(cy + k, 0, 255)
			img.set_pixel(px, py, Color(0.13, 0.13, 0.14))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func grass_texture() -> Texture2D:
	# Richer green: two-tone patches + blade speckle, so the ground
	# is not one flat mint slab.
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
