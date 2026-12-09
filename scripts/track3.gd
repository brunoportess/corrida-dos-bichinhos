class_name Track3
extends RefCounted

## Track 3 — "Montanha Gelada" (~790 m Alpine Switchback & Glacier Rollercoaster).
## Climbing glacier S-curve to the 11 m summit (Ice Arch), high-altitude switchback,
## sweeping downhill ice bend, Snowman S-chicane, and smooth glide to the finish.

const WIDTH := 14.0
const CTRL: Array[Vector3] = [
	Vector3(-108, 0.0, 15),
	Vector3(-108, 1.5, -55),
	Vector3(-78, 8.5, -124),
	Vector3(0, 15.0, -142),
	Vector3(82, 13.5, -118),
	Vector3(118, 9.5, -58),
	Vector3(42, 7.0, -28),
	Vector3(114, 4.5, 22),
	Vector3(124, 2.0, 88),
	Vector3(58, 1.0, 136),
	Vector3(-14, 3.0, 82),
	Vector3(-82, 2.0, 126),
	Vector3(-118, 0.5, 86),
	Vector3(-108, 0.0, 58),
]

var samples: PackedVector3Array = PackedVector3Array()
var cumulative: PackedFloat32Array = PackedFloat32Array()
var total_length := 0.0

func _init() -> void:
	var data := TrackGeometry.sample_closed_bezier(CTRL, 36, 0.36)
	samples = data["samples"]
	cumulative = data["cumulative"]
	total_length = data["total_length"]

func point_at(d: float) -> Vector3:
	return TrackGeometry.point_at_samples(samples, cumulative, total_length, d)

func tangent_at(d: float) -> Vector3:
	var a := point_at(d)
	var b := point_at(d + 1.5)
	var t := b - a
	if t.length() < 0.001:
		return Vector3.FORWARD
	return t.normalized()

func lateral_at(d: float) -> Vector3:
	var tan := tangent_at(d)
	var lat := Vector3(tan.z, 0.0, -tan.x)
	if lat.length() < 0.001:
		return Vector3.LEFT
	return lat.normalized()

func check_no_overlap() -> Dictionary:
	return TrackGeometry.check_track_safety(samples, cumulative, total_length, WIDTH)

func build(parent: Node3D) -> void:
	TrackGeometry.build_road_surface(parent, self, ToyMaterials.road_ice())
	TrackGeometry.build_kerbs(parent, self, Color(0.20, 0.56, 0.94), Color(0.95, 0.98, 1.0))
	TrackGeometry.build_shoulders(parent, self, Color(0.86, 0.93, 1.0))
	TrackGeometry.build_start_line(parent, self)
	TrackGeometry.build_auto_curve_guardrails(parent, self, "metal")
