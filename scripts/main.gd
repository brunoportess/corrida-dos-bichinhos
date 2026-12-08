extends Node3D

## Corrida dos Bichinhos — Windows (Godot 4.7.2)
## Slow, low-stimulus race for a 3-year-old.
## Auto-watch by default; any steering / throttle input hands control
## to the player, Space (or joypad X) toggles back to watching.
## 2 laps, 8 racers, gentle obstacles, podium at the end.

const RaceTrackScript := preload("res://scripts/track.gd")
const Track2Script := preload("res://scripts/track2.gd")
const KartFactoryScript := preload("res://scripts/kart_factory.gd")
const WorldBuilderScript := preload("res://scripts/world.gd")
const MinimapScript := preload("res://scripts/minimap.gd")

const TOTAL_LAPS := 2
const CRUISE_SPEED := 10.0
const MAX_SPEED := 14.0
const TURBO_SPEED := 18.0
const ACCEL := 3.0
const BRAKE := 6.0
const STEER_LATERAL := 5.5

const RACER_DEFS := [
    ["dog", 1], ["cat", 2], ["sheep", 3], ["bunny", 4],
    ["fox", 5], ["panda", 6], ["turtle", 7], ["monkey", 8],
]
const SELECTABLE := ["dog", "cat", "sheep"]

enum State { MENU, COUNTDOWN, RACE, PODIUM, PAUSED }

var track  # RaceTrack (track 1) or Track2 — same point_at interface
var track1: RaceTrack
var track2: Track2
var world_root: Node3D
var road_container: RoadContainer
var selected_track := 1
var track_btn1: Button
var track_btn2: Button
var state: int = State.MENU
var state_before_pause: int = State.RACE
var selected_animal := "dog"
var auto_mode := true
var countdown_t := 0.0
var countdown_shown := ""
var race_time := 0.0
var last_input_time := 0.0
var player_stars := 0
var turbo_t := 0.0
var slow_t := 0.0
var finished_order: Array = []

var racers: Array = []  # dicts
var player_index := 0
var items: Array = []   # dicts {node, kind, dist, lateral, taken, respawn}
var confetti: CPUParticles3D

@onready var camera: Camera3D = $Camera3D
@onready var sun: DirectionalLight3D = $Sun
@onready var world_env: WorldEnvironment = $WorldEnvironment

# HUD / menus (built in code so the scene file stays tiny)
# ui_layer is a CanvasLayer so every menu panel is anchored to the
# viewport itself (not to the 3D root): full-rect panels resize with
# the window and CenterContainers truly centre their content.
var ui_layer: CanvasLayer
var hud: CanvasLayer
var pos_label: Label
var lap_label: Label
var star_label: Label
var mode_label: Label
var toast_label: Label
var countdown_label: Label
var minimap: RaceMinimap
var menu_panel: Control
var podium_panel: Control
var podium_rows: VBoxContainer
var pause_panel: Control
var auto_button: Button
var speed_lines: Label
var preview_viewport: SubViewport
var preview_root: Node3D
var preview_kart: Node3D

func _build_world() -> void:
    # (Re)builds the whole track world for the selected track.
    # Track 1 keeps its hand-built ribbon; track 2's asphalt comes
    # from the Road Generator addon (build_road), with our kerbs on top.
    if world_root != null and is_instance_valid(world_root):
        world_root.free()
        world_root = null
    world_root = Node3D.new()
    world_root.name = "World"
    add_child(world_root)
    if selected_track == 2:
        track = track2
        road_container = track2.build_road(world_root)
        track2.build(world_root)
        WorldBuilderScript.build_track2(world_root, track2)
    else:
        track = track1
        road_container = null
        track1.build(world_root)
        WorldBuilderScript.build(world_root, track1)
    if minimap != null:
        minimap.set_track(track.samples)

func _switch_track(idx: int) -> void:
    if idx == selected_track:
        return
    selected_track = idx
    _build_world()
    for it in items:
        (it["node"] as Node).free()
    items.clear()
    _build_items()
    _place_racers_at_start()
    _update_camera(0.0)
    if track_btn1 != null:
        track_btn1.button_pressed = (selected_track == 1)
    if track_btn2 != null:
        track_btn2.button_pressed = (selected_track == 2)
    _toast("Pista 1 — Vila" if selected_track == 1 else "Pista 2 — Jardim (teste)")

func _on_select_track(idx: int) -> void:
    _switch_track(idx)

func _ready() -> void:
    randomize()
    track1 = RaceTrackScript.new()
    var check: Dictionary = track1.check_no_overlap()
    print("Track 1 check: ", check)
    track2 = Track2Script.new()
    var check2: Dictionary = track2.check_no_overlap()
    print("Track 2 check: ", check2)
    _setup_environment()
    _build_world()
    camera.fov = 50.0
    _build_racers()
    _build_items()
    ui_layer = CanvasLayer.new()
    ui_layer.name = "UI"
    ui_layer.layer = 2
    add_child(ui_layer)
    _build_hud()
    _build_menu()
    _build_podium()
    _build_pause()
    _show_menu()
    _place_racers_at_start()

func _setup_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    # Soft MORNING light: warm horizon, pale blue top — the village
    # reads clearly without the old washed-out white haze.
    # POLISH: under the llvmpipe test renderer the horizon blew out
    # to near-white. The horizon/ground colours are now a touch
    # deeper and bluer (not brighter), the fog is thinner and bluer,
    # and the sun disc is smaller — on Forward+ (Windows) the sky
    # should read blue and warm, with the horizon a soft blue band
    # instead of a white wall.
    sky_mat.sky_top_color = Color(0.2, 0.5, 1.0)
    sky_mat.sky_horizon_color = Color(0.45, 0.72, 1.0)
    sky_mat.ground_bottom_color = Color(0.32, 0.5, 0.3)
    sky_mat.ground_horizon_color = Color(0.6, 0.76, 0.92)
    sky_mat.sun_angle_max = 20.0
    sky_mat.sun_curve = 0.12
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.55
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 1.05
    env.adjustment_enabled = true
    env.adjustment_saturation = 1.14
    env.adjustment_contrast = 1.06
    env.glow_enabled = true
    env.glow_intensity = 0.28
    env.glow_strength = 1.0
    env.ssr_enabled = false
    # GRAPHICS ROUND: SSAO + SSIL were off — that is a big part of
    # the flat "browser" look (no contact shading, no bounce light
    # in the kart's nooks). On Forward+ they are cheap at this scale.
    env.ssao_enabled = true
    env.ssao_radius = 1.5
    env.ssao_intensity = 1.1
    env.ssao_power = 1.6
    env.ssao_detail = 0.6
    env.ssil_enabled = true
    env.ssil_radius = 2.0
    env.ssil_intensity = 0.7
    env.fog_enabled = true
    env.fog_light_color = Color(0.7, 0.8, 0.97)
    env.fog_density = 0.00025
    world_env.environment = env
    sun.light_energy = 1.55
    sun.light_color = Color(1.0, 0.94, 0.82)
    sun.shadow_enabled = true
    sun.shadow_blur = 1.6
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    sun.directional_shadow_max_distance = 260.0
    sun.rotation = Vector3(-0.7, -0.5, 0)  # low morning sun, long soft shadows

