class_name KartFactory
extends RefCounted

## Builds Mario Kart 8-grade collectible vehicles + plush drivers:
##   - "classic": Kart Clássico (Standard Kart with sloped nose emblem,
##     white wraparound cowls, 3-layer sidepods, cast-metal engine,
##     twin giant rocket exhausts, big rear treaded tires & yellow 5-slot rims)
##   - "buggy": Buggy Fofo (Biddybuggy rounded shell, goggle headlights,
##     yellow arched fenders on suspension arms, and cute rear wings)

const ANIMALS := {
	"dog":    {"name": "Cachorro",    "fur": Color(0.76, 0.52, 0.25), "belly": Color(0.97, 0.85, 0.66), "kart": Color(0.88, 0.16, 0.12), "accent": Color(1.0, 0.82, 0.14), "iris": Color(0.28, 0.56, 0.94), "emblem": "🐾", "style": "classic"},
	"cat":    {"name": "Gatinha",     "fur": Color(0.96, 0.64, 0.26), "belly": Color(1.0, 0.92, 0.78),  "kart": Color(0.96, 0.48, 0.10), "accent": Color(0.16, 0.64, 1.0), "iris": Color(0.22, 0.76, 0.44), "emblem": "🐱", "style": "buggy"},
	"sheep":  {"name": "Carneirinho", "fur": Color(0.96, 0.96, 0.95), "belly": Color(0.92, 0.92, 0.90), "kart": Color(0.18, 0.58, 0.94), "accent": Color(1.0, 0.42, 0.60), "iris": Color(0.28, 0.62, 0.92), "emblem": "☁️", "style": "buggy"},
	"bunny":  {"name": "Coelhinha",   "fur": Color(0.97, 0.96, 0.98), "belly": Color(1.0, 0.86, 0.92),  "kart": Color(0.94, 0.34, 0.62), "accent": Color(0.58, 0.38, 0.96), "iris": Color(0.55, 0.35, 0.85), "emblem": "🐰", "style": "buggy"},
	"fox":    {"name": "Raposa",      "fur": Color(0.92, 0.44, 0.14), "belly": Color(1.0, 0.91, 0.82),  "kart": Color(0.20, 0.68, 0.24), "accent": Color(1.0, 0.84, 0.16), "iris": Color(0.24, 0.72, 0.38), "emblem": "🦊", "style": "classic"},
	"panda":  {"name": "Panda",       "fur": Color(0.96, 0.96, 0.96), "belly": Color(0.95, 0.95, 0.95), "kart": Color(0.24, 0.28, 0.36), "accent": Color(0.36, 0.84, 0.32), "iris": Color(0.22, 0.52, 0.86), "emblem": "🐼", "style": "classic"},
	"turtle": {"name": "Tartaruga",   "fur": Color(0.34, 0.72, 0.34), "belly": Color(0.96, 0.90, 0.62), "kart": Color(0.16, 0.62, 0.28), "accent": Color(1.0, 0.78, 0.16), "iris": Color(0.88, 0.55, 0.16), "emblem": "🐢", "style": "buggy"},
	"monkey": {"name": "Macaquinho",  "fur": Color(0.58, 0.40, 0.22), "belly": Color(0.96, 0.82, 0.64), "kart": Color(0.58, 0.28, 0.84), "accent": Color(1.0, 0.62, 0.16), "iris": Color(0.32, 0.58, 0.88), "emblem": "🐵", "style": "classic"},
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

static func _mesh(parent: Node3D, m: Mesh, pos: Vector3, material: Material, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, pos, material, rot)

static func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius; s.height = radius * 2.0; s.radial_segments = 24; s.rings = 16
	return _mesh(parent, s, pos, material, rot, scale)

static func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = radius; c.height = height; c.radial_segments = 20; c.rings = 8
	return _mesh(parent, c, pos, material, rot, scale)

static func _cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO, cap := true) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top_r; c.bottom_radius = bot_r; c.height = height; c.radial_segments = 28
	c.cap_top = cap; c.cap_bottom = cap
	return _mesh(parent, c, pos, material, rot)

static func _torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner_r; t.outer_radius = outer_r; t.rings = 24; t.ring_segments = 10
	return _mesh(parent, t, pos, material, rot)

