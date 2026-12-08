class_name WorldBuilder
extends RefCounted

## Sculpted terrain, animated landmarks, grandstands, billboards,
## start-light gantries, and three distinct biome worlds:
##   - Track 1 (Vila): Sunny toy village, windmill, orchard, balloons
##   - Track 2 (Jardim): Lush botanical jungle, palms, temple, animated lake
##   - Track 3 (Neve): Alpine snow peaks, ice arch, snowmen, cozy chalets

static func mat(color: Color, rough := 0.85, metallic := 0.0, emission := Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	if emission != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.4
	return m

static func _min_track_dist(x: float, z: float, track) -> float:
	var mind := 1e9
	var n: int = track.samples.size()
	for i in range(0, n, 2):
		var s: Vector3 = track.samples[i]
		var dx := x - s.x
		var dz := z - s.z
		var d2 := dx * dx + dz * dz
		if d2 < mind:
			mind = d2
	return sqrt(mind)

static func terrain_y(x: float, z: float, track, biome: int) -> float:
	var d_track := _min_track_dist(x, z, track)
	var pond_dip := 0.0
	if biome == 1:
		var pd := Vector2(x - 25.0, z + 10.0).length()
		if pd < 11.0:
			pond_dip = -1.25 * (1.0 - smoothstep(4.5, 11.0, pd))
	if d_track <= 12.5:
		return -0.08 + pond_dip

	var corridor := smoothstep(12.5, 27.0, d_track)
	var roll := (sin(x * 0.036) * cos(z * 0.042) + sin((x + z) * 0.024) * 0.65)
	var mid_h := (roll * 3.8 + 2.6) * (1.35 if biome == 2 else 1.0)
	var r := Vector2(x, z).length()
	var ring_t := smoothstep(125.0, 215.0, r)
	var ang := atan2(z, x)
	var ridge := 0.55 + 0.45 * absf(sin(ang * 7.0 + sin(r * 0.045) * 1.4))
	var peak_amp := 34.0 if biome == 0 else (42.0 if biome == 1 else 66.0)
	var mount_h := ring_t * ridge * peak_amp
	return -0.08 + corridor * (mid_h + mount_h) + pond_dip

static func _build_terrain(parent: Node3D, track, biome: int) -> void:
	const GRID := 96
	const EXTENT := 260.0
	var step := (EXTENT * 2.0) / float(GRID)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(GRID + 1):
		var z := -EXTENT + float(iz) * step
		for ix in range(GRID + 1):
			var x := -EXTENT + float(ix) * step
			var y := terrain_y(x, z, track, biome)
			st.set_uv(Vector2(float(ix) / float(GRID), float(iz) / float(GRID)))
			st.add_vertex(Vector3(x, y, z))
	var stride := GRID + 1
	for iz in range(GRID):
		for ix in range(GRID):
			var v00 := iz * stride + ix
			var v10 := v00 + 1
			var v01 := v00 + stride
			var v11 := v01 + 1
			st.add_index(v00); st.add_index(v10); st.add_index(v11)
			st.add_index(v00); st.add_index(v11); st.add_index(v01)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ToyMaterials.terrain(biome)
	parent.add_child(mi)

static func _near_track(p: Vector3, track, margin: float) -> bool:
	return _min_track_dist(p.x, p.z, track) < margin

# ---------------------------------------------------------------- props

static func _house(parent: Node3D, pos: Vector3, wall: Color, roof: Color, yaw: float, sc := 1.0, snow_roof := false) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	h.scale = Vector3.ONE * sc

	# Stone foundation plinth (extends deep below y=0 so hills never leave gaps)
	var plinth := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(10.6, 3.2, 8.6)
	plinth.mesh = pb
	plinth.position = Vector3(0, -0.9, 0)
	plinth.material_override = mat(Color(0.62, 0.60, 0.58), 0.9)
	h.add_child(plinth)

	# Main walls
	var base := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(10.0, 5.8, 8.0)
	base.mesh = bb
	base.position = Vector3(0, 3.4, 0)
	base.material_override = ToyMaterials.wood(wall) if snow_roof else mat(wall, 0.78)
	h.add_child(base)

	# Overhanging shingled roof
	var roof_mi := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(11.4, 3.8, 9.4)
	roof_mi.mesh = prism
	roof_mi.position = Vector3(0, 8.1, 0)
	roof_mi.material_override = mat(Color(0.92, 0.96, 1.0), 0.78) if snow_roof else ToyMaterials.roof_tiles(roof)
	h.add_child(roof_mi)

	# Chimney
	var chim := MeshInstance3D.new()
	var chb := BoxMesh.new()
	chb.size = Vector3(1.25, 2.5, 1.25)
	chim.mesh = chb
	chim.position = Vector3(3.0, 9.4, 1.5)
	chim.material_override = mat(Color(0.66, 0.42, 0.36), 0.9)
	h.add_child(chim)

	# Glowing cozy windows + frames + flower boxes
	var win_mat := mat(Color(1.0, 0.88, 0.55), 0.25, 0.0, Color(1.0, 0.82, 0.40)) if snow_roof else mat(Color(0.76, 0.90, 0.98), 0.25, 0.15)
	for wx in [-2.5, 2.5]:
		var frame := MeshInstance3D.new()
		var frb := BoxMesh.new()
		frb.size = Vector3(2.3, 2.3, 0.12)
		frame.mesh = frb
		frame.position = Vector3(wx, 3.5, -4.02)
		frame.material_override = mat(Color(0.98, 0.98, 0.98), 0.55)
		h.add_child(frame)
		var win := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(1.8, 1.8, 0.16)
		win.mesh = wb
		win.position = Vector3(wx, 3.5, -4.05)
		win.material_override = win_mat
		h.add_child(win)
		if not snow_roof:
			var fbox := MeshInstance3D.new()
			var fbb := BoxMesh.new()
			fbb.size = Vector3(2.1, 0.5, 0.55)
			fbox.mesh = fbb
			fbox.position = Vector3(wx, 2.25, -4.22)
			fbox.material_override = ToyMaterials.wood(Color(0.55, 0.35, 0.2))
			h.add_child(fbox)
			for fx in [-0.6, 0.0, 0.6]:
				var fl := MeshInstance3D.new()
				var fls := SphereMesh.new()
				fls.radius = 0.23
				fls.height = 0.46
				fl.mesh = fls
				fl.position = Vector3(wx + fx, 2.6, -4.22)
				fl.material_override = mat([Color(0.98, 0.35, 0.48), Color(1, 0.82, 0.2), Color(0.58, 0.46, 0.98)][int(abs(fx * 10)) % 3], 0.65)
				h.add_child(fl)

	# Door
	var door := MeshInstance3D.new()
	var dc := CylinderMesh.new()
	dc.top_radius = 0.95
	dc.bottom_radius = 0.95
	dc.height = 0.14
	door.mesh = dc
	door.position = Vector3(0, 1.5, -4.05)
	door.rotation = Vector3(PI / 2, 0, 0)
	door.material_override = ToyMaterials.wood(Color(0.52, 0.32, 0.18))
	h.add_child(door)
	parent.add_child(h)

static func _tree(parent: Node3D, pos: Vector3, sc: float, top_col: Color, fruit := false) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * sc
	var trunk := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.28
	tc.bottom_radius = 0.48
	tc.height = 2.4
	trunk.mesh = tc
	trunk.position = Vector3(0, 1.2, 0)
	trunk.material_override = ToyMaterials.wood(Color(0.48, 0.30, 0.15))
	tree.add_child(trunk)

	var bot_col := top_col.darkened(0.36)
	var canopy_mat := ToyMaterials.foliage(top_col, bot_col)
	var puffs := [
		[Vector3(0, 2.9, 0), 1.65],
		[Vector3(-0.85, 2.65, 0.45), 1.15],
		[Vector3(0.85, 2.7, -0.4), 1.12],
		[Vector3(0.35, 3.65, 0.55), 1.15],
		[Vector3(-0.4, 3.8, -0.45), 1.05],
		[Vector3(0, 4.45, 0), 0.95],
	]
	for pf in puffs:
		var leaf_mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = pf[1]
		sp.height = pf[1] * 1.85
		sp.radial_segments = 16
		sp.rings = 10
		leaf_mi.mesh = sp
		leaf_mi.position = pf[0]
		leaf_mi.material_override = canopy_mat
		tree.add_child(leaf_mi)

	if fruit:
		var apple_mat := ToyMaterials.paint(Color(0.95, 0.18, 0.18))
		for a in range(6):
			var ang := TAU * a / 6.0
			var ap := MeshInstance3D.new()
			var asp := SphereMesh.new()
			asp.radius = 0.27
			asp.height = 0.54
			ap.mesh = asp
			ap.position = Vector3(cos(ang) * 1.38, 2.9 + sin(ang * 2.0) * 0.45, sin(ang) * 1.38)
			ap.material_override = apple_mat
			tree.add_child(ap)
	parent.add_child(tree)

static func _palm_tree(parent: Node3D, pos: Vector3, sc: float, yaw: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.rotation.y = yaw
	tree.scale = Vector3.ONE * sc
	var trunk_mat := ToyMaterials.wood(Color(0.56, 0.40, 0.24))
	for seg in range(5):
		var t := float(seg)
		var part := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.30 - t * 0.03
		c.bottom_radius = 0.36 - t * 0.03
		c.height = 1.45
		part.mesh = c
		part.position = Vector3(sin(t * 0.22) * 0.45, 0.7 + t * 1.32, 0)
		part.rotation.z = -0.09 * t
		part.material_override = trunk_mat
		tree.add_child(part)

	var top_pos := Vector3(sin(4.0 * 0.22) * 0.45 + 0.15, 6.7, 0)
	var frond_mat := ToyMaterials.foliage(Color(0.32, 0.80, 0.24), Color(0.14, 0.46, 0.16))
	for fi in range(6):
		var ang := TAU * float(fi) / 6.0
		var frond := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.75
		sp.height = 1.5
		sp.radial_segments = 12
		sp.rings = 8
		frond.mesh = sp
		frond.scale = Vector3(2.2, 0.32, 0.65)
		frond.position = top_pos + Vector3(cos(ang) * 1.5, -0.1, sin(ang) * 1.5)
		frond.rotation.y = -ang
		frond.rotation.z = -0.32
		frond.material_override = frond_mat
		tree.add_child(frond)
	for ci in range(3):
		var ang := TAU * float(ci) / 3.0
		var coco := MeshInstance3D.new()
		var cs := SphereMesh.new()
		cs.radius = 0.26
		cs.height = 0.52
		coco.mesh = cs
		coco.position = top_pos + Vector3(cos(ang) * 0.35, -0.32, sin(ang) * 0.35)
		coco.material_override = mat(Color(0.40, 0.25, 0.12), 0.75)
		tree.add_child(coco)
	parent.add_child(tree)

static func _pine_tree(parent: Node3D, pos: Vector3, sc: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * sc
	var trunk := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.22
	tc.bottom_radius = 0.36
	tc.height = 1.8
	trunk.mesh = tc
	trunk.position = Vector3(0, 0.9, 0)
	trunk.material_override = ToyMaterials.wood(Color(0.40, 0.26, 0.15))
	tree.add_child(trunk)

	var pine_mat := ToyMaterials.foliage(Color(0.18, 0.50, 0.38), Color(0.08, 0.28, 0.25))
	var snow_mat := mat(Color(0.93, 0.97, 1.0), 0.78)
	for tier in range(3):
		var r := 1.75 - float(tier) * 0.38
		var h := 2.2 - float(tier) * 0.30
		var y := 2.2 + float(tier) * 1.35
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = r
		cm.height = h
		cone.mesh = cm
		cone.position = Vector3(0, y, 0)
		cone.material_override = pine_mat
		tree.add_child(cone)

		var cap := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.02
		sm.bottom_radius = r * 0.62
		sm.height = h * 0.45
		cap.mesh = sm
		cap.position = Vector3(0, y + h * 0.28, 0)
		cap.material_override = snow_mat
		tree.add_child(cap)
	parent.add_child(tree)

static func _snowman(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var sm := Node3D.new()
	sm.position = pos
	sm.rotation.y = yaw
	var snow_m := ToyMaterials.plush(Color(0.96, 0.98, 1.0))
	for pair in [[0.75, 0.65], [0.54, 1.65], [0.38, 2.42]]:
		var b := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = pair[0]
		sp.height = pair[0] * 1.9
		b.mesh = sp
		b.position = Vector3(0, pair[1], 0)
		b.material_override = snow_m
		sm.add_child(b)
	# Carrot nose + scarf + top hat
	var nose := MeshInstance3D.new()
	var nc := CylinderMesh.new()
	nc.top_radius = 0.01
	nc.bottom_radius = 0.07
	nc.height = 0.34
	nose.mesh = nc
	nose.position = Vector3(0, 2.42, -0.45)
	nose.rotation = Vector3(-PI / 2, 0, 0)
	nose.material_override = mat(Color(0.98, 0.45, 0.10), 0.5)
	sm.add_child(nose)

	var scarf := MeshInstance3D.new()
	var sc_t := TorusMesh.new()
	sc_t.inner_radius = 0.24
	sc_t.outer_radius = 0.34
	scarf.mesh = sc_t
	scarf.position = Vector3(0, 2.08, 0)
	scarf.rotation = Vector3(PI / 2, 0, 0)
	scarf.material_override = mat(Color(0.92, 0.18, 0.20), 0.7)
	sm.add_child(scarf)

	var hat_brim := MeshInstance3D.new()
	var hb := CylinderMesh.new()
	hb.top_radius = 0.42; hb.bottom_radius = 0.42; hb.height = 0.06
	hat_brim.mesh = hb
	hat_brim.position = Vector3(0, 2.74, 0)
	hat_brim.material_override = mat(Color(0.12, 0.13, 0.18), 0.6)
	sm.add_child(hat_brim)

	var hat_top := MeshInstance3D.new()
	var ht := CylinderMesh.new()
	ht.top_radius = 0.28; ht.bottom_radius = 0.28; ht.height = 0.44
	hat_top.mesh = ht
	hat_top.position = Vector3(0, 2.98, 0)
	hat_top.material_override = mat(Color(0.12, 0.13, 0.18), 0.6)
	sm.add_child(hat_top)
	parent.add_child(sm)

static func _flower_bed(parent: Node3D, pos: Vector3, cols: Array) -> void:
	var mound := MeshInstance3D.new()
	var ms := SphereMesh.new()
	ms.radius = 1.6
	ms.height = 1.0
	mound.mesh = ms
	mound.position = pos + Vector3(0, 0.2, 0)
	mound.scale = Vector3(1, 0.35, 1)
	mound.material_override = mat(Color(0.28, 0.58, 0.25), 0.95)
	parent.add_child(mound)
	for i in range(8):
		var ang := TAU * i / 8.0
		var fl := MeshInstance3D.new()
		var fs := SphereMesh.new()
		fs.radius = 0.24
		fs.height = 0.48
		fl.mesh = fs
		fl.position = pos + Vector3(cos(ang) * 1.1, 0.56, sin(ang) * 1.1)
		fl.material_override = mat(cols[i % cols.size()], 0.6)
		parent.add_child(fl)

static func _grass_tufts(parent: Node3D, track, color: Color) -> void:
	var tuft_mat := mat(color, 0.95)
	var d := 6.0
	while d < track.total_length:
		var c: Vector3 = track.point_at(d)
		var lat: Vector3 = track.lateral_at(d)
		for side in [-1.0, 1.0]:
			var tuft := Node3D.new()
			tuft.position = c + lat * side * 10.2
			for k in range(3):
				var blade := MeshInstance3D.new()
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.10
				cone.height = 0.52
				blade.mesh = cone
				blade.position = Vector3(k * 0.22 - 0.22, 0.24, 0.0)
				blade.rotation.z = (k - 1) * 0.25
				blade.material_override = tuft_mat
				tuft.add_child(blade)
			parent.add_child(tuft)
		d += 14.0

static func _chevron_board(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var board := Node3D.new()
	board.position = pos
	board.rotation.y = yaw
	var back := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(6.2, 3.2, 0.20)
	back.mesh = bb
	back.position = Vector3(0, 2.8, 0)
	back.material_override = mat(Color(0.09, 0.14, 0.26), 0.45, 0.35)
	board.add_child(back)

	# Metallic bright frame
	var rim_mat := ToyMaterials.chrome()
	for fy in [-1.55, 1.55]:
		var frame := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(6.3, 0.22, 0.24)
		frame.mesh = fm
		frame.position = Vector3(0, 2.8 + fy, 0)
		frame.material_override = rim_mat
		board.add_child(frame)
	for fx in [-3.05, 3.05]:
		var frame := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.22, 3.2, 0.24)
		frame.mesh = fm
		frame.position = Vector3(fx, 2.8, 0)
		frame.material_override = rim_mat
		board.add_child(frame)

	# Glowing PAW Patrol style bright yellow >>> chevrons
	var chev_mat := mat(Color(1.0, 0.86, 0.14), 0.3, 0.0, Color(1.0, 0.80, 0.10))
	for cx in [-1.65, 0.0, 1.65]:
		for arm in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bar_mesh := BoxMesh.new()
			bar_mesh.size = Vector3(1.15, 0.36, 0.10)
			bar.mesh = bar_mesh
			bar.position = Vector3(cx, 2.8 + arm * 0.40, 0.14)
			bar.rotation.z = -arm * 0.68
			bar.material_override = chev_mat
			board.add_child(bar)

	for px in [-1.8, 1.8]:
		var pole := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.12; pc.bottom_radius = 0.12; pc.height = 1.6
		pole.mesh = pc
		pole.position = Vector3(px, 0.8, 0)
		pole.material_override = mat(Color(0.42, 0.46, 0.54), 0.45, 0.5)
		board.add_child(pole)
	parent.add_child(board)

static func _billboard(parent: Node3D, pos: Vector3, yaw: float, title: String, bg: Color, stripe: Color, accent: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation.y = yaw
	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(9.0, 4.0, 0.25)
	panel.mesh = pm
	panel.position = Vector3(0, 3.2, 0)
	panel.material_override = ToyMaterials.billboard_material(title, bg, stripe, accent)
	b.add_child(panel)

	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 96
	lbl.pixel_size = 0.011
	lbl.modulate = Color(1, 0.95, 0.85)
	lbl.outline_size = 16
	lbl.outline_modulate = Color(0.06, 0.08, 0.14)
	lbl.position = Vector3(0, 3.2, 0.16)
	b.add_child(lbl)

	var lbl_back := lbl.duplicate() as Label3D
	lbl_back.position = Vector3(0, 3.2, -0.16)
	lbl_back.rotation.y = PI
	b.add_child(lbl_back)

	for px in [-3.2, 3.2]:
		var post := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.16; pc.bottom_radius = 0.16; pc.height = 1.8
		post.mesh = pc
		post.position = Vector3(px, 0.9, 0)
		post.material_override = ToyMaterials.chrome()
		b.add_child(post)
	parent.add_child(b)

static func _grandstand(parent: Node3D, pos: Vector3, yaw: float, awning_a: Color, awning_b: Color) -> void:
	var gs := Node3D.new()
	gs.position = pos
	gs.rotation.y = yaw
	var concrete := mat(Color(0.76, 0.78, 0.82), 0.85)
	for step_i in range(4):
		var tier := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(14.0, 0.9, 1.8)
		tier.mesh = bm
		tier.position = Vector3(0, 0.45 + float(step_i) * 0.85, float(step_i) * 1.4)
		tier.material_override = concrete
		gs.add_child(tier)

	# Colorful cheering toy spectators
	var spec_cols := [Color(0.95, 0.3, 0.3), Color(0.25, 0.65, 0.98), Color(1.0, 0.82, 0.2), Color(0.3, 0.82, 0.45), Color(0.85, 0.4, 0.88)]
	for si in range(10):
		var sx := -5.4 + float(si) * 1.2
		var row_i := si % 3 + 1
		var sy := 0.9 + float(row_i) * 0.85
		var sz := float(row_i) * 1.4
		var body := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.34; sp.height = 0.68
		body.mesh = sp
		body.position = Vector3(sx, sy + 0.32, sz)
		body.material_override = mat(spec_cols[si % spec_cols.size()], 0.6)
		gs.add_child(body)
		var hd := MeshInstance3D.new()
		var hsp := SphereMesh.new()
		hsp.radius = 0.24; hsp.height = 0.48
		hd.mesh = hsp
		hd.position = Vector3(sx, sy + 0.78, sz)
		hd.material_override = mat(Color(0.96, 0.86, 0.72), 0.7)
		gs.add_child(hd)

	# Striped awning roof + support poles
	for px in [-6.5, 6.5]:
		var pole := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.16; pc.bottom_radius = 0.16; pc.height = 5.6
		pole.mesh = pc
		pole.position = Vector3(px, 2.8, 4.2)
		pole.material_override = ToyMaterials.chrome()
		gs.add_child(pole)
	for ai in range(7):
		var seg := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(2.1, 0.22, 6.2)
		seg.mesh = sm
		seg.position = Vector3(-6.3 + float(ai) * 2.1, 5.5, 2.0)
		seg.rotation.x = 0.14
		seg.material_override = ToyMaterials.paint(awning_a if ai % 2 == 0 else awning_b)
		gs.add_child(seg)
	parent.add_child(gs)

static func _start_gantry(parent: Node3D, track) -> void:
	var c0: Vector3 = track.point_at(0.0)
	var tan0: Vector3 = track.tangent_at(0.0)
	var yaw := atan2(-tan0.x, -tan0.z)
	var gantry := Node3D.new()
	gantry.position = c0
	gantry.rotation.y = yaw
	parent.add_child(gantry)

	var post_mat := ToyMaterials.paint(Color(0.14, 0.22, 0.48))
	var chrome := ToyMaterials.chrome()
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(1.0, 8.2, 1.0)
		post.mesh = pb
		post.position = Vector3(side * 8.6, 4.1, 0)
		post.material_override = post_mat
		gantry.add_child(post)
		var trim := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(1.16, 1.0, 1.16)
		trim.mesh = tb
		trim.position = Vector3(side * 8.6, 1.2, 0)
		trim.material_override = ToyMaterials.paint(Color(1.0, 0.78, 0.14))
		gantry.add_child(trim)
		var flag := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(1.4, 0.9, 0.08)
		flag.mesh = fb
		flag.position = Vector3(side * 8.6, 9.0, 0)
		flag.material_override = ToyMaterials.paint(Color(0.95, 0.25, 0.22) if side < 0 else Color(0.2, 0.65, 0.98))
		gantry.add_child(flag)

	var beam := MeshInstance3D.new()
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(19.0, 2.1, 1.1)
	beam.mesh = beam_mesh
	beam.position = Vector3(0, 7.6, 0)
	beam.material_override = post_mat
	gantry.add_child(beam)

	var top_bar := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(19.2, 0.25, 1.25)
	top_bar.mesh = tbm
	top_bar.position = Vector3(0, 8.7, 0)
	top_bar.material_override = chrome
	gantry.add_child(top_bar)

	var title := Label3D.new()
	title.text = "CORRIDA DOS BICHINHOS"
	title.font_size = 96
	title.pixel_size = 0.0125
	title.modulate = Color(1, 0.88, 0.22)
	title.outline_size = 18
	title.outline_modulate = Color(0.04, 0.06, 0.12)
	title.position = Vector3(0, 7.65, -0.68)
	gantry.add_child(title)

	# Hanging 3-2-1-VAI Start Light Pod
	var light_bar := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(3.2, 0.72, 0.42)
	light_bar.mesh = lbm
	light_bar.position = Vector3(0, 6.25, -0.1)
	light_bar.material_override = mat(Color(0.18, 0.28, 0.52), 0.35, 0.45)
	gantry.add_child(light_bar)

	var light_mats: Array = []
	for lx in [-0.95, 0.0, 0.95]:
		var bulb := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = 0.28; bs.height = 0.56
		bulb.mesh = bs
		bulb.position = Vector3(lx, 6.25, -0.32)
		var lm := mat(Color(0.18, 0.18, 0.22), 0.2, 0.0)
		bulb.material_override = lm
		gantry.add_child(bulb)
		light_mats.append(lm)
	parent.set_meta("start_lights", light_mats)

static func _bunting_arch(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var arch := Node3D.new()
	arch.position = pos
	arch.rotation.y = yaw
	var cols := [Color(0.96, 0.26, 0.28), Color(1.0, 0.82, 0.16), Color(0.24, 0.68, 0.98), Color(0.32, 0.82, 0.42)]
	for side in [-1.0, 1.0]:
		var pole := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.10; pc.bottom_radius = 0.12; pc.height = 6.2
		pole.mesh = pc
		pole.position = Vector3(side * 9.5, 3.1, 0)
		pole.material_override = ToyMaterials.chrome()
		arch.add_child(pole)
	for i in range(9):
		var t := float(i) / 8.0
		var x := -8.0 + t * 16.0
		var sag := -sin(t * PI) * 0.9
		var flag := MeshInstance3D.new()
		var fm := PrismMesh.new()
		fm.size = Vector3(0.85, 0.95, 0.08)
		flag.mesh = fm
		flag.position = Vector3(x, 5.7 + sag, 0)
		flag.rotation.z = PI
		flag.material_override = ToyMaterials.paint(cols[i % cols.size()])
		arch.add_child(flag)
	parent.add_child(arch)

static func _banners(parent: Node3D, track) -> void:
	var banner_cols := [Color(0.95, 0.36, 0.42), Color(0.24, 0.64, 0.96), Color(1.0, 0.78, 0.18), Color(0.32, 0.78, 0.44)]
	var bd := 42.0
	var bi := 0
	while bd < track.total_length:
		var c: Vector3 = track.point_at(bd)
		var lat: Vector3 = track.lateral_at(bd)
		var tan: Vector3 = track.tangent_at(bd)
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.09; pc.bottom_radius = 0.09; pc.height = 4.6
			pole.mesh = pc
			pole.position = c + lat * side * 10.6 + Vector3(0, 2.3, 0)
			pole.material_override = ToyMaterials.chrome()
			parent.add_child(pole)
			var ban := MeshInstance3D.new()
			var bmesh := BoxMesh.new()
			bmesh.size = Vector3(0.10, 1.7, 2.3)
			ban.mesh = bmesh
			ban.position = c + lat * side * 10.6 + Vector3(0, 3.7, 0)
			ban.rotation.y = atan2(-tan.x, -tan.z)
			ban.material_override = ToyMaterials.paint(banner_cols[bi % banner_cols.size()])
			parent.add_child(ban)
		bd += 85.0
		bi += 1

static func _clouds(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var cloud_mat := mat(Color(1, 1, 1), 0.95)
	cloud_mat.emission_enabled = true
	cloud_mat.emission = Color(0.88, 0.92, 0.98)
	cloud_mat.emission_energy_multiplier = 0.28
	for i in range(11):
		var cl := Node3D.new()
		cl.position = Vector3(rng.randf_range(-195, 195), rng.randf_range(38, 60), rng.randf_range(-145, 145))
		for k in range(4):
			var puff := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = rng.randf_range(4.0, 7.2)
			sp.height = sp.radius * 1.35
			puff.mesh = sp
			puff.position = Vector3(k * 4.5 - 6.5, rng.randf_range(-1.2, 1.4), rng.randf_range(-2, 2))
			puff.material_override = cloud_mat
			cl.add_child(puff)
		parent.add_child(cl)

static func _balloon(parent: Node3D, pos: Vector3, main_col: Color, band_a: Color, band_b: Color, sc := 1.0) -> Node3D:
	var balloon := Node3D.new()
	balloon.position = pos
	balloon.scale = Vector3.ONE * sc
	var env := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 7.0; es.height = 15.0
	env.mesh = es
	env.material_override = ToyMaterials.paint(main_col)
	balloon.add_child(env)

	for pair in [[1.5, 5.4, band_a, 1.6], [-3.0, 6.1, Color(1, 1, 1), 1.4], [5.0, 3.7, band_b, 1.4]]:
		var band := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = pair[1]; bc.bottom_radius = pair[1]; bc.height = pair[3]
		band.mesh = bc
		band.position = Vector3(0, pair[0], 0)
		band.material_override = ToyMaterials.paint(pair[2])
		balloon.add_child(band)

	var basket := MeshInstance3D.new()
	var bk := BoxMesh.new()
	bk.size = Vector3(2.3, 1.9, 2.3)
	basket.mesh = bk
	basket.position = Vector3(0, -8.8, 0)
	basket.material_override = ToyMaterials.wood(Color(0.62, 0.42, 0.22))
	balloon.add_child(basket)
	parent.add_child(balloon)
	return balloon

static func _windmill(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var wm := Node3D.new()
	wm.position = pos
	wm.rotation.y = yaw
	var tower := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 2.4; tc.bottom_radius = 3.8; tc.height = 12.0
	tower.mesh = tc
	tower.position = Vector3(0, 6.0, 0)
	tower.material_override = mat(Color(0.95, 0.90, 0.80), 0.8)
	wm.add_child(tower)

	var cap := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.2; cc.bottom_radius = 2.9; cc.height = 3.2
	cap.mesh = cc
	cap.position = Vector3(0, 13.5, 0)
	cap.material_override = ToyMaterials.roof_tiles(Color(0.84, 0.26, 0.22))
	wm.add_child(cap)

	var hub := Node3D.new()
	hub.position = Vector3(0, 10.6, -2.6)
	wm.add_child(hub)
	var center := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.65; cs.height = 1.3
	center.mesh = cs
	center.material_override = ToyMaterials.paint(Color(0.95, 0.75, 0.2))
	hub.add_child(center)
	var sail_mat := mat(Color(0.98, 0.97, 0.94), 0.7)
	var arm_mat := ToyMaterials.wood(Color(0.45, 0.28, 0.16))
	for i in range(4):
		var blade := Node3D.new()
		blade.rotation.z = float(i) * PI / 2.0
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.28, 6.2, 0.22)
		arm.mesh = am
		arm.position = Vector3(0, 3.1, 0)
		arm.material_override = arm_mat
		blade.add_child(arm)
		var sail := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.4, 4.6, 0.08)
		sail.mesh = sm
		sail.position = Vector3(0.7, 3.8, -0.05)
		sail.material_override = sail_mat
		blade.add_child(sail)
		hub.add_child(blade)
	parent.add_child(wm)
	return hub

static func _temple_landmark(parent: Node3D, pos: Vector3, yaw: float) -> void:
	# Carved sandstone jungle temple echoing PAW Patrol screenshot 3!
	var tp := Node3D.new()
	tp.position = pos
	tp.rotation.y = yaw
	var stone := mat(Color(0.76, 0.64, 0.48), 0.85)
	var stone_dark := mat(Color(0.58, 0.48, 0.35), 0.9)
	for st_i in range(3):
		var step_b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(16.0 - st_i * 2.4, 3.2, 8.0 - st_i * 1.2)
		step_b.mesh = bm
		step_b.position = Vector3(0, 1.6 + float(st_i) * 3.0, 0)
		step_b.material_override = stone
		tp.add_child(step_b)
	for px in [-2.6, 2.6]:
		var pil := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.65; pm.bottom_radius = 0.75; pm.height = 5.4
		pil.mesh = pm
		pil.position = Vector3(px, 2.7, -3.5)
		pil.material_override = stone_dark
		tp.add_child(pil)
	# Guardian animal statue face on upper facade
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 2.0; hs.height = 3.8
	head.mesh = hs
	head.position = Vector3(0, 9.5, -2.5)
	head.material_override = stone
	tp.add_child(head)
	for ex in [-1.2, 1.2]:
		var ear := MeshInstance3D.new()
		var ec := CylinderMesh.new()
		ec.top_radius = 0.0; ec.bottom_radius = 0.7; ec.height = 1.6
		ear.mesh = ec
		ear.position = Vector3(ex, 11.4, -2.4)
		ear.material_override = stone_dark
		tp.add_child(ear)
	parent.add_child(tp)

static func _ice_arch(parent: Node3D, track, dist: float) -> void:
	var c: Vector3 = track.point_at(dist)
	var tan: Vector3 = track.tangent_at(dist)
	var yaw := atan2(-tan.x, -tan.z)
	var arch := Node3D.new()
	arch.position = c
	arch.rotation.y = yaw
	var ice_m := mat(Color(0.45, 0.82, 1.0), 0.14, 0.15, Color(0.18, 0.52, 0.85))
	for side in [-1.0, 1.0]:
		for k in range(4):
			var crystal := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 1.25 - float(k) * 0.18
			cm.height = 6.0 + float(k) * 1.4
			cm.radial_segments = 6
			crystal.mesh = cm
			crystal.position = Vector3(side * (9.2 + float(k) * 0.4), 3.0 + float(k) * 0.6, (float(k) - 1.5) * 0.7)
			crystal.rotation.z = side * (0.28 + float(k) * 0.10)
			crystal.material_override = ice_m
			arch.add_child(crystal)
	var span := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(17.5, 1.5, 1.8)
	span.mesh = sm
	span.position = Vector3(0, 8.2, 0)
	span.material_override = ice_m
	arch.add_child(span)
	parent.add_child(arch)

static func _ground_pos(x: float, z: float, track, biome: int) -> Vector3:
	return Vector3(x, terrain_y(x, z, track, biome), z)

# ---------------------------------------------------------------- tracks

static func build(parent: Node3D, track: RaceTrack) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261208
	_build_terrain(parent, track, 0)
	_grass_tufts(parent, track, Color(0.18, 0.48, 0.16))

	var leaf_cols := [Color(0.28, 0.72, 0.24), Color(0.36, 0.78, 0.28), Color(0.24, 0.64, 0.30), Color(0.46, 0.80, 0.28)]
	for i in range(68):
		var ang := rng.randf_range(0, TAU)
		var rad := rng.randf_range(0, 1)
		var x := cos(ang) * (58.0 + rad * 105.0)
		var z := sin(ang) * (42.0 + rad * 82.0)
		if _near_track(Vector3(x, 0, z), track, 14.0):
			continue
		_tree(parent, _ground_pos(x, z, track, 0), rng.randf_range(0.85, 1.55), leaf_cols[rng.randi_range(0, leaf_cols.size() - 1)])

	# Village square & houses
	var walls := [Color(0.94, 0.72, 0.64), Color(0.68, 0.78, 0.96), Color(0.96, 0.84, 0.56), Color(0.76, 0.88, 0.68)]
	var roofs := [Color(0.82, 0.28, 0.24), Color(0.28, 0.44, 0.76), Color(0.90, 0.52, 0.18)]
	var sq_houses := [Vector3(-78, 0, -78), Vector3(-40, 0, -82), Vector3(-8, 0, -80), Vector3(145, 0, -70), Vector3(155, 0, 62), Vector3(-145, 0, 86), Vector3(120, 0, 96), Vector3(-122, 0, -96)]
	for i in range(sq_houses.size()):
		var hp: Vector3 = sq_houses[i]
		if _near_track(hp, track, 15.0):
			continue
		_house(parent, _ground_pos(hp.x, hp.z, track, 0), walls[i % walls.size()], roofs[i % roofs.size()], rng.randf_range(0, TAU), 0.92 if i < 3 else 1.0)

	# Village fountain (with shimmering animated water shader)
	var fountain := Node3D.new()
	fountain.position = _ground_pos(-55, -72, track, 0)
	var basin := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 3.1; bc.bottom_radius = 3.3; bc.height = 0.85
	basin.mesh = bc; basin.position = Vector3(0, 0.42, 0)
	basin.material_override = mat(Color(0.88, 0.88, 0.92), 0.65)
	fountain.add_child(basin)
	var water := MeshInstance3D.new()
	var wc := CylinderMesh.new()
	wc.top_radius = 2.7; wc.bottom_radius = 2.7; wc.height = 0.16
	water.mesh = wc; water.position = Vector3(0, 0.80, 0)
	water.material_override = ToyMaterials.water()
	fountain.add_child(water)
	var spout := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.4; sc.bottom_radius = 0.55; sc.height = 1.8
	spout.mesh = sc; spout.position = Vector3(0, 1.3, 0)
	spout.material_override = mat(Color(0.88, 0.88, 0.92), 0.65)
	fountain.add_child(spout)
	parent.add_child(fountain)

	var flower_cols := [Color(0.98, 0.36, 0.46), Color(1, 0.82, 0.2), Color(0.58, 0.46, 0.98), Color(0.98, 0.58, 0.78)]
	for fb in [Vector3(-70, 0, -66), Vector3(-38, 0, -66), Vector3(70, 0, -66), Vector3(-95, 0, 70)]:
		_flower_bed(parent, _ground_pos(fb.x, fb.z, track, 0), flower_cols)

	# Spectator grandstands + bunting + sponsor billboards
	_grandstand(parent, _ground_pos(-26, -72, track, 0), PI, Color(0.92, 0.24, 0.24), Color(0.98, 0.98, 0.98))
	_grandstand(parent, _ground_pos(16, -38, track, 0), 0.0, Color(0.20, 0.56, 0.94), Color(1.0, 0.84, 0.20))
	_bunting_arch(parent, track.point_at(24.0), atan2(-track.tangent_at(24.0).x, -track.tangent_at(24.0).z))
	_billboard(parent, _ground_pos(38, -68, track, 0), 0.0, "VILA MOTORS", Color(0.14, 0.34, 0.76), Color(1.0, 0.82, 0.16), Color(0.94, 0.24, 0.22))
	_billboard(parent, _ground_pos(109, 10, track, 0), -PI / 2, "BICHINHOS GP", Color(0.84, 0.22, 0.18), Color(1.0, 0.84, 0.18), Color(0.20, 0.68, 0.96))
	_billboard(parent, _ground_pos(-10, 69, track, 0), PI, "TURBO PATA", Color(0.16, 0.62, 0.34), Color(1.0, 0.84, 0.20), Color(0.96, 0.96, 0.98))

	# Orchard curve (apple trees + chevrons)
	var orchard := [Vector3(78, 0, -68), Vector3(92, 0, -62), Vector3(104, 0, -48), Vector3(110, 0, -32), Vector3(88, 0, -72), Vector3(102, 0, -70)]
	for op in orchard:
		_tree(parent, _ground_pos(op.x, op.z, track, 0), rng.randf_range(0.95, 1.25), Color(0.30, 0.74, 0.26), true)
	for cd in [86.0, 98.0, 108.0, 212.0, 224.0]:
		var c: Vector3 = track.point_at(cd)
		var lat: Vector3 = track.lateral_at(cd)
		var tan: Vector3 = track.tangent_at(cd)
		_chevron_board(parent, c - lat * 10.4, atan2(-tan.x, -tan.z))

	_start_gantry(parent, track)
	_banners(parent, track)
	_clouds(parent, rng)

	var spinners: Array = [_windmill(parent, _ground_pos(-16, -24, track, 0), 0.35)]
	var bobbers: Array = [
		_balloon(parent, Vector3(122, 31, -28), Color(0.52, 0.28, 0.88), Color(1, 0.84, 0.22), Color(0.96, 0.32, 0.32), 1.0),
		_balloon(parent, Vector3(-136, 46, 68), Color(0.96, 0.42, 0.38), Color(0.28, 0.72, 0.98), Color(1, 0.9, 0.3), 0.55),
	]
	parent.set_meta("animated_spinners", spinners)
	parent.set_meta("animated_bobbers", bobbers)

static func build_track2(parent: Node3D, track: Track2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	_build_terrain(parent, track, 1)
	_grass_tufts(parent, track, Color(0.16, 0.44, 0.18))

	var leaf_cols := [Color(0.22, 0.70, 0.26), Color(0.32, 0.76, 0.24), Color(0.18, 0.60, 0.30)]
	for i in range(56):
		var ang := rng.randf_range(0, TAU)
		var rad := rng.randf_range(0, 1)
		var x := cos(ang) * (58.0 + rad * 105.0)
		var z := sin(ang) * (42.0 + rad * 82.0)
		if _near_track(Vector3(x, 0, z), track, 14.0):
			continue
		if i % 3 == 0:
			_palm_tree(parent, _ground_pos(x, z, track, 1), rng.randf_range(0.95, 1.35), rng.randf_range(0, TAU))
		else:
			_tree(parent, _ground_pos(x, z, track, 1), rng.randf_range(0.9, 1.5), leaf_cols[i % leaf_cols.size()])

	var walls := [Color(0.94, 0.74, 0.64), Color(0.72, 0.82, 0.96), Color(0.96, 0.86, 0.58), Color(0.74, 0.88, 0.70)]
	var roofs := [Color(0.84, 0.30, 0.24), Color(0.28, 0.46, 0.76), Color(0.90, 0.54, 0.20)]
	for i in range(4):
		var hp: Vector3 = [Vector3(-70, 0, 72), Vector3(-48, 0, 4), Vector3(-8, 0, 10), Vector3(28, 0, 6)][i]
		if not _near_track(hp, track, 15.0):
			_house(parent, _ground_pos(hp.x, hp.z, track, 1), walls[i % walls.size()], roofs[i % roofs.size()], rng.randf_range(0, TAU), 0.9)

	# Jungle temple landmark (echoing screenshot 3!) + west houses
	_temple_landmark(parent, _ground_pos(122, 22, track, 1), -PI / 2)
	for i in range(2):
		var wh: Vector3 = [Vector3(-114, 0, -18), Vector3(-118, 0, 28)][i]
		if not _near_track(wh, track, 15.0):
			_house(parent, _ground_pos(wh.x, wh.z, track, 1), walls[(i + 1) % walls.size()], roofs[(i + 2) % roofs.size()], rng.randf_range(0, TAU), 0.92)

	# Sparkling animated lake in the north S-dip
	var pond := Node3D.new()
	pond.position = Vector3(25, -0.35, -10)
	var pond_disc := MeshInstance3D.new()
	var pdc := CylinderMesh.new()
	pdc.top_radius = 6.2; pdc.bottom_radius = 6.2; pdc.height = 0.25
	pond_disc.mesh = pdc
	pond_disc.material_override = ToyMaterials.water()
	pond.add_child(pond_disc)
	parent.add_child(pond)
	for pf in [Vector3(8, 0, 2), Vector3(42, 0, -2), Vector3(110, 0, -8), Vector3(106, 0, 18)]:
		_palm_tree(parent, _ground_pos(pf.x, pf.z, track, 1), rng.randf_range(1.0, 1.25), rng.randf_range(0, TAU))

	var flower_cols := [Color(0.98, 0.36, 0.46), Color(1, 0.82, 0.2), Color(0.58, 0.46, 0.98), Color(0.98, 0.58, 0.78)]
	for fb in [Vector3(-62, 0, 20), Vector3(-32, 0, 20), Vector3(15, 0, 20), Vector3(105, 0, 5), Vector3(102, 0, 32)]:
		if not _near_track(fb, track, 11.5):
			_flower_bed(parent, _ground_pos(fb.x, fb.z, track, 1), flower_cols)

	_grandstand(parent, _ground_pos(-36, 74, track, 1), 0.0, Color(0.18, 0.68, 0.34), Color(1.0, 0.84, 0.20))
	_billboard(parent, _ground_pos(12, 74, track, 1), PI, "JARDIM TURBO", Color(0.14, 0.56, 0.32), Color(1.0, 0.82, 0.16), Color(0.98, 0.98, 0.98))
	_billboard(parent, _ground_pos(104, -22, track, 1), -PI * 0.7, "ESTRELA CLUB", Color(0.16, 0.36, 0.78), Color(1.0, 0.78, 0.18), Color(0.95, 0.32, 0.28))
	for cd in [120.0, 134.0, 234.0, 246.0, 256.0]:
		var c: Vector3 = track.point_at(cd)
		var lat: Vector3 = track.lateral_at(cd)
		var tan: Vector3 = track.tangent_at(cd)
		_chevron_board(parent, c - lat * 10.4, atan2(-tan.x, -tan.z))

	_start_gantry(parent, track)
	_banners(parent, track)
	_clouds(parent, rng)

	var bobbers: Array = [
		_balloon(parent, Vector3(128, 32, 20), Color(0.54, 0.30, 0.88), Color(1, 0.84, 0.22), Color(0.96, 0.32, 0.32), 1.0),
		_balloon(parent, Vector3(-145, 48, -20), Color(0.24, 0.74, 0.44), Color(1, 0.88, 0.28), Color(0.98, 0.98, 0.98), 0.55),
	]
	parent.set_meta("animated_bobbers", bobbers)

static func build_track3(parent: Node3D, track: Track3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210
	_build_terrain(parent, track, 2)

	# Snow-laden alpine pine forests
	for i in range(62):
		var ang := rng.randf_range(0, TAU)
		var rad := rng.randf_range(0, 1)
		var x := cos(ang) * (58.0 + rad * 108.0)
		var z := sin(ang) * (42.0 + rad * 84.0)
		if _near_track(Vector3(x, 0, z), track, 14.0):
			continue
		_pine_tree(parent, _ground_pos(x, z, track, 2), rng.randf_range(0.95, 1.65))

	# Cozy snow chalets with warm glowing windows
	var chalet_walls := [Color(0.58, 0.36, 0.22), Color(0.76, 0.56, 0.38), Color(0.42, 0.56, 0.74)]
	var chalets := [Vector3(-42, 0, -78), Vector3(24, 0, -82), Vector3(122, 0, -28), Vector3(-124, 0, 22), Vector3(18, 0, 78)]
	for i in range(chalets.size()):
		var hp: Vector3 = chalets[i]
		if not _near_track(hp, track, 15.0):
			_house(parent, _ground_pos(hp.x, hp.z, track, 2), chalet_walls[i % chalet_walls.size()], Color(0.9, 0.95, 1.0), rng.randf_range(0, TAU), 0.95, true)

	# Cheerful snowmen along the trackside
	for sm_pos in [Vector3(-34, 0, -42), Vector3(44, 0, -40), Vector3(-12, 0, 16), Vector3(-84, 0, -10)]:
		if not _near_track(sm_pos, track, 11.0):
			_snowman(parent, _ground_pos(sm_pos.x, sm_pos.z, track, 2), rng.randf_range(-0.6, 0.6))

	_grandstand(parent, _ground_pos(-12, -76, track, 2), PI, Color(0.18, 0.52, 0.92), Color(0.96, 0.98, 1.0))
	_bunting_arch(parent, track.point_at(24.0), atan2(-track.tangent_at(24.0).x, -track.tangent_at(24.0).z))
	_billboard(parent, _ground_pos(40, -72, track, 2), 0.0, "NEVE EXPRESS", Color(0.08, 0.28, 0.64), Color(0.32, 0.84, 1.0), Color(1.0, 0.86, 0.18))
	_billboard(parent, _ground_pos(-64, 72, track, 2), PI, "BICHINHOS GP", Color(0.14, 0.42, 0.82), Color(1.0, 0.84, 0.20), Color(0.98, 0.98, 0.98))

	# Sparkling Ice Crystal Archway + glowing yellow chevrons
	_ice_arch(parent, track, 215.0)
	for cd in [96.0, 108.0, 120.0, 285.0, 298.0, 410.0, 424.0]:
		var c: Vector3 = track.point_at(cd)
		var lat: Vector3 = track.lateral_at(cd)
		var tan: Vector3 = track.tangent_at(cd)
		_chevron_board(parent, c - lat * 10.4, atan2(-tan.x, -tan.z))

	_start_gantry(parent, track)
	_banners(parent, track)
	_clouds(parent, rng)

	var bobbers: Array = [
		_balloon(parent, Vector3(118, 34, 18), Color(0.18, 0.56, 0.96), Color(1, 0.86, 0.22), Color(0.98, 0.98, 1.0), 1.0),
		_balloon(parent, Vector3(-135, 48, -32), Color(0.96, 0.34, 0.36), Color(1, 0.98, 0.98), Color(0.28, 0.76, 0.98), 0.58),
	]
	parent.set_meta("animated_bobbers", bobbers)
