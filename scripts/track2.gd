class_name Track2
extends RefCounted

## Track 2 — "Jardim do Lago" (~750 m Jungle & Lagoon circuit).
## Uses Road Generator for the 3D Bezier asphalt ribbon + continuous
## curved kerbs, shoulders, slope-aligned markings, and wooden fences.

const WIDTH := 14.0
const CTRL: Array[Vector3] = [
	Vector3(-15, 0.0, 82),
	Vector3(55, 0.5, 82),
	Vector3(128, 5.5, 68),
	Vector3(136, 7.0, 4),
	Vector3(66, 2.0, -4),
	Vector3(106, 6.0, -76),
	Vector3(26, 7.5, -112),
	Vector3(-32, 2.5, -52),
	Vector3(-108, 5.5, -88),
	Vector3(-148, 4.5, -18),
	Vector3(-122, 1.5, 48),
	Vector3(-82, 0.0, 82),
]

var samples: PackedVector3Array = PackedVector3Array()
var cumulative: PackedFloat32Array = PackedFloat32Array()
var total_length := 0.0
var mags: Array[float] = []
var tans: Array[Vector3] = []

func _init() -> void:
	var data := TrackGeometry.sample_closed_bezier(CTRL, 36, 0.36)
	samples = data["samples"]
	cumulative = data["cumulative"]
	total_length = data["total_length"]
	mags = data["mags"]
	tans = data["tans"]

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
		var tan: Vector3 = tans[i]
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
	var yellow_line := KartFactory.mat(Color(0.96, 0.80, 0.14), 0.5, 0.0)
	var hw := WIDTH * 0.5
	TrackGeometry.build_ribbon(parent, self, -hw + 0.55, -hw + 0.82, 0.04, 0.04, yellow_line, 8.0)
	TrackGeometry.build_ribbon(parent, self, hw - 0.82, hw - 0.55, 0.04, 0.04, yellow_line, 8.0)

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
		dash.rotation = Vector3(asin(clampf(tan.y, -0.45, 0.45)), atan2(-tan.x, -tan.z), 0.0)
		parent.add_child(dash)
		d += 6.5

	TrackGeometry.build_kerbs(parent, self, Color(0.86, 0.24, 0.22), Color(0.97, 0.97, 0.96))
	TrackGeometry.build_shoulders(parent, self, Color(0.55, 0.42, 0.28))
	TrackGeometry.build_start_line(parent, self)
	TrackGeometry.build_auto_curve_guardrails(parent, self, "wood")