static func _number_label(parent: Node3D, text: String, pos: Vector3, size: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text; l.font_size = 96; l.pixel_size = size; l.modulate = color
	l.outline_size = 14; l.outline_modulate = Color(0.05, 0.05, 0.08)
	l.position = pos; l.double_sided = false
	parent.add_child(l)
	return l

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
	p.scale_amount_max = 0.88
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.92, 0.35, 0.98))
	ramp.add_point(0.45, Color(1.0, 0.46, 0.06, 0.90))
	ramp.add_point(1.0, Color(0.95, 0.16, 0.02, 0.0))
	p.color_ramp = ramp
	var sm := SphereMesh.new()
	sm.radius = 0.14; sm.height = 0.28; sm.radial_segments = 10; sm.rings = 6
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
	sm.radius = 0.17; sm.height = 0.34; sm.radial_segments = 8; sm.rings = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	p.mesh = sm
	return p

static func _build_mk_wheel(parent: Node3D, radius: float, width: float, side: float, rim_color: Color) -> Node3D:
	var spin := Node3D.new()
	spin.set_meta("radius", radius)
	parent.add_child(spin)

	# Normal-mapped chevron tread rubber barrel
	_cyl(spin, radius, radius, width * 0.82, Vector3.ZERO, ToyMaterials.tyre_tread(), Vector3(0, 0, PI / 2), false)
	# Rounded sidewall shoulder bevels
	var rubber := ToyMaterials.tyre()
	_torus(spin, radius * 0.72, radius * 0.99, Vector3(side * width * 0.33, 0, 0), rubber, Vector3(0, 0, PI / 2))
	_torus(spin, radius * 0.72, radius * 0.99, Vector3(-side * width * 0.33, 0, 0), rubber, Vector3(0, 0, PI / 2))

	# Outer sidewall ring with white racing lettering + inner dark disc (open inside r<0.55 to show recessed yellow rim!)
	var sw_ring := KartMeshes.ring(radius * 0.54, radius * 0.92, 28)
	_mesh(spin, sw_ring, Vector3(side * width * 0.43, 0, 0), ToyMaterials.tyre_sidewall(), Vector3(0, side * PI / 2, 0))
	_mesh(spin, KartMeshes.disc(radius * 0.92, 28), Vector3(-side * width * 0.43, 0, 0), rubber, Vector3(0, -side * PI / 2, 0))

	# Glossy golden-yellow recessed 5-slot dish rim
	var rim_mat := ToyMaterials.paint(rim_color)
	var dark_recess := mat(Color(0.06, 0.06, 0.08), 0.75, 0.1)
	_torus(spin, radius * 0.48, radius * 0.61, Vector3(side * width * 0.40, 0, 0), rim_mat, Vector3(0, 0, PI / 2))
	_cyl(spin, radius * 0.56, radius * 0.56, width * 0.34, Vector3(side * width * 0.12, 0, 0), rim_mat, Vector3(0, 0, PI / 2))
	# 5 dark radial slot cutouts clearly visible on the yellow dish
	for si in range(5):
		var ang := TAU * float(si) / 5.0
		var sy := cos(ang) * radius * 0.35
		var sz := sin(ang) * radius * 0.35
		_box(spin, Vector3(width * 0.08, radius * 0.16, radius * 0.075), Vector3(side * width * 0.28, sy, sz), dark_recess, Vector3(-ang, 0, 0))
	# Center axle dome + 3 lug prongs
	_cyl(spin, radius * 0.14, radius * 0.21, width * 0.26, Vector3(side * width * 0.26, 0, 0), rim_mat, Vector3(0, 0, side * -PI / 2))
	_sphere(spin, radius * 0.09, Vector3(side * width * 0.37, 0, 0), rim_mat)
	return spin

static func build_kart(animal: String, number: int, style_override := "") -> Node3D:
	var info: Dictionary = ANIMALS[animal]
	var style: String = style_override if style_override != "" else str(info.get("style", "classic"))
	var kart_color: Color = info["kart"]
	var accent: Color = info["accent"]

	var root := Node3D.new()
	root.name = "Kart_" + animal

	# Soft radial ground contact shadow
	var splane := PlaneMesh.new()
	splane.size = Vector2(2.45, 3.85)
	_mesh(root, splane, Vector3(0, 0.025, 0.05), ToyMaterials.contact_shadow())

	var body_pivot := Node3D.new()
	body_pivot.name = "BodyPivot"
	root.add_child(body_pivot)
	root.set_meta("body_tilt", body_pivot)

	var wheels: Array = []
	var front_wheels: Array = []
	var boost_fx: Array = []
	var dust_fx: Array = []

	if style == "buggy":
		_build_buggy(body_pivot, animal, info, number, kart_color, accent, wheels, front_wheels, boost_fx, dust_fx)
	else:
		_build_classic(body_pivot, animal, info, number, kart_color, accent, wheels, front_wheels, boost_fx, dust_fx)

	root.set_meta("wheels", wheels)
	root.set_meta("front_wheels", front_wheels)
	root.set_meta("boost_fx", boost_fx)
	root.set_meta("dust_fx", dust_fx)

	var driver := Node3D.new()
	driver.name = "Driver"
	driver.position = Vector3(0, 0.66 if style == "classic" else 0.78, 0.26 if style == "classic" else 0.18)
	body_pivot.add_child(driver)
	root.set_meta("driver", driver)
	root.set_meta("driver_base_y", driver.position.y)
	_build_animal(driver, animal, info, root, style)
	return root