# ---------------------------------------------------------------- racers

func _build_racers() -> void:
    for i in range(RACER_DEFS.size()):
        var animal: String = RACER_DEFS[i][0]
        var number: int = RACER_DEFS[i][1]
        var node: Node3D = KartFactoryScript.build_kart(animal, number)
        add_child(node)
        var info: Dictionary = KartFactoryScript.ANIMALS[animal]
        racers.append({
            "animal": animal, "name": info["name"], "number": number,
            "node": node, "color": info["kart"],
            "dist": 0.0, "lateral": 0.0, "speed": 0.0,
            "target_speed": CRUISE_SPEED * randf_range(0.88, 1.0),
            "lane": randf_range(-4.0, 4.0),
            "wobble_phase": randf_range(0, TAU),
            "lap": 1, "finished": false, "finish_time": 0.0,
            "slow_until": 0.0, "turbo_until": 0.0,
        })

func _place_racers_at_start() -> void:
    # Staggered grid behind the start line, player in the middle.
    for i in range(racers.size()):
        var r: Dictionary = racers[i]
        var row := i / 2
        var col := -1.0 if i % 2 == 0 else 1.0
        r["dist"] = -6.0 - row * 5.0
        r["lateral"] = col * 3.0
        r["speed"] = 0.0
        r["lap"] = 1
        r["finished"] = false
        r["finish_time"] = 0.0
        _update_racer_node(r)

func _update_racer_node(r: Dictionary) -> void:
    var node: Node3D = r["node"]
    var c: Vector3 = track.point_at(r["dist"])
    var lat: Vector3 = track.lateral_at(r["dist"])
    var tan: Vector3 = track.tangent_at(r["dist"])
    node.position = c + lat * r["lateral"] + Vector3(0, 0.05, 0)
    node.rotation.y = atan2(-tan.x, -tan.z)
    # Wheels roll with distance travelled (radius 0.42 m).
    if node.has_meta("wheels"):
        var ang := -float(r["dist"]) / 0.42
        for w in node.get_meta("wheels"):
            (w as Node3D).rotation.x = ang
    # Subtle life: the driver's ears lean gently into a turn and
    # settle back — slow, small, comfortable for watch-only viewers.
    if node.has_meta("ears"):
        var ears: Array = node.get_meta("ears")
        var bases: Array = node.get_meta("ear_base")
        var sway: float = clampf(float(r.get("steer_last", 0.0)), -1.0, 1.0) * 0.22
        var bob: float = sin(race_time * 1.5 + float(r.get("wobble_phase", 0.0))) * 0.04
        for ei in range(ears.size()):
            var ear: Node3D = ears[ei]
            var base: Vector3 = bases[ei]
            ear.rotation = Vector3(base.x, base.y, base.z + sway + bob)

func _total_progress(r: Dictionary) -> float:
    return (r["lap"] - 1) * track.total_length + fposmod(r["dist"], track.total_length)

# ---------------------------------------------------------------- items

func _make_star_mesh() -> Mesh:
    # 5-point star, extruded flat, yellow.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var outer := 0.9
    var inner := 0.38
    var pts: Array[Vector3] = []
    for i in range(10):
        var ang := -PI / 2.0 + i * PI / 5.0
        var rad := outer if i % 2 == 0 else inner
        pts.append(Vector3(cos(ang) * rad, sin(ang) * rad, 0))
    for i in range(10):
        var a := pts[i]
        var b := pts[(i + 1) % 10]
        st.add_vertex(Vector3(0, 0, -0.12))
        st.add_vertex(a + Vector3(0, 0, -0.12))
        st.add_vertex(b + Vector3(0, 0, -0.12))
        st.add_vertex(Vector3(0, 0, 0.12))
        st.add_vertex(b + Vector3(0, 0, 0.12))
        st.add_vertex(a + Vector3(0, 0, 0.12))
    st.generate_normals()
    return st.commit()

