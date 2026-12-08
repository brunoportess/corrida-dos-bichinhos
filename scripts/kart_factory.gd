class_name KartFactory
extends RefCounted

## Builds a kart + animal driver from Godot primitives only.
## Art direction (this round): toy-village collectible karts with
## SATIN paint, plush-soft drivers, matte rubber tyres. No downloaded
## models, no copyrighted characters, no Asset Library packs: original
## animals, all shapes made here.
## The driver is SMALL and seated LOW, face / ears / snout / wool
## fully visible — only a thin headband, never a closed helmet.
## Drivers are seen mostly FROM BEHIND in the race, so each animal
## has a big rear silhouette signature + a LARGE emblem on the back
## of the kart (paw / ears / wool cloud), recognisable by shape.

const ANIMALS := {
	"dog":   {"name": "Cachorro",   "fur": Color(0.72, 0.48, 0.22), "belly": Color(0.95, 0.82, 0.62), "kart": Color(0.85, 0.25, 0.15), "accent": Color(1, 0.8, 0.2),  "emblem": "🐾"},
	"cat":   {"name": "Gatinha",    "fur": Color(0.95, 0.62, 0.25), "belly": Color(1, 0.9, 0.75),    "kart": Color(0.95, 0.55, 0.1),  "accent": Color(0.2, 0.6, 1),   "emblem": "🐱"},
	"sheep": {"name": "Carneirinho","fur": Color(0.96, 0.96, 0.94), "belly": Color(0.9, 0.9, 0.88),    "kart": Color(0.35, 0.7, 0.95),  "accent": Color(1, 0.4, 0.55),  "emblem": "☁️"},
	"bunny": {"name": "Coelhinha",  "fur": Color(0.97, 0.97, 0.97), "belly": Color(1, 0.85, 0.9),     "kart": Color(0.95, 0.45, 0.65), "accent": Color(0.6, 0.4, 0.9),  "emblem": "🐰"},
	"fox":   {"name": "Raposa",     "fur": Color(0.9, 0.45, 0.15),  "belly": Color(1, 0.9, 0.8),      "kart": Color(0.2, 0.65, 0.35),  "accent": Color(1, 0.85, 0.2),  "emblem": "🦊"},
	"panda": {"name": "Panda",      "fur": Color(0.95, 0.95, 0.95), "belly": Color(0.95, 0.95, 0.95), "kart": Color(0.15, 0.15, 0.2),  "accent": Color(0.4, 0.8, 0.3),  "emblem": "🐼"},
	"turtle":{"name": "Tartaruga",  "fur": Color(0.35, 0.7, 0.35),  "belly": Color(0.95, 0.9, 0.6),    "kart": Color(0.15, 0.55, 0.85), "accent": Color(1, 0.75, 0.2),  "emblem": "🐢"},
	"monkey":{"name": "Macaquinho", "fur": Color(0.55, 0.38, 0.2),  "belly": Color(0.95, 0.8, 0.6),    "kart": Color(0.6, 0.35, 0.8),   "accent": Color(1, 0.6, 0.2),   "emblem": "🐵"},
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
	# Single-sided: a number only ever shows from the side it is
	# meant to be read from. Otherwise the nose number shows
	# MIRRORED from the race camera behind the kart (it faces the
	# front, so from behind you see its back).
	l.double_sided = false
	parent.add_child(l)
	return l

# --- rear emblems: built from shapes, recognisable without reading ----
static func _paw_emblem(parent: Node3D, pos: Vector3, scale_f: float, pad_color: Color, badge_color: Color) -> void:
	# white round badge + a paw (one big pad + four toes), facing +z
	var badge := _cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.06, pos, mat(badge_color, 0.4, 0.1), Vector3(PI / 2, 0, 0))
	badge.position = pos
	var pad_mat := mat(pad_color, 0.6, 0.0)
	var z := pos.z + 0.05
	_sphere(parent, 0.16 * scale_f, Vector3(pos.x, pos.y - 0.08 * scale_f, z), pad_mat, Vector3(1.2, 0.9, 0.4))
	for i in range(4):
		var ang := -0.9 + i * 0.6
		_sphere(parent, 0.07 * scale_f, Vector3(pos.x + sin(ang) * 0.22 * scale_f, pos.y + 0.14 * scale_f + cos(ang) * 0.05 * scale_f, z), pad_mat, Vector3(1, 1, 0.4))

