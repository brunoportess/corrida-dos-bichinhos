class_name Track3
extends RefCounted

## THIRD TRACK — "Pista da Neve" (Alpine Ice & Snow Circuit).
## Inspired by PAW Patrol: Grand Prix's icy mountain track:
## glossy deep-blue ice surface with powdery snow edges, ice-blue/white
## continuous kerbs, and steel guardrails around sweeping mountain bends.

const WIDTH := 14.0
const CTRL: Array[Vector3] = [
	Vector3(-65, 0, -55),
	Vector3(0, 0, -62),
	Vector3(68, 0, -52),
	Vector3(105, 0, -10),
	Vector3(92, 0, 42),
	Vector3(38, 0, 58),
	Vector3(-12, 0, 32),
	Vector3(-65, 0, 55),
	Vector3(-102, 0, 22),
	Vector3(-98, 0, -24),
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
		mags.append(0.38 * minf(d_prev, d_next))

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

func build(parent: Node3D) -> void:
	TrackGeometry.build_road_surface(parent, self, ToyMaterials.road_ice())
	TrackGeometry.build_kerbs(parent, self, Color(0.20, 0.56, 0.94), Color(0.95, 0.98, 1.0))
	TrackGeometry.build_shoulders(parent, self, Color(0.86, 0.93, 1.0))
	TrackGeometry.build_start_line(parent, self)
	TrackGeometry.build_guardrails(parent, self, "metal", [
		[110.0, 260.0, -1.0],
		[280.0, 360.0, 1.0],
		[390.0, 500.0, -1.0],
	])