func _build_items() -> void:
    var star_mesh := _make_star_mesh()
    # POLISH: the star read as a pale white blob at race distance.
    # Deeper gold + a dark-orange backing star behind it, so the
    # 5-point silhouette has a visible outline by shape, not colour.
    var star_mat := KartFactoryScript.mat(Color(1, 0.72, 0.05), 0.35, 0.4, Color(0.9, 0.6, 0.05))
    var star_back_mat := KartFactoryScript.mat(Color(0.75, 0.35, 0.05), 0.5, 0.0)
    var box_mat := KartFactoryScript.mat(Color(0.95, 0.55, 0.1), 0.5, 0.1)
    var puddle_mat := KartFactoryScript.mat(Color(0.3, 0.6, 0.95), 0.25, 0.2)
    var banana_mat := KartFactoryScript.mat(Color(1, 0.9, 0.2), 0.5, 0.0)
    var turbo_mat := KartFactoryScript.mat(Color(0.12, 0.68, 0.22), 0.3, 0.2, Color(0.1, 0.6, 0.2))
    var placements := [
        ["star", 60.0, -3.0], ["star", 120.0, 3.5], ["star", 200.0, 0.0],
        ["star", 280.0, -4.0], ["star", 360.0, 4.0], ["star", 430.0, -2.0],
        ["star", 490.0, 2.5],
        ["box", 90.0, 0.0], ["box", 170.0, -3.5], ["box", 250.0, 3.0],
        ["box", 330.0, 0.0], ["box", 410.0, -3.0], ["box", 480.0, 3.5],
        ["puddle", 150.0, 2.0], ["puddle", 300.0, -2.5], ["puddle", 450.0, 1.5],
        ["banana", 110.0, 4.0], ["banana", 260.0, -4.0], ["banana", 390.0, 2.0],
        ["turbo", 80.0, 0.0], ["turbo", 220.0, 0.0], ["turbo", 380.0, 0.0],
    ]
    for p in placements:
        var kind: String = p[0]
        var dist: float = p[1]
        var lat: float = p[2]
        var node := Node3D.new()
        var c: Vector3 = track.point_at(dist)
        var l: Vector3 = track.lateral_at(dist)
        node.position = c + l * lat + Vector3(0, 0.1, 0)
        node.rotation.y = atan2(-track.tangent_at(dist).x, -track.tangent_at(dist).z)
        if kind == "star":
            var back := MeshInstance3D.new()
            back.mesh = star_mesh
            back.material_override = star_back_mat
            back.position = Vector3(0, 1.1, 0.18)
            back.scale = Vector3(1.18, 1.18, 1.0)
            node.add_child(back)
            var mi := MeshInstance3D.new()
            mi.mesh = star_mesh
            mi.material_override = star_mat
            mi.position = Vector3(0, 1.1, 0)
            node.add_child(mi)
        elif kind == "box":
            # Bigger box, darker base band, bigger "?" — the surprise
            # box should read as a chunky cube with a question mark.
            var base := MeshInstance3D.new()
            var bb := BoxMesh.new()
            bb.size = Vector3(1.7, 0.35, 1.7)
            base.mesh = bb
            base.material_override = KartFactoryScript.mat(Color(0.55, 0.25, 0.0), 0.6, 0.0)
            base.position = Vector3(0, 0.35, 0)
            node.add_child(base)
            var mi := MeshInstance3D.new()
            var b := BoxMesh.new()
            b.size = Vector3(1.65, 1.65, 1.65)
            mi.mesh = b
            mi.material_override = box_mat
            mi.position = Vector3(0, 1.1, 0)
            node.add_child(mi)
            var q := Label3D.new()
            q.text = "?"
            q.font_size = 160
            q.pixel_size = 0.01
            q.modulate = Color(1, 1, 1)
            q.outline_size = 14
            q.outline_modulate = Color(0.6, 0.3, 0)
            q.position = Vector3(0, 1.1, -0.88)
            node.add_child(q)
        elif kind == "puddle":
            # Wavy oval, not a plain circle: main disc + satellite
            # discs + a pale ripple ring, so it reads as water.
            var mi := MeshInstance3D.new()
            var cyl := CylinderMesh.new()
            cyl.top_radius = 1.6
            cyl.bottom_radius = 1.6
            cyl.height = 0.08
            mi.mesh = cyl
            mi.material_override = puddle_mat
            mi.position = Vector3(0, 0.08, 0)
            mi.scale = Vector3(1.25, 1, 0.9)
            node.add_child(mi)
            for off in [Vector3(1.5, 0.08, 0.5), Vector3(-1.4, 0.08, -0.6), Vector3(0.6, 0.08, -1.1)]:
                var sat := MeshInstance3D.new()
                var sat_c := CylinderMesh.new()
                sat_c.top_radius = 0.55
                sat_c.bottom_radius = 0.55
                sat_c.height = 0.08
                sat.mesh = sat_c
                sat.material_override = puddle_mat
                sat.position = off
                node.add_child(sat)
            # Two ripple rings, thicker and brighter, so the puddle
            # reads as water by shape even in pale light.
            for rip_r in [1.05, 1.45]:
                var ripple := MeshInstance3D.new()
                var rip := TorusMesh.new()
                rip.inner_radius = rip_r
                rip.outer_radius = rip_r + 0.28
                rip.rings = 16
                rip.ring_segments = 6
                ripple.mesh = rip
                ripple.material_override = KartFactoryScript.mat(Color(0.95, 1.0, 1.0), 0.3, 0.0)
                ripple.position = Vector3(0, 0.14, 0)
                ripple.rotation = Vector3(PI / 2, 0, 0)
                node.add_child(ripple)
        elif kind == "banana":
            # Crescent you can read by shape: thick curved body,
            # brown stem at one end, dark tip at the other.
            # POLISH: ~30% bigger and thicker, with a second small
            # banana beside it — one thin crescent vanished at speed.
            var mi := MeshInstance3D.new()
            var tor := TorusMesh.new()
            tor.inner_radius = 0.28
            tor.outer_radius = 1.05
            tor.rings = 12
            tor.ring_segments = 10
            mi.mesh = tor
            mi.material_override = banana_mat
            mi.position = Vector3(0, 0.35, 0)
            mi.rotation = Vector3(PI / 2, 0, 0.6)
            node.add_child(mi)
            var mi2 := MeshInstance3D.new()
            var tor2 := TorusMesh.new()
            tor2.inner_radius = 0.22
            tor2.outer_radius = 0.8
            tor2.rings = 12
            tor2.ring_segments = 10
            mi2.mesh = tor2
            mi2.material_override = banana_mat
            mi2.position = Vector3(0.9, 0.3, 0.5)
            mi2.rotation = Vector3(PI / 2, 0, 1.4)
            node.add_child(mi2)
            var stem := MeshInstance3D.new()
            var stem_c := CylinderMesh.new()
            stem_c.top_radius = 0.09
            stem_c.bottom_radius = 0.09
            stem_c.height = 0.35
            stem.mesh = stem_c
            stem.material_override = KartFactoryScript.mat(Color(0.4, 0.25, 0.1), 0.9)
            stem.position = Vector3(0.55, 0.45, 0.35)
            stem.rotation = Vector3(0, 0, 0.7)
            node.add_child(stem)
            var tip := MeshInstance3D.new()
            var tip_s := SphereMesh.new()
            tip_s.radius = 0.12
            tip_s.height = 0.24
            tip.mesh = tip_s
            tip.material_override = KartFactoryScript.mat(Color(0.25, 0.15, 0.05), 0.9)
            tip.position = Vector3(-0.55, 0.3, -0.35)
            node.add_child(tip)
        elif kind == "turbo":
            # Three white chevrons on a green pad — "go faster,
            # this way" by shape, matching the curve signs.
            var pad := MeshInstance3D.new()
            var b := BoxMesh.new()
            b.size = Vector3(5.0, 0.1, 2.4)
            pad.mesh = b
            pad.material_override = turbo_mat
            pad.position = Vector3(0, 0.08, 0)
            node.add_child(pad)
            # Bigger, thicker white chevrons on a darker green pad
            # with a white border, so "go faster, this way" reads
            # at race distance.
            for ci in range(3):
                for side in [-1.0, 1.0]:
                    var chev := MeshInstance3D.new()
                    var cb := BoxMesh.new()
                    cb.size = Vector3(1.3, 0.08, 0.42)
                    chev.mesh = cb
                    chev.material_override = KartFactoryScript.mat(Color(1, 1, 1), 0.5)
                    chev.position = Vector3(side * 0.6, 0.16, -1.4 + ci * 1.4)
                    chev.rotation.y = side * 0.6
                    node.add_child(chev)
        add_child(node)
        items.append({"node": node, "kind": kind, "dist": dist, "lateral": lat, "taken": false, "respawn": 0.0})

