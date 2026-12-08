class_name TrackGeometry
extends RefCounted

## Continuous curved track mesh builders shared by Track 1, 2, and 3.
## Uses signed lateral offsets (s_min < s_max) matching RaceTrack's
## upward-facing clockwise winding so both sides render seamlessly.

static func build_ribbon(parent: Node3D, track, s_min: float, s_max: float, y_min: float, y_max: float, material: Material, uv_len_scale := 8.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = track.samples.size()
	for i in range(n):
		var d: float = track.cumulative[i]
		var c: Vector3 = track.samples[i]
		var lat: Vector3 = track.lateral_at(d)
		var v0: Vector3 = c + lat * s_min + Vector3(0, y_min, 0)
		var v1: Vector3 = c + lat * s_max + Vector3(0, y_max, 0)
		var v_coord := d / uv_len_scale
		st.set_uv(Vector2(0.0, v_coord))
		st.add_vertex(v0)
		st.set_uv(Vector2(1.0, v_coord))
		st.add_vertex(v1)
	for i in range(n):
		var i2 := (i + 1) % n
		var a := i * 2
		var b := i * 2 + 1
		var c2 := i2 * 2
		var d2 := i2 * 2 + 1
		st.add_index(a); st.add_index(b); st.add_index(c2)
		st.add_index(b); st.add_index(d2); st.add_index(c2)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	parent.add_child(mi)
	return mi

static func build_road_surface(parent: Node3D, track, material: Material) -> MeshInstance3D:
	var hw: float = track.WIDTH * 0.5
	return build_ribbon(parent, track, -hw, hw, 0.03, 0.03, material, 8.0)

static func build_kerbs(parent: Node3D, track, col_a: Color, col_b: Color) -> void:
	var hw: float = track.WIDTH * 0.5
	var kerb_mat := ToyMaterials.kerb_striped(col_a, col_b)
	# Left side (-lat): outer (-hw - 1.15) to inner (-hw)
	build_ribbon(parent, track, -hw - 1.15, -hw, 0.04, 0.11, kerb_mat, 7.0)
	# Right side (+lat): inner (hw) to outer (hw + 1.15)
	build_ribbon(parent, track, hw, hw + 1.15, 0.11, 0.04, kerb_mat, 7.0)

static func build_shoulders(parent: Node3D, track, color: Color) -> void:
	var hw: float = track.WIDTH * 0.5
	var sh_mat := ToyMaterials.shoulder(color)
	build_ribbon(parent, track, -hw - 3.6, -hw - 1.05, -0.09, 0.045, sh_mat, 6.0)
	build_ribbon(parent, track, hw + 1.05, hw + 3.6, 0.045, -0.09, sh_mat, 6.0)

static func build_start_line(parent: Node3D, track) -> void:
	var c0: Vector3 = track.point_at(0.0)
	var lat0: Vector3 = track.lateral_at(0.0)
	var tan0: Vector3 = track.tangent_at(0.0)
	var yaw := atan2(-tan0.x, -tan0.z)
	var width: float = track.WIDTH
	var cols := 10
	var rows := 2
	var sq_w := width / float(cols)
	var sq_l := 1.45
	var black_m := KartFactory.mat(Color(0.07, 0.08, 0.10), 0.75, 0.05)
	var white_m := KartFactory.mat(Color(0.97, 0.97, 0.98), 0.65, 0.05)
	var sq_mesh := BoxMesh.new()
	sq_mesh.size = Vector3(sq_w, 0.03, sq_l)
	for r in range(rows):
		for c in range(cols):
			var s := MeshInstance3D.new()
			s.mesh = sq_mesh
			s.material_override = black_m if (r + c) % 2 == 0 else white_m
			s.position = c0 + lat0 * (-width * 0.5 + sq_w * (float(c) + 0.5)) + tan0 * ((float(r) - 0.5) * sq_l) + Vector3(0, 0.045, 0)
			s.rotation.y = yaw
			parent.add_child(s)

static func build_guardrails(parent: Node3D, track, style: String, dist_ranges: Array) -> void:
	# dist_ranges: Array of [d_start, d_end, side] where side is -1.0 or +1.0
	var is_wood := (style == "wood")
	var rail_mat: Material = ToyMaterials.wood(Color(0.58, 0.39, 0.22)) if is_wood else KartFactory.mat(Color(0.74, 0.79, 0.86), 0.35, 0.55)
	var post_mat: Material = ToyMaterials.wood(Color(0.45, 0.28, 0.15)) if is_wood else KartFactory.mat(Color(0.24, 0.29, 0.38), 0.45, 0.5)
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.18, 0.92, 0.18) if is_wood else Vector3(0.14, 0.80, 0.14)
	var offset: float = track.WIDTH * 0.5 + 1.45
	var rail_ys := [0.42, 0.78] if is_wood else [0.36, 0.64]

	for rng_item in dist_ranges:
		var d0: float = rng_item[0]
		var d1: float = rng_item[1]
		var side: float = rng_item[2]
		var step := 2.6
		var d := d0
		var post_i := 0
		while d < d1:
			var d_next := minf(d + step, d1)
			var p_a: Vector3 = track.point_at(d) + track.lateral_at(d) * side * offset
			var p_b: Vector3 = track.point_at(d_next) + track.lateral_at(d_next) * side * offset
			var dir := p_b - p_a
			var seg_len := dir.length()
			if seg_len > 0.05:
				var yaw := atan2(-dir.x, -dir.z)
				var mid := (p_a + p_b) * 0.5
				for ry in rail_ys:
					var rail := MeshInstance3D.new()
					var rm := BoxMesh.new()
					rm.size = Vector3(0.10 if is_wood else 0.08, 0.14 if is_wood else 0.16, seg_len + 0.08)
					rail.mesh = rm
					rail.position = mid + Vector3(0, ry, 0)
					rail.rotation.y = yaw
					rail.material_override = rail_mat
					parent.add_child(rail)
			if post_i % 2 == 0:
				var post := MeshInstance3D.new()
				post.mesh = post_mesh
				post.position = p_a + Vector3(0, 0.42, 0)
				post.rotation.y = atan2(-track.tangent_at(d).x, -track.tangent_at(d).z)
				post.material_override = post_mat
				parent.add_child(post)
			d = d_next
			post_i += 1
