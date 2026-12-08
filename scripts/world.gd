class_name WorldBuilder
extends RefCounted

## Scenery: grass, trees, colourful houses, hills, clouds, a balloon,
## start gantry and banners. All procedural — no external assets.
## Calm palette, soft light; nothing flashes or spins fast.

static func mat(color: Color, rough := 0.85, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metallic
    return m

static func _grass_texture() -> Texture2D:
    var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
    var rng := RandomNumberGenerator.new()
    rng.seed = 77
    for y in range(256):
        for x in range(256):
            var g := 0.55 + rng.randf_range(-0.05, 0.05) + 0.04 * sin(float(x + y) * 0.2)
            img.set_pixel(x, y, Color(0.32 * g / 0.55, g, 0.28 * g / 0.55))
    return ImageTexture.create_from_image(img)

static func build(parent: Node3D, track: RaceTrack) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261208
    # --- grass ground ----------------------------------------------------
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(420, 320)
    ground.mesh = plane
    var gm := mat(Color(0.45, 0.75, 0.35), 1.0)
    gm.albedo_texture = _grass_texture()
    ground.material_override = gm
    parent.add_child(ground)
    # gentle hills far outside the track
    var hill_mat := mat(Color(0.5, 0.78, 0.4), 1.0)
    for h in [Vector3(-170, -4, -110), Vector3(180, -5, 90), Vector3(40, -6, -140), Vector3(-40, -6, 150), Vector3(190, -4, -80)]:
        var hill := MeshInstance3D.new()
        var s := SphereMesh.new()
        s.radius = 55.0
        s.height = 40.0
        s.radial_segments = 24
        s.rings = 12
        hill.mesh = s
        hill.position = h
        hill.scale = Vector3(1.6, 0.45, 1.0)
        hill.material_override = hill_mat
        parent.add_child(hill)
    # --- trees: trunk + layered green canopy -----------------------------
    var trunk_mat := mat(Color(0.5, 0.32, 0.16), 0.95)
    var leaf_cols := [Color(0.25, 0.6, 0.25), Color(0.3, 0.68, 0.3), Color(0.2, 0.55, 0.3), Color(0.4, 0.7, 0.3)]
    for i in range(70):
        var ang := rng.randf_range(0, TAU)
        var rad := rng.randf_range(0, 1)
        # scatter in a ring around the track, keeping clear of the asphalt
        var x := cos(ang) * (60.0 + rad * 110.0)
        var z := sin(ang) * (40.0 + rad * 85.0)
        var p := Vector3(x, 0, z)
        if _near_track(p, track, 13.0):
            continue
        var tree := Node3D.new()
        tree.position = p
        var sc := rng.randf_range(0.8, 1.6)
        tree.scale = Vector3.ONE * sc
        var trunk := MeshInstance3D.new()
        var tc := CylinderMesh.new()
        tc.top_radius = 0.28
        tc.bottom_radius = 0.4
        tc.height = 2.2
        trunk.mesh = tc
        trunk.position = Vector3(0, 1.1, 0)
        trunk.material_override = trunk_mat
        tree.add_child(trunk)
        var leaf_mat := mat(leaf_cols[rng.randi_range(0, leaf_cols.size() - 1)], 0.9)
        for li in range(3):
            var leaf := MeshInstance3D.new()
            var sp := SphereMesh.new()
            sp.radius = 1.6 - li * 0.35
            sp.height = 3.2 - li * 0.7
            leaf.mesh = sp
            leaf.position = Vector3(0, 2.6 + li * 1.1, 0)
            leaf.material_override = leaf_mat
            tree.add_child(leaf)
        parent.add_child(tree)
    # --- colourful houses outside the track ------------------------------
    var house_cols := [Color(0.95, 0.6, 0.6), Color(0.6, 0.75, 0.95), Color(0.95, 0.85, 0.5), Color(0.7, 0.9, 0.7), Color(0.95, 0.7, 0.85)]
    var roof_cols := [Color(0.85, 0.3, 0.25), Color(0.25, 0.4, 0.7), Color(0.9, 0.6, 0.2)]
    var spots := [Vector3(-140, 0, -90), Vector3(150, 0, -70), Vector3(160, 0, 60), Vector3(-150, 0, 90), Vector3(0, 0, -105), Vector3(120, 0, 100), Vector3(-120, 0, -100)]
    for i in range(spots.size()):
        var h := Node3D.new()
        h.position = spots[i]
        h.rotation.y = rng.randf_range(0, TAU)
        var base := MeshInstance3D.new()
        var bb := BoxMesh.new()
        bb.size = Vector3(10, 6, 8)
        base.mesh = bb
        base.position = Vector3(0, 3, 0)
        base.material_override = mat(house_cols[i % house_cols.size()], 0.85)
        h.add_child(base)
        var roof := MeshInstance3D.new()
        var prism := PrismMesh.new()
        prism.size = Vector3(11, 3.5, 9)
        roof.mesh = prism
        roof.position = Vector3(0, 7.7, 0)
        roof.material_override = mat(roof_cols[i % roof_cols.size()], 0.85)
        h.add_child(roof)
        # windows (soft blue, no glow)
        for wx in [-2.5, 2.5]:
            var win := MeshInstance3D.new()
            var wb := BoxMesh.new()
            wb.size = Vector3(1.8, 1.8, 0.1)
            win.mesh = wb
            win.position = Vector3(wx, 3.2, -4.05)
            win.material_override = mat(Color(0.7, 0.85, 0.95), 0.4, 0.1)
            h.add_child(win)
        parent.add_child(h)
    # --- start gantry ------------------------------------------------------
    var c0 := track.point_at(0.0)
    var lat0 := track.lateral_at(0.0)
    var tan0 := track.tangent_at(0.0)
    var yaw := atan2(-tan0.x, -tan0.z)
    var gantry := Node3D.new()
    gantry.position = c0
    gantry.rotation.y = yaw
    parent.add_child(gantry)
    var post_mat := mat(Color(0.2, 0.25, 0.45), 0.6, 0.3)
    for side in [-1.0, 1.0]:
        var post := MeshInstance3D.new()
        var pb := BoxMesh.new()
        pb.size = Vector3(0.9, 7.5, 0.9)
        post.mesh = pb
        post.position = Vector3(side * 8.5, 3.75, 0)
        post.material_override = post_mat
        gantry.add_child(post)
    var beam := MeshInstance3D.new()
    var beam_mesh := BoxMesh.new()
    beam_mesh.size = Vector3(18.5, 2.2, 1.0)
    beam.mesh = beam_mesh
    beam.position = Vector3(0, 7.2, 0)
    beam.material_override = mat(Color(0.15, 0.2, 0.4), 0.6, 0.2)
    gantry.add_child(beam)
    var title := Label3D.new()
    title.text = "CORRIDA DOS BICHINHOS"
    title.font_size = 96
    title.pixel_size = 0.012
    title.modulate = Color(1, 0.85, 0.2)
    title.outline_size = 16
    title.outline_modulate = Color(0, 0, 0)
    title.position = Vector3(0, 7.2, -0.7)
    gantry.add_child(title)
    # checkered flags on the gantry
    for side in [-1.0, 1.0]:
        var flag := MeshInstance3D.new()
        var fb := BoxMesh.new()
        fb.size = Vector3(1.2, 0.8, 0.05)
        flag.mesh = fb
        flag.position = Vector3(side * 8.5, 8.4, 0)
        flag.material_override = mat(Color(1, 1, 1), 0.7)
        gantry.add_child(flag)
    # --- banners along the track ------------------------------------------
    var banner_cols := [Color(0.95, 0.4, 0.5), Color(0.4, 0.65, 0.95), Color(1, 0.8, 0.25), Color(0.45, 0.8, 0.5)]
    var bd := 40.0
    var bi := 0
    while bd < track.total_length:
        var c := track.point_at(bd)
        var lat := track.lateral_at(bd)
        var tan := track.tangent_at(bd)
        for side in [-1.0, 1.0]:
            var pole := MeshInstance3D.new()
            var pc := CylinderMesh.new()
            pc.top_radius = 0.08
            pc.bottom_radius = 0.08
            pc.height = 4.5
            pole.mesh = pc
            pole.position = c + lat * side * 10.5 + Vector3(0, 2.25, 0)
            pole.material_override = mat(Color(0.9, 0.9, 0.9), 0.6)
            parent.add_child(pole)
            var ban := MeshInstance3D.new()
            var bmesh := BoxMesh.new()
            bmesh.size = Vector3(0.08, 1.6, 2.2)
            ban.mesh = bmesh
            ban.position = c + lat * side * 10.5 + Vector3(0, 3.6, 0)
            ban.rotation.y = atan2(-tan.x, -tan.z)
            ban.material_override = mat(banner_cols[bi % banner_cols.size()], 0.7)
            parent.add_child(ban)
        bd += 90.0
        bi += 1
    # --- clouds (slow, soft) + hot-air balloon -----------------------------
    var cloud_mat := mat(Color(1, 1, 1), 1.0)
    for i in range(9):
        var cl := Node3D.new()
        cl.position = Vector3(rng.randf_range(-180, 180), rng.randf_range(35, 55), rng.randf_range(-130, 130))
        for k in range(3):
            var puff := MeshInstance3D.new()
            var sp := SphereMesh.new()
            sp.radius = rng.randf_range(4.0, 7.0)
            sp.height = sp.radius * 1.4
            puff.mesh = sp
            puff.position = Vector3(k * 5.0 - 5.0, rng.randf_range(-1, 1), rng.randf_range(-2, 2))
            puff.material_override = cloud_mat
            cl.add_child(puff)
        parent.add_child(cl)
    var balloon := Node3D.new()
    balloon.position = Vector3(60, 42, -80)
    var env := MeshInstance3D.new()
    var es := SphereMesh.new()
    es.radius = 5.0
    es.height = 11.0
    env.mesh = es
    env.material_override = mat(Color(0.65, 0.45, 0.85), 0.7)
    balloon.add_child(env)
    var basket := MeshInstance3D.new()
    var bk := BoxMesh.new()
    bk.size = Vector3(2.2, 1.8, 2.2)
    basket.mesh = bk
    basket.position = Vector3(0, -7.5, 0)
    basket.material_override = mat(Color(0.6, 0.4, 0.2), 0.9)
    balloon.add_child(basket)
    parent.add_child(balloon)

static func _near_track(p: Vector3, track: RaceTrack, margin: float) -> bool:
    # coarse check against centreline samples
    for i in range(0, track.samples.size(), 4):
        if Vector2(p.x - track.samples[i].x, p.z - track.samples[i].z).length() < margin:
            return true
    return false