# ---------------------------------------------------------------- HUD

func _big_label(text: String, font_size: int, color: Color) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
    l.add_theme_constant_override("outline_size", 8)
    return l

func _big_button(text: String) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(320, 72)
    b.add_theme_font_size_override("font_size", 30)
    return b

func _track_button(text: String, tint: Color, id: int) -> Button:
    var b := _big_button(text)
    b.custom_minimum_size = Vector2(340, 48)
    b.add_theme_font_size_override("font_size", 22)
    b.toggle_mode = true
    b.button_pressed = (selected_track == id)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5, 0.95)
    sb.corner_radius_top_left = 12
    sb.corner_radius_top_right = 12
    sb.corner_radius_bottom_left = 12
    sb.corner_radius_bottom_right = 12
    sb.border_color = Color(1, 1, 1, 0.8)
    sb.set_border_width_all(3)
    b.add_theme_stylebox_override("normal", sb)
    var sb_pressed := sb.duplicate() as StyleBoxFlat
    sb_pressed.bg_color = tint
    b.add_theme_stylebox_override("pressed", sb_pressed)
    b.pressed.connect(_on_select_track.bind(id))
    return b

func _centered_vbox(parent: Control, min_width: float) -> VBoxContainer:
    # The old code used PRESET_CENTER on the VBox itself. That puts the
    # VBox's TOP-LEFT corner at the centre of the screen, so all its
    # content runs off the right/bottom edge (title cut off, buttons
    # clipped) — exactly what Bruno's screenshots showed.
    # A full-rect CenterContainer really centres its child instead.
    var cc := CenterContainer.new()
    cc.set_anchors_preset(Control.PRESET_FULL_RECT)
    parent.add_child(cc)
    var vb := VBoxContainer.new()
    vb.custom_minimum_size = Vector2(min_width, 0)
    vb.add_theme_constant_override("separation", 8)
    vb.alignment = BoxContainer.ALIGNMENT_CENTER
    cc.add_child(vb)
    return vb

func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.name = "HUD"
    hud.layer = 1
    add_child(hud)
    pos_label = _big_label("1º", 64, Color(1, 0.85, 0.15))
    pos_label.position = Vector2(24, 16)
    hud.add_child(pos_label)
    lap_label = _big_label("Volta 1/2", 34, Color(1, 1, 1))
    lap_label.position = Vector2(24, 96)
    hud.add_child(lap_label)
    star_label = _big_label("⭐ 0", 34, Color(1, 0.9, 0.3))
    star_label.position = Vector2(24, 140)
    hud.add_child(star_label)
    mode_label = _big_label("👀 Só assistindo", 26, Color(1, 1, 1))
    mode_label.position = Vector2(24, 184)
    hud.add_child(mode_label)
    toast_label = _big_label("", 30, Color(1, 1, 1))
    toast_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    toast_label.position = Vector2(24, -80)
    hud.add_child(toast_label)
    # Countdown: full-rect label, text centred both ways, so "3 / 2 / 1"
    # is in the middle of the screen at any resolution (the old fixed
    # position 560,240 was only centred at exactly 1280x720).
    countdown_label = _big_label("", 140, Color(1, 0.85, 0.2))
    countdown_label.set_anchors_preset(Control.PRESET_FULL_RECT)
    countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hud.add_child(countdown_label)
    speed_lines = _big_label("", 24, Color(1, 1, 1, 0.7))
    speed_lines.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    speed_lines.position = Vector2(-230, -150)
    hud.add_child(speed_lines)
    minimap = MinimapScript.new()
    minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    minimap.position = Vector2(-206, 16)
    minimap.set_track(track.samples)
    hud.add_child(minimap)
    auto_button = _big_button("🎮 Guiar / 👀 Assistir")
    auto_button.custom_minimum_size = Vector2(300, 56)
    auto_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    auto_button.position = Vector2(-330, -76)
    auto_button.add_theme_font_size_override("font_size", 22)
    auto_button.pressed.connect(_on_toggle_auto)
    hud.add_child(auto_button)
    var pause_btn := _big_button("⏸ Pausa")
    pause_btn.custom_minimum_size = Vector2(150, 56)
    pause_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    pause_btn.position = Vector2(-180, -150)
    pause_btn.add_theme_font_size_override("font_size", 22)
    pause_btn.pressed.connect(_on_pause)
    hud.add_child(pause_btn)
    hud.visible = false

