class_name RaceTrack
extends RefCounted

## Closed circuit built as a rounded rectangle (Track 1 — Vila).
## Length ~531 m, nearest far-apart sections 79.5 m apart, corner radius 40 m.

const WIDTH := 14.0
const HALF_A := 95.0
const HALF_B := 55.0
const CORNER_R := 40.0

var samples: PackedVector3Array = PackedVector3Array()
var cumulative: PackedFloat32Array = PackedFloat32Array()
var total_length := 0.0

func _init() -> void:
	_build_samples()

func _build_samples() -> void:
	var pts: Array[Vector3] = []
	var straight_x := HALF_A - CORNER_R
	var straight_z := HALF_B - CORNER_R
	for k in range(60):
		pts.append(Vector3(-straight_x + 2.0 * straight_x * k / 60.0, 0, -HALF_B))
	_arc(pts, Vector3(straight_x, 0, -straight_z), -PI / 2.0, 0.0, 40)
	for k in range(20):
		pts.append(Vector3(HALF_A, 0, -straight_z + 2.0 * straight_z * k / 20.0))
	_arc(pts, Vector3(straight_x, 0, straight_z), 0.0, PI / 2.0, 40)
	for k in range(60):
		pts.append(Vector3(straight_x - 2.0 * straight_x * k / 60.0, 0, HALF_B))
	_arc(pts, Vector3(-straight_x, 0, straight_z), PI / 2.0, PI, 40)
	for k in range(20):
		pts.append(Vector3(-HALF_A, 0, straight_z - 2.0 * straight_z * k / 20.0))
	_arc(pts, Vector3(-straight_x, 0, -straight_z), PI, 3.0 * PI / 2.0, 40)
	samples = PackedVector3Array(pts)
	cumulative.resize(samples.size())
	var acc := 0.0
	for i in range(samples.size()):
		if i > 0:
			acc += samples[i].distance_to(samples[i - 1])
		cumulative[i] = acc
	total_length = acc + samples[0].distance_to(samples[samples.size() - 1])

func _arc(pts: Array[Vector3], centre: Vector3, a0: float, a1: float, n: int) -> void:
	for k in range(n):
		var a := a0 + (a1 - a0) * float(k) / float(n)
		pts.append(Vector3(centre.x + CORNER_R * cos(a), 0, centre.z + CORNER_R * sin(a)))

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
	TrackGeometry.build_road_surface(parent, self, ToyMaterials.road_asphalt(false))
	TrackGeometry.build_kerbs(parent, self, Color(0.86, 0.22, 0.22), Color(0.97, 0.97, 0.96))
	TrackGeometry.build_shoulders(parent, self, Color(0.56, 0.48, 0.36))
	TrackGeometry.build_start_line(parent, self)
	# Metallic guardrails on the major outer bends (orchard & far curves)
	TrackGeometry.build_guardrails(parent, self, "metal", [
		[100.0, 185.0, -1.0],
		[205.0, 275.0, -1.0],
		[365.0, 445.0, -1.0],
	])
