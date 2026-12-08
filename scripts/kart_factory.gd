class_name KartFactory
extends RefCounted

## Builds a kart + animal driver from Godot primitives only.
## REDESIGN round (kart/animal readability): the kart must read
## instantly as a CAR and the animal instantly as ITS animal, at
## race-camera size (small, from behind) and in the 3/4 preview.
##
## References that guided the new shapes (no copyrighted characters
## or assets copied — original animals, all shapes made here):
## - Mario Kart "Standard Kart" / Circuit Special: long low tub,
##   sloped hood, wide front wing, dark grille bar, two big round
##   headlights, four black tyres sticking OUT of the body with
##   coloured hubs, rear wing with endplates, big number plate.
##   (Construction in stages: long flat oval body -> nose -> wheels
##   -> lights/grille/bumper -> wing; every cue in a different
##   material/colour so it survives at small size.)
## - Plush / Squishmallow-style animals: one oversized feature per
##   animal (floppy ears, triangular ears, wool cloud), a plain face
##   with big eyes, and a tail that rises ABOVE the kart so the rear
##   silhouette is the animal, not a ball.
## - Farm-toy / amigurumi guides: a dog is its floppy ears, a cat
##   is its triangular ears + curled tail, a sheep is a wool cloud
##   with a small dark face in the middle — contrast of texture
##   (smooth face) vs outline (fluffy wool) does the reading.
##
## What was wrong before: the body was two flattened spheres (a red
## blob), the "fenders" were body-coloured spheres that swallowed the
## wheels, the nose number covered the grille, and the driver's head
## was small with small ears — at race distance the whole thing read
## as an orange ball with a white circle. Now: a long rectangular
## tub + sloped hood, black tyres OUTSIDE the body, a dark grille
## bar, big round headlights, a full-width red taillight bar, a
## white rear number plate SEPARATE from the spoiler emblem, and a
## driver with a much bigger head and oversized ears/tail.

const ANIMALS := {
	"dog":   {"name": "Cachorro",   "fur": Color(0.72, 0.48, 0.22), "belly": Color(0.95, 0.82, 0.62), "kart": Color(0.85, 0.25, 0.15), "accent": Color(1, 0.8, 0.2),  "emblem": "🐾"},
	"cat":   {"name": "Gatinha",    "fur": Color(0.95, 0.62, 0.25), "belly": Color(1, 0.9, 0.75),    "kart": Color(0.95, 0.55, 0.1),  "accent": Color(0.2, 0.6, 1),   "emblem": "🐱"},
	"sheep": {"name": "Carneirinho","fur": Color(0.96, 0.96, 0.94), "belly": Color(0.9, 0.9, 0.88),    "kart": Color(0.35, 0.7, 0.95),  "accent": Color(1, 0.4, 0.55),  "emblem": "☁️"},
	"bunny": {"name": "Coelhinha",  "fur": Color(0.97, 0.97, 0.97), "belly": Color(1, 0.85, 0.9),     "kart": Color(0.95, 0.45, 0.65), "accent": Color(0.6, 0.4, 0.9),  "emblem": "🐰"},
	"fox":   {"name": "Raposa",     "fur": Color(0.9, 0.45, 0.15),  "belly": Color(1, 0.9, 0.8),      "kart": Color(0.2, 0.65, 0.35),  "accent": Color(1, 0.85, 0.2),  "emblem": "🦊"},
	"panda": {"name": "Panda",      "fur": Color(0.95, 0.95, 0.95), "belly": Color(0.95, 0.95, 0.95), "kart": Color(0.15, 0.15, 0.2),  "accent": Color(0.4, 0.8, 0.3),  "emblem": "🐼"},
	"turtle":{"name": "Tartaruga",  "fur": Color(0.35, 0.7, 0.35), "belly": Color(0.95, 0.9, 0.6),    "kart": Color(0.15, 0.55, 0.85), "accent": Color(1, 0.75, 0.2),  "emblem": "🐢"},
	"monkey":{"name": "Macaquinho", "fur": Color(0.55, 0.38, 0.2), "belly": Color(0.95, 0.8, 0.6),    "kart": Color(0.6, 0.35, 0.8),   "accent": Color(1, 0.6, 0.2),   "emblem": "🐵"},
}