func _build_menu() -> void:
    menu_panel = Control.new()
    menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
    ui_layer.add_child(menu_panel)
    var dim := ColorRect.new()
    dim.color = Color(0.05, 0.15, 0.3, 0.45)
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    menu_panel.add_child(dim)
    # BUG FIX (start button missing): the menu was ~920 px TALL, so
    # on a 1280x720 window the CenterContainer overflowed top AND
    # bottom and the two start buttons fell off-screen — Bruno
    # could see the preview + note but no way to start. The menu
    # is now ~660 px tall (smaller title/buttons, 210 px preview,
    # 8 px gaps) so it fits 720p with room to spare.
    # 720 px wide: fits even an 800 px window with margin, and is
    # centred (not starting at the centre) at 1280x720 and larger.
    var vb := _centered_vbox(menu_panel, 720)
    var title := _big_label("🏁 Corrida dos Bichinhos", 40, Color(1, 0.85, 0.2))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    vb.add_child(title)
    var sub := _big_label("Escolha o seu bichinho:", 24, Color(1, 1, 1))
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vb.add_child(sub)
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 16)
    vb.add_child(row)
    for animal in SELECTABLE:
        var info: Dictionary = KartFactoryScript.ANIMALS[animal]
        var b := _big_button(str(info["emblem"]) + " " + str(info["name"]))
        b.custom_minimum_size = Vector2(220, 56)
        b.add_theme_font_size_override("font_size", 24)
        b.toggle_mode = true
        b.button_pressed = (animal == selected_animal)
        # POLISH: each button is tinted with its driver's kart colour
        # (darkened so the white text still reads), so the child can
        # match button -> kart -> emblem without reading the name.
        var kart_col: Color = info["kart"]
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(kart_col.r * 0.55, kart_col.g * 0.55, kart_col.b * 0.55, 0.95)
        sb.corner_radius_top_left = 12
        sb.corner_radius_top_right = 12
        sb.corner_radius_bottom_left = 12
        sb.corner_radius_bottom_right = 12
        sb.border_color = Color(1, 1, 1, 0.8)
        sb.set_border_width_all(3)
        b.add_theme_stylebox_override("normal", sb)
        var sb_pressed := sb.duplicate() as StyleBoxFlat
        sb_pressed.bg_color = kart_col
        b.add_theme_stylebox_override("pressed", sb_pressed)
        b.pressed.connect(_on_select_animal.bind(animal))
        row.add_child(b)
    # Track choice: track 1 (Vila) is the default; track 2 (Jardim)
    # is the Road Generator test track. Switching rebuilds the world
    # behind the menu, so the child sees the new track right away.
    var track_sub := _big_label("Pista:", 22, Color(1, 1, 1))
    track_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vb.add_child(track_sub)
    var track_row := HBoxContainer.new()
    track_row.alignment = BoxContainer.ALIGNMENT_CENTER
    track_row.add_theme_constant_override("separation", 16)
    vb.add_child(track_row)
    # Same pattern as the animal buttons: each track button is tinted
    # with its own colour (darkened when idle, full colour when it is
    # the selected track), so the choice reads without reading.
    # Track 1 = warm orange (village), track 2 = leaf green (garden).
    track_btn1 = _track_button("🏁 Pista 1 — Vila", Color(0.95, 0.55, 0.15), 1)
    track_row.add_child(track_btn1)
    track_btn2 = _track_button("🌳 Pista 2 — Jardim", Color(0.25, 0.75, 0.3), 2)
    track_row.add_child(track_btn2)
    # Character preview: the chosen kart in THREE-QUARTER view, so
    # the child sees the animal's FACE and picks by looking, not
    # by reading. Rendered live in its own little viewport.
    # POLISH: the preview was small (380x230) and dark, and the kart
    # filled only a third of it — the face was unreadable. Now it is
    # much bigger (560x300) with a closer camera and brighter lights,
    # so the driver fills the frame and the child picks by the face.
    var preview_box := SubViewportContainer.new()
    preview_box.custom_minimum_size = Vector2(560, 210)
    preview_box.stretch = true
    vb.add_child(preview_box)
    preview_viewport = SubViewport.new()
    preview_viewport.size = Vector2i(560, 210)
    preview_viewport.transparent_bg = true
    preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    preview_viewport.own_world_3d = true
    preview_box.add_child(preview_viewport)
    preview_root = Node3D.new()
    preview_viewport.add_child(preview_root)
    var pv_env := WorldEnvironment.new()
    var pv_env_res := Environment.new()
    pv_env_res.background_mode = Environment.BG_CLEAR_COLOR
    pv_env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    pv_env_res.ambient_light_color = Color(1, 1, 1)
    pv_env_res.ambient_light_energy = 1.0
    pv_env_res.glow_enabled = true
    pv_env_res.glow_intensity = 0.3
    pv_env.environment = pv_env_res
    preview_root.add_child(pv_env)
    var pv_light := DirectionalLight3D.new()
    pv_light.rotation = Vector3(-0.7, -0.5, 0)
    pv_light.light_energy = 2.1
    preview_root.add_child(pv_light)
    var pv_fill := DirectionalLight3D.new()
    pv_fill.rotation = Vector3(-0.5, 2.2, 0)
    pv_fill.light_energy = 1.0
    pv_fill.shadow_enabled = false
    preview_root.add_child(pv_fill)
    var pv_rim := DirectionalLight3D.new()
    pv_rim.rotation = Vector3(-0.4, 0.6, 0)
    pv_rim.light_energy = 0.7
    pv_rim.shadow_enabled = false
    preview_root.add_child(pv_rim)
    var pv_ground := MeshInstance3D.new()
    var pv_disc := CylinderMesh.new()
    pv_disc.top_radius = 2.2
    pv_disc.bottom_radius = 2.2
    pv_disc.height = 0.08
    pv_ground.mesh = pv_disc
    pv_ground.position = Vector3(0, 0.0, 0)
    pv_ground.material_override = KartFactoryScript.mat(Color(0.35, 0.6, 0.3), 1.0)
    preview_root.add_child(pv_ground)
    var pv_cam := Camera3D.new()
    pv_cam.position = Vector3(2.4, 1.55, -3.1)
    pv_cam.fov = 38.0
    pv_cam.current = true
    preview_root.add_child(pv_cam)
    pv_cam.look_at(Vector3(0, 0.55, 0), Vector3.UP)
    _build_preview(selected_animal)
    var note := _big_label("💛 Aviso aos pais: corrida calma, devagar e sem sustos.\nO modo assistir deixa a corrida rolar sozinha —\npeguem o manete ou o teclado quando quiserem guiar.", 18, Color(1, 1, 1))
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    vb.add_child(note)
    var go := _big_button("▶ Começar a corrida")
    go.custom_minimum_size = Vector2(320, 56)
    go.add_theme_font_size_override("font_size", 26)
    go.pressed.connect(_start_countdown)
    vb.add_child(go)
    var watch := _big_button("👀 Só assistir")
    watch.custom_minimum_size = Vector2(320, 56)
    watch.add_theme_font_size_override("font_size", 26)
    watch.pressed.connect(_start_countdown)
    vb.add_child(watch)

