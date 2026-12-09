class_name TrackGeometry
extends RefCounted

## Continuous curved 3D track mesh, Bezier sampling, curvature, and guardrail builders.
## Uses signed lateral offsets (s_min < s_max) matching upward-facing
## clockwise winding so both sides render seamlessly over 3D hills and valleys.

static func _tan_at_ctrl(ctrl: Array[Vector3], i: int) -> Vector3:
	var a: Vector3 = ctrl[(i - 1 + ctrl.size()) % ctrl.size()]
	var b: Vector3 = ctrl[(i + 1) % ctrl.size()]
	var t := b - a
	t.y = 0.0
	if t.length() < 0.001:
		return Vector3.FORWARD
	return t.normalized()

static func _bezier(p0: Vector3, c1: Vector3, c2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return p0 * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + p3 * (t * t * t)

static func sample_closed_bezier(ctrl: Array[Vector3], samples_per_seg: int, handle_scale := 0.36) -> Dictionary:
	var mags: Array[float] = []
	var tans: Array[Vector3] = []
	for i in range(ctrl.size()):
		tans.append(_tan_at_ctrl(ctrl, i))
		var p_prev: Vector3 = ctrl[(i - 1 + ctrl.size()) % ctrl.size()]
		var p_next: Vector3 = ctrl[(i + 1) % ctrl.size()]
		var d_prev := Vector2(ctrl[i].x - p_prev.x, ctrl[i].z - p_prev.z).length()
		var d_next := Vector2(ctrl[i].x - p_next.x, ctrl[i].z - p_next.z).length()
		mags.append(handle_scale * minf(d_prev, d_next))

	var pts: Array[Vector3] = []
	for i in range(ctrl.size()):
		var next_i := (i + 1) % ctrl.size()
		var p0: Vector3 = ctrl[i]
		var p3: Vector3 = ctrl[next_i]
		var c1: Vector3 = p0 + tans[i] * mags[i]
		var c2: Vector3 = p3 - tans[next_i] * mags[next_i]
		for k in range(samples_per_seg):
			pts.append(_bezier(p0, c1, c2, p3, float(k) / float(samples_per_seg)))

	var samples := PackedVector3Array(pts)
	var cumulative := PackedFloat32Array()
	cumulative.resize(samples.size())
	var acc := 0.0
	for i in range(samples.size()):
		if i > 0:
			acc += samples[i].distance_to(samples[i - 1])
		cumulative[i] = acc
	var total_length := acc + samples[0].distance_to(samples[samples.size() - 1])
	return {
		"samples": samples,
		"cumulative": cumulative,
		"total_length": total_length,
		"mags": mags,
		"tans": tans,
	}

static func point_at_samples(samples: PackedVector3Array, cumulative: PackedFloat32Array, total_length: float, d: float) -> Vector3:
	var dd := fposmod(d, total_length)
	var lo := 0
	var hi := samples.size() - 1
	while lo < hi:
		var mid := (lo + hi + 1) / 2
		if cumulative[mid] <= dd:
			lo = mid
		else:
			hi = mid - 1
	var i0 := lo
	var i1 := (lo + 1) % samples.size()
	var seg_len := cumulative[i1] - cumulative[i0] if i1 > i0 else total_length - cumulative[i0]
	var t := 0.0
	if seg_len > 0.001:
		t = clampf((dd - cumulative[i0]) / seg_len, 0.0, 1.0)
	return samples[i0].lerp(samples[i1], t)

static func signed_curvature_at(track, d: float) -> float:
	var tan_prev: Vector3 = track.tangent_at(d - 4.0)
	var tan_next: Vector3 = track.tangent_at(d + 4.0)
	var t0 := Vector2(tan_prev.x, tan_prev.z).normalized()
	var t1 := Vector2(tan_next.x, tan_next.z).normalized()
	# Positive = RIGHT turn (outside is +lat / left side), Negative = LEFT turn (outside is -lat / right side)
	return t0.x * t1.y - t0.y * t1.x

static func check_track_safety(samples: PackedVector3Array, cumulative: PackedFloat32Array, total_length: float, width: float) -> Dictionary:
	var mind := 1e9
	var n := samples.size()
	for i in range(n):
		var si := samples[i]
		for j in range(i + 1, n):
			var arc := absf(cumulative[j] - cumulative[i])
			arc = minf(arc, total_length - arc)
			if arc < 55.0:
				continue
			var sj := samples[j]
			var dist := Vector2(si.x - sj.x, si.z - sj.z).length()
			if dist < mind:
				mind = dist
	return {
		"min_far_distance": mind,
		"width": width,
		"ok": mind > width * 2.2,
		"length": total_length,
	}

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
	build_ribbon(parent, track, -hw - 1.15, -hw, 0.04, 0.11, kerb_mat, 7.0)
	build_ribbon(parent, track, hw, hw + 1.15, 0.11, 0.04, kerb_mat, 7.0)

static func build_shoulders(parent: Node3D, track, color: Color) -> void:
	var hw: float = track.WIDTH * 0.5
	var sh_mat := ToyMaterials.shoulder(color)
	build_ribbon(parent, track, -hw - 4.2, -hw - 1.05, -0.46, 0.045, sh_mat, 6.0)
	build_ribbon(parent, track, hw + 1.05, hw + 4.2, 0.045, -0.46, sh_mat, 6.0)

static func build_start_line(parent: Node3D, track) -> void:
	var c0: Vector3 = track.point_at(0.0)
	var lat0: Vector3 = track.lateral_at(0.0)
	var tan0: Vector3 = track.tangent_at(0.0)
	var yaw := atan2(-tan0.x, -tan0.z)
	var pitch := asin(clampf(tan0.y, -0.45, 0.45))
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
			s.rotation = Vector3(pitch, yaw, 0.0)
			parent.add_child(s)

static func build_guardrails(parent: Node3D, track, style: String, dist_ranges: Array) -> void:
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
				var dn := dir / seg_len
				var yaw := atan2(-dn.x, -dn.z)
				var pitch := asin(clampf(dn.y, -0.8, 0.8))
				var mid := (p_a + p_b) * 0.5
				for ry in rail_ys:
					var rail := MeshInstance3D.new()
					var rm := BoxMesh.new()
					rm.size = Vector3(0.10 if is_wood else 0.08, 0.14 if is_wood else 0.16, seg_len + 0.08)
					rail.mesh = rm
					rail.position = mid + Vector3(0, ry, 0)
					rail.rotation = Vector3(pitch, yaw, 0.0)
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

static func build_auto_curve_guardrails(parent: Node3D, track, style: String) -> void:
	var ranges: Array = []
	var d := 24.0
	var in_run := false
	var run_start := 0.0
	var run_side := 0.0
	while d < track.total_length - 24.0:
		var curv := signed_curvature_at(track, d)
		var is_curve := absf(curv) > 0.12
		var side := 1.0 if curv > 0.0 else -1.0
		if is_curve and in_run and side == run_side:
			pass
		else:
			if in_run:
				ranges.append([run_start, d, run_side])
				in_run = false
			if is_curve:
				in_run = true
				run_start = d
				run_side = side
		d += 3.0
	if in_run:
		ranges.append([run_start, track.total_length - 24.0, run_side])
	build_guardrails(parent, track, style, ranges)