static func mat(color: Color, rough := 0.6, metallic := 0.15, emission := Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	if emission != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.5
	return m

static func _transparent_mat(color: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation.y = rot_y
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func _box3(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 24
	s.rings = 16
	mi.mesh = s
	mi.position = pos
	mi.scale = scale
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func _cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = height
	c.radial_segments = 20
	mi.mesh = c
	mi.position = pos
	mi.rotation = rot
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func _number_label(parent: Node3D, text: String, pos: Vector3, size: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = size
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0)
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.double_sided = false
	parent.add_child(l)
	return l

# --- rear emblems: built from shapes, recognisable without reading ----
static func _paw_emblem(parent: Node3D, pos: Vector3, scale_f: float, pad_color: Color, badge_color: Color) -> void:
	var badge := _cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.06, pos, mat(badge_color, 0.4, 0.1), Vector3(PI / 2, 0, 0))
	badge.position = pos
	var pad_mat := mat(pad_color, 0.6, 0.0)
	var z := pos.z + 0.05
	_sphere(parent, 0.16 * scale_f, Vector3(pos.x, pos.y - 0.08 * scale_f, z), pad_mat, Vector3(1.2, 0.9, 0.4))
	for i in range(4):
		var ang := -0.9 + i * 0.6
		_sphere(parent, 0.07 * scale_f, Vector3(pos.x + sin(ang) * 0.22 * scale_f, pos.y + 0.14 * scale_f + cos(ang) * 0.05 * scale_f, z), pad_mat, Vector3(1, 1, 0.4))

static func _triangle_emblem(parent: Node3D, pos: Vector3, scale_f: float, color: Color) -> void:
	_cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.06, pos, mat(Color(1, 1, 1), 0.4, 0.1), Vector3(PI / 2, 0, 0))
	var ear_mat := mat(color, 0.7, 0.0)
	var z := pos.z + 0.05
	for ex in [-0.16, 0.16]:
		_cyl(parent, 0.0, 0.13 * scale_f, 0.30 * scale_f, Vector3(pos.x + ex * scale_f, pos.y + 0.08 * scale_f, z), ear_mat)

static func _wool_emblem(parent: Node3D, pos: Vector3, scale_f: float) -> void:
	_cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.06, pos, mat(Color(0.85, 0.9, 1), 0.4, 0.1), Vector3(PI / 2, 0, 0))
	var wool := mat(Color(1, 1, 1), 1.0, 0.0)
	var z := pos.z + 0.05
	for off in [Vector3(-0.18, -0.05, 0), Vector3(0, 0.08, 0), Vector3(0.18, -0.05, 0), Vector3(-0.09, 0.12, 0), Vector3(0.09, 0.12, 0)]:
		_sphere(parent, 0.11 * scale_f, Vector3(pos.x + off.x * scale_f, pos.y + off.y * scale_f, z), wool)

static func _rear_emblem(root: Node3D, animal: String, info: Dictionary, pos: Vector3) -> void:
	var accent: Color = info["accent"]
	match animal:
		"dog", "fox", "monkey":
			_paw_emblem(root, pos, 0.62, Color(0.25, 0.18, 0.12), Color(1, 1, 1))
		"cat":
			_triangle_emblem(root, pos, 0.62, Color(0.95, 0.62, 0.25))
		"sheep", "bunny":
			_wool_emblem(root, pos, 0.62)
		"panda":
			_paw_emblem(root, pos, 0.62, Color(0.1, 0.1, 0.1), Color(1, 1, 1))
		"turtle":
			_cyl(root, 0.42, 0.42, 0.06, pos, mat(Color(1, 1, 1), 0.4, 0.1), Vector3(PI / 2, 0, 0))
			_sphere(root, 0.22, Vector3(pos.x, pos.y, pos.z + 0.06), mat(Color(0.25, 0.5, 0.25), 0.6, 0.0), Vector3(1, 0.7, 0.5))
		_:
			_paw_emblem(root, pos, 1.0, accent, Color(1, 1, 1))

