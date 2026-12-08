class_name RaceMinimap
extends Control

## Floating transparent PAW Patrol GP / Mario Kart 8 style minimap:
## auto-centered to any track bounds, crisp outlined track ribbon,
## checkered start marker, and circular racer badges with gold player halo.

var track_points: PackedVector2Array = PackedVector2Array()
var racer_dots: Array = []  # [{pos: Vector2, color: Color, is_player: bool}]
var bounds := Rect2(-115, -75, 230, 150)

func _ready() -> void:
	custom_minimum_size = Vector2(204, 140)

func set_track(samples: PackedVector3Array) -> void:
	track_points.clear()
	if samples.is_empty():
		return
	var min_x := 1e9
	var max_x := -1e9
	var min_z := 1e9
	var max_z := -1e9
	for s in samples:
		track_points.append(Vector2(s.x, s.z))
		min_x = minf(min_x, s.x)
		max_x = maxf(max_x, s.x)
		min_z = minf(min_z, s.z)
		max_z = maxf(max_z, s.z)
	var pad := 18.0
	var w := (max_x - min_x) + pad * 2.0
	var h := (max_z - min_z) + pad * 2.0
	var cx := (min_x + max_x) * 0.5
	var cz := (min_z + max_z) * 0.5
	# Preserve aspect ratio of the 204x140 widget
	var target_aspect := 184.0 / 120.0
	if w / maxf(h, 1.0) > target_aspect:
		h = w / target_aspect
	else:
		w = h * target_aspect
	bounds = Rect2(cx - w * 0.5, cz - h * 0.5, w, h)

func _to_map(p: Vector2) -> Vector2:
	var w := size.x - 20.0
	var h := size.y - 20.0
	var sx := (p.x - bounds.position.x) / maxf(bounds.size.x, 1.0)
	var sy := (p.y - bounds.position.y) / maxf(bounds.size.y, 1.0)
	return Vector2(10.0 + sx * w, 10.0 + sy * h)

func _draw() -> void:
	if track_points.size() > 2:
		var pts := PackedVector2Array()
		for p in track_points:
			pts.append(_to_map(p))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.05, 0.10, 0.22, 0.72), 10.5, true)
		draw_polyline(pts, Color(0.96, 0.98, 1.0, 0.94), 5.0, true)

		var sp := _to_map(track_points[0])
		draw_rect(Rect2(sp - Vector2(5, 5), Vector2(10, 10)), Color(1, 1, 1), true)
		draw_rect(Rect2(sp - Vector2(5, 5), Vector2(5, 5)), Color(0.06, 0.08, 0.12), true)
		draw_rect(Rect2(sp, Vector2(5, 5)), Color(0.06, 0.08, 0.12), true)

	# Draw AI dots first, player badge on top
	for pass_player in [false, true]:
		for d in racer_dots:
			if bool(d["is_player"]) != pass_player:
				continue
			var mp := _to_map(d["pos"])
			if pass_player:
				draw_circle(mp, 12.5, Color(1.0, 0.84, 0.15, 0.35))
				draw_circle(mp, 9.0, d["color"])
				draw_arc(mp, 9.0, 0, TAU, 20, Color(1, 1, 1), 2.5)
				draw_arc(mp, 11.5, 0, TAU, 20, Color(1.0, 0.85, 0.15), 2.0)
			else:
				draw_circle(mp, 6.2, d["color"])
				draw_arc(mp, 6.2, 0, TAU, 16, Color(1, 1, 1, 0.92), 1.6)
