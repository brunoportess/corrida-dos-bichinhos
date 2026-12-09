class_name RaceTrack
extends RefCounted

## Track 1 — "Vila Ensolarada" (~760 m Grand Prix circuit).
## Winding 12-point layout with left & right turns, Orchard Hill climb,
## elevated S-chicane, downhill sweeper, south hairpin, and final chicane.

const WIDTH := 14.0
const CTRL: Array[Vector3] = [
	Vector3(-20, 0.0, -84),
	Vector3(58, 1.0, -84),
	Vector3(128, 4.5, -62),
	Vector3(144, 6.0, 12),
	Vector3(106, 3.5, 86),
	Vector3(34, 1.5, 96),
	Vector3(-12, 5.0, 38),
	Vector3(-58, 7.5, 8),
	Vector3(-126, 5.5, 58),
	Vector3(-156, 2.5, 6),
	Vector3(-136, 0.5, -58),
	Vector3(-88, 0.0, -84),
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
	TrackGeometry.build_road_surface(parent, self, ToyMaterials.road_asphalt(false))
	TrackGeometry.build_kerbs(parent, self, Color(0.86, 0.22, 0.22), Color(0.97, 0.97, 0.96))
	TrackGeometry.build_shoulders(parent, self, Color(0.56, 0.48, 0.36))
	TrackGeometry.build_start_line(parent, self)
	TrackGeometry.build_auto_curve_guardrails(parent, self, "metal")