static func build_kart(animal: String, number: int) -> Node3D:
	var info: Dictionary = ANIMALS[animal]
	var kart_color: Color = info["kart"]
	var accent: Color = info["accent"]
	var root := Node3D.new()
	root.name = "Kart_" + animal
	# Forward is -z (nose), rear is +z (spoiler). Kart is now LONG
	# and LOW like a real go-kart / Mario Kart Standard Kart:
	# nose z=-1.6, tail z=+1.6, body width 1.45, wheels OUTSIDE.
	var body_mat := ToyMaterials.paint(kart_color)
	var dark := mat(Color(0.12, 0.12, 0.14), 0.7, 0.2)
	var chrome := mat(Color(0.85, 0.87, 0.9), 0.25, 0.85)
	var white_mat := mat(Color(0.96, 0.96, 0.96), 0.4, 0.1)
	# contact shadow, stretched to the new longer kart
	_cyl(root, 0.95, 0.95, 0.02, Vector3(0, 0.03, 0), _transparent_mat(Color(0, 0, 0), 0.30), Vector3(0, 0, 0)).scale = Vector3(1.05, 1.0, 1.75)
	# --- chassis: a dark base plate UNDER the coloured body. From
	# behind/side this dark band + the black tyres is what says CAR:
	# a low dark chassis with a coloured body sitting on it. -------
	_box(root, Vector3(1.55, 0.20, 3.05), Vector3(0, 0.30, 0), dark)
	# --- main tub: a LONG RECTANGLE, not a sphere. Flat sides, flat
	# top — a child can trace "car body" with a finger. -------------
	_box(root, Vector3(1.45, 0.42, 2.30), Vector3(0, 0.58, 0.15), body_mat)
	# --- hood: sloped box, nose down toward the front. The slope
	# + the grille below it is the "front of a car" cue. ------------
	_box3(root, Vector3(1.35, 0.26, 1.05), Vector3(0, 0.66, -1.05), body_mat, Vector3(-0.30, 0, 0))
	# white centre stripe over tub + hood
	_box(root, Vector3(0.30, 0.03, 1.90), Vector3(0, 0.80, 0.05), white_mat)
	_box3(root, Vector3(0.30, 0.03, 0.95), Vector3(0, 0.82, -1.05), white_mat, Vector3(-0.30, 0, 0))
	# --- glossy rounded shell: a big smooth sphere flattened over
	# the tub, same paint — this is what makes the body read as a
	# curvy toy car instead of a box. Clearcoat paint catches the
	# sun as a bright stripe along the top. -------------------------
	_sphere(root, 0.72, Vector3(0, 0.62, 0.15), body_mat, Vector3(1.0, 0.42, 1.65))
	# chrome trim along both lower body edges — a bright line that
	# defines the car's silhouette and separates body from chassis.
	_box(root, Vector3(0.05, 0.06, 2.30), Vector3(-0.74, 0.44, 0.15), chrome)
	_box(root, Vector3(0.05, 0.06, 2.30), Vector3(0.74, 0.44, 0.15), chrome)
	# --- windshield: big blue-tinted glass panel in front of the
	# driver, so the front reads as a car cabin, not a flat nose. ---
	_box3(root, Vector3(1.10, 0.55, 0.06), Vector3(0, 0.95, -0.42), ToyMaterials.glass(), Vector3(-0.35, 0, 0))
	_box(root, Vector3(1.14, 0.06, 0.08), Vector3(0, 1.22, -0.52), chrome)
	# --- side skirts + side stripe (accent), so the side reads too -
	_box(root, Vector3(0.10, 0.16, 2.10), Vector3(-0.78, 0.34, 0.1), mat(accent, 0.5, 0.1))
	_box(root, Vector3(0.10, 0.16, 2.10), Vector3(0.78, 0.34, 0.1), mat(accent, 0.5, 0.1))
	_box(root, Vector3(0.03, 0.12, 1.80), Vector3(-0.74, 0.62, 0.1), white_mat)
	_box(root, Vector3(0.03, 0.12, 1.80), Vector3(0.74, 0.62, 0.1), white_mat)
	# --- seat: dark back + base, behind the driver -----------------
	_box3(root, Vector3(0.95, 0.60, 0.16), Vector3(0, 0.95, 0.82), dark, Vector3(0.25, 0, 0))
	_box(root, Vector3(0.95, 0.16, 0.55), Vector3(0, 0.62, 0.55), dark)
	# --- front: grille bar, headlights, bumper, front wing ---------
	# Grille: a wide DARK bar across the nose — the single clearest
	# "this is the front of a car" cue, with two big round lights.
	_box(root, Vector3(0.95, 0.20, 0.08), Vector3(0, 0.58, -1.58), dark)
	_sphere(root, 0.17, Vector3(-0.52, 0.66, -1.56), mat(Color(1, 0.95, 0.7), 0.3, 0.0, Color(1, 0.9, 0.55)), Vector3(1, 1, 0.5))
	_sphere(root, 0.17, Vector3(0.52, 0.66, -1.56), mat(Color(1, 0.95, 0.7), 0.3, 0.0, Color(1, 0.9, 0.55)), Vector3(1, 1, 0.5))
	_box(root, Vector3(1.50, 0.20, 0.22), Vector3(0, 0.36, -1.55), white_mat)
	_box(root, Vector3(1.65, 0.07, 0.32), Vector3(0, 0.26, -1.52), dark)
	# side mirrors: small stalks + heads — another "car" cue, and
	# they frame the driver from the front in the preview.
	for mx in [-0.82, 0.82]:
		_box(root, Vector3(0.06, 0.06, 0.22), Vector3(mx, 0.98, -0.55), dark)
		_box(root, Vector3(0.16, 0.14, 0.10), Vector3(mx + (0.06 if mx > 0 else -0.06), 1.02, -0.55), body_mat)
	# --- wheels: BLACK tyres OUTSIDE the body, clearly separate.
	# Before, body-coloured fender spheres swallowed them and the
	# kart read as a blob on orange balls. Now each tyre is a black
	# cylinder with a white hub, and the fender is only a thin flat
	# cap ABOVE the tyre, so the round black tyre stays visible. ----
	var wheel_mat := ToyMaterials.tyre()
	var hub_mat := mat(Color(0.95, 0.95, 0.95), 0.4, 0.2)
	var wheels: Array = []
	for wx in [-0.88, 0.88]:
		for wz in [-1.05, 1.05]:
			# pivot node: main.gd spins pivot.rotation.x with distance
			# so the wheels roll. The tyre/hub are children of the pivot.
			var pivot := Node3D.new()
			pivot.position = Vector3(wx, 0.42, wz)
			root.add_child(pivot)
			wheels.append(pivot)
			_cyl(pivot, 0.42, 0.42, 0.30, Vector3.ZERO, wheel_mat, Vector3(0, 0, PI / 2))
			# white-wall ring on the outer face + chrome hub dome
			var side := 1.0 if wx > 0 else -1.0
			_cyl(pivot, 0.30, 0.30, 0.32, Vector3.ZERO, mat(Color(0.96, 0.96, 0.94), 0.5, 0.0), Vector3(0, 0, PI / 2))
			_cyl(pivot, 0.16, 0.16, 0.34, Vector3.ZERO, hub_mat, Vector3(0, 0, PI / 2))
			_sphere(pivot, 0.09, Vector3(side * 0.18, 0, 0), ToyMaterials.chrome())
			_cyl(pivot, 0.06, 0.06, 0.36, Vector3.ZERO, mat(accent, 0.4, 0.3), Vector3(0, 0, PI / 2))
			# fender cap: thin, body colour, only over the top
			_box(root, Vector3(0.34, 0.07, 0.95), Vector3(wx, 0.86, wz), body_mat)
	root.set_meta("wheels", wheels)
	# --- rear: spoiler with endplates, emblem, number plate --------
	# Spoiler posts + wing + vertical endplates (a wing with fins
	# reads as "race car" even as a silhouette).
	_box(root, Vector3(0.08, 0.34, 0.08), Vector3(-0.55, 0.92, 1.30), dark)
	_box(root, Vector3(0.08, 0.34, 0.08), Vector3(0.55, 0.92, 1.30), dark)
	_box(root, Vector3(1.70, 0.09, 0.45), Vector3(0, 1.10, 1.32), body_mat)
	_box(root, Vector3(0.07, 0.34, 0.50), Vector3(-0.88, 1.10, 1.32), mat(accent, 0.5, 0.1))
	_box(root, Vector3(0.07, 0.34, 0.50), Vector3(0.88, 1.10, 1.32), mat(accent, 0.5, 0.1))
	# Rear emblem on the wing's back face, SMALLER (scale 0.62) and
	# on the LOWER wing (y 1.10): at full size it hid the driver's
	# head from the race camera. The driver's head/ears now rise
	# clearly above the wing, and the emblem reads below them.
	_rear_emblem(root, animal, info, Vector3(0, 1.10, 1.58))
	# full-width red taillight bar
	_box(root, Vector3(1.30, 0.13, 0.07), Vector3(0, 0.88, 1.50), mat(Color(1, 0.15, 0.15), 0.3, 0.0, Color(1, 0.1, 0.1)))
	# rear bumper: wide white bar + chrome strip
	_box(root, Vector3(1.50, 0.20, 0.20), Vector3(0, 0.36, 1.52), white_mat)
	_box(root, Vector3(1.50, 0.05, 0.05), Vector3(0, 0.48, 1.63), chrome)
	# exhausts, pointing back
	_cyl(root, 0.07, 0.07, 0.30, Vector3(-0.30, 0.46, 1.55), chrome, Vector3(PI / 2, 0, 0))
	_cyl(root, 0.07, 0.07, 0.30, Vector3(0.30, 0.46, 1.55), chrome, Vector3(PI / 2, 0, 0))
	# --- numbers: nose (front face, above grille) + rear plate -----
	var num := "%02d" % number
	var nl := _number_label(root, num, Vector3(0, 0.92, -1.52), 0.005, Color(1, 1, 1))
	nl.rotation = Vector3(-0.30, PI, 0)
	# Rear number plate: white plate with BLACK digits, on the back
	# of the tub below the taillight bar — readable from the race
	# camera, and it does not cover the emblem any more.
	_box(root, Vector3(0.95, 0.42, 0.06), Vector3(0, 0.62, 1.50), white_mat)
	_number_label(root, num, Vector3(0, 0.62, 1.54), 0.004, Color(0.1, 0.1, 0.12))
	# --- driver: BIGGER head, seated a little higher ----------------
	var driver := Node3D.new()
	driver.name = "Driver"
	driver.position = Vector3(0, 0.70, 0.45)
	root.add_child(driver)
	_build_animal(driver, animal, info, root)
	return root

