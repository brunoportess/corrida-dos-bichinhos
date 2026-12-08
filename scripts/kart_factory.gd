class_name KartFactory
extends RefCounted

## Builds sculpted toy-CG karts + expressive plush animal drivers
## + live exhaust boost & tire dust VFX from Godot primitives.

const ANIMALS := {
	"dog":    {"name": "Cachorro",    "fur": Color(0.76, 0.52, 0.25), "belly": Color(0.97, 0.85, 0.66), "kart": Color(0.88, 0.20, 0.14), "accent": Color(1.0, 0.82, 0.18), "iris": Color(0.32, 0.58, 0.92), "emblem": "🐾"},
	"cat":    {"name": "Gatinha",     "fur": Color(0.96, 0.64, 0.26), "belly": Color(1.0, 0.92, 0.78),  "kart": Color(0.96, 0.50, 0.10), "accent": Color(0.18, 0.65, 1.0), "iris": Color(0.24, 0.76, 0.45), "emblem": "🐱"},
	"sheep":  {"name": "Carneirinho", "fur": Color(0.96, 0.96, 0.95), "belly": Color(0.92, 0.92, 0.90), "kart": Color(0.22, 0.66, 0.96), "accent": Color(1.0, 0.42, 0.60), "iris": Color(0.30, 0.62, 0.92), "emblem": "☁️"},
	"bunny":  {"name": "Coelhinha",   "fur": Color(0.97, 0.96, 0.98), "belly": Color(1.0, 0.86, 0.92),  "kart": Color(0.94, 0.36, 0.64), "accent": Color(0.58, 0.38, 0.96), "iris": Color(0.55, 0.35, 0.85), "emblem": "🐰"},
	"fox":    {"name": "Raposa",      "fur": Color(0.92, 0.44, 0.14), "belly": Color(1.0, 0.91, 0.82),  "kart": Color(0.16, 0.68, 0.34), "accent": Color(1.0, 0.84, 0.18), "iris": Color(0.25, 0.72, 0.38), "emblem": "🦊"},
	"panda":  {"name": "Panda",       "fur": Color(0.96, 0.96, 0.96), "belly": Color(0.95, 0.95, 0.95), "kart": Color(0.16, 0.18, 0.24), "accent": Color(0.36, 0.84, 0.32), "iris": Color(0.22, 0.52, 0.86), "emblem": "🐼"},
	"turtle": {"name": "Tartaruga",   "fur": Color(0.34, 0.72, 0.34), "belly": Color(0.96, 0.90, 0.62), "kart": Color(0.14, 0.54, 0.88), "accent": Color(1.0, 0.76, 0.18), "iris": Color(0.88, 0.55, 0.16), "emblem": "🐢"},
	"monkey": {"name": "Macaquinho",  "fur": Color(0.58, 0.40, 0.22), "belly": Color(0.96, 0.82, 0.64), "kart": Color(0.58, 0.30, 0.86), "accent": Color(1.0, 0.62, 0.16), "iris": Color(0.32, 0.58, 0.88), "emblem": "🐵"},
}

static func mat(color: Color, rough := 0.55, metallic := 0.15, emission := Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	if emission != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.65
	return m

static func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 24
	s.rings = 16
	mi.mesh = s
	mi.position = pos
	mi.scale = scale
	mi.rotation = rot
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 20
	c.rings = 8
	mi.mesh = c
	mi.position = pos
	mi.rotation = rot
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

static func _torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner_r
	t.outer_radius = outer_r
	t.rings = 20
	t.ring_segments = 10
	mi.mesh = t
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
	l.outline_size = 14
	l.outline_modulate = Color(0.05, 0.05, 0.08)
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.double_sided = false
	parent.add_child(l)
	return l

# --- rear emblems: built from crisp 3D shapes -------------------------
static func _paw_emblem(parent: Node3D, pos: Vector3, scale_f: float, pad_color: Color, badge_color: Color) -> void:
	_cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.07, pos, mat(badge_color, 0.3, 0.1), Vector3(PI / 2, 0, 0))
	var pad_mat := mat(pad_color, 0.5, 0.0)
	var z := pos.z + 0.05
	_sphere(parent, 0.16 * scale_f, Vector3(pos.x, pos.y - 0.08 * scale_f, z), pad_mat, Vector3(1.2, 0.9, 0.4))
	for i in range(4):
		var ang := -0.9 + i * 0.6
		_sphere(parent, 0.07 * scale_f, Vector3(pos.x + sin(ang) * 0.22 * scale_f, pos.y + 0.14 * scale_f + cos(ang) * 0.05 * scale_f, z), pad_mat, Vector3(1, 1, 0.4))