func _build_podium() -> void:
    podium_panel = Control.new()
    podium_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
    podium_panel.visible = false
    ui_layer.add_child(podium_panel)
    var dim := ColorRect.new()
    dim.color = Color(0.05, 0.15, 0.3, 0.55)
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    podium_panel.add_child(dim)
    var vb := _centered_vbox(podium_panel, 720)
    var title := _big_label("🏆 Fim da corrida!", 48, Color(1, 0.85, 0.2))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    vb.add_child(title)
    # POLISH: the old podium was one plain text label — every place
    # looked the same and the confetti never showed. Now each place
    # is its own row: big medal, big driver emblem, name in the
    # driver's kart colour, and a coloured panel (gold / silver /
    # bronze for 1-3, dark for the rest), with a "VOCÊ" chip on the
    # player's row. Rows are built in _show_podium().
    podium_rows = VBoxContainer.new()
    podium_rows.add_theme_constant_override("separation", 8)
    podium_rows.alignment = BoxContainer.ALIGNMENT_CENTER
    vb.add_child(podium_rows)
    var again := _big_button("🔄 Correr de novo")
    again.pressed.connect(_on_race_again)
    vb.add_child(again)
    var change := _big_button("🐾 Trocar bichinho")
    change.pressed.connect(_on_change_animal)
    vb.add_child(change)
    # POLISH FIX: confetti is a 3D particle node — it was parented
    # to the podium Control, where 3D particles never render, so
    # the old podium had no confetti at all. It now lives in the
    # 3D world, above the player's kart, and is gentle: fewer
    # pieces, slow fall, pastel colours via a gradient.
    confetti = CPUParticles3D.new()
    confetti.amount = 90
    confetti.lifetime = 5.0
    confetti.one_shot = false
    confetti.explosiveness = 0.0
    confetti.direction = Vector3(0, -1, 0)
    confetti.spread = 20.0
    confetti.gravity = Vector3(0, -1.6, 0)
    confetti.initial_velocity_min = 0.5
    confetti.initial_velocity_max = 1.5
    confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    confetti.emission_box_extents = Vector3(10, 1, 10)
    confetti.position = Vector3(0, 16, 0)
    confetti.emitting = false
    var ramp := Gradient.new()
    ramp.set_color(0, Color(1, 0.85, 0.3))
    ramp.add_point(0.5, Color(0.95, 0.55, 0.6))
    ramp.add_point(1.0, Color(0.55, 0.75, 0.95))
    confetti.color_ramp = ramp
    # CPUParticles3D draws nothing without a mesh — the old
    # confetti had none, so even after moving it into the 3D world
    # it would still be invisible. (CPUParticles3D uses `mesh`, not
    # GPUParticles3D's draw_pass_1.) Small bright quads now.
    var confetti_mesh := BoxMesh.new()
    confetti_mesh.size = Vector3(0.28, 0.02, 0.28)
    # Unshaded white material so the colour ramp (gold/pink/blue)
    # shows bright instead of the default grey shading, which read
    # as dark specks against the sky.
    var confetti_mat := StandardMaterial3D.new()
    confetti_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    confetti_mat.albedo_color = Color(1, 1, 1)
    confetti_mesh.material = confetti_mat
    confetti.mesh = confetti_mesh
    add_child(confetti)

func _build_pause() -> void:
    pause_panel = Control.new()
    pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
    pause_panel.visible = false
    ui_layer.add_child(pause_panel)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.5)
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    pause_panel.add_child(dim)
    var vb := _centered_vbox(pause_panel, 520)
    var t := _big_label("⏸ Pausa", 48, Color(1, 1, 1))
    t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vb.add_child(t)
    var resume := _big_button("▶ Continuar")
    resume.pressed.connect(_on_pause)
    vb.add_child(resume)
    var quit := _big_button("🏠 Voltar ao início")
    quit.pressed.connect(_show_menu)
    vb.add_child(quit)

# ---------------------------------------------------------------- flow

func _show_menu() -> void:
    state = State.MENU
    hud.visible = false
    podium_panel.visible = false
    pause_panel.visible = false
    menu_panel.visible = true
    get_tree().paused = false
    if confetti:
        confetti.emitting = false
    _place_racers_at_start()
    _update_camera(0.0)

func _build_preview(animal: String) -> void:
    if preview_root == null:
        return
    if preview_kart != null:
        preview_kart.queue_free()
        preview_kart = null
    var number := 1
    for i in range(RACER_DEFS.size()):
        if RACER_DEFS[i][0] == animal:
            number = RACER_DEFS[i][1]
    preview_kart = KartFactoryScript.build_kart(animal, number)
    # Three-quarter FRONT view: the nose (and the driver's face)
    # points toward the camera, turned just enough to show the
    # kart's side too. (0.5 turned the face away from the camera.)
    preview_kart.rotation.y = -0.55
    preview_root.add_child(preview_kart)

func _on_select_animal(animal: String) -> void:
    selected_animal = animal
    _build_preview(animal)
    # move the player kart to the chosen animal (first racer slot)
    for i in range(racers.size()):
        if racers[i]["animal"] == animal:
            player_index = i
            break
    _toast("Você escolheu: " + str(KartFactoryScript.ANIMALS[animal]["name"]))

func _start_countdown() -> void:
    menu_panel.visible = false
    podium_panel.visible = false
    hud.visible = true
    state = State.COUNTDOWN
    countdown_t = 0.0
    countdown_shown = ""
    player_stars = 0
    race_time = 0.0
    finished_order.clear()
    auto_mode = true
    _place_racers_at_start()
    for it in items:
        it["taken"] = false
        it["node"].visible = true
    _update_mode_label()

func _on_race_again() -> void:
    _start_countdown()

func _on_change_animal() -> void:
    _show_menu()

func _on_toggle_auto() -> void:
    if state != State.RACE:
        return
    auto_mode = not auto_mode
    _update_mode_label()
    _toast("👀 Só assistindo" if auto_mode else "🎮 Você está guiando!")