static func _build_classic(body_pivot: Node3D, animal: String, _info: Dictionary, number: int, kart_color: Color, accent: Color, wheels: Array, front_wheels: Array, boost_fx: Array, dust_fx: Array) -> void:
	var paint_m := ToyMaterials.paint(kart_color)
	var white_m := ToyMaterials.paint(Color(0.97, 0.97, 0.98))
	var blue_m := ToyMaterials.paint(Color(0.08, 0.52, 0.94))
	var black_m := ToyMaterials.gloss_black()
	var cast_m := ToyMaterials.cast_metal()
	var chrome_m := ToyMaterials.chrome()
	var yellow_m := ToyMaterials.paint(Color(1.0, 0.80, 0.14))
	var dark_bore := mat(Color(0.03, 0.03, 0.04), 0.9, 0.0)

	# 1. Blue lower chin lip & undertray
	var chin_mesh := KartMeshes.loft_profile([
		{"z": -1.76, "y_bot": 0.16, "y_top": 0.25, "w_bot": 0.86, "w_top": 1.02, "bevel": 0.04},
		{"z": -1.48, "y_bot": 0.16, "y_top": 0.26, "w_bot": 1.46, "w_top": 1.54, "bevel": 0.04},
		{"z": -1.12, "y_bot": 0.16, "y_top": 0.26, "w_bot": 1.38, "w_top": 1.46, "bevel": 0.04},
		{"z": 1.25,  "y_bot": 0.18, "y_top": 0.28, "w_bot": 1.10, "w_top": 1.16, "bevel": 0.04},
	])
	_mesh(body_pivot, chin_mesh, Vector3.ZERO, blue_m)

	# 2. Wraparound white front bumper & nose cowl sides
	var cowl_mesh := KartMeshes.loft_profile([
		{"z": -1.78, "y_bot": 0.23, "y_top": 0.37, "w_bot": 0.98, "w_top": 1.06, "bevel": 0.06},
		{"z": -1.46, "y_bot": 0.24, "y_top": 0.45, "w_bot": 1.56, "w_top": 1.48, "bevel": 0.08},
		{"z": -1.06, "y_bot": 0.25, "y_top": 0.54, "w_bot": 1.38, "w_top": 1.14, "bevel": 0.08},
		{"z": -0.58, "y_bot": 0.25, "y_top": 0.78, "w_bot": 0.98, "w_top": 0.88, "bevel": 0.07},
	])
	_mesh(body_pivot, cowl_mesh, Vector3.ZERO, white_m)

	# 3. Sloped glossy colored nose fairing + circular printed emblem disc
	var nose_mesh := KartMeshes.loft_profile([
		{"z": -1.72, "y_bot": 0.28, "y_top": 0.41, "w_bot": 0.80, "w_top": 0.78, "bevel": 0.05},
		{"z": -1.30, "y_bot": 0.40, "y_top": 0.61, "w_bot": 0.78, "w_top": 0.74, "bevel": 0.05},
		{"z": -0.60, "y_bot": 0.56, "y_top": 0.86, "w_bot": 0.76, "w_top": 0.72, "bevel": 0.06},
	])
	_mesh(body_pivot, nose_mesh, Vector3.ZERO, paint_m)
	var badge_disc := KartMeshes.disc(0.30, 28)
	_mesh(body_pivot, badge_disc, Vector3(0, 0.65, -1.20), ToyMaterials.emblem_disc(animal, kart_color), Vector3(-1.19, PI, 0))

	# 4. Gloss-black sculpted monocoque cockpit tub sweeping behind driver
	var tub_mesh := KartMeshes.loft_profile([
		{"z": -1.10, "y_bot": 0.30, "y_top": 0.48, "w_bot": 1.06, "w_top": 0.96, "bevel": 0.07},
		{"z": -0.35, "y_bot": 0.22, "y_top": 0.66, "w_bot": 1.12, "w_top": 1.04, "bevel": 0.10},
		{"z": 0.40,  "y_bot": 0.24, "y_top": 0.64, "w_bot": 1.10, "w_top": 1.02, "bevel": 0.10},
		{"z": 0.72,  "y_bot": 0.28, "y_top": 0.92, "w_bot": 1.00, "w_top": 0.84, "bevel": 0.12},
		{"z": 0.90,  "y_bot": 0.32, "y_top": 0.86, "w_bot": 0.94, "w_top": 0.78, "bevel": 0.10},
	])
	_mesh(body_pivot, tub_mesh, Vector3.ZERO, black_m)

	# 5. Three-layer molded sidepods (colored top pillow + white collar + blue base)
	var pod_bot := KartMeshes.superellipsoid(0.22, 0.11, 0.36, 0.32, 0.32)
	var pod_mid := KartMeshes.superellipsoid(0.24, 0.065, 0.38, 0.32, 0.32)
	var pod_top := KartMeshes.superellipsoid(0.20, 0.10, 0.32, 0.42, 0.42)
	for sx in [-0.74, 0.74]:
		_mesh(body_pivot, pod_bot, Vector3(sx, 0.33, 0.04), blue_m)
		_mesh(body_pivot, pod_mid, Vector3(sx, 0.46, 0.04), white_m)
		_mesh(body_pivot, pod_top, Vector3(sx, 0.56, 0.04), paint_m)

	# 6. Cast-aluminum rear engine block + molded cylinder caps
	var engine_block := KartMeshes.superellipsoid(0.48, 0.28, 0.44, 0.38, 0.38)
	_mesh(body_pivot, engine_block, Vector3(0, 0.64, 1.04), cast_m)
	for cx in [-0.18, 0.18]:
		_cyl(body_pivot, 0.12, 0.12, 0.14, Vector3(cx, 0.92, 1.04), cast_m)

	# 7. Twin GIANT upward-angled rocket exhausts (Images 1 & 2 hero detail!)
	for side in [-1.0, 1.0]:
		var ex_pivot := Node3D.new()
		ex_pivot.position = Vector3(side * 0.52, 0.74, 1.02)
		ex_pivot.rotation = Vector3(-0.46, side * 0.18, 0.0)
		body_pivot.add_child(ex_pivot)

		_sphere(ex_pivot, 0.14, Vector3(0, 0, 0.02), chrome_m)
		_cyl(ex_pivot, 0.22, 0.13, 0.76, Vector3(0, 0, 0.42), black_m, Vector3(PI / 2, 0, 0))
		_cyl(ex_pivot, 0.24, 0.225, 0.18, Vector3(0, 0, 0.85), yellow_m, Vector3(PI / 2, 0, 0))
		_box(ex_pivot, Vector3(0.06, 0.10, 0.32), Vector3(side * 0.19, 0.02, 0.68), yellow_m)
		_cyl(ex_pivot, 0.175, 0.175, 0.06, Vector3(0, 0, 0.92), dark_bore, Vector3(PI / 2, 0, 0))

		var bf := _make_boost_emitter(Vector3(0, 0, 0.98))
		ex_pivot.add_child(bf)
		boost_fx.append(bf)

	# 8. Rear jewel taillights + white number plate + rear emblem
	for tx in [-0.30, 0.30]:
		_sphere(body_pivot, 0.09, Vector3(tx, 0.52, 1.48), mat(Color(1.0, 0.16, 0.14), 0.15, 0.0, Color(1.0, 0.16, 0.12)), Vector3(1.1, 0.9, 0.55))
	_box(body_pivot, Vector3(0.76, 0.34, 0.06), Vector3(0, 0.38, 1.44), white_m)
	_number_label(body_pivot, "%02d" % number, Vector3(0, 0.38, 1.48), 0.0036, Color(0.08, 0.09, 0.12))
	_mesh(body_pivot, KartMeshes.disc(0.24, 24), Vector3(0, 0.86, 1.46), ToyMaterials.emblem_disc(animal, kart_color))

	# 9. Axles & 4 Big-Rear / Small-Front MK8 Treaded Wheels
	var axle_mat := mat(Color(0.22, 0.24, 0.28), 0.35, 0.75)
	_cyl(body_pivot, 0.06, 0.06, 1.72, Vector3(0, 0.37, -1.04), axle_mat, Vector3(0, 0, PI / 2))
	_cyl(body_pivot, 0.08, 0.08, 1.88, Vector3(0, 0.53, 1.06), axle_mat, Vector3(0, 0, PI / 2))

	var rim_col := Color(1.0, 0.78, 0.12)
	for side in [-1.0, 1.0]:
		var steer_pivot := Node3D.new()
		steer_pivot.position = Vector3(side * 0.86, 0.37, -1.04)
		body_pivot.add_child(steer_pivot)
		front_wheels.append(steer_pivot)
		wheels.append(_build_mk_wheel(steer_pivot, 0.37, 0.29, side, rim_col))

		var rear_pivot := Node3D.new()
		rear_pivot.position = Vector3(side * 0.94, 0.53, 1.06)
		body_pivot.add_child(rear_pivot)
		wheels.append(_build_mk_wheel(rear_pivot, 0.53, 0.44, side, rim_col))

		var df := _make_dust_emitter(Vector3(side * 0.94, 0.12, 1.54))
		body_pivot.add_child(df)
		dust_fx.append(df)

