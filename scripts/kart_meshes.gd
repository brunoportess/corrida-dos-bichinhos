class_name KartMeshes
extends RefCounted

## Smooth procedural 3D mesh builders for Mario Kart 8-style karts:
##   - superellipsoid(): rounded molded blocks (sidepods, engine, buggy shell)
##   - loft_profile(): sleek multi-section fairings (nose, cowls, monocoque)
##   - arched_fender(): curved wheel arches for the Biddybuggy
##   - disc(): exact 0..1 radial-UV circular disc for emblems & tire sidewalls

static func _spow(v: float, p: float) -> float:
	if absf(v) < 1e-6:
		return 0.0
	return signf(v) * pow(absf(v), p)

static func superellipsoid(rx: float, ry: float, rz: float, e1 := 0.35, e2 := 0.35, segs := 24, rings := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := segs + 1
	for i in range(rings + 1):
		var u_t := float(i) / float(rings)
		var u := -PI * 0.5 + PI * u_t
		var cu := cos(u)
		var su := sin(u)
		for j in range(segs + 1):
			var v_t := float(j) / float(segs)
			var v := TAU * v_t
			var cv := cos(v)
			var sv := sin(v)
			var x := rx * _spow(cu, e1) * _spow(cv, e2)
			var y := ry * _spow(su, e1)
			var z := rz * _spow(cu, e1) * _spow(sv, e2)
			st.set_uv(Vector2(v_t, u_t))
			st.add_vertex(Vector3(x, y, z))
	for i in range(rings):
		for j in range(segs):
			var v00 := i * stride + j
			var v01 := v00 + 1
			var v10 := v00 + stride
			var v11 := v10 + 1
			st.add_index(v00); st.add_index(v01); st.add_index(v11)
			st.add_index(v00); st.add_index(v11); st.add_index(v10)
	st.generate_normals()
	return st.commit()

static func _ring_points(sec: Dictionary) -> Array[Vector3]:
	# 12-point rounded-trapezoid cross-section ordered CW in XY when viewed from +Z:
	# top (-x -> +x), right (+y -> -y), bottom (+x -> -x), left (-y -> +y).
	var z: float = float(sec["z"])
	var yb: float = float(sec["y_bot"])
	var yt: float = float(sec["y_top"])
	var wb: float = float(sec["w_bot"]) * 0.5
	var wt: float = float(sec["w_top"]) * 0.5
	var b: float = minf(float(sec.get("bevel", 0.08)), (yt - yb) * 0.42)
	var pts: Array[Vector3] = [
		Vector3(-wt + b, yt, z),
		Vector3(0.0, yt, z),
		Vector3(wt - b, yt, z),
		Vector3(wt, yt - b, z),
		Vector3((wt + wb) * 0.5, (yt + yb) * 0.5, z),
		Vector3(wb, yb + b, z),
		Vector3(wb - b, yb, z),
		Vector3(0.0, yb, z),
		Vector3(-wb + b, yb, z),
		Vector3(-wb, yb + b, z),
		Vector3(-(wt + wb) * 0.5, (yt + yb) * 0.5, z),
		Vector3(-wt, yt - b, z),
	]
	return pts

static func loft_profile(sections: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for s in sections:
		rings.append(_ring_points(s))
	var rc := 12
	var stride := rc + 1
	for ri in range(rings.size()):
		var ring: Array[Vector3] = rings[ri]
		var v_coord := float(ri) / maxf(float(rings.size() - 1), 1.0)
		for j in range(rc + 1):
			var p: Vector3 = ring[j % rc]
			st.set_uv(Vector2(float(j) / float(rc), v_coord))
			st.add_vertex(p)
	for ri in range(rings.size() - 1):
		for j in range(rc):
			var v00 := ri * stride + j
			var v01 := v00 + 1
			var v10 := v00 + stride
			var v11 := v10 + 1
			st.add_index(v00); st.add_index(v01); st.add_index(v11)
			st.add_index(v00); st.add_index(v11); st.add_index(v10)

	# Front cap (at sections[0], facing -Z)
	var base_idx := rings.size() * stride
	var f_ring: Array[Vector3] = rings[0]
	var f_center := Vector3.ZERO
	for p in f_ring:
		f_center += p
	f_center /= float(rc)
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(f_center)
	for j in range(rc + 1):
		st.set_uv(Vector2(float(j) / float(rc), 0.0))
		st.add_vertex(f_ring[j % rc])
	for j in range(rc):
		st.add_index(base_idx)
		st.add_index(base_idx + 1 + j + 1)
		st.add_index(base_idx + 1 + j)

	# Rear cap (at sections[-1], facing +Z)
	var rear_base := base_idx + 1 + rc + 1
	var r_ring: Array[Vector3] = rings[rings.size() - 1]
	var r_center := Vector3.ZERO
	for p in r_ring:
		r_center += p
	r_center /= float(rc)
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(r_center)
	for j in range(rc + 1):
		st.set_uv(Vector2(float(j) / float(rc), 1.0))
		st.add_vertex(r_ring[j % rc])
	for j in range(rc):
		st.add_index(rear_base)
		st.add_index(rear_base + 1 + j)
		st.add_index(rear_base + 1 + j + 1)

	st.generate_normals()
	return st.commit()

static func arched_fender(radius: float, width: float, thickness: float, arc_deg := 135.0, steps := 14) -> ArrayMesh:
	# Smooth curved wheel arch around X-axis over the top (+Y) of a wheel
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var r_in := radius
	var r_out := radius + thickness
	var half_arc := deg_to_rad(arc_deg) * 0.5
	# Profile points ordered CW around cross-section when viewed along arc direction:
	# top-left (-hw, r_out) -> top-right (+hw, r_out) -> bot-right (+hw, r_in) -> bot-left (-hw, r_in)
	var stride := 5
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		# Sweep from front (-Z) over top (+Y) to back (+Z)
		var ang := -half_arc + (half_arc * 2.0) * t
		var y_dir := cos(ang)
		var z_dir := sin(ang)
		var pts := [
			Vector3(-hw, y_dir * r_out, z_dir * r_out),
			Vector3(hw, y_dir * r_out, z_dir * r_out),
			Vector3(hw, y_dir * r_in, z_dir * r_in),
			Vector3(-hw, y_dir * r_in, z_dir * r_in),
		]
		for j in range(5):
			st.set_uv(Vector2(float(j) / 4.0, t))
			st.add_vertex(pts[j % 4])
	for i in range(steps):
		for j in range(4):
			var v00 := i * stride + j
			var v01 := v00 + 1
			var v10 := v00 + stride
			var v11 := v10 + 1
			st.add_index(v00); st.add_index(v01); st.add_index(v11)
			st.add_index(v00); st.add_index(v11); st.add_index(v10)

	# Start & end caps
	var cap_idx := (steps + 1) * stride
	for end_i in [0, steps]:
		var t := float(end_i) / float(steps)
		var ang := -half_arc + (half_arc * 2.0) * t
		var y_dir := cos(ang)
		var z_dir := sin(ang)
		var p0 := Vector3(-hw, y_dir * r_out, z_dir * r_out)
		var p1 := Vector3(hw, y_dir * r_out, z_dir * r_out)
		var p2 := Vector3(hw, y_dir * r_in, z_dir * r_in)
		var p3 := Vector3(-hw, y_dir * r_in, z_dir * r_in)
		st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
		st.set_uv(Vector2(1, 0)); st.add_vertex(p1)
		st.set_uv(Vector2(1, 1)); st.add_vertex(p2)
		st.set_uv(Vector2(0, 1)); st.add_vertex(p3)
		if end_i == 0:
			st.add_index(cap_idx); st.add_index(cap_idx + 2); st.add_index(cap_idx + 1)
			st.add_index(cap_idx); st.add_index(cap_idx + 3); st.add_index(cap_idx + 2)
		else:
			st.add_index(cap_idx); st.add_index(cap_idx + 1); st.add_index(cap_idx + 2)
			st.add_index(cap_idx); st.add_index(cap_idx + 2); st.add_index(cap_idx + 3)
		cap_idx += 4

	st.generate_normals()
	return st.commit()

static func disc(radius: float, segs := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(Vector3.ZERO)
	for i in range(segs + 1):
		var a := TAU * float(i) / float(segs)
		var ca := cos(a)
		var sa := sin(a)
		st.set_uv(Vector2(0.5 + 0.5 * ca, 0.5 - 0.5 * sa))
		st.add_vertex(Vector3(ca * radius, sa * radius, 0.0))
	for i in range(segs):
		st.add_index(0)
		st.add_index(1 + i + 1)
		st.add_index(1 + i)
	st.generate_normals()
	return st.commit()

static func ring(inner_r: float, outer_r: float, segs := 28) -> ArrayMesh:
	# Flat annulus in XY facing +Z with radial 0..1 UVs matching tyre_sidewall()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs + 1):
		var a := TAU * float(i) / float(segs)
		var ca := cos(a)
		var sa := sin(a)
		var ri_frac := 0.5 * (inner_r / maxf(outer_r, 0.001))
		st.set_uv(Vector2(0.5 + ri_frac * ca, 0.5 - ri_frac * sa))
		st.add_vertex(Vector3(ca * inner_r, sa * inner_r, 0.0))
		st.set_uv(Vector2(0.5 + 0.5 * ca, 0.5 - 0.5 * sa))
		st.add_vertex(Vector3(ca * outer_r, sa * outer_r, 0.0))
	for i in range(segs):
		var i0 := i * 2
		var o0 := i0 + 1
		var i1 := i0 + 2
		var o1 := i0 + 3
		st.add_index(i0); st.add_index(i1); st.add_index(o1)
		st.add_index(i0); st.add_index(o1); st.add_index(o0)
	st.generate_normals()
	return st.commit()

static func banana_petal() -> ArrayMesh:
	# Smooth arched Mario Kart-style banana peel petal along +Z,
	# starting at upper crown (0, 0.95, 0.10), arching down to road (0, 0.06, 0.68),
	# and curling up at the tip (0, 0.26, 0.90).
	var spine: Array[Vector3] = [
		Vector3(0.0, 0.95, 0.10),
		Vector3(0.0, 0.84, 0.23),
		Vector3(0.0, 0.68, 0.34),
		Vector3(0.0, 0.50, 0.42),
		Vector3(0.0, 0.28, 0.53),
		Vector3(0.0, 0.11, 0.62),
		Vector3(0.0, 0.06, 0.68),
		Vector3(0.0, 0.13, 0.80),
		Vector3(0.0, 0.26, 0.90),
	]
	var widths: Array[float] = [0.22, 0.28, 0.32, 0.34, 0.33, 0.30, 0.28, 0.17, 0.07]
	var thicks: Array[float] = [0.06, 0.06, 0.058, 0.055, 0.052, 0.05, 0.048, 0.04, 0.025]

	var rings: Array = []
	var side := Vector3(1.0, 0.0, 0.0)
	for i in range(spine.size()):
		var p_prev: Vector3 = spine[maxi(0, i - 1)]
		var p_next: Vector3 = spine[mini(spine.size() - 1, i + 1)]
		var fwd := (p_next - p_prev).normalized()
		var up_n := fwd.cross(side).normalized()
		var hw := widths[i] * 0.5
		var ht := thicks[i] * 0.5
		var c := spine[i]
		# 8-point beveled cross-section ordered CW viewed from +fwd
		var ring_pts: Array[Vector3] = [
			c - side * (hw * 0.72) + up_n * ht,
			c + up_n * (ht * 1.15),
			c + side * (hw * 0.72) + up_n * ht,
			c + side * hw,
			c + side * (hw * 0.72) - up_n * ht,
			c - up_n * (ht * 0.9),
			c - side * (hw * 0.72) - up_n * ht,
			c - side * hw,
		]
		rings.append(ring_pts)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rc := 8
	var stride := rc + 1
	for ri in range(rings.size()):
		var r_pts: Array[Vector3] = rings[ri]
		var v_coord := float(ri) / float(rings.size() - 1)
		for j in range(rc + 1):
			st.set_uv(Vector2(float(j) / float(rc), v_coord))
			st.add_vertex(r_pts[j % rc])
	for ri in range(rings.size() - 1):
		for j in range(rc):
			var v00 := ri * stride + j
			var v01 := v00 + 1
			var v10 := v00 + stride
			var v11 := v10 + 1
			st.add_index(v00); st.add_index(v01); st.add_index(v11)
			st.add_index(v00); st.add_index(v11); st.add_index(v10)

	# Crown cap (facing -fwd) and tip cap (facing +fwd)
	var base_idx := rings.size() * stride
	var c_ring: Array[Vector3] = rings[0]
	var c0 := spine[0]
	st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(c0)
	for j in range(rc + 1):
		st.set_uv(Vector2(float(j) / float(rc), 0.0)); st.add_vertex(c_ring[j % rc])
	for j in range(rc):
		st.add_index(base_idx); st.add_index(base_idx + 1 + j + 1); st.add_index(base_idx + 1 + j)

	var tip_base := base_idx + 1 + rc + 1
	var t_ring: Array[Vector3] = rings[rings.size() - 1]
	var c1 := spine[spine.size() - 1]
	st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(c1)
	for j in range(rc + 1):
		st.set_uv(Vector2(float(j) / float(rc), 1.0)); st.add_vertex(t_ring[j % rc])
	for j in range(rc):
		st.add_index(tip_base); st.add_index(tip_base + 1 + j); st.add_index(tip_base + 1 + j + 1)

	st.generate_normals()
	return st.commit()