static func _triangle_emblem(parent: Node3D, pos: Vector3, scale_f: float, color: Color) -> void:
	_cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.07, pos, mat(Color(1, 1, 1), 0.3, 0.1), Vector3(PI / 2, 0, 0))
	var ear_mat := mat(color, 0.6, 0.0)
	var z := pos.z + 0.05
	for ex in [-0.16, 0.16]:
		_cyl(parent, 0.0, 0.13 * scale_f, 0.30 * scale_f, Vector3(pos.x + ex * scale_f, pos.y + 0.08 * scale_f, z), ear_mat)

static func _wool_emblem(parent: Node3D, pos: Vector3, scale_f: float) -> void:
	_cyl(parent, 0.42 * scale_f, 0.42 * scale_f, 0.07, pos, mat(Color(0.85, 0.92, 1), 0.3, 0.1), Vector3(PI / 2, 0, 0))
	var wool := mat(Color(1, 1, 1), 0.9, 0.0)
	var z := pos.z + 0.05
	for off in [Vector3(-0.18, -0.05, 0), Vector3(0, 0.08, 0), Vector3(0.18, -0.05, 0), Vector3(-0.09, 0.12, 0), Vector3(0.09, 0.12, 0)]:
		_sphere(parent, 0.11 * scale_f, Vector3(pos.x + off.x * scale_f, pos.y + off.y * scale_f, z), wool)

static func _rear_emblem(root: Node3D, animal: String, info: Dictionary, pos: Vector3) -> void:
	var accent: Color = info["accent"]
	match animal:
		"dog", "fox", "monkey":
			_paw_emblem(root, pos, 0.62, Color(0.25, 0.16, 0.10), Color(1, 1, 1))
		"cat":
			_triangle_emblem(root, pos, 0.62, Color(0.95, 0.62, 0.25))
		"sheep", "bunny":
			_wool_emblem(root, pos, 0.62)
		"panda":
			_paw_emblem(root, pos, 0.62, Color(0.1, 0.1, 0.1), Color(1, 1, 1))
		"turtle":
			_cyl(root, 0.28, 0.28, 0.06, pos, mat(Color(1, 1, 1), 0.35, 0.1), Vector3(PI / 2, 0, 0))
			_sphere(root, 0.16, Vector3(pos.x, pos.y, pos.z + 0.05), mat(Color(0.25, 0.52, 0.25), 0.55, 0.0), Vector3(1, 0.75, 0.5))
		_:
			_paw_emblem(root, pos, 0.62, accent, Color(1, 1, 1))

static func _make_boost_emitter(pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.amount = 24
	p.lifetime = 0.22
	p.local_coords = true
	p.direction = Vector3(0, 0.12, 1)
	p.spread = 10.0
	p.gravity = Vector3(0, 0.2, 0)
	p.initial_velocity_min = 6.2
	p.initial_velocity_max = 8.6
	p.scale_amount_min = 0.45
	p.scale_amount_max = 0.85
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.92, 0.35, 0.98))
	ramp.add_point(0.45, Color(1.0, 0.46, 0.06, 0.90))
	ramp.add_point(1.0, Color(0.95, 0.16, 0.02, 0.0))
	p.color_ramp = ramp
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	sm.radial_segments = 10
	sm.rings = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.material = m
	p.mesh = sm
	return p

static func _make_dust_emitter(pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.amount = 14
	p.lifetime = 0.55
	p.local_coords = false
	p.direction = Vector3(0, 0.35, 1)
	p.spread = 22.0
	p.gravity = Vector3(0, 0.25, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.8
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.35
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.98, 0.96, 0.90, 0.50))
	ramp.add_point(1.0, Color(0.98, 0.96, 0.92, 0.0))
	p.color_ramp = ramp
	var sm := SphereMesh.new()
	sm.radius = 0.17
	sm.height = 0.34
	sm.radial_segments = 8
	sm.rings = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	p.mesh = sm
	return p