static func _build_buggy(body_pivot: Node3D, animal: String, _info: Dictionary, number: int, kart_color: Color, accent: Color, wheels: Array, front_wheels: Array, boost_fx: Array, dust_fx: Array) -> void:
	var paint_m := ToyMaterials.paint(kart_color)
	var spot_m := ToyMaterials.paint(kart_color.darkened(0.26))
	var white_m := ToyMaterials.paint(Color(0.97, 0.97, 0.98))
	var black_m := ToyMaterials.gloss_black()
	var yellow_m := ToyMaterials.paint(Color(1.0, 0.80, 0.12))
	var chrome_m := ToyMaterials.chrome()
	var dark_strut := mat(Color(0.18, 0.20, 0.24), 0.45, 0.55)

	# 1. Rounded Beetle/Egg dome shell + contrasting lower dark belly
	_mesh(body_pivot, KartMeshes.superellipsoid(0.76, 0.50, 1.14, 0.85, 0.85), Vector3(0, 0.64, 0.04), paint_m)
	_mesh(body_pivot, KartMeshes.superellipsoid(0.68, 0.26, 1.02, 0.72, 0.72), Vector3(0, 0.36, 0.06), black_m)
	# Cute tonal side spots (Image 3 Biddybuggy detail)
	for side in [-1.0, 1.0]:
		_sphere(body_pivot, 0.20, Vector3(side * 0.66, 0.66, 0.10), spot_m, Vector3(0.4, 1.0, 1.2))
		_sphere(body_pivot, 0.15, Vector3(side * 0.58, 0.64, -0.52), spot_m, Vector3(0.4, 1.0, 1.0))

	# 2. Expressive front goggle-headlight mask + big white-ring lamps + nose emblem
	_mesh(body_pivot, KartMeshes.superellipsoid(0.48, 0.22, 0.16, 0.42, 0.42), Vector3(0, 0.58, -1.00), black_m)
	var lens_m := mat(Color(0.92, 0.96, 1.0), 0.10, 0.1, Color(0.85, 0.92, 1.0))
	for hx in [-0.21, 0.21]:
		_sphere(body_pivot, 0.17, Vector3(hx, 0.58, -1.08), white_m, Vector3(0.95, 1.05, 0.55))
		_sphere(body_pivot, 0.10, Vector3(hx, 0.58, -1.14), lens_m, Vector3(0.95, 1.05, 0.45))
	_mesh(body_pivot, KartMeshes.disc(0.24, 28), Vector3(0, 0.94, -0.78), ToyMaterials.emblem_disc(animal, kart_color), Vector3(-1.02, PI, 0))

	# 3. Exposed suspension struts + red knuckles + 4 wheels + curved yellow front fenders
	var knuckle_m := ToyMaterials.paint(Color(0.88, 0.20, 0.16))
	var fender_mesh := KartMeshes.arched_fender(0.44, 0.33, 0.055, 125.0)
	var rim_col := Color(1.0, 0.78, 0.12)
	for side in [-1.0, 1.0]:
		# Front suspension arm + steering pivot + curved yellow fender
		_cyl(body_pivot, 0.045, 0.045, 0.54, Vector3(side * 0.66, 0.44, -0.76), dark_strut, Vector3(0.18, 0, side * 1.15))
		_sphere(body_pivot, 0.075, Vector3(side * 0.84, 0.38, -0.78), knuckle_m)
		var steer_pivot := Node3D.new()
		steer_pivot.position = Vector3(side * 0.94, 0.37, -0.78)
		body_pivot.add_child(steer_pivot)
		front_wheels.append(steer_pivot)
		_build_mk_wheel(steer_pivot, 0.37, 0.29, side, rim_col)
		wheels.append(steer_pivot.get_child(0))
		_mesh(steer_pivot, fender_mesh, Vector3.ZERO, yellow_m)

		# Rear suspension arm + wheel
		_cyl(body_pivot, 0.055, 0.055, 0.54, Vector3(side * 0.66, 0.48, 0.78), dark_strut, Vector3(-0.15, 0, side * 1.25))
		var rear_pivot := Node3D.new()
		rear_pivot.position = Vector3(side * 0.94, 0.43, 0.78)
		body_pivot.add_child(rear_pivot)
		wheels.append(_build_mk_wheel(rear_pivot, 0.43, 0.33, side, rim_col))

		var df := _make_dust_emitter(Vector3(side * 0.94, 0.12, 1.24))
		body_pivot.add_child(df)
		dust_fx.append(df)

	# 4. Cute paired white cartoon wings at the rear + mini thruster + number plate
	for side in [-1.0, 1.0]:
		var wing_p := Node3D.new()
		wing_p.position = Vector3(side * 0.34, 0.84, 1.12)
		wing_p.rotation = Vector3(-0.35, side * 0.28, -side * 0.38)
		body_pivot.add_child(wing_p)
		_cyl(wing_p, 0.04, 0.04, 0.28, Vector3(0, 0, 0.06), dark_strut, Vector3(PI / 2, 0, 0))
		_mesh(wing_p, KartMeshes.superellipsoid(0.055, 0.24, 0.34, 0.48, 0.48), Vector3(0, 0.06, 0.28), white_m)
		for ri in [-0.08, 0.06]:
			_box(wing_p, Vector3(0.13, 0.03, 0.42), Vector3(0, 0.06 + ri, 0.34), mat(Color(0.84, 0.88, 0.94), 0.5))

	_cyl(body_pivot, 0.18, 0.14, 0.32, Vector3(0, 0.54, 1.18), chrome_m, Vector3(PI / 2, 0, 0))
	_cyl(body_pivot, 0.13, 0.13, 0.06, Vector3(0, 0.54, 1.34), mat(Color(0.03, 0.03, 0.04), 0.9, 0.0), Vector3(PI / 2, 0, 0))
	var bf := _make_boost_emitter(Vector3(0, 0.54, 1.38))
	body_pivot.add_child(bf)
	boost_fx.append(bf)

	_box(body_pivot, Vector3(0.72, 0.32, 0.06), Vector3(0, 0.30, 1.18), white_m)
	_number_label(body_pivot, "%02d" % number, Vector3(0, 0.30, 1.22), 0.0034, Color(0.08, 0.09, 0.12))