func _on_pause() -> void:
    if state == State.PAUSED:
        state = state_before_pause
        pause_panel.visible = false
        get_tree().paused = false
    elif state == State.RACE or state == State.COUNTDOWN:
        state_before_pause = state
        state = State.PAUSED
        pause_panel.visible = true
        get_tree().paused = true

func _update_mode_label() -> void:
    mode_label.text = "👀 Só assistindo — aperte Espaço para guiar" if auto_mode else "🎮 Você está guiando — Espaço volta a assistir"

func _toast(text: String) -> void:
    toast_label.text = text

func _player() -> Dictionary:
    return racers[player_index]

func _rank_of(r: Dictionary) -> int:
    var rank := 1
    for other in racers:
        if _total_progress(other) > _total_progress(r):
            rank += 1
    return rank

# ---------------------------------------------------------------- race

func _process(delta: float) -> void:
    if state == State.MENU:
        _update_camera(delta)
        return
    if state == State.COUNTDOWN:
        countdown_t += delta
        var step := int(countdown_t)
        var label := ""
        if step == 0:
            label = "3"
        elif step == 1:
            label = "2"
        elif step == 2:
            label = "1"
        elif step >= 3:
            label = "VAI! 🏁"
        if label != countdown_shown:
            countdown_shown = label
            countdown_label.text = label
        if countdown_t >= 3.6:
            countdown_label.text = ""
            state = State.RACE
            race_time = 0.0
        _update_camera(delta)
        return
    if state == State.RACE:
        race_time += delta
        _handle_input(delta)
        _update_racers(delta)
        _update_items(delta)
        _update_hud()
        _update_camera(delta)
        _check_finish()
        return
    if state == State.PODIUM:
        _update_camera(delta)
        return

func _handle_input(_delta: float) -> void:
    var steer := Input.get_axis("steer_left", "steer_right")
    var joy_steer := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
    if absf(joy_steer) > 0.25:
        steer = joy_steer
    var throttle := Input.is_action_pressed("accelerate")
    var braking := Input.is_action_pressed("brake")
    if Input.is_action_just_pressed("toggle_auto"):
        _on_toggle_auto()
    if Input.is_action_just_pressed("pause_game"):
        _on_pause()
    # Any real driving input hands control to the player.
    if absf(steer) > 0.25 or throttle or braking:
        if auto_mode:
            auto_mode = false
            _update_mode_label()
            _toast("🎮 Você está guiando!")
        last_input_time = race_time
    elif not auto_mode and race_time - last_input_time > 8.0:
        # Nobody is driving for a while: gently go back to watching.
        auto_mode = true
        _update_mode_label()
        _toast("👀 Voltou a assistir sozinho")
    var p: Dictionary = _player()
    if auto_mode:
        p["steer_input"] = 0.0
        p["throttle_input"] = true
        p["brake_input"] = false
    else:
        # INVERTED-CONTROLS FIX: Input.get_axis("steer_left",
        # "steer_right") is -1 for left / +1 for right, and the joypad
        # left stick is the same (-1 left, +1 right). But the kart's
        # lateral coordinate is track.lateral_at(), which points to
        # the kart's LEFT, not its right: lateral_at() returns
        # (tan.z, 0, -tan.x), i.e. minus the camera's right vector
        # (forward x up). _update_racers() adds steer to "lateral",
        # so a raw +1 (right) used to move the kart toward screen
        # left — left key went right, right key went left, exactly
        # as Bruno reported. Negating here makes left = screen left
        # and right = screen right from the behind-kart camera.
        # AI steering is untouched: it is computed directly in
        # lateral coordinates, so it stays self-consistent.
        p["steer_input"] = -steer
        p["throttle_input"] = throttle
        p["brake_input"] = braking

func _update_racers(delta: float) -> void:
    for i in range(racers.size()):
        var r: Dictionary = racers[i]
        if r["finished"]:
            continue
        var is_player := (i == player_index)
        var target: float = r["target_speed"]
        var steer := 0.0
        if is_player and not auto_mode:
            steer = float(r.get("steer_input", 0.0))
            if bool(r.get("throttle_input", false)):
                target = MAX_SPEED
            elif bool(r.get("brake_input", false)):
                target = 0.0
            else:
                target = CRUISE_SPEED
        else:
            # AI / auto: steer gently toward its lane, wobble slowly.
            var lane_target: float = r["lane"] + sin(race_time * 0.25 + r["wobble_phase"]) * 1.5
            steer = clamp((lane_target - r["lateral"]) * 0.12, -1.0, 1.0)
        if race_time < r["slow_until"]:
            target = target * 0.55
        if race_time < r["turbo_until"]:
            target = TURBO_SPEED
        # gentle accel / brake
        if r["speed"] < target:
            r["speed"] = minf(target, r["speed"] + ACCEL * delta)
        else:
            r["speed"] = maxf(target, r["speed"] - BRAKE * delta)
        r["steer_last"] = steer
        r["lateral"] = clamp(r["lateral"] + steer * STEER_LATERAL * delta, -5.5, 5.5)
        r["dist"] += r["speed"] * delta
        if r["dist"] >= track.total_length:
            r["dist"] -= track.total_length
            r["lap"] += 1
            if r["lap"] > TOTAL_LAPS and not r["finished"]:
                r["finished"] = true
                r["finish_time"] = race_time
                finished_order.append(r)
                if is_player:
                    _toast("🏁 Você terminou!")
        _update_racer_node(r)

func _update_items(delta: float) -> void:
    var p: Dictionary = _player()
    var p_prog := _total_progress(p)
    for it in items:
        var node: Node3D = it["node"]
        if it["taken"]:
            it["respawn"] -= delta
            if it["respawn"] <= 0.0:
                it["taken"] = false
                node.visible = true
            continue
        # slow spin for stars/boxes only — calm, one turn every ~6 s
        if it["kind"] == "star" or it["kind"] == "box":
            node.rotation.y += delta * 1.0
        var item_prog: float = it["dist"] + (p["lap"] - 1) * track.total_length
        # item is on the current lap's stretch near the player
        var along := fposmod(it["dist"] - fposmod(p["dist"], track.total_length), track.total_length)
        if along > track.total_length * 0.5:
            along -= track.total_length
        if absf(along) < 2.5 and absf(float(it["lateral"]) - p["lateral"]) < 2.2:
            _collect_item(it, p)
    # turbo / slow timers are checked in _update_racers via race_time