static func _triangle_emblem(parent: Node3D, pos: Vector3, scale_f: float, color: Color) -> void:
	# two triangular cat ears on a white badge, facing +z
	_cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.06, pos, mat(Color(1, 1, 1), 0.4, 0.1), Vector3(PI / 2, 0, 0))
	var ear_mat := mat(color, 0.7, 0.0)
	var z := pos.z + 0.05
	for ex in [-0.16, 0.16]:
		_cyl(parent, 0.0, 0.13 * scale_f, 0.30 * scale_f, Vector3(pos.x + ex * scale_f, pos.y + 0.08 * scale_f, z), ear_mat)

static func _wool_emblem(parent: Node3D, pos: Vector3, scale_f: float) -> void:
	# a wool cloud on a soft-blue badge, facing +z
	_cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.06, pos, mat(Color(0.85, 0.9, 1), 0.4, 0.1), Vector3(PI / 2, 0, 0))
	var wool := mat(Color(1, 1, 1), 1.0, 0.0)
	var z := pos.z + 0.05
	for off in [Vector3(-0.18, -0.05, 0), Vector3(0, 0.08, 0), Vector3(0.18, -0.05, 0), Vector3(-0.09, 0.12, 0), Vector3(0.09, 0.12, 0)]:
		_sphere(parent, 0.11 * scale_f, Vector3(pos.x + off.x * scale_f, pos.y + off.y * scale_f, z), wool)