static func _build_animal(driver: Node3D, animal: String, info: Dictionary, root: Node3D) -> void:
	var fur: Color = info["fur"]
	var belly: Color = info["belly"]
	var accent: Color = info["accent"]
	var fur_mat := ToyMaterials.plush(fur)
	var belly_mat := mat(belly, 1.0, 0.0)
	var black := ToyMaterials.glossy_eye()
	# body + head: head is now MUCH bigger (0.38 vs 0.30) so the
	# face + ears survive at race distance. The driver sits higher
	# (head top ~y 1.5 in kart space) — the animal, not the kart,
	# is the tallest thing the child sees from behind.
	_sphere(driver, 0.28, Vector3(0, 0.18, 0), fur_mat, Vector3(1, 0.9, 0.9))
	var head := _sphere(driver, 0.38, Vector3(0, 0.58, 0), fur_mat)
	# muzzle / snout: longer and wider, so the face has a front
	_sphere(driver, 0.17, Vector3(0, 0.50, -0.32), belly_mat, Vector3(1.25, 0.85, 1.0))
	_sphere(driver, 0.07, Vector3(0, 0.56, -0.47), black)
	# cheeks (pink, friendly) + big eyes with glints
	_sphere(driver, 0.06, Vector3(-0.24, 0.48, -0.30), mat(Color(1, 0.65, 0.65), 0.8, 0.0))
	_sphere(driver, 0.06, Vector3(0.24, 0.48, -0.30), mat(Color(1, 0.65, 0.65), 0.8, 0.0))
	for ex in [-0.15, 0.15]:
		_sphere(driver, 0.07, Vector3(ex, 0.66, -0.33), black)
		_sphere(driver, 0.022, Vector3(ex - 0.025, 0.68, -0.38), mat(Color(1, 1, 1), 0.3, 0.0))
	_box(driver, Vector3(0.15, 0.025, 0.02), Vector3(0, 0.42, -0.44), black)
	# thin headband only (checkered accent)
	_cyl(driver, 0.385, 0.385, 0.08, Vector3(0, 0.82, 0), mat(Color(1, 1, 1), 0.5, 0.0))
	_cyl(driver, 0.39, 0.39, 0.03, Vector3(0, 0.78, 0), mat(accent, 0.5, 0.0))
	# arms on the wheel + steering wheel
	_cyl(driver, 0.06, 0.06, 0.40, Vector3(-0.24, 0.36, -0.26), fur_mat, Vector3(1.1, 0, 0.25))
	_cyl(driver, 0.06, 0.06, 0.40, Vector3(0.24, 0.36, -0.26), fur_mat, Vector3(1.1, 0, -0.25))
	_cyl(driver, 0.19, 0.19, 0.05, Vector3(0, 0.42, -0.38), mat(Color(0.15, 0.15, 0.18), 0.5, 0.3), Vector3(1.2, 0, 0))
	# --- ears / tails: ONE oversized feature per animal, and the
	# tail RISES above the kart so the rear silhouette is the animal.
	# Ears are registered on the kart root (meta "ears") so main.gd
	# can sway them gently with steering.
	var ears: Array = []
	match animal:
		"dog":
			# LONG floppy ears, dark brown, hanging PAST the chin
			# on both sides of the head — teardrop, wider at the
			# bottom. Plus a dark patch over one eye (a spotty dog)
			# and a tail that sticks UP behind the kart.
			var ear_mat := mat(Color(0.45, 0.28, 0.12), 1.0, 0.0)
			for side in [-1.0, 1.0]:
				var ear := _sphere(driver, 0.16, Vector3(side * 0.38, 0.48, 0.04), ear_mat, Vector3(0.65, 2.1, 0.85))
				ear.rotation.z = side * 0.22
				ears.append(ear)
			_sphere(driver, 0.16, Vector3(-0.18, 0.72, -0.28), ear_mat, Vector3(1.1, 0.8, 0.4))
			for i in range(3):
				_sphere(driver, 0.09, Vector3(0.05, 0.30 + i * 0.16, 0.34 + i * 0.06), ear_mat)
		"cat":
			# TALL triangular ears with PINK inner ears, whiskers,
			# and a thick tail that CURVES UP on the right side,
			# rising above the spoiler — the cat's rear signature.
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.17, 0.46, Vector3(side * 0.23, 1.02, 0), fur_mat)
				ear.rotation.z = -side * 0.10
				ears.append(ear)
				_cyl(driver, 0.0, 0.09, 0.28, Vector3(side * 0.23, 0.98, -0.06), mat(Color(1, 0.65, 0.75), 0.7, 0.0))
			for wy in [0.52, 0.56, 0.60]:
				_box(driver, Vector3(0.22, 0.018, 0.018), Vector3(-0.36, wy, -0.36), mat(Color(1, 1, 1), 0.6, 0.0))
				_box(driver, Vector3(0.22, 0.018, 0.018), Vector3(0.36, wy, -0.36), mat(Color(1, 1, 1), 0.6, 0.0))
			for i in range(6):
				var t := float(i) / 5.0
				_sphere(driver, 0.075, Vector3(0.10 + t * 0.28, 0.30 + sin(t * 1.6) * 0.30, 0.36 + t * 0.05), fur_mat)
		"sheep":
			# WOOL CLOUD: a full ring of puffs around the head AND
			# puffs on the shoulders, so the silhouette is a cloud
			# with a small DARK face in the middle (smooth face vs
			# fluffy outline = the sheep reads instantly).
			for a in range(12):
				var ang := TAU * a / 12.0
				_sphere(driver, 0.16, Vector3(cos(ang) * 0.36, 0.72 + sin(ang) * 0.20, sin(ang) * 0.12), mat(Color(1, 1, 1), 1.0, 0.0))
			_sphere(driver, 0.17, Vector3(0, 0.98, 0), mat(Color(1, 1, 1), 1.0, 0.0))
			for off in [Vector3(-0.30, 0.28, 0.1), Vector3(0.30, 0.28, 0.1), Vector3(0, 0.30, 0.22)]:
				_sphere(driver, 0.14, off, mat(Color(1, 1, 1), 1.0, 0.0))
			_sphere(driver, 0.20, Vector3(0, 0.58, -0.30), mat(Color(0.25, 0.22, 0.20), 0.9, 0.0), Vector3(1.1, 0.9, 0.6))
			_sphere(driver, 0.11, Vector3(-0.38, 0.66, 0), mat(Color(0.2, 0.2, 0.2), 0.8, 0.0))
			_sphere(driver, 0.11, Vector3(0.38, 0.66, 0), mat(Color(0.2, 0.2, 0.2), 0.8, 0.0))
		"bunny":
			# VERY long upright ears, white with pink inner, plus a
			# big cotton tail that pokes up behind the kart.
			for side in [-1.0, 1.0]:
				var ear := _box(driver, Vector3(0.14, 0.78, 0.06), Vector3(side * 0.17, 1.22, 0), mat(Color(1, 1, 1), 0.7, 0.0))
				ears.append(ear)
				_box(driver, Vector3(0.07, 0.60, 0.02), Vector3(side * 0.17, 1.18, -0.04), mat(Color(1, 0.65, 0.75), 0.7, 0.0))
			_sphere(driver, 0.13, Vector3(0, 0.42, 0.36), mat(Color(1, 1, 1), 1.0, 0.0))
		"fox":
			# Tall pointed ears + a BUSHY tail: a cluster of orange
			# spheres with a white tip, rising high behind the kart.
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.15, 0.42, Vector3(side * 0.22, 1.00, 0), fur_mat)
				ears.append(ear)
			for i in range(4):
				_sphere(driver, 0.13 - i * 0.015, Vector3(-0.05 - i * 0.05, 0.32 + i * 0.18, 0.36 + i * 0.04), fur_mat)
			_sphere(driver, 0.10, Vector3(-0.22, 0.92, 0.50), mat(Color(1, 1, 1), 0.9, 0.0))
		"panda":
			# Round BLACK ears + big black eye patches — the panda
			# is black-and-white, no other animal is.
			_sphere(driver, 0.13, Vector3(-0.30, 0.92, 0), black)
			_sphere(driver, 0.13, Vector3(0.30, 0.92, 0), black)
			_sphere(driver, 0.09, Vector3(-0.15, 0.66, -0.34), black, Vector3(1, 1.4, 0.5))
			_sphere(driver, 0.09, Vector3(0.15, 0.66, -0.34), black, Vector3(1, 1.4, 0.5))
		"turtle":
			# A big green SHELL DOME on the back — from behind, the
			# turtle IS a dome. Small green head, tiny ears.
			_sphere(driver, 0.44, Vector3(0, 0.30, 0.32), mat(Color(0.25, 0.5, 0.25), 0.6, 0.0), Vector3(1, 0.75, 0.55))
			_sphere(driver, 0.10, Vector3(-0.34, 0.72, 0), fur_mat)
			_sphere(driver, 0.10, Vector3(0.34, 0.72, 0), fur_mat)
		"monkey":
			# Big ROUND ears + a long tail that CURLS UP on the left,
			# rising above the kart.
			_sphere(driver, 0.14, Vector3(-0.38, 0.68, 0), mat(Color(0.4, 0.25, 0.12), 1.0, 0.0))
			_sphere(driver, 0.14, Vector3(0.38, 0.68, 0), mat(Color(0.4, 0.25, 0.12), 1.0, 0.0))
			for i in range(5):
				var t := float(i) / 4.0
				_sphere(driver, 0.07, Vector3(-0.10 - t * 0.25, 0.32 + sin(t * 2.2) * 0.28, 0.36), mat(Color(0.4, 0.25, 0.12), 1.0, 0.0))
	if not ears.is_empty():
		root.set_meta("ears", ears)
		var bases: Array = []
		for e in ears:
			bases.append(e.rotation)
		root.set_meta("ear_base", bases)
	head = head  # keep reference for future animation hooks