func _collect_item(it: Dictionary, p: Dictionary) -> void:
    var kind: String = it["kind"]
    if kind == "star":
        player_stars += 1
        _toast("⭐ Estrela! Você tem " + str(player_stars))
    elif kind == "box":
        player_stars += 1
        p["turbo_until"] = race_time + 2.0
        _toast("🎁 Surpresa! Turbo suave + estrela!")
    elif kind == "turbo":
        p["turbo_until"] = race_time + 2.0
        _toast("⚡ Turbo!")
    elif kind == "puddle" or kind == "banana":
        p["slow_until"] = race_time + 1.2
        _toast("💧 Opa, devagarzinho..." if kind == "puddle" else "🍌 Uma banana! Devagar...")
    it["taken"] = true
    it["respawn"] = 6.0
    it["node"].visible = false

func _update_hud() -> void:
    var p: Dictionary = _player()
    var rank := _rank_of(p)
    var suffix := "º"
    pos_label.text = str(rank) + suffix
    lap_label.text = "Volta " + str(mini(p["lap"], TOTAL_LAPS)) + "/" + str(TOTAL_LAPS)
    star_label.text = "⭐ " + str(player_stars)
    var dots: Array = []
    for r in racers:
        dots.append({"pos": Vector2(r["node"].position.x, r["node"].position.z),
                     "color": r["color"], "is_player": r == p})
    minimap.racer_dots = dots
    minimap.queue_redraw()

func _check_finish() -> void:
    var p: Dictionary = _player()
    if p["finished"] and state == State.RACE:
        # Wait until most racers finish, or 12 s after the player.
        var done := finished_order.size() >= 6 or race_time - float(p["finish_time"]) > 12.0
        if done:
            _show_podium()

func _show_podium() -> void:
    state = State.PODIUM
    hud.visible = false
    # order: finished first by time, then by progress
    var order: Array = racers.duplicate()
    order.sort_custom(func(a, b):
        if a["finished"] and b["finished"]:
            return a["finish_time"] < b["finish_time"]
        if a["finished"]:
            return true
        if b["finished"]:
            return false
        return _total_progress(a) > _total_progress(b)
    )
    # Rebuild the podium rows (clear the old ones first).
    for child in podium_rows.get_children():
        child.queue_free()
    var medals := ["🥇", "🥈", "🥉"]
    var place_cols := [
        Color(0.85, 0.65, 0.15, 0.9), Color(0.65, 0.68, 0.72, 0.9),
        Color(0.7, 0.45, 0.25, 0.9), Color(0.12, 0.16, 0.28, 0.85),
    ]
    for i in range(order.size()):
        var r: Dictionary = order[i]
        var medal: String = medals[i] if i < 3 else str(i + 1) + "º"
        var emblem: String = str(KartFactoryScript.ANIMALS[r["animal"]]["emblem"])
        var kart_col: Color = r["color"]
        # PanelContainer draws the coloured panel; the HBox inside
        # holds medal / emblem / name / chip in a row.
        var row := PanelContainer.new()
        row.custom_minimum_size = Vector2(620, 52 if i < 3 else 44)
        var bg := StyleBoxFlat.new()
        bg.bg_color = place_cols[i] if i < 3 else place_cols[3]
        bg.corner_radius_top_left = 10
        bg.corner_radius_top_right = 10
        bg.corner_radius_bottom_left = 10
        bg.corner_radius_bottom_right = 10
        if r == _player():
            bg.border_color = Color(1, 0.85, 0.2)
            bg.set_border_width_all(4)
        row.add_theme_stylebox_override("panel", bg)
        var inner := HBoxContainer.new()
        inner.add_theme_constant_override("separation", 12)
        inner.alignment = BoxContainer.ALIGNMENT_CENTER
        row.add_child(inner)
        var medal_l := _big_label(medal, 36 if i < 3 else 28, Color(1, 1, 1))
        inner.add_child(medal_l)
        var emblem_l := _big_label(emblem, 36 if i < 3 else 28, Color(1, 1, 1))
        inner.add_child(emblem_l)
        var name_l := _big_label(str(r["name"]) + "  (kart " + "%02d" % r["number"] + ")", 30 if i < 3 else 26, Color(1, 1, 1))
        inner.add_child(name_l)
        # A small kart-colour chip, so the row matches the kart
        # the child just watched on the track.
        var chip := ColorRect.new()
        chip.color = kart_col
        chip.custom_minimum_size = Vector2(26, 26)
        inner.add_child(chip)
        if r == _player():
            var you_l := _big_label("← VOCÊ!", 26, Color(1, 0.85, 0.2))
            inner.add_child(you_l)
        podium_rows.add_child(row)
    podium_panel.visible = true
    if confetti:
        # 8 m above the kart, not 16: at 16 the pieces fell outside
        # the podium camera's view in most finish framings (they
        # only showed in one capture). At 8 they drift down around
        # the karts the child is looking at.
        confetti.position = Vector3(_player()["node"].position.x, 8, _player()["node"].position.z)
        confetti.emitting = true

# ---------------------------------------------------------------- camera

func _update_camera(_delta: float) -> void:
    var p: Dictionary = _player()
    var node: Node3D = p["node"]
    var tan: Vector3 = track.tangent_at(p["dist"])
    var look: Vector3 = track.point_at(p["dist"] + 20.0)
    # GRAPHICS ROUND: back 9.2 kept the kart small on screen —
    # a big part of "same as the browser". Back 7.6 / up 4.6 with
    # fov 50 fills the frame with the glossy kart + driver. Lerp
    # 0.18 (was 0.08) so the camera settles in ~0.5 s at 60 fps
    # instead of trailing the kart for seconds.
    var desired := node.position - tan * 7.6 + Vector3(0, 4.6, 0)
    camera.position = camera.position.lerp(desired, 0.18)
    camera.look_at(look + Vector3(0, 1.0, 0), Vector3.UP)
    if sun:
        sun.position = node.position + Vector3(40, 80, 20)
