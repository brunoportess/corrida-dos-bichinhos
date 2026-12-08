class_name WorldBuilder
extends RefCounted

## Scenery: a TOY VILLAGE the animals built their own race in.
## Three memorable sections, reusing the houses / trees / hills /
## balloon the project already had:
##   1. Village square — the start, with little houses, a fountain
##      and flower beds around the start line.
##   2. Orchard curve — the first (top-right) curve, with apple
##      trees, a fence and big chevron arrow signs guiding the eye.
##   3. Balloon straight — the right-hand straight; the big balloon
##      hangs in the sky ahead of it, visible from the start straight.
## Background scenery uses SOFTER, paler colours than the kart,
## track and items, so the strongest contrast is always on what
## the child has to look at. All procedural — no external assets,
## no Asset Library packs.

static func mat(color: Color, rough := 0.85, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metallic
    return m

static func _grass_texture() -> Texture2D:
    return ToyMaterials.grass_texture()

static func _house(parent: Node3D, pos: Vector3, wall: Color, roof: Color, yaw: float, sc := 1.0) -> void:
    var h := Node3D.new()
    h.position = pos
    h.rotation.y = yaw
    h.scale = Vector3.ONE * sc
    var base := MeshInstance3D.new()
    var bb := BoxMesh.new()
    bb.size = Vector3(10, 6, 8)
    base.mesh = bb
    base.position = Vector3(0, 3, 0)
    base.material_override = mat(wall, 0.85)
    h.add_child(base)
    var roof_mi := MeshInstance3D.new()
    var prism := PrismMesh.new()
    prism.size = Vector3(11, 3.5, 9)
    roof_mi.mesh = prism
    roof_mi.position = Vector3(0, 7.7, 0)
    roof_mi.material_override = mat(roof, 0.85)
    h.add_child(roof_mi)
    for wx in [-2.5, 2.5]:
        var win := MeshInstance3D.new()
        var wb := BoxMesh.new()
        wb.size = Vector3(1.8, 1.8, 0.1)
        win.mesh = wb
        win.position = Vector3(wx, 3.2, -4.05)
        win.material_override = mat(Color(0.75, 0.88, 0.96), 0.4, 0.1)
        h.add_child(win)
    # chimney on the roof + white window frames + flower box:
    # a house reads as a HOME by its chimney and windows, not by
    # a coloured box alone.
    var chim := MeshInstance3D.new()
    var chb := BoxMesh.new()
    chb.size = Vector3(1.2, 2.4, 1.2)
    chim.mesh = chb
    chim.position = Vector3(3.0, 9.2, 1.5)
    chim.material_override = mat(Color(0.65, 0.45, 0.4), 0.9)
    h.add_child(chim)
    for wx in [-2.5, 2.5]:
        var frame := MeshInstance3D.new()
        var frb := BoxMesh.new()
        frb.size = Vector3(2.3, 2.3, 0.06)
        frame.mesh = frb
        frame.position = Vector3(wx, 3.2, -4.02)
        frame.material_override = mat(Color(1, 1, 1), 0.6)
        h.add_child(frame)
        var fbox := MeshInstance3D.new()
        var fbb := BoxMesh.new()
        fbb.size = Vector3(2.0, 0.5, 0.5)
        fbox.mesh = fbb
        fbox.position = Vector3(wx, 2.0, -4.2)
        fbox.material_override = mat(Color(0.55, 0.35, 0.2), 0.85)
        h.add_child(fbox)
        for fx in [-0.6, 0.0, 0.6]:
            var fl := MeshInstance3D.new()
            var fls := SphereMesh.new()
            fls.radius = 0.22
            fls.height = 0.44
            fl.mesh = fls
            fl.position = Vector3(wx + fx, 2.35, -4.2)
            fl.material_override = mat([Color(0.95, 0.4, 0.5), Color(1, 0.8, 0.25), Color(0.6, 0.5, 0.95)][int(abs(fx * 10)) % 3], 0.7)
            h.add_child(fl)
    # little round door
    var door := MeshInstance3D.new()
    var dc := CylinderMesh.new()
    dc.top_radius = 0.9
    dc.bottom_radius = 0.9
    dc.height = 0.1
    door.mesh = dc
    door.position = Vector3(0, 1.2, -4.05)
    door.rotation = Vector3(PI / 2, 0, 0)
    door.material_override = mat(Color(0.55, 0.35, 0.2), 0.8)
    h.add_child(door)
    parent.add_child(h)

static func _tree(parent: Node3D, pos: Vector3, sc: float, leaf: Color, fruit := false) -> void:
    var tree := Node3D.new()
    tree.position = pos
    tree.scale = Vector3.ONE * sc
    var trunk := MeshInstance3D.new()
    var tc := CylinderMesh.new()
    tc.top_radius = 0.28
    tc.bottom_radius = 0.4
    tc.height = 2.2
    trunk.mesh = tc
    trunk.position = Vector3(0, 1.1, 0)
    trunk.material_override = mat(Color(0.5, 0.32, 0.16), 0.95)
    tree.add_child(trunk)
    var leaf_mat := mat(leaf, 0.9)
    var leaf_mat2 := mat(leaf.lerp(Color(0.75, 0.9, 0.5), 0.45), 0.9)
    for li in range(3):
        var leaf_mi := MeshInstance3D.new()
        var sp := SphereMesh.new()
        sp.radius = 1.6 - li * 0.35
        sp.height = 3.2 - li * 0.7
        leaf_mi.mesh = sp
        leaf_mi.position = Vector3(0, 2.6 + li * 1.1, 0)
        leaf_mi.material_override = leaf_mat if li % 2 == 0 else leaf_mat2
        tree.add_child(leaf_mi)
    if fruit:
        # red apples: small bright spheres on the canopy — the
        # orchard reads by shape + dots even from far away.
        var apple_mat := mat(Color(0.9, 0.25, 0.2), 0.6)
        for a in range(6):
            var ang := TAU * a / 6.0
            var ap := MeshInstance3D.new()
            var asp := SphereMesh.new()
            asp.radius = 0.28
            asp.height = 0.56
            ap.mesh = asp
            ap.position = Vector3(cos(ang) * 1.3, 2.8 + sin(ang * 2.0) * 0.5, sin(ang) * 1.3)
            ap.material_override = apple_mat
            tree.add_child(ap)
    parent.add_child(tree)

static func _flower_bed(parent: Node3D, pos: Vector3, cols: Array) -> void:
    # low round bed: green mound + a ring of coloured flower dots
    var mound := MeshInstance3D.new()
    var ms := SphereMesh.new()
    ms.radius = 1.6
    ms.height = 1.0
    mound.mesh = ms
    mound.position = pos + Vector3(0, 0.2, 0)
    mound.scale = Vector3(1, 0.35, 1)
    mound.material_override = mat(Color(0.35, 0.6, 0.3), 1.0)
    parent.add_child(mound)
    for i in range(8):
        var ang := TAU * i / 8.0
        var fl := MeshInstance3D.new()
        var fs := SphereMesh.new()
        fs.radius = 0.22
        fs.height = 0.44
        fl.mesh = fs
        fl.position = pos + Vector3(cos(ang) * 1.1, 0.55, sin(ang) * 1.1)
        fl.material_override = mat(cols[i % cols.size()], 0.7)
        parent.add_child(fl)

static func _grass_tufts(parent: Node3D, track) -> void:
    # Little 3-blade tufts just outside the kerbs — the grass edge
    # stops reading as a flat green sheet. Kept 9.8 m off the
    # centreline (kerbs end at ~8.1 m), so nothing touches the road.
    var tuft_mat := mat(Color(0.2, 0.44, 0.18), 1.0)
    var d := 6.0
    while d < track.total_length:
        var c: Vector3 = track.point_at(d)
        var lat: Vector3 = track.lateral_at(d)
        for side in [-1.0, 1.0]:
            var tuft := Node3D.new()
            tuft.position = c + lat * side * 9.8
            for k in range(3):
                var blade := MeshInstance3D.new()
                var cone := CylinderMesh.new()
                cone.top_radius = 0.0
                cone.bottom_radius = 0.09
                cone.height = 0.5
                blade.mesh = cone
                blade.position = Vector3(k * 0.22 - 0.22, 0.25, 0.0)
                blade.rotation.z = (k - 1) * 0.25
                blade.material_override = tuft_mat
                tuft.add_child(blade)
            parent.add_child(tuft)
        d += 12.0

static func _chevron_board(parent: Node3D, pos: Vector3, yaw: float) -> void:
    # Big yellow board with a DARK-NAVY chevron — readable as "turn
    # this way" by shape alone, no reading needed.
    # POLISH FIX: the old bars were white, thin (0.35) and placed on
    # the board's FAR face (z = -0.12), so from the race camera the
    # boards read as blank yellow rectangles. The chevron now sits on
    # the FRONT face (local +z, which faces the approaching karts),
    # is much bigger and thicker, and is dark navy on yellow — the
    # highest-contrast pairing on the track.
    var board := Node3D.new()
    board.position = pos
    board.rotation.y = yaw
    var back := MeshInstance3D.new()
    var bb := BoxMesh.new()
    bb.size = Vector3(6.4, 3.8, 0.15)
    back.mesh = bb
    back.position = Vector3(0, 3.0, 0)
    back.material_override = mat(Color(0.98, 0.78, 0.1), 0.6)
    board.add_child(back)
    # dark frame around the yellow board, so its edge reads at distance
    for fy in [-1.75, 1.75]:
        var frame := MeshInstance3D.new()
        var fm := BoxMesh.new()
        fm.size = Vector3(6.4, 0.3, 0.18)
        frame.mesh = fm
        frame.position = Vector3(0, 3.0 + fy, 0)
        frame.material_override = mat(Color(0.1, 0.14, 0.32), 0.6)
        board.add_child(frame)
    for fx in [-3.05, 3.05]:
        var frame := MeshInstance3D.new()
        var fm := BoxMesh.new()
        fm.size = Vector3(0.3, 3.8, 0.18)
        frame.mesh = fm
        frame.position = Vector3(fx, 3.0, 0)
        frame.material_override = mat(Color(0.1, 0.14, 0.32), 0.6)
        board.add_child(frame)
    # TWO chevrons side by side, pointing the way round the bend:
    # each is two thick dark bars meeting at a point, on the front face.
    var chev_mat := mat(Color(0.08, 0.12, 0.3), 0.55)
    for cx in [-1.45, 1.45]:
        for side in [-1.0, 1.0]:
            var bar := MeshInstance3D.new()
            var bar_mesh := BoxMesh.new()
            bar_mesh.size = Vector3(1.7, 0.55, 0.12)
            bar.mesh = bar_mesh
            bar.position = Vector3(cx + side * 0.62, 3.0, 0.14)
            bar.rotation.z = side * 0.65
            bar.material_override = chev_mat
            board.add_child(bar)
    var pole := MeshInstance3D.new()
    var pc := CylinderMesh.new()
    pc.top_radius = 0.12
    pc.bottom_radius = 0.12
    pc.height = 1.6
    pole.mesh = pc
    pole.position = Vector3(0, 0.8, 0)
    pole.material_override = mat(Color(0.45, 0.45, 0.48), 0.6)
    board.add_child(pole)
    parent.add_child(board)

static func build(parent: Node3D, track: RaceTrack) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261208
    # --- grass ground (deeper green than before, softer sky haze) -----
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(420, 320)
    ground.mesh = plane
    var gm := mat(Color(0.42, 0.72, 0.33), 1.0)
    gm.albedo_texture = _grass_texture()
    gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    ground.material_override = gm
    parent.add_child(ground)
    _grass_tufts(parent, track)
    # gentle hills far outside the track — PALER than the grass,
    # so the background recedes and the track stays the focus.
    var hill_mat := mat(Color(0.62, 0.8, 0.55), 1.0)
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
    # --- scattered trees (soft greens) ---------------------------------
    var leaf_cols := [Color(0.35, 0.65, 0.35), Color(0.4, 0.7, 0.4), Color(0.3, 0.6, 0.38), Color(0.48, 0.72, 0.4)]
    for i in range(70):
        var ang := rng.randf_range(0, TAU)
        var rad := rng.randf_range(0, 1)
        var x := cos(ang) * (60.0 + rad * 110.0)
        var z := sin(ang) * (40.0 + rad * 85.0)
        var p := Vector3(x, 0, z)
        if _near_track(p, track, 13.0):
            continue
        _tree(parent, p, rng.randf_range(0.8, 1.6), leaf_cols[rng.randi_range(0, leaf_cols.size() - 1)])
    # --- SECTION 1: village square at the start ------------------------
    # Start line is at track dist 0 = (-55, 0, -55), heading east.
    # Houses + fountain + flower beds sit just north of the line,
    # so the child sees "home" right at the start and can find it
    # again every lap.
    var pastel_walls := [Color(0.85, 0.6, 0.55), Color(0.6, 0.68, 0.9), Color(0.9, 0.78, 0.5), Color(0.68, 0.8, 0.62)]
    var pastel_roofs := [Color(0.75, 0.32, 0.28), Color(0.32, 0.42, 0.68), Color(0.85, 0.55, 0.22)]
    var sq_houses := [Vector3(-78, 0, -78), Vector3(-40, 0, -82), Vector3(-8, 0, -80), Vector3(150, 0, -70), Vector3(160, 0, 60), Vector3(-150, 0, 90), Vector3(120, 0, 100), Vector3(-120, 0, -100)]
    for i in range(sq_houses.size()):
        _house(parent, sq_houses[i], pastel_walls[i % pastel_walls.size()], pastel_roofs[i % pastel_roofs.size()], rng.randf_range(0, TAU), 0.9 if i < 3 else 1.0)
    # fountain in the square, off the track to the north of the line
    var fountain := Node3D.new()
    fountain.position = Vector3(-55, 0, -72)
    var basin := MeshInstance3D.new()
    var bc := CylinderMesh.new()
    bc.top_radius = 3.0
    bc.bottom_radius = 3.2
    bc.height = 0.8
    basin.mesh = bc
    basin.position = Vector3(0, 0.4, 0)
    basin.material_override = mat(Color(0.85, 0.85, 0.88), 0.7)
    fountain.add_child(basin)
    var water := MeshInstance3D.new()
    var wc := CylinderMesh.new()
    wc.top_radius = 2.6
    wc.bottom_radius = 2.6
    wc.height = 0.15
    water.mesh = wc
    water.position = Vector3(0, 0.75, 0)
    water.material_override = mat(Color(0.45, 0.7, 0.95), 0.25, 0.2)
    fountain.add_child(water)
    var spout := MeshInstance3D.new()
    var sc := CylinderMesh.new()
    sc.top_radius = 0.4
    sc.bottom_radius = 0.5
    sc.height = 1.6
    spout.mesh = sc
    spout.position = Vector3(0, 1.2, 0)
    spout.material_override = mat(Color(0.85, 0.85, 0.88), 0.7)
    fountain.add_child(spout)
    parent.add_child(fountain)
    var flower_cols := [Color(0.95, 0.4, 0.5), Color(1, 0.8, 0.25), Color(0.6, 0.5, 0.95), Color(0.95, 0.6, 0.8)]
    for fb in [Vector3(-70, 0, -66), Vector3(-38, 0, -66), Vector3(70, 0, -66), Vector3(-95, 0, 70)]:
        _flower_bed(parent, fb, flower_cols)
    # lamp posts along the start straight
    for lx in [-45.0, -15.0, 15.0, 45.0]:
        var lamp := Node3D.new()
        lamp.position = Vector3(lx, 0, -64)
        var pole := MeshInstance3D.new()
        var pc2 := CylinderMesh.new()
        pc2.top_radius = 0.08
        pc2.bottom_radius = 0.08
        pc2.height = 3.4
        pole.mesh = pc2
        pole.position = Vector3(0, 1.7, 0)
        pole.material_override = mat(Color(0.25, 0.25, 0.3), 0.5, 0.4)
        lamp.add_child(pole)
        var bulb := MeshInstance3D.new()
        var bs := SphereMesh.new()
        bs.radius = 0.3
        bs.height = 0.6
        bulb.mesh = bs
        bulb.position = Vector3(0, 3.5, 0)
        bulb.material_override = mat(Color(1, 0.95, 0.7), 0.4, 0.0)
        lamp.add_child(bulb)
        parent.add_child(lamp)
    # --- SECTION 2: orchard curve (top-right arc) ----------------------
    # Apple trees cluster outside the first curve, with a low fence
    # along the kerb so the curve feels like a place, not a bend.
    var orchard := [Vector3(78, 0, -68), Vector3(92, 0, -62), Vector3(104, 0, -48), Vector3(110, 0, -32), Vector3(88, 0, -72), Vector3(102, 0, -70)]
    for op in orchard:
        _tree(parent, op, rng.randf_range(0.9, 1.2), Color(0.35, 0.65, 0.3), true)
    for fx in range(0, 8):
        var fence := MeshInstance3D.new()
        var fb2 := BoxMesh.new()
        fb2.size = Vector3(0.15, 1.0, 4.0)
        fence.mesh = fb2
        fence.position = Vector3(72.0 + fx * 4.5, 0.5, -62.0 + fx * 3.0)
        fence.rotation.y = 0.6
        fence.material_override = mat(Color(0.7, 0.5, 0.3), 0.9)
        parent.add_child(fence)
    # --- chevron arrow signs BEFORE the first curve --------------------
    # Top straight heads east; the curve starts at ~110 m. Three big
    # boards on the outside of the bend, getting closer together,
    # so the eye is pulled round the corner before the kart gets there.
    for cd in [86.0, 98.0, 108.0]:
        var c := track.point_at(cd)
        var lat := track.lateral_at(cd)
        var tan := track.tangent_at(cd)
        # outside of the right-hand bend = the left (north) side
        _chevron_board(parent, c - lat * 10.5 + Vector3(0, 0, 0), atan2(-tan.x, -tan.z))
    # --- start gantry ----------------------------------------------------
    var c0 := track.point_at(0.0)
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
    for side in [-1.0, 1.0]:
        var flag := MeshInstance3D.new()
        var fb3 := BoxMesh.new()
        fb3.size = Vector3(1.2, 0.8, 0.05)
        flag.mesh = fb3
        flag.position = Vector3(side * 8.5, 8.4, 0)
        flag.material_override = mat(Color(1, 1, 1), 0.7)
        gantry.add_child(flag)
    # --- banners along the track ------------------------------------------
    var banner_cols := [Color(0.9, 0.55, 0.6), Color(0.55, 0.7, 0.95), Color(0.95, 0.8, 0.4), Color(0.6, 0.8, 0.6)]
    var bd := 40.0
    var bi := 0
    while bd < track.total_length:
        var c := track.point_at(bd)
        var lat := track.lateral_at(bd)
        var tan := track.tangent_at(bd)
        for side in [-1.0, 1.0]:
            var pole := MeshInstance3D.new()
            var pc3 := CylinderMesh.new()
            pc3.top_radius = 0.08
            pc3.bottom_radius = 0.08
            pc3.height = 4.5
            pole.mesh = pc3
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
    # --- clouds (slow, soft) + hot-air balloon ----------------------------
    # Clouds get a touch of warm emission so they stay soft white
    # instead of shading to pale green-grey under the morning sun.
    var cloud_mat := mat(Color(1, 1, 1), 1.0)
    cloud_mat.emission_enabled = true
    cloud_mat.emission = Color(0.85, 0.88, 0.95)
    cloud_mat.emission_energy_multiplier = 0.25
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
    # --- SECTION 3: balloon straight --------------------------------------
    # The big balloon hangs EAST of the start straight, high in the
    # sky ahead of the right-hand straight, so the child sees it
    # long before the kart reaches that straight — a landmark to
    # look forward to. A second, smaller balloon marks the far side.
    var balloon := Node3D.new()
    balloon.position = Vector3(122, 30, -30)
    var env := MeshInstance3D.new()
    var es := SphereMesh.new()
    es.radius = 7.0
    es.height = 15.0
    env.mesh = es
    # Deeper purple so the balloon reads as a landmark, not a
    # washed-out pale blob at distance.
    env.material_override = mat(Color(0.55, 0.32, 0.85), 0.7)
    balloon.add_child(env)
    # balloon stripes: a pale band around the envelope
    var band := MeshInstance3D.new()
    var band_c := CylinderMesh.new()
    band_c.top_radius = 5.2
    band_c.bottom_radius = 5.2
    band_c.height = 1.6
    band.mesh = band_c
    band.position = Vector3(0, 1.5, 0)
    band.material_override = mat(Color(1, 0.85, 0.4), 0.7)
    balloon.add_child(band)
    # two more stripes so the balloon reads as a striped toy
    # balloon, not a plain purple ball
    for by in [-3.0, 5.0]:
        var band2 := MeshInstance3D.new()
        var band2_c := CylinderMesh.new()
        band2_c.top_radius = 6.0 if by < 0 else 3.6
        band2_c.bottom_radius = 6.0 if by < 0 else 3.6
        band2_c.height = 1.4
        band2.mesh = band2_c
        band2.position = Vector3(0, by, 0)
        band2.material_override = mat(Color(1, 1, 1), 0.7) if by < 0 else mat(Color(0.95, 0.45, 0.4), 0.7)
        balloon.add_child(band2)
    var basket := MeshInstance3D.new()
    var bk := BoxMesh.new()
    bk.size = Vector3(2.2, 1.8, 2.2)
    basket.mesh = bk
    basket.position = Vector3(0, -8.5, 0)
    basket.material_override = mat(Color(0.6, 0.4, 0.2), 0.9)
    balloon.add_child(basket)
    parent.add_child(balloon)
    var balloon2 := Node3D.new()
    balloon2.position = Vector3(-140, 48, 70)
    var env2 := MeshInstance3D.new()
    var es2 := SphereMesh.new()
    es2.radius = 3.5
    es2.height = 7.5
    env2.mesh = es2
    env2.material_override = mat(Color(0.95, 0.6, 0.55), 0.7)
    balloon2.add_child(env2)
    parent.add_child(balloon2)

static func build_track2(parent: Node3D, track: Track2) -> void:
    # Scenery for TRACK 2 ("Pista do Jardim"), same toy-village
    # language as track 1, laid out for this circuit's shape:
    #   1. Village square — the south straight at the start, houses
    #      and a fountain just north of the line.
    #   2. Flower garden — the sweeping east curve, flower beds and
    #      trees outside the bend.
    #   3. Lake curve — the gentle S-dip on the north side, with a
    #      pond in the infield and chevron boards before the bend.
    #   4. West bulge — a couple of houses on the far west curve.
    # The big balloon hangs EAST of the start straight, ahead of the
    # east curve, so the child sees it long before reaching it.
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261208
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(420, 320)
    ground.mesh = plane
    var gm := mat(Color(0.42, 0.72, 0.33), 1.0)
    gm.albedo_texture = _grass_texture()
    gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    ground.material_override = gm
    parent.add_child(ground)
    _grass_tufts(parent, track)
    var hill_mat := mat(Color(0.62, 0.8, 0.55), 1.0)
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
    var leaf_cols := [Color(0.35, 0.65, 0.35), Color(0.4, 0.7, 0.4), Color(0.3, 0.6, 0.38), Color(0.48, 0.72, 0.4)]
    for i in range(70):
        var ang := rng.randf_range(0, TAU)
        var rad := rng.randf_range(0, 1)
        var x := cos(ang) * (60.0 + rad * 110.0)
        var z := sin(ang) * (40.0 + rad * 85.0)
        var p := Vector3(x, 0, z)
        if _near_track(p, track, 13.0):
            continue
        _tree(parent, p, rng.randf_range(0.8, 1.6), leaf_cols[rng.randi_range(0, leaf_cols.size() - 1)])
    # --- SECTION 1: village square at the start ------------------------
    # Start line is at track dist 0 = (-70, 0, 30), heading east.
    var pastel_walls := [Color(0.85, 0.6, 0.55), Color(0.6, 0.68, 0.9), Color(0.9, 0.78, 0.5), Color(0.68, 0.8, 0.62)]
    var pastel_roofs := [Color(0.75, 0.32, 0.28), Color(0.32, 0.42, 0.68), Color(0.85, 0.55, 0.22)]
    # BUG FIX (2026-12-08): the first house used to sit at (-88, 0, 8),
    # only 0.8 m from the track centreline — right ON the west loop,
    # because the west control point is (-88, 0, 0) and the Bezier
    # bulges through (-88, 8). It now sits north of the start straight
    # at (-70, 0, 72), 32.5 m from the centreline. The other three
    # infield houses were already safe (34–51 m away).
    # Guard: never place a house within 15 m of the centreline
    # (road half-width 7 m + house half-diagonal ~6.7 m + margin),
    # so a bad coordinate can never put a house on the road again.
    var sq_houses := [Vector3(-70, 0, 72), Vector3(-48, 0, 4), Vector3(-8, 0, 10), Vector3(28, 0, 6)]
    for i in range(sq_houses.size()):
        if _near_track(sq_houses[i], track, 15.0):
            push_warning("Track2 house too close to road, skipped: %s" % sq_houses[i])
            continue
        _house(parent, sq_houses[i], pastel_walls[i % pastel_walls.size()], pastel_roofs[i % pastel_roofs.size()], rng.randf_range(0, TAU), 0.9)
    var fountain := Node3D.new()
    fountain.position = Vector3(-55, 0, 18)
    var basin := MeshInstance3D.new()
    var bc := CylinderMesh.new()
    bc.top_radius = 3.0
    bc.bottom_radius = 3.2
    bc.height = 0.8
    basin.mesh = bc
    basin.position = Vector3(0, 0.4, 0)
    basin.material_override = mat(Color(0.85, 0.85, 0.88), 0.7)
    fountain.add_child(basin)
    var water := MeshInstance3D.new()
    var wc := CylinderMesh.new()
    wc.top_radius = 2.6
    wc.bottom_radius = 2.6
    wc.height = 0.15
    water.mesh = wc
    water.position = Vector3(0, 0.75, 0)
    water.material_override = mat(Color(0.45, 0.7, 0.95), 0.25, 0.2)
    fountain.add_child(water)
    parent.add_child(fountain)
    var flower_cols := [Color(0.95, 0.4, 0.5), Color(1, 0.8, 0.25), Color(0.6, 0.5, 0.95), Color(0.95, 0.6, 0.8)]
    for fb in [Vector3(-62, 0, 20), Vector3(-32, 0, 20), Vector3(15, 0, 20)]:
        _flower_bed(parent, fb, flower_cols)
    for lx in [-50.0, -20.0, 10.0, 40.0]:
        var lamp := Node3D.new()
        lamp.position = Vector3(lx, 0, 20)
        var pole := MeshInstance3D.new()
        var pc2 := CylinderMesh.new()
        pc2.top_radius = 0.08
        pc2.bottom_radius = 0.08
        pc2.height = 3.4
        pole.mesh = pc2
        pole.position = Vector3(0, 1.7, 0)
        pole.material_override = mat(Color(0.25, 0.25, 0.3), 0.5, 0.4)
        lamp.add_child(pole)
        var bulb := MeshInstance3D.new()
        var bs := SphereMesh.new()
        bs.radius = 0.3
        bs.height = 0.6
        bulb.mesh = bs
        bulb.position = Vector3(0, 3.5, 0)
        bulb.material_override = mat(Color(1, 0.95, 0.7), 0.4, 0.0)
        lamp.add_child(bulb)
        parent.add_child(lamp)
    # --- SECTION 2: flower garden on the east sweep --------------------
    for fb in [Vector3(105, 0, 5), Vector3(102, 0, 32), Vector3(108, 0, -18)]:
        _flower_bed(parent, fb, flower_cols)
    _tree(parent, Vector3(112, 0, -8), 1.1, Color(0.4, 0.7, 0.4))
    _tree(parent, Vector3(108, 0, 18), 1.0, Color(0.35, 0.65, 0.35))
    # --- SECTION 3: lake curve (the north S-dip) -----------------------
    # A pond in the infield of the dip, with trees around it — the
    # child can spot the blue pond before the bend.
    var pond := Node3D.new()
    pond.position = Vector3(25, 0, -10)
    var pond_disc := MeshInstance3D.new()
    var pdc := CylinderMesh.new()
    pdc.top_radius = 5.0
    pdc.bottom_radius = 5.0
    pdc.height = 0.2
    pond_disc.mesh = pdc
    pond_disc.position = Vector3(0, 0.1, 0)
    pond_disc.material_override = mat(Color(0.45, 0.7, 0.95), 0.25, 0.2)
    pond.add_child(pond_disc)
    var pond_ring := MeshInstance3D.new()
    var pring := TorusMesh.new()
    pring.inner_radius = 4.6
    pring.outer_radius = 5.2
    pring.rings = 16
    pring.ring_segments = 6
    pond_ring.mesh = pring
    pond_ring.position = Vector3(0, 0.22, 0)
    pond_ring.rotation = Vector3(PI / 2, 0, 0)
    pond_ring.material_override = mat(Color(0.9, 0.95, 0.85), 0.8)
    pond.add_child(pond_ring)
    parent.add_child(pond)
    _tree(parent, Vector3(8, 0, 2), 1.0, Color(0.35, 0.65, 0.35))
    _tree(parent, Vector3(42, 0, -2), 1.1, Color(0.4, 0.7, 0.4))
    _tree(parent, Vector3(25, 0, 8), 0.9, Color(0.3, 0.6, 0.38))
    # --- chevron boards BEFORE the lake curve --------------------------
    # The bend into the dip starts at ~dist 256; three big boards
    # before it pull the eye round the corner.
    for cd in [232.0, 244.0, 254.0]:
        var c := track.point_at(cd)
        var lat := track.lateral_at(cd)
        var tan := track.tangent_at(cd)
        _chevron_board(parent, c - lat * 10.5, atan2(-tan.x, -tan.z))
    # --- SECTION 4: west bulge houses ----------------------------------
    # Both are 27–36 m from the centreline; same 15 m guard as above.
    for i in range(2):
        var wh: Vector3 = [Vector3(-112, 0, -18), Vector3(-118, 0, 28)][i]
        if _near_track(wh, track, 15.0):
            push_warning("Track2 west house too close to road, skipped: %s" % wh)
            continue
        _house(parent, wh, pastel_walls[(i + 1) % pastel_walls.size()], pastel_roofs[(i + 2) % pastel_roofs.size()], rng.randf_range(0, TAU), 0.9)
    _tree(parent, Vector3(-108, 0, -40), 1.1, Color(0.35, 0.65, 0.35))
    _tree(parent, Vector3(-105, 0, 45), 1.0, Color(0.48, 0.72, 0.4))
    # --- start gantry ----------------------------------------------------
    var c0 := track.point_at(0.0)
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
    # --- banners along the track ------------------------------------------
    var banner_cols := [Color(0.9, 0.55, 0.6), Color(0.55, 0.7, 0.95), Color(0.95, 0.8, 0.4), Color(0.6, 0.8, 0.6)]
    var bd := 40.0
    var bi := 0
    while bd < track.total_length:
        var c := track.point_at(bd)
        var lat := track.lateral_at(bd)
        var tan := track.tangent_at(bd)
        for side in [-1.0, 1.0]:
            var pole := MeshInstance3D.new()
            var pc3 := CylinderMesh.new()
            pc3.top_radius = 0.08
            pc3.bottom_radius = 0.08
            pc3.height = 4.5
            pole.mesh = pc3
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
    # --- clouds + balloons -------------------------------------------------
    var cloud_mat := mat(Color(1, 1, 1), 1.0)
    cloud_mat.emission_enabled = true
    cloud_mat.emission = Color(0.85, 0.88, 0.95)
    cloud_mat.emission_energy_multiplier = 0.25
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
    balloon.position = Vector3(130, 32, 20)
    var env := MeshInstance3D.new()
    var es := SphereMesh.new()
    es.radius = 7.0
    es.height = 15.0
    env.mesh = es
    env.material_override = mat(Color(0.55, 0.32, 0.85), 0.7)
    balloon.add_child(env)
    var band := MeshInstance3D.new()
    var band_c := CylinderMesh.new()
    band_c.top_radius = 5.2
    band_c.bottom_radius = 5.2
    band_c.height = 1.6
    band.mesh = band_c
    band.position = Vector3(0, 1.5, 0)
    band.material_override = mat(Color(1, 0.85, 0.4), 0.7)
    balloon.add_child(band)
    # two more stripes so the balloon reads as a striped toy
    # balloon, not a plain purple ball
    for by in [-3.0, 5.0]:
        var band2 := MeshInstance3D.new()
        var band2_c := CylinderMesh.new()
        band2_c.top_radius = 6.0 if by < 0 else 3.6
        band2_c.bottom_radius = 6.0 if by < 0 else 3.6
        band2_c.height = 1.4
        band2.mesh = band2_c
        band2.position = Vector3(0, by, 0)
        band2.material_override = mat(Color(1, 1, 1), 0.7) if by < 0 else mat(Color(0.95, 0.45, 0.4), 0.7)
        balloon.add_child(band2)
    var basket := MeshInstance3D.new()
    var bk := BoxMesh.new()
    bk.size = Vector3(2.2, 1.8, 2.2)
    basket.mesh = bk
    basket.position = Vector3(0, -8.5, 0)
    basket.material_override = mat(Color(0.6, 0.4, 0.2), 0.9)
    balloon.add_child(basket)
    parent.add_child(balloon)
    var balloon2 := Node3D.new()
    balloon2.position = Vector3(-150, 48, -20)
    var env2 := MeshInstance3D.new()
    var es2 := SphereMesh.new()
    es2.radius = 3.5
    es2.height = 7.5
    env2.mesh = es2
    env2.material_override = mat(Color(0.95, 0.6, 0.55), 0.7)
    balloon2.add_child(env2)
    parent.add_child(balloon2)

static func _near_track(p: Vector3, track, margin: float) -> bool:
    # Untyped track: both RaceTrack (track 1) and Track2 share the
    # same samples/point_at interface.
    # coarse check against centreline samples
    for i in range(0, track.samples.size(), 4):
        if Vector2(p.x - track.samples[i].x, p.z - track.samples[i].z).length() < margin:
            return true
    return false
