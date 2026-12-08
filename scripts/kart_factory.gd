class_name KartFactory
extends RefCounted

## Builds a kart + animal driver from Godot primitives only.
## No downloaded models, no copyrighted characters: original animals.
## The driver is SMALL and seated LOW, face / ears / snout / wool
## fully visible — only a thin headband, never a closed helmet.

const ANIMALS := {
    "dog":   {"name": "Cachorro",   "fur": Color(0.72, 0.48, 0.22), "belly": Color(0.95, 0.82, 0.62), "kart": Color(0.85, 0.25, 0.15), "accent": Color(1, 0.8, 0.2)},
    "cat":   {"name": "Gatinha",    "fur": Color(0.95, 0.62, 0.25), "belly": Color(1, 0.9, 0.75),    "kart": Color(0.95, 0.55, 0.1),  "accent": Color(0.2, 0.6, 1)},
    "sheep": {"name": "Carneirinho","fur": Color(0.96, 0.96, 0.94), "belly": Color(0.9, 0.9, 0.88),    "kart": Color(0.35, 0.7, 0.95),  "accent": Color(1, 0.4, 0.55)},
    "bunny": {"name": "Coelhinha",  "fur": Color(0.97, 0.97, 0.97), "belly": Color(1, 0.85, 0.9),     "kart": Color(0.95, 0.45, 0.65), "accent": Color(0.6, 0.4, 0.9)},
    "fox":   {"name": "Raposa",     "fur": Color(0.9, 0.45, 0.15),  "belly": Color(1, 0.9, 0.8),      "kart": Color(0.2, 0.65, 0.35),  "accent": Color(1, 0.85, 0.2)},
    "panda": {"name": "Panda",      "fur": Color(0.95, 0.95, 0.95), "belly": Color(0.95, 0.95, 0.95), "kart": Color(0.15, 0.15, 0.2),  "accent": Color(0.4, 0.8, 0.3)},
    "turtle":{"name": "Tartaruga",  "fur": Color(0.35, 0.7, 0.35),  "belly": Color(0.95, 0.9, 0.6),    "kart": Color(0.15, 0.55, 0.85), "accent": Color(1, 0.75, 0.2)},
    "monkey":{"name": "Macaquinho", "fur": Color(0.55, 0.38, 0.2),  "belly": Color(0.95, 0.8, 0.6),    "kart": Color(0.6, 0.35, 0.8),  "accent": Color(1, 0.6, 0.2)},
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
    parent.add_child(l)
    return l

static func build_kart(animal: String, number: int) -> Node3D:
    var info: Dictionary = ANIMALS[animal]
    var kart_color: Color = info["kart"]
    var accent: Color = info["accent"]
    var root := Node3D.new()
    root.name = "Kart_" + animal
    var body_mat := mat(kart_color, 0.35, 0.35)
    var dark := mat(Color(0.12, 0.12, 0.14), 0.7, 0.2)
    var chrome := mat(Color(0.85, 0.87, 0.9), 0.25, 0.85)
    # --- body: low, wide, rounded look from stacked boxes -------------
    _box(root, Vector3(1.35, 0.32, 2.1), Vector3(0, 0.42, 0), body_mat)
    _box(root, Vector3(1.05, 0.28, 0.9), Vector3(0, 0.40, -0.95), body_mat)  # nose
    _box(root, Vector3(0.9, 0.22, 0.7), Vector3(0, 0.62, 0.55), dark)        # seat back
    _box(root, Vector3(1.5, 0.08, 0.35), Vector3(0, 0.34, -1.25), dark)      # front wing
    # spoiler: posts + wide wing
    _box(root, Vector3(0.08, 0.35, 0.08), Vector3(-0.5, 0.75, 1.0), dark)
    _box(root, Vector3(0.08, 0.35, 0.08), Vector3(0.5, 0.75, 1.0), dark)
    _box(root, Vector3(1.55, 0.09, 0.42), Vector3(0, 0.95, 1.02), body_mat)
    _box(root, Vector3(1.55, 0.09, 0.06), Vector3(0, 0.99, 1.24), mat(accent, 0.5, 0.1))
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
    # wheels: big, with coloured hub + white ring
    var wheel_mat := mat(Color(0.08, 0.08, 0.09), 0.9, 0.0)
    var hub_mat := mat(accent, 0.4, 0.3)
    for wx in [-0.72, 0.72]:
        for wz in [-0.85, 0.85]:
            _cyl(root, 0.36, 0.36, 0.28, Vector3(wx, 0.36, wz), wheel_mat, Vector3(0, 0, PI / 2))
            _cyl(root, 0.18, 0.18, 0.30, Vector3(wx, 0.36, wz), hub_mat, Vector3(0, 0, PI / 2))
    # big number on the nose + spoiler
    var num := "%02d" % number
    var nl := _number_label(root, num, Vector3(0, 0.62, -1.32), 0.006, Color(1, 1, 1))
    nl.rotation.x = -0.35
    _number_label(root, num, Vector3(0, 1.02, 1.26), 0.005, Color(1, 1, 1))
    # --- driver: small, seated low, fully visible ----------------------
    var driver := Node3D.new()
    driver.name = "Driver"
    driver.position = Vector3(0, 0.55, 0.45)
    root.add_child(driver)
    _build_animal(driver, animal, info)
    return root

static func _build_animal(driver: Node3D, animal: String, info: Dictionary) -> void:
    var fur: Color = info["fur"]
    var belly: Color = info["belly"]
    var accent: Color = info["accent"]
    var fur_mat := mat(fur, 0.75, 0.0)
    var belly_mat := mat(belly, 0.75, 0.0)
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
    match animal:
        "dog":
            # long floppy ears
            _sphere(driver, 0.11, Vector3(-0.30, 0.48, 0.02), mat(Color(0.45, 0.28, 0.12), 0.8, 0.0), Vector3(0.7, 1.6, 0.9))
            _sphere(driver, 0.11, Vector3(0.30, 0.48, 0.02), mat(Color(0.45, 0.28, 0.12), 0.8, 0.0), Vector3(0.7, 1.6, 0.9))
            _sphere(driver, 0.09, Vector3(0, 0.30, 0.28), mat(Color(0.45, 0.28, 0.12), 0.8, 0.0))  # tail
        "cat":
            _cyl(driver, 0.0, 0.11, 0.24, Vector3(-0.18, 0.78, 0), fur_mat)
            _cyl(driver, 0.0, 0.11, 0.24, Vector3(0.18, 0.78, 0), fur_mat)
            _sphere(driver, 0.07, Vector3(0, 0.28, 0.28), fur_mat)  # tail tip
            for wy in [0.44, 0.48]:
                _box(driver, Vector3(0.16, 0.015, 0.015), Vector3(-0.3, wy, -0.3), mat(Color(1, 1, 1), 0.6, 0.0))
                _box(driver, Vector3(0.16, 0.015, 0.015), Vector3(0.3, wy, -0.3), mat(Color(1, 1, 1), 0.6, 0.0))
        "sheep":
            # wool puffs all around the head
            for a in range(8):
                var ang := TAU * a / 8.0
                _sphere(driver, 0.11, Vector3(cos(ang) * 0.26, 0.62 + sin(ang) * 0.14, sin(ang) * 0.1), mat(Color(1, 1, 1), 0.9, 0.0))
            _sphere(driver, 0.12, Vector3(0, 0.78, 0), mat(Color(1, 1, 1), 0.9, 0.0))
            _sphere(driver, 0.09, Vector3(-0.3, 0.55, 0), mat(Color(0.2, 0.2, 0.2), 0.8, 0.0))
            _sphere(driver, 0.09, Vector3(0.3, 0.55, 0), mat(Color(0.2, 0.2, 0.2), 0.8, 0.0))
            _sphere(driver, 0.1, Vector3(0, 0.30, 0.28), mat(Color(1, 1, 1), 0.9, 0.0))  # wool tail
        "bunny":
            _box(driver, Vector3(0.11, 0.55, 0.05), Vector3(-0.13, 0.95, 0), mat(Color(1, 1, 1), 0.7, 0.0))
            _box(driver, Vector3(0.11, 0.55, 0.05), Vector3(0.13, 0.95, 0), mat(Color(1, 1, 1), 0.7, 0.0))
            _box(driver, Vector3(0.05, 0.4, 0.02), Vector3(-0.13, 0.93, -0.03), mat(Color(1, 0.65, 0.75), 0.7, 0.0))
            _box(driver, Vector3(0.05, 0.4, 0.02), Vector3(0.13, 0.93, -0.03), mat(Color(1, 0.65, 0.75), 0.7, 0.0))
            _sphere(driver, 0.1, Vector3(0, 0.28, 0.28), mat(Color(1, 1, 1), 0.9, 0.0))  # cotton tail
        "fox":
            _cyl(driver, 0.0, 0.12, 0.28, Vector3(-0.18, 0.80, 0), fur_mat)
            _cyl(driver, 0.0, 0.12, 0.28, Vector3(0.18, 0.80, 0), fur_mat)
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
            _sphere(driver, 0.11, Vector3(-0.30, 0.55, 0), mat(Color(0.4, 0.25, 0.12), 0.8, 0.0))
            _sphere(driver, 0.11, Vector3(0.30, 0.55, 0), mat(Color(0.4, 0.25, 0.12), 0.8, 0.0))
            _sphere(driver, 0.10, Vector3(0, 0.30, 0.30), mat(Color(0.4, 0.25, 0.12), 0.8, 0.0))  # curly tail
    head = head  # keep reference for future animation hooks
