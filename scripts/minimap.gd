class_name RaceMinimap
extends Control

## Small minimap: white track outline on a dark rounded panel,
## coloured dots for the racers, white ring for the player.
## Art round: bigger dots with white outlines (readable at a
## glance), a checkered start square, and three small section
## markers — village (green), orchard (orange), balloon (purple) —
## so the child can match the map to the places in the world.

var track_points: PackedVector2Array = PackedVector2Array()
var racer_dots: Array = []  # [{pos: Vector2 (world x,z), color: Color, is_player: bool}]
var bounds := Rect2(-110, -70, 220, 140)

func _ready() -> void:
    custom_minimum_size = Vector2(190, 130)

func set_track(samples: PackedVector3Array) -> void:
    track_points.clear()
    for s in samples:
        track_points.append(Vector2(s.x, s.z))

func _to_map(p: Vector2) -> Vector2:
    var w := size.x - 16.0
    var h := size.y - 16.0
    var sx := (p.x - bounds.position.x) / bounds.size.x
    var sy := (p.y - bounds.position.y) / bounds.size.y
    return Vector2(8 + sx * w, 8 + sy * h)

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.16, 0.85), true)
    draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.25), false, 2.0)
    if track_points.size() > 2:
        var pts := PackedVector2Array()
        for p in track_points:
            pts.append(_to_map(p))
        pts.append(pts[0])
        draw_polyline(pts, Color(1, 1, 1, 0.9), 3.0, true)
        # section markers along the lap: village start, orchard
        # curve, balloon straight — same colours as the world.
        var sections := [
            [track_points[0], Color(0.45, 0.85, 0.45)],
            [track_points[track_points.size() / 4], Color(0.95, 0.55, 0.2)],
            [track_points[track_points.size() / 2], Color(0.75, 0.5, 0.95)],
        ]
        for sec in sections:
            var mp: Vector2 = _to_map(sec[0])
            draw_circle(mp, 5.0, sec[1])
            draw_arc(mp, 5.0, 0, TAU, 12, Color(1, 1, 1), 1.5)
        # checkered start square at the start line
        var sp := _to_map(track_points[0])
        draw_rect(Rect2(sp - Vector2(4, 4), Vector2(8, 8)), Color(1, 1, 1), true)
        draw_rect(Rect2(sp - Vector2(4, 4), Vector2(4, 4)), Color(0, 0, 0), true)
        draw_rect(Rect2(sp, Vector2(4, 4)), Color(0, 0, 0), true)
    for d in racer_dots:
        var mp := _to_map(d["pos"])
        draw_circle(mp, 6.5, d["color"])
        draw_arc(mp, 6.5, 0, TAU, 16, Color(1, 1, 1, 0.9), 1.5)
        if d["is_player"]:
            draw_arc(mp, 10.0, 0, TAU, 16, Color(1, 1, 1), 2.5)