static func build_kart(animal: String, number: int) -> Node3D:
	var info: Dictionary = ANIMALS[animal]
	var kart_color: Color = info["kart"]
	var accent: Color = info["accent"]
	var root := Node3D.new()
	root.name = "Kart_" + animal

	# Soft radial ground contact shadow
	var shadow := MeshInstance3D.new()
	var splane := PlaneMesh.new()
	splane.size = Vector2(2.35, 3.85)
	shadow.mesh = splane
	shadow.position = Vector3(0, 0.025, 0.05)
	shadow.material_override = ToyMaterials.contact_shadow()
	root.add_child(shadow)

	# BodyPivot tilts into corners and pitches softly on boost
	var body_pivot := Node3D.new()
	body_pivot.name = "BodyPivot"
	root.add_child(body_pivot)
	root.set_meta("body_tilt", body_pivot)

	var body_mat := ToyMaterials.paint(kart_color)
	var accent_mat := ToyMaterials.paint(accent)
	var dark := mat(Color(0.11, 0.12, 0.15), 0.65, 0.25)
	var chrome := ToyMaterials.chrome()
	var white_mat := ToyMaterials.paint(Color(0.97, 0.97, 0.98))

	# --- Sculpted lower chassis + splitter -------------------------
	_box(body_pivot, Vector3(1.56, 0.18, 3.12), Vector3(0, 0.28, 0), dark)
	_box(body_pivot, Vector3(1.68, 0.07, 0.38), Vector3(0, 0.23, -1.52), dark)
	_box(body_pivot, Vector3(1.54, 0.18, 0.24), Vector3(0, 0.34, -1.56), white_mat)

	# --- Sculpted curved main body + side pods ---------------------
	_box(body_pivot, Vector3(1.42, 0.38, 2.28), Vector3(0, 0.56, 0.14), body_mat)
	_capsule(body_pivot, 0.62, 2.85, Vector3(0, 0.60, 0.10), body_mat, Vector3(PI / 2, 0, 0), Vector3(1.16, 1.0, 0.68))
	# Aerodynamic curved side pods
	for sx in [-0.66, 0.66]:
		_capsule(body_pivot, 0.24, 1.65, Vector3(sx, 0.48, 0.12), body_mat, Vector3(PI / 2, 0, 0), Vector3(0.85, 1.0, 0.92))
		_box(body_pivot, Vector3(0.10, 0.14, 1.92), Vector3(sx * 1.18, 0.32, 0.12), accent_mat)
		_box(body_pivot, Vector3(0.05, 0.06, 2.24), Vector3(sx * 1.12, 0.44, 0.14), chrome)
		_box(body_pivot, Vector3(0.03, 0.11, 1.72), Vector3(sx * 1.12, 0.62, 0.12), white_mat)

	# --- Sloped nose cone + hood + racing stripes ------------------
	_box(body_pivot, Vector3(1.30, 0.24, 1.06), Vector3(0, 0.64, -1.04), body_mat, Vector3(-0.28, 0, 0))
	_sphere(body_pivot, 0.58, Vector3(0, 0.60, -1.02), body_mat, Vector3(1.12, 0.48, 1.08), Vector3(-0.24, 0, 0))
	_box(body_pivot, Vector3(0.32, 0.04, 1.85), Vector3(0, 0.81, 0.08), white_mat)
	_box(body_pivot, Vector3(0.32, 0.04, 0.96), Vector3(0, 0.82, -1.05), white_mat, Vector3(-0.28, 0, 0))
	_box(body_pivot, Vector3(0.10, 0.045, 0.96), Vector3(-0.23, 0.82, -1.05), accent_mat, Vector3(-0.28, 0, 0))
	_box(body_pivot, Vector3(0.10, 0.045, 0.96), Vector3(0.23, 0.82, -1.05), accent_mat, Vector3(-0.28, 0, 0))

	# --- Front grille, bezel headlights, windshield & mirrors ------
	_box(body_pivot, Vector3(0.96, 0.22, 0.10), Vector3(0, 0.55, -1.58), dark)
	for hx in [-0.52, 0.52]:
		_cyl(body_pivot, 0.20, 0.20, 0.08, Vector3(hx, 0.64, -1.55), chrome, Vector3(PI / 2, 0, 0))
		_sphere(body_pivot, 0.16, Vector3(hx, 0.64, -1.57), mat(Color(1.0, 0.96, 0.72), 0.15, 0.0, Color(1.0, 0.92, 0.58)), Vector3(1, 1, 0.5))

	# Curved windshield + chrome frame + A-pillars
	_box(body_pivot, Vector3(1.12, 0.54, 0.06), Vector3(0, 0.94, -0.44), ToyMaterials.glass(), Vector3(-0.38, 0, 0))
	_box(body_pivot, Vector3(1.18, 0.06, 0.09), Vector3(0, 1.20, -0.55), chrome)
	for ax in [-0.56, 0.56]:
		_cyl(body_pivot, 0.035, 0.035, 0.56, Vector3(ax, 0.94, -0.45), chrome, Vector3(-0.38, 0, 0))
	# Side mirrors
	for mx in [-0.84, 0.84]:
		_box(body_pivot, Vector3(0.06, 0.06, 0.22), Vector3(mx, 0.96, -0.54), dark)
		_sphere(body_pivot, 0.10, Vector3(mx + (0.08 if mx > 0 else -0.08), 1.00, -0.54), body_mat, Vector3(1.1, 0.85, 0.65))

	# --- Cockpit seat & dashboard ----------------------------------
	_box(body_pivot, Vector3(0.98, 0.62, 0.16), Vector3(0, 0.95, 0.82), dark, Vector3(0.24, 0, 0))
	_box(body_pivot, Vector3(0.86, 0.18, 0.12), Vector3(0, 1.26, 0.88), accent_mat, Vector3(0.24, 0, 0))
	_box(body_pivot, Vector3(0.96, 0.16, 0.55), Vector3(0, 0.62, 0.55), dark)

	# --- Chunky 5-spoke wheels with front steering pivots ----------
	var wheel_mat := ToyMaterials.tyre()
	var rim_mat := mat(Color(0.96, 0.96, 0.98), 0.22, 0.45)
	var wheels: Array = []
	var front_wheels: Array = []
	for wx in [-0.90, 0.90]:
		for wz in [-1.05, 1.05]:
			var is_front: bool = float(wz) < 0.0
			var steer_pivot := Node3D.new()
			steer_pivot.position = Vector3(wx, 0.43, wz)
			body_pivot.add_child(steer_pivot)
			if is_front:
				front_wheels.append(steer_pivot)

			var spin_pivot := Node3D.new()
			steer_pivot.add_child(spin_pivot)
			wheels.append(spin_pivot)

			var side := 1.0 if wx > 0 else -1.0
			# Matte rubber core + beveled sidewalls
			_cyl(spin_pivot, 0.43, 0.43, 0.34, Vector3.ZERO, wheel_mat, Vector3(0, 0, PI / 2))
			_torus(spin_pivot, 0.25, 0.43, Vector3(side * 0.13, 0, 0), wheel_mat, Vector3(0, 0, PI / 2))
			_torus(spin_pivot, 0.25, 0.43, Vector3(-side * 0.13, 0, 0), wheel_mat, Vector3(0, 0, PI / 2))
			# Bright recessed wheel dish + 5-spoke star
			_cyl(spin_pivot, 0.27, 0.27, 0.35, Vector3.ZERO, mat(Color(0.18, 0.20, 0.25), 0.5, 0.4), Vector3(0, 0, PI / 2))
			for sp in range(5):
				var ang := TAU * float(sp) / 5.0
				_box(spin_pivot, Vector3(0.36, 0.48, 0.06), Vector3.ZERO, rim_mat, Vector3(ang, 0, 0))
			_sphere(spin_pivot, 0.10, Vector3(side * 0.18, 0, 0), chrome)
			_cyl(spin_pivot, 0.06, 0.06, 0.38, Vector3.ZERO, accent_mat, Vector3(0, 0, PI / 2))

			# Curved fender cap above each tire
			_box(body_pivot, Vector3(0.36, 0.07, 0.92), Vector3(wx, 0.89, wz), body_mat)
	root.set_meta("wheels", wheels)
	root.set_meta("front_wheels", front_wheels)

	# --- Rear wing, twin exhausts, jewel taillights & number plate --
	_box(body_pivot, Vector3(0.08, 0.36, 0.09), Vector3(-0.56, 0.93, 1.30), dark)
	_box(body_pivot, Vector3(0.08, 0.36, 0.09), Vector3(0.56, 0.93, 1.30), dark)
	_box(body_pivot, Vector3(1.74, 0.10, 0.46), Vector3(0, 1.12, 1.34), body_mat)
	_box(body_pivot, Vector3(0.08, 0.36, 0.52), Vector3(-0.90, 1.12, 1.34), accent_mat)
	_box(body_pivot, Vector3(0.08, 0.36, 0.52), Vector3(0.90, 1.12, 1.34), accent_mat)
	_rear_emblem(body_pivot, animal, info, Vector3(0, 1.12, 1.60))

	# Twin glowing jewel taillights + brake strip
	_box(body_pivot, Vector3(1.32, 0.12, 0.07), Vector3(0, 0.88, 1.50), mat(Color(1.0, 0.14, 0.14), 0.2, 0.0, Color(1.0, 0.12, 0.12)))
	for tx in [-0.56, 0.56]:
		_sphere(body_pivot, 0.11, Vector3(tx, 0.88, 1.54), mat(Color(1.0, 0.2, 0.15), 0.15, 0.0, Color(1.0, 0.25, 0.12)), Vector3(1.1, 0.9, 0.55))

	# Rear bumper + chrome strip
	_box(body_pivot, Vector3(1.52, 0.20, 0.20), Vector3(0, 0.36, 1.52), white_mat)
	_box(body_pivot, Vector3(1.54, 0.05, 0.06), Vector3(0, 0.48, 1.63), chrome)

	# Twin angled chrome exhaust pipes + dark inner bores
	for ex in [-0.34, 0.34]:
		_cyl(body_pivot, 0.09, 0.08, 0.36, Vector3(ex, 0.48, 1.56), chrome, Vector3(PI / 2 - 0.15, 0, 0))
		_cyl(body_pivot, 0.06, 0.06, 0.38, Vector3(ex, 0.48, 1.57), dark, Vector3(PI / 2 - 0.15, 0, 0))

	# Crisp numbers (nose + rear plate)
	var num := "%02d" % number
	var nl := _number_label(body_pivot, num, Vector3(0, 0.92, -1.52), 0.005, Color(1, 1, 1))
	nl.rotation = Vector3(-0.30, PI, 0)
	_box(body_pivot, Vector3(0.95, 0.42, 0.06), Vector3(0, 0.62, 1.51), white_mat)
	_number_label(body_pivot, num, Vector3(0, 0.62, 1.55), 0.004, Color(0.08, 0.09, 0.12))

	# --- Live Exhaust Boost & Rear Tire Dust VFX ------------------
	var boost_fx: Array = []
	var dust_fx: Array = []
	for ex in [-0.34, 0.34]:
		var bf := _make_boost_emitter(Vector3(ex, 0.51, 1.75))
		body_pivot.add_child(bf)
		boost_fx.append(bf)
	for dx in [-0.90, 0.90]:
		var df := _make_dust_emitter(Vector3(dx, 0.12, 1.48))
		body_pivot.add_child(df)
		dust_fx.append(df)
	root.set_meta("boost_fx", boost_fx)
	root.set_meta("dust_fx", dust_fx)

	# --- Expressive Plush Animal Driver ----------------------------
	var driver := Node3D.new()
	driver.name = "Driver"
	driver.position = Vector3(0, 0.72, 0.45)
	body_pivot.add_child(driver)
	root.set_meta("driver", driver)
	_build_animal(driver, animal, info, root)
	return root