static func _build_animal(driver: Node3D, animal: String, info: Dictionary, root: Node3D, style: String) -> void:
	var fur: Color = info["fur"]
	var belly: Color = info["belly"]
	var accent: Color = info["accent"]
	var kart_col: Color = info["kart"]
	var iris_col: Color = info.get("iris", Color(0.28, 0.55, 0.88))
	var fur_mat := ToyMaterials.plush(fur)
	var belly_mat := ToyMaterials.plush(belly)
	var overall_mat := ToyMaterials.paint(Color(0.12, 0.42, 0.86) if style == "classic" else accent)
	var sleeve_mat := ToyMaterials.plush(kart_col.lerp(fur, 0.45))
	var glove_mat := ToyMaterials.paint(Color(0.98, 0.98, 0.99))
	var black := ToyMaterials.glossy_eye()
	var white_eye := mat(Color(1, 1, 1), 0.12, 0.0)

	# Overalls torso + cute golden chest buttons + jersey collar
	_sphere(driver, 0.29, Vector3(0, 0.18, 0), overall_mat, Vector3(1.06, 0.96, 0.94))
	for bx in [-0.11, 0.11]:
		_sphere(driver, 0.045, Vector3(bx, 0.26, -0.25), ToyMaterials.paint(Color(1.0, 0.84, 0.14)))

	# Oversized plush head + snout + glossy nose + rosy cheeks + smile
	_sphere(driver, 0.39, Vector3(0, 0.62, 0), fur_mat)
	_sphere(driver, 0.17, Vector3(0, 0.54, -0.33), belly_mat, Vector3(1.26, 0.86, 1.0))
	_sphere(driver, 0.072, Vector3(0, 0.60, -0.48), black, Vector3(1.15, 0.9, 0.85))
	_sphere(driver, 0.062, Vector3(-0.25, 0.52, -0.31), mat(Color(1, 0.62, 0.64), 0.75, 0.0))
	_sphere(driver, 0.062, Vector3(0.25, 0.52, -0.31), mat(Color(1, 0.62, 0.64), 0.75, 0.0))
	_box(driver, Vector3(0.14, 0.024, 0.02), Vector3(0, 0.46, -0.45), black)

	# Expressive layered cartoon eyes (sclera + colored iris + pupil + 2 glints + brow)
	for ex in [-0.155, 0.155]:
		_sphere(driver, 0.092, Vector3(ex, 0.70, -0.32), white_eye, Vector3(0.95, 1.08, 0.65))
		_sphere(driver, 0.068, Vector3(ex, 0.70, -0.36), mat(iris_col, 0.12, 0.0), Vector3(0.92, 1.02, 0.55))
		_sphere(driver, 0.045, Vector3(ex, 0.70, -0.385), black, Vector3(0.92, 1.02, 0.5))
		_sphere(driver, 0.021, Vector3(ex - 0.022, 0.725, -0.405), white_eye)
		_sphere(driver, 0.011, Vector3(ex + 0.018, 0.685, -0.405), white_eye)
		_box(driver, Vector3(0.11, 0.022, 0.025), Vector3(ex, 0.81, -0.34), mat(fur.darkened(0.45), 0.8, 0.0), Vector3(0, 0, -0.15 if ex > 0 else 0.15))

	# Racing headband + flowing scarf
	_cyl(driver, 0.395, 0.395, 0.055, Vector3(0, 0.79, 0), mat(Color(1, 1, 1), 0.45, 0.0))
	_cyl(driver, 0.40, 0.40, 0.024, Vector3(0, 0.76, 0), mat(accent, 0.4, 0.0))
	var scarf := Node3D.new()
	scarf.position = Vector3(0, 0.38, 0.18)
	driver.add_child(scarf)
	_torus(driver, 0.22, 0.29, Vector3(0, 0.37, 0.02), mat(accent, 0.6, 0.0), Vector3(PI / 2, 0, 0))
	_box(scarf, Vector3(0.14, 0.05, 0.34), Vector3(0.08, 0.04, 0.18), mat(accent, 0.6, 0.0), Vector3(0.18, 0.18, 0))
	root.set_meta("scarf", scarf)

	# Arms + white racing gloves gripping black steering wheel (seated cleanly below snout!)
	_cyl(driver, 0.065, 0.065, 0.40, Vector3(-0.26, 0.30, -0.26), sleeve_mat, Vector3(1.18, 0, 0.25))
	_cyl(driver, 0.065, 0.065, 0.40, Vector3(0.26, 0.30, -0.26), sleeve_mat, Vector3(1.18, 0, -0.25))
	_sphere(driver, 0.095, Vector3(-0.18, 0.31, -0.40), glove_mat)
	_sphere(driver, 0.095, Vector3(0.18, 0.31, -0.40), glove_mat)
	var wheel_col := ToyMaterials.gloss_black()
	_cyl(driver, 0.032, 0.038, 0.36, Vector3(0, 0.20, -0.48), wheel_col, Vector3(0.75, 0, 0))
	_torus(driver, 0.145, 0.19, Vector3(0, 0.31, -0.40), wheel_col, Vector3(0.95, 0, 0))
	_box(driver, Vector3(0.28, 0.028, 0.028), Vector3(0, 0.31, -0.40), wheel_col, Vector3(0.95, 0, 0))

	# Signature ears & tails
	var ears: Array = []
	match animal:
		"dog":
			var ear_mat := ToyMaterials.plush(Color(0.46, 0.28, 0.12))
			for side in [-1.0, 1.0]:
				var ear := _sphere(driver, 0.17, Vector3(side * 0.41, 0.60, 0.04), ear_mat, Vector3(0.68, 2.2, 0.88))
				ear.rotation.z = side * 0.26
				ears.append(ear)
			_sphere(driver, 0.15, Vector3(-0.18, 0.74, -0.28), ear_mat, Vector3(1.05, 0.8, 0.35))
			for i in range(3):
				_sphere(driver, 0.095, Vector3(0.05, 0.32 + i * 0.16, 0.34 + i * 0.06), ear_mat)
		"cat":
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.17, 0.48, Vector3(side * 0.23, 1.06, 0), fur_mat)
				ear.rotation.z = -side * 0.10
				ears.append(ear)
				_cyl(driver, 0.0, 0.09, 0.28, Vector3(side * 0.23, 1.02, -0.06), mat(Color(1, 0.65, 0.75), 0.65, 0.0), Vector3(0, 0, -side * 0.10))
			for wy in [0.56, 0.60, 0.64]:
				_box(driver, Vector3(0.22, 0.018, 0.018), Vector3(-0.36, wy, -0.37), mat(Color(1, 1, 1), 0.5, 0.0))
				_box(driver, Vector3(0.22, 0.018, 0.018), Vector3(0.36, wy, -0.37), mat(Color(1, 1, 1), 0.5, 0.0))
			for i in range(6):
				var t := float(i) / 5.0
				_sphere(driver, 0.078, Vector3(0.10 + t * 0.28, 0.34 + sin(t * 1.6) * 0.30, 0.36 + t * 0.05), fur_mat)
		"sheep":
			var wool_mat := ToyMaterials.plush(Color(1.0, 1.0, 0.99))
			for a in range(12):
				var ang := TAU * a / 12.0
				_sphere(driver, 0.165, Vector3(cos(ang) * 0.36, 0.76 + sin(ang) * 0.20, sin(ang) * 0.12), wool_mat)
			_sphere(driver, 0.18, Vector3(0, 1.02, 0), wool_mat)
			for off in [Vector3(-0.30, 0.30, 0.1), Vector3(0.30, 0.30, 0.1), Vector3(0, 0.32, 0.22)]:
				_sphere(driver, 0.145, off, wool_mat)
			_sphere(driver, 0.20, Vector3(0, 0.60, -0.30), mat(Color(0.25, 0.22, 0.20), 0.85, 0.0), Vector3(1.1, 0.9, 0.55))
			_sphere(driver, 0.11, Vector3(-0.38, 0.68, 0), mat(Color(0.2, 0.2, 0.2), 0.75, 0.0))
			_sphere(driver, 0.11, Vector3(0.38, 0.68, 0), mat(Color(0.2, 0.2, 0.2), 0.75, 0.0))
		"bunny":
			for side in [-1.0, 1.0]:
				var ear := _capsule(driver, 0.08, 0.78, Vector3(side * 0.17, 1.26, 0), fur_mat, Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
				ears.append(ear)
				_capsule(driver, 0.04, 0.58, Vector3(side * 0.17, 1.22, -0.04), mat(Color(1, 0.65, 0.75), 0.65, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.35))
			_sphere(driver, 0.14, Vector3(0, 0.46, 0.36), ToyMaterials.plush(Color(1, 1, 1)))
		"fox":
			for side in [-1.0, 1.0]:
				var ear := _cyl(driver, 0.0, 0.15, 0.44, Vector3(side * 0.22, 1.04, 0), fur_mat)
				ears.append(ear)
			for i in range(4):
				_sphere(driver, 0.13 - i * 0.015, Vector3(-0.05 - i * 0.05, 0.36 + i * 0.18, 0.36 + i * 0.04), fur_mat)
			_sphere(driver, 0.105, Vector3(-0.22, 0.96, 0.50), ToyMaterials.plush(Color(1, 1, 1)))
		"panda":
			_sphere(driver, 0.135, Vector3(-0.30, 0.96, 0), black)
			_sphere(driver, 0.135, Vector3(0.30, 0.96, 0), black)
			_sphere(driver, 0.095, Vector3(-0.155, 0.70, -0.315), black, Vector3(1, 1.35, 0.42))
			_sphere(driver, 0.095, Vector3(0.155, 0.70, -0.315), black, Vector3(1, 1.35, 0.42))
		"turtle":
			_sphere(driver, 0.45, Vector3(0, 0.34, 0.32), ToyMaterials.paint(Color(0.24, 0.54, 0.24)), Vector3(1, 0.75, 0.55))
			_sphere(driver, 0.10, Vector3(-0.34, 0.74, 0), fur_mat)
			_sphere(driver, 0.10, Vector3(0.34, 0.74, 0), fur_mat)
		"monkey":
			var ear_m := ToyMaterials.plush(Color(0.42, 0.26, 0.14))
			_sphere(driver, 0.145, Vector3(-0.38, 0.70, 0), ear_m)
			_sphere(driver, 0.145, Vector3(0.38, 0.70, 0), ear_m)
			for i in range(5):
				var t := float(i) / 4.0
				_sphere(driver, 0.072, Vector3(-0.10 - t * 0.25, 0.36 + sin(t * 2.2) * 0.28, 0.36), ear_m)
	if not ears.is_empty():
		root.set_meta("ears", ears)
		var bases: Array = []
		for e in ears:
			bases.append(e.rotation)
		root.set_meta("ear_base", bases)
