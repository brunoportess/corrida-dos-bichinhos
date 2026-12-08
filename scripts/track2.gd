class_name Track2
extends RefCounted

## SECOND TRACK — "Pista do Jardim".
## Uses Road Generator for the asphalt ribbon + continuous curved kerbs,
## shoulders, painted edge/center lines, and wooden ranch fences.

const WIDTH := 14.0
const CTRL: Array[Vector3] = [
	Vector3(-70, 0, 30), Vector3(-25, 0, 58), Vector3(30, 0, 58),
	Vector3(75, 0, 35), Vector3(88, 0, -5), Vector3(60, 0, -48),
	Vector3(15, 0, -38), Vector3(-25, 0, -58), Vector3(-68, 0, -38),
	Vector3(-88, 0, 0),
]
const SAMPLES_PER_SEG := 40

var samples: PackedVector3Array = PackedVector3Array()
var cumulative: PackedFloat32Array = PackedFloat32Array()
var total_length := 0.0
var mags: Array[float] = []

func _init() -> void:
	_build_mags()
	_build_samples()

func _tan_at(i: int) -> Vector3:
	var a: Vector3 = CTRL[(i - 1 + CTRL.size()) % CTRL.size()]
	var b: Vector3 = CTRL[(i + 1) % CTRL.size()]
	var t := b - a
	t.y = 0
	return t.normalized()

func _build_mags() -> void:
	for i in range(CTRL.size()):
		var d_prev: float = CTRL[i].distance_to(CTRL[(i - 1 + CTRL.size()) % CTRL.size()])
		var d_next: float = CTRL[i].distance_to(CTRL[(i + 1) % CTRL.size()])
		mags.append(0.4 * minf(d_prev, d_next))

func _bezier(p0: Vector3, c1: Vector3, c2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return p0 * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + p3 * (t * t * t)

func _build_samples() -> void:
	var pts: Array[Vector3] = []
	for i in range(CTRL.size()):
		var p0: Vector3 = CTRL[i]
		var p3: Vector3 = CTRL[(i + 1) % CTRL.size()]
		var c1: Vector3 = p0 + _tan_at(i) * mags[i]
		var c2: Vector3 = p3 - _tan_at((i + 1) % CTRL.size()) * mags[(i + 1) % CTRL.size()]
		for k in range(SAMPLES_PER_SEG):
			pts.append(_bezier(p0, c1, c2, p3, float(k) / float(SAMPLES_PER_SEG)))
	samples = PackedVector3Array(pts)
	cumulative.resize(samples.size())
	var acc := 0.0
	for i in range(samples.size()):
		if i > 0:
			acc += samples[i].distance_to(samples[i - 1])
		cumulative[i] = acc
	total_length = acc + samples[0].distance_to(samples[samples.size() - 1])

func point_at(d: float) -> Vector3:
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
		t = clamp((dd - cumulative[i0]) / seg_len, 0.0, 1.0)
	return samples[i0].lerp(samples[i1], t)

func tangent_at(d: float) -> Vector3:
	var a := point_at(d)
	var b := point_at(d + 1.5)
	var t := b - a
	if t.length() < 0.001:
		return Vector3.FORWARD
	return t.normalized()

func lateral_at(d: float) -> Vector3:
	var tan := tangent_at(d)
	return Vector3(tan.z, 0, -tan.x).normalized()

func check_no_overlap() -> Dictionary:
	var mind := 1e9
	var n := samples.size()
	for i in range(n):
		for j in range(i + 60, n - 60):
			var dist := samples[i].distance_to(samples[j])
			if dist < mind:
				mind = dist
	return {"min_far_distance": mind, "width": WIDTH, "ok": mind > WIDTH * 2.0,
			"length": total_length}

func build_road(parent: Node3D) -> RoadContainer:
	var asphalt := ToyMaterials.road_asphalt(true)
	var mgr := RoadManager.new()
	mgr.name = "RoadManager"
	parent.add_child(mgr)
	var cont := RoadContainer.new()
	cont.name = "Track2Road"
	cont.density = 2.0
	cont.generate_ai_lanes = false
	cont.create_edge_curves = false
	cont.flatten_terrain = false
	cont.material_resource = asphalt
	mgr.add_child(cont)
	var rps: Array = []
	for i in range(CTRL.size()):
		var rp := RoadPoint.new()
		rp.name = "RP%d" % i
		var tan := _tan_at(i)
		rp.rotation.y = atan2(tan.x, tan.z)
		rp.position = CTRL[i]
		rp.lane_width = 3.5
		rp.shoulder_width_l = 0.0
		rp.shoulder_width_r = 0.0
		rp.gutter_profile = Vector2(0, 0)
		rp.prior_mag = mags[i]
		rp.next_mag = mags[i]
		cont.add_child(rp)
		rps.append(rp)
	for i in range(rps.size()):
		var rp: RoadPoint = rps[i]
		var prev_i := (i - 1 + rps.size()) % rps.size()
		var next_i := (i + 1) % rps.size()
		rp.prior_pt_init = "../RP%d" % prev_i
		rp.next_pt_init = "../RP%d" % next_i
	return cont

func build(parent: Node3D) -> void:
	# Continuous flush yellow edge ribbons over the RoadGenerator mesh
	var yellow_line := KartFactory.mat(Color(0.96, 0.80, 0.14), 0.5, 0.0)
	var hw := WIDTH * 0.5
	TrackGeometry.build_ribbon(parent, self, -hw + 0.55, -hw + 0.82, 0.04, 0.04, yellow_line, 8.0)
	TrackGeometry.build_ribbon(parent, self, hw - 0.82, hw - 0.55, 0.04, 0.04, yellow_line, 8.0)
	# Dashed white center line
	var white_m := KartFactory.mat(Color(0.95, 0.96, 0.98), 0.55, 0.0)
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.30, 0.03, 2.4)
	var d := 4.0
	while d < total_length:
		var c := point_at(d)
		var tan := tangent_at(d)
		var dash := MeshInstance3D.new()
		dash.mesh = dash_mesh
		dash.material_override = white_m
		dash.position = c + Vector3(0, 0.045, 0)
		dash.rotation.y = atan2(-tan.x, -tan.z)
		parent.add_child(dash)
		d += 6.5

	TrackGeometry.build_kerbs(parent, self, Color(0.86, 0.24, 0.22), Color(0.97, 0.97, 0.96))
	TrackGeometry.build_shoulders(parent, self, Color(0.55, 0.42, 0.28))
	TrackGeometry.build_start_line(parent, self)
	# Rustic wooden park fences along the garden & lake bends (screenshot 3 vibe)
	TrackGeometry.build_guardrails(parent, self, "wood", [
		[40.0, 175.0, 1.0],
		[225.0, 320.0, 1.0],
		[350.0, 440.0, 1.0],
	])