static func _rear_emblem(root: Node3D, animal: String, info: Dictionary, pos: Vector3) -> void:
	var accent: Color = info["accent"]
	match animal:
		"dog", "fox", "monkey":
			_paw_emblem(root, pos, 1.0, Color(0.25, 0.18, 0.12), Color(1, 1, 1))
		"cat":
			_triangle_emblem(root, pos, 1.0, Color(0.95, 0.62, 0.25))
		"sheep", "bunny":
			_wool_emblem(root, pos, 1.0)
		"panda":
			_paw_emblem(root, pos, 1.0, Color(0.1, 0.1, 0.1), Color(1, 1, 1))
		"turtle":
			# shell dome on a green badge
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
	# SATIN paint: low roughness, a little metal — glossy like a
	# collectible toy car, but no mirror shine and no flashing.
	var body_mat := mat(kart_color, 0.32, 0.35)
	var dark := mat(Color(0.12, 0.12, 0.14), 0.7, 0.2)
	var chrome := mat(Color(0.85, 0.87, 0.9), 0.25, 0.85)
	var white_mat := mat(Color(0.96, 0.96, 0.96), 0.4, 0.1)
	# --- contact shadow: soft dark ellipse under the kart, gives it
	# weight on the asphalt even where the sun shadow is soft --------
	_cyl(root, 0.95, 0.95, 0.02, Vector3(0, 0.03, 0), _transparent_mat(Color(0, 0, 0), 0.30), Vector3(0, 0, 0)).scale = Vector3(1.0, 1.0, 1.5)
	# --- body: ROUNDED, toy-like — a flattened sphere for the tub,
	# a smaller sphere for the nose, not stacked boxes ---------------
	_sphere(root, 0.75, Vector3(0, 0.42, 0.15), body_mat, Vector3(0.95, 0.42, 1.45))
	_sphere(root, 0.55, Vector3(0, 0.40, -0.85), body_mat, Vector3(0.95, 0.55, 1.0))
	_box(root, Vector3(0.9, 0.22, 0.7), Vector3(0, 0.62, 0.55), dark)  # seat back
	_box(root, Vector3(1.5, 0.08, 0.35), Vector3(0, 0.34, -1.25), dark)  # front wing
	# spoiler: posts + wide wing + LARGE rear emblem on its back face
	_box(root, Vector3(0.08, 0.35, 0.08), Vector3(-0.5, 0.75, 1.0), dark)
	_box(root, Vector3(0.08, 0.35, 0.08), Vector3(0.5, 0.75, 1.0), dark)
	_box(root, Vector3(1.55, 0.09, 0.42), Vector3(0, 0.95, 1.02), body_mat)
	_box(root, Vector3(1.55, 0.09, 0.06), Vector3(0, 0.99, 1.24), mat(accent, 0.5, 0.1))
	_rear_emblem(root, animal, info, Vector3(0, 0.95, 1.28))
	# rear bumper: its own finish — wide white bar + chrome strip,
	# so the back of the kart reads as a finished toy, not a box edge
	_box(root, Vector3(1.45, 0.18, 0.18), Vector3(0, 0.38, 1.32), white_mat)
	_box(root, Vector3(1.45, 0.05, 0.05), Vector3(0, 0.48, 1.42), chrome)
	# stripe down the middle
	_box(root, Vector3(0.28, 0.02, 2.0), Vector3(0, 0.59, -0.1), mat(Color(1, 1, 1), 0.5, 0.1))
	# headlights (soft glow, no flashing) + taillights
	_sphere(root, 0.09, Vector3(-0.42, 0.48, -1.28), mat(Color(1, 0.95, 0.7), 0.3, 0.0, Color(1, 0.9, 0.55)))
	_sphere(root, 0.09, Vector3(0.42, 0.48, -1.28), mat(Color(1, 0.95, 0.7), 0.3, 0.0, Color(1, 0.9, 0.55)))
	_sphere(root, 0.07, Vector3(-0.5, 0.5, 1.12), mat(Color(1, 0.15, 0.15), 0.3, 0.0, Color(1, 0.1, 0.1)))
	_sphere(root, 0.07, Vector3(0.5, 0.5, 1.12), mat(Color(1, 0.15, 0.15), 0.3, 0.0, Color(1, 0.1, 0.1)))
	# exhausts
	_cyl(root, 0.07, 0.07, 0.3, Vector3(-0.28, 0.45, 1.15), chrome, Vector3(PI / 2, 0, 0))
	_cyl(root, 0.07, 0.07, 0.3, Vector3(0.28, 0.45, 1.15), chrome, Vector3(PI / 2, 0, 0))
	# wheels: MATTE rubber tyres + coloured hub + white ring.
	# Fenders: flattened spheres over each wheel, following its curve.
	var wheel_mat := mat(Color(0.08, 0.08, 0.09), 0.95, 0.0)
	var hub_mat := mat(accent, 0.4, 0.3)
	for wx in [-0.72, 0.72]:
		for wz in [-0.85, 0.85]:
			_cyl(root, 0.36, 0.36, 0.28, Vector3(wx, 0.36, wz), wheel_mat, Vector3(0, 0, PI / 2))
			_cyl(root, 0.18, 0.18, 0.30, Vector3(wx, 0.36, wz), hub_mat, Vector3(0, 0, PI / 2))
			_sphere(root, 0.42, Vector3(wx, 0.42, wz), body_mat, Vector3(0.9, 0.55, 1.05))
	# big number on the nose + spoiler. Verified with A/B test scenes
	# in the exact camera poses (shots/label_race_plain.png vs
	# label_race_pi.png, label_test2.png): a Label3D reads correctly
	# from the side its front faces and mirrored from the other side.
	# The NOSE is seen from the front (-z side, e.g. the selection
	# preview), so it needs rotation.y = PI; the SPOILER is seen from
	# the race camera behind the kart (+z side), so it stays unrotated.
	var num := "%02d" % number
	var nl := _number_label(root, num, Vector3(0, 0.62, -1.32), 0.006, Color(1, 1, 1))
	nl.rotation = Vector3(-0.35, PI, 0)
	# Spoiler number moved down to (0, 0.70, 1.32): the old spot
	# (0, 1.02, 1.26) sat exactly behind the large rear emblem, so
	# the race camera never saw it — and the nose number showed
	# mirrored above the driver's head instead. This spot is below
	# the wing, above the bumper, facing the race camera.
	_number_label(root, num, Vector3(0, 0.70, 1.32), 0.004, Color(1, 1, 1))
	# --- driver: small, seated low, fully visible ----------------------
	var driver := Node3D.new()
	driver.name = "Driver"
	driver.position = Vector3(0, 0.55, 0.45)
	root.add_child(driver)
	_build_animal(driver, animal, info, root)
	return root