static func _build_animal(driver: Node3D, animal: String, info: Dictionary, root: Node3D) -> void:
	var fur: Color = info["fur"]
	var belly: Color = info["belly"]
	var accent: Color = info["accent"]
	var iris_col: Color = info.get("iris", Color(0.28, 0.55, 0.88))
	var fur_mat := ToyMaterials.plush(fur)
	var belly_mat := ToyMaterials.plush(belly)
	var black := ToyMaterials.glossy_eye()
	var white_eye := mat(Color(1, 1, 1), 0.12, 0.0)

	# Torso + oversized plush head
	_sphere(driver, 0.29, Vector3(0, 0.18, 0), fur_mat, Vector3(1.04, 0.92, 0.92))
	_sphere(driver, 0.39, Vector3(0, 0.60, 0), fur_mat)

	# Snout + glossy nose + happy smile + rosy cheeks
	_sphere(driver, 0.17, Vector3(0, 0.52, -0.33), belly_mat, Vector3(1.26, 0.86, 1.0))
	_sphere(driver, 0.072, Vector3(0, 0.58, -0.48), black, Vector3(1.15, 0.9, 0.85))
	_sphere(driver, 0.062, Vector3(-0.25, 0.50, -0.31), mat(Color(1, 0.62, 0.64), 0.75, 0.0))
	_sphere(driver, 0.062, Vector3(0.25, 0.50, -0.31), mat(Color(1, 0.62, 0.64), 0.75, 0.0))
	_box(driver, Vector3(0.14, 0.024, 0.02), Vector3(0, 0.44, -0.45), black)

	# Expressive layered cartoon eyes (sclera + colored iris + pupil + 2 glints + brow)
	for ex in [-0.155, 0.155]:
		_sphere(driver, 0.090, Vector3(ex, 0.68, -0.32), white_eye, Vector3(0.95, 1.08, 0.65))
		_sphere(driver, 0.068, Vector3(ex, 0.68, -0.36), mat(iris_col, 0.12, 0.0), Vector3(0.92, 1.02, 0.55))
		_sphere(driver, 0.045, Vector3(ex, 0.68, -0.385), black, Vector3(0.92, 1.02, 0.5))
		_sphere(driver, 0.021, Vector3(ex - 0.022, 0.705, -0.405), white_eye)
		_sphere(driver, 0.011, Vector3(ex + 0.018, 0.665, -0.405), white_eye)
		_box(driver, Vector3(0.11, 0.022, 0.025), Vector3(ex, 0.79, -0.34), mat(fur.darkened(0.45), 0.8, 0.0), Vector3(0, 0, -0.15 if ex > 0 else 0.15))

	# Racing headband + flowing scarf
	_cyl(driver, 0.395, 0.395, 0.055, Vector3(0, 0.77, 0), mat(Color(1, 1, 1), 0.45, 0.0))
	_cyl(driver, 0.40, 0.40, 0.024, Vector3(0, 0.74, 0), mat(accent, 0.4, 0.0))
	var scarf := Node3D.new()
	scarf.position = Vector3(0, 0.36, 0.18)
	driver.add_child(scarf)
	_torus(driver, 0.22, 0.29, Vector3(0, 0.35, 0.02), mat(accent, 0.6, 0.0), Vector3(PI / 2, 0, 0))
	_box(scarf, Vector3(0.14, 0.05, 0.34), Vector3(0.08, 0.04, 0.18), mat(accent, 0.6, 0.0), Vector3(0.18, 0.18, 0))
	root.set_meta("scarf", scarf)

	# Arms + paws + steering wheel
	_cyl(driver, 0.06, 0.06, 0.40, Vector3(-0.24, 0.36, -0.26), fur_mat, Vector3(1.1, 0, 0.25))
	_cyl(driver, 0.06, 0.06, 0.40, Vector3(0.24, 0.36, -0.26), fur_mat, Vector3(1.1, 0, -0.25))
	_sphere(driver, 0.075, Vector3(-0.18, 0.40, -0.38), belly_mat)
	_sphere(driver, 0.075, Vector3(0.18, 0.40, -0.38), belly_mat)
	_cyl(driver, 0.20, 0.20, 0.05, Vector3(0, 0.42, -0.38), mat(Color(0.14, 0.15, 0.18), 0.4, 0.35), Vector3(1.2, 0, 0))

	# Signature ears & raised tails
	var ears: Array = []
	match animal:
		"dog":
			var ear_mat := ToyMaterials.plush(Color(0.46, 0.28, 0.12))
			for side in [-1.0, 1.0]:
				var ear := _sphere(driver, 0.17, Vector3(side * 0.41, 0.58, 0.04), ear_mat, Vector3(0.68, 2.2, 0.88))
				ear.rotation.z = side * 0.26
				ears.append(ear)
			_sphere(driver, 0.15, Vector3(-0.18, 0.72, -0.28), ear_mat, Vector3(1.05, 0.8, 0.35))
			for i in range(3):
				_sphere(driver, 0.095, Vector3(0.05, 0.32 + i * 0.16, 0.34 + i * 0.06), ear_mat)
		"cat":
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.17, 0.48, Vector3(side * 0.23, 1.04, 0), fur_mat)
				ear.rotation.z = -side * 0.10
				ears.append(ear)
				_cyl(driver, 0.0, 0.09, 0.28, Vector3(side * 0.23, 1.00, -0.06), mat(Color(1, 0.65, 0.75), 0.65, 0.0), Vector3(0, 0, -side * 0.10))
			for wy in [0.54, 0.58, 0.62]:
				_box(driver, Vector3(0.22, 0.018, 0.018), Vector3(-0.36, wy, -0.37), mat(Color(1, 1, 1), 0.5, 0.0))
				_box(driver, Vector3(0.22, 0.018, 0.018), Vector3(0.36, wy, -0.37), mat(Color(1, 1, 1), 0.5, 0.0))
			for i in range(6):
				var t := float(i) / 5.0
				_sphere(driver, 0.078, Vector3(0.10 + t * 0.28, 0.32 + sin(t * 1.6) * 0.30, 0.36 + t * 0.05), fur_mat)
		"sheep":
			var wool_mat := ToyMaterials.plush(Color(1.0, 1.0, 0.99))
			for a in range(12):
				var ang := TAU * a / 12.0
				_sphere(driver, 0.165, Vector3(cos(ang) * 0.36, 0.74 + sin(ang) * 0.20, sin(ang) * 0.12), wool_mat)
			_sphere(driver, 0.18, Vector3(0, 1.00, 0), wool_mat)
			for off in [Vector3(-0.30, 0.28, 0.1), Vector3(0.30, 0.28, 0.1), Vector3(0, 0.30, 0.22)]:
				_sphere(driver, 0.145, off, wool_mat)
			_sphere(driver, 0.20, Vector3(0, 0.58, -0.30), mat(Color(0.25, 0.22, 0.20), 0.85, 0.0), Vector3(1.1, 0.9, 0.55))
			_sphere(driver, 0.11, Vector3(-0.38, 0.66, 0), mat(Color(0.2, 0.2, 0.2), 0.75, 0.0))
			_sphere(driver, 0.11, Vector3(0.38, 0.66, 0), mat(Color(0.2, 0.2, 0.2), 0.75, 0.0))
		"bunny":
			for side in [-1.0, 1.0]:
				var ear := _capsule(driver, 0.08, 0.78, Vector3(side * 0.17, 1.24, 0), fur_mat, Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
				ears.append(ear)
				_capsule(driver, 0.04, 0.58, Vector3(side * 0.17, 1.20, -0.04), mat(Color(1, 0.65, 0.75), 0.65, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.35))
			_sphere(driver, 0.14, Vector3(0, 0.44, 0.36), ToyMaterials.plush(Color(1, 1, 1)))
		"fox":
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.15, 0.44, Vector3(side * 0.22, 1.02, 0), fur_mat)
				ears.append(ear)
			for i in range(4):
				_sphere(driver, 0.13 - i * 0.015, Vector3(-0.05 - i * 0.05, 0.34 + i * 0.18, 0.36 + i * 0.04), fur_mat)
			_sphere(driver, 0.105, Vector3(-0.22, 0.94, 0.50), ToyMaterials.plush(Color(1, 1, 1)))
		"panda":
			_sphere(driver, 0.135, Vector3(-0.30, 0.94, 0), black)
			_sphere(driver, 0.135, Vector3(0.30, 0.94, 0), black)
			_sphere(driver, 0.095, Vector3(-0.155, 0.68, -0.315), black, Vector3(1, 1.35, 0.42))
			_sphere(driver, 0.095, Vector3(0.155, 0.68, -0.315), black, Vector3(1, 1.35, 0.42))
		"turtle":
			_sphere(driver, 0.45, Vector3(0, 0.32, 0.32), ToyMaterials.paint(Color(0.24, 0.54, 0.24)), Vector3(1, 0.75, 0.55))
			_sphere(driver, 0.10, Vector3(-0.34, 0.72, 0), fur_mat)
			_sphere(driver, 0.10, Vector3(0.34, 0.72, 0), fur_mat)
		"monkey":
			var ear_m := ToyMaterials.plush(Color(0.42, 0.26, 0.14))
			_sphere(driver, 0.145, Vector3(-0.38, 0.68, 0), ear_m)
			_sphere(driver, 0.145, Vector3(0.38, 0.68, 0), ear_m)
			for i in range(5):
				var t := float(i) / 4.0
				_sphere(driver, 0.072, Vector3(-0.10 - t * 0.25, 0.34 + sin(t * 2.2) * 0.28, 0.36), ear_m)
	if not ears.is_empty():
		root.set_meta("ears", ears)
		var bases: Array = []
		for e in ears:
			bases.append(e.rotation)
		root.set_meta("ear_base", bases)