static func _build_animal(driver: Node3D, animal: String, info: Dictionary, root: Node3D) -> void:
	var fur: Color = info["fur"]
	var belly: Color = info["belly"]
	var accent: Color = info["accent"]
	# PLUSH fur: very rough, no metal — soft toy, not plastic.
	var fur_mat := mat(fur, 1.0, 0.0)
	var belly_mat := mat(belly, 1.0, 0.0)
	var black := mat(Color(0.08, 0.08, 0.08), 0.4, 0.0)
	# body (mostly hidden in the seat) + head
	_sphere(driver, 0.24, Vector3(0, 0.18, 0), fur_mat, Vector3(1, 0.9, 0.9))
	var head := _sphere(driver, 0.30, Vector3(0, 0.48, 0), fur_mat)
	# muzzle / snout
	_sphere(driver, 0.13, Vector3(0, 0.42, -0.26), belly_mat, Vector3(1.2, 0.8, 1.0))
	_sphere(driver, 0.055, Vector3(0, 0.47, -0.38), black)
	# eyes: big, friendly, with a white glint
	for ex in [-0.12, 0.12]:
		_sphere(driver, 0.055, Vector3(ex, 0.55, -0.26), black)
		_sphere(driver, 0.018, Vector3(ex - 0.02, 0.57, -0.30), mat(Color(1, 1, 1), 0.3, 0.0))
	# smile
	_box(driver, Vector3(0.12, 0.02, 0.02), Vector3(0, 0.36, -0.36), black)
	# thin headband only (checkered accent: small white band + accent stripe)
	_cyl(driver, 0.305, 0.305, 0.07, Vector3(0, 0.66, 0), mat(Color(1, 1, 1), 0.5, 0.0))
	_cyl(driver, 0.31, 0.31, 0.025, Vector3(0, 0.63, 0), mat(accent, 0.5, 0.0))
	# arms on the wheel
	_cyl(driver, 0.05, 0.05, 0.34, Vector3(-0.2, 0.32, -0.22), fur_mat, Vector3(1.1, 0, 0.25))
	_cyl(driver, 0.05, 0.05, 0.34, Vector3(0.2, 0.32, -0.22), fur_mat, Vector3(1.1, 0, -0.25))
	# steering wheel
	_cyl(driver, 0.16, 0.16, 0.04, Vector3(0, 0.38, -0.32), mat(Color(0.15, 0.15, 0.18), 0.5, 0.3), Vector3(1.2, 0, 0))
	# --- ears / signature, per animal (visible from behind too) -------
	# Ears are registered on the kart root (meta "ears") so main.gd can
	# sway them gently with steering — a small sign of life, no sudden
	# motion. Their base rotation is stored in meta "ear_base".
	var ears: Array = []
	match animal:
		"dog":
			# LONG floppy ears: bigger than before, hanging down the
			# sides of the head — the dog's rear silhouette.
			var ear_mat := mat(Color(0.45, 0.28, 0.12), 1.0, 0.0)
			for side in [-1.0, 1.0]:
				var ear := _sphere(driver, 0.13, Vector3(side * 0.30, 0.42, 0.02), ear_mat, Vector3(0.65, 1.9, 0.85))
				ear.rotation.z = side * 0.25
				ears.append(ear)
			_sphere(driver, 0.09, Vector3(0, 0.30, 0.28), mat(Color(0.45, 0.28, 0.12), 1.0, 0.0))  # tail
		"cat":
			# TALL triangular ears + a curved tail (spheres along an arc)
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.13, 0.32, Vector3(side * 0.18, 0.82, 0), fur_mat)
				ear.rotation.z = -side * 0.12
				ears.append(ear)
			var tail_mat := fur_mat
			for i in range(5):
				var t := float(i) / 4.0
				_sphere(driver, 0.06, Vector3(0.05 + t * 0.22, 0.28 + sin(t * 1.4) * 0.18, 0.30 + t * 0.08), tail_mat)
			for wy in [0.44, 0.48]:
				_box(driver, Vector3(0.16, 0.015, 0.015), Vector3(-0.3, wy, -0.3), mat(Color(1, 1, 1), 0.6, 0.0))
				_box(driver, Vector3(0.16, 0.015, 0.015), Vector3(0.3, wy, -0.3), mat(Color(1, 1, 1), 0.6, 0.0))
		"sheep":
			# WAVY wool outline: a full ring of puffs around the head,
			# bigger than before, so the silhouette is a cloud.
			for a in range(10):
				var ang := TAU * a / 10.0
				_sphere(driver, 0.13, Vector3(cos(ang) * 0.28, 0.62 + sin(ang) * 0.16, sin(ang) * 0.1), mat(Color(1, 1, 1), 1.0, 0.0))
			_sphere(driver, 0.14, Vector3(0, 0.80, 0), mat(Color(1, 1, 1), 1.0, 0.0))
			_sphere(driver, 0.09, Vector3(-0.3, 0.55, 0), mat(Color(0.2, 0.2, 0.2), 0.8, 0.0))
			_sphere(driver, 0.09, Vector3(0.3, 0.55, 0), mat(Color(0.2, 0.2, 0.2), 0.8, 0.0))
			_sphere(driver, 0.1, Vector3(0, 0.30, 0.28), mat(Color(1, 1, 1), 1.0, 0.0))  # wool tail
		"bunny":
			for side in [-1.0, 1.0]:
				var ear := _box(driver, Vector3(0.11, 0.55, 0.05), Vector3(side * 0.13, 0.95, 0), mat(Color(1, 1, 1), 0.7, 0.0))
				ears.append(ear)
				_box(driver, Vector3(0.05, 0.4, 0.02), Vector3(side * 0.13, 0.93, -0.03), mat(Color(1, 0.65, 0.75), 0.7, 0.0))
			_sphere(driver, 0.1, Vector3(0, 0.28, 0.28), mat(Color(1, 1, 1), 1.0, 0.0))  # cotton tail
		"fox":
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.12, 0.28, Vector3(side * 0.18, 0.80, 0), fur_mat)
				ears.append(ear)
			_sphere(driver, 0.11, Vector3(0, 0.30, 0.30), mat(Color(1, 1, 1), 0.8, 0.0))
		"panda":
			_sphere(driver, 0.10, Vector3(-0.24, 0.72, 0), black)
			_sphere(driver, 0.10, Vector3(0.24, 0.72, 0), black)
			_sphere(driver, 0.07, Vector3(-0.12, 0.55, -0.27), black, Vector3(1, 1.3, 0.5))
			_sphere(driver, 0.07, Vector3(0.12, 0.55, -0.27), black, Vector3(1, 1.3, 0.5))
		"turtle":
			_sphere(driver, 0.34, Vector3(0, 0.22, 0.24), mat(Color(0.25, 0.5, 0.25), 0.6, 0.0), Vector3(1, 0.75, 0.5))  # shell on the back
			_sphere(driver, 0.09, Vector3(-0.28, 0.6, 0), fur_mat)
			_sphere(driver, 0.09, Vector3(0.28, 0.6, 0), fur_mat)
		"monkey":
			_sphere(driver, 0.11, Vector3(-0.30, 0.55, 0), mat(Color(0.4, 0.25, 0.12), 1.0, 0.0))
			_sphere(driver, 0.11, Vector3(0.30, 0.55, 0), mat(Color(0.4, 0.25, 0.12), 1.0, 0.0))
			_sphere(driver, 0.10, Vector3(0, 0.30, 0.30), mat(Color(0.4, 0.25, 0.12), 1.0, 0.0))  # curly tail
	if not ears.is_empty():
		root.set_meta("ears", ears)
		var bases: Array = []
		for e in ears:
			bases.append(e.rotation)
		root.set_meta("ear_base", bases)
	head = head  # keep reference for future animation hooks
