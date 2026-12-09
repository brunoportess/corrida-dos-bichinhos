extends Node3D

## Corrida dos Bichinhos — Windows (Godot 4.7.2)
## Slow, low-stimulus race for a 3-year-old, with Mario Kart 8 &
## PAW Patrol: Grand Prix visual polish.

const RaceTrackScript := preload("res://scripts/track.gd")
const Track2Script := preload("res://scripts/track2.gd")
const Track3Script := preload("res://scripts/track3.gd")
const KartFactoryScript := preload("res://scripts/kart_factory.gd")
const WorldBuilderScript := preload("res://scripts/world.gd")
const MinimapScript := preload("res://scripts/minimap.gd")
const ToyMaterialsScript := preload("res://scripts/toy_materials.gd")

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

class BoostGaugeControl extends Control:
	var stars := 0
	var turbo_active := false
	var turbo_ratio := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(156, 156)

	func _draw() -> void:
		var center := Vector2(78, 82)
		var outer_r := 64.0
		var inner_r := 44.0
		var segments := 10
		var start_ang := PI * 0.72
		var sweep := PI * 1.48
		var filled := segments if turbo_active else mini(stars, segments)

		# Outer backing halo
		draw_circle(center, 41.0, Color(0.06, 0.12, 0.26, 0.85))
		draw_arc(center, 41.0, 0, TAU, 32, Color(0.28, 0.72, 1.0, 0.92), 3.0)

		for i in range(segments):
			var t0 := float(i) / float(segments)
			var t1 := float(i + 0.78) / float(segments)
			var a0 := start_ang + t0 * sweep
			var a1 := start_ang + t1 * sweep
			var pts := PackedVector2Array([
				center + Vector2(cos(a0), sin(a0)) * inner_r,
				center + Vector2(cos(a0), sin(a0)) * outer_r,
				center + Vector2(cos(a1), sin(a1)) * outer_r,
				center + Vector2(cos(a1), sin(a1)) * inner_r,
			])
			var col := Color(0.14, 0.22, 0.36, 0.70)
			if turbo_active:
				col = Color(1.0, 0.56, 0.12, 0.98) if i % 2 == 0 else Color(1.0, 0.88, 0.22, 0.98)
			elif i < filled:
				col = Color(0.22, 0.78, 1.0, 0.96) if i < 6 else Color(1.0, 0.82, 0.18, 0.98)
			draw_colored_polygon(pts, col)
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.05, 0.08, 0.16, 0.85), 1.6)

		var badge_col := Color(1.0, 0.62, 0.12) if turbo_active else Color(0.18, 0.54, 0.94)
		draw_circle(center, 27.0, badge_col)
		draw_arc(center, 27.0, 0, TAU, 24, Color(1, 1, 1, 0.95), 2.5)

var track  # RaceTrack, Track2, or Track3
var track1: RaceTrack
var track2: Track2
var track3: Track3
var world_root: Node3D
var road_container: RoadContainer
var selected_track := 1
var track_buttons: Dictionary = {}
var animal_buttons: Dictionary = {}
var state: int = State.MENU
var state_before_pause: int = State.RACE
var selected_animal := "dog"
var auto_mode := true
var countdown_t := 0.0
var countdown_shown := ""
var race_time := 0.0
var anim_time := 0.0
var last_input_time := 0.0
var player_stars := 0
var finished_order: Array = []

var racers: Array = []
var player_index := 0
var items: Array = []
var confetti: CPUParticles3D
var pickup_burst: CPUParticles3D
var bobber_base_y: Array = []

@onready var camera: Camera3D = $Camera3D
@onready var sun: DirectionalLight3D = $Sun
@onready var world_env: WorldEnvironment = $WorldEnvironment

var ui_layer: CanvasLayer
var hud: CanvasLayer
var pos_label: Label
var lap_label: Label
var gauge_ctrl: BoostGaugeControl
var gauge_star_label: Label
var mode_pill: Button
var callout_panel: PanelContainer
var callout_emblem: Label
var callout_title: Label
var callout_msg: Label
var callout_timer := 0.0
var countdown_label: Label
var minimap: RaceMinimap
var menu_panel: Control
var menu_start_btn: Button
var podium_panel: Control
var podium_rows: VBoxContainer
var podium_again_btn: Button
var pause_panel: Control
var pause_resume_btn: Button
var preview_viewport: SubViewport
var preview_root: Node3D
var preview_kart: Node3D

# ---------------------------------------------------------------- world & atmosphere

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.10
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.86, 0.88, 0.90)
	env.ambient_light_sky_contribution = 0.42
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.06
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.34
	env.glow_strength = 0.95
	env.glow_bloom = 0.14
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.05
	env.ssao_power = 1.5
	env.ssao_detail = 0.6
	env.ssil_enabled = true
	env.ssil_radius = 2.0
	env.ssil_intensity = 0.65
	env.fog_enabled = true
	world_env.environment = env

	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 280.0
	sun.rotation = Vector3(-0.68, -0.52, 0)
	_apply_track_atmosphere(selected_track)

func _apply_track_atmosphere(idx: int) -> void:
	if world_env == null or world_env.environment == null:
		return
	var env: Environment = world_env.environment
	var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
	if idx == 1:
		sky_mat.sky_top_color = Color(0.14, 0.44, 0.96)
		sky_mat.sky_horizon_color = Color(0.44, 0.74, 1.0)
		sky_mat.ground_bottom_color = Color(0.26, 0.48, 0.24)
		sky_mat.ground_horizon_color = Color(0.58, 0.78, 0.96)
		env.fog_light_color = Color(0.72, 0.85, 0.99)
		env.fog_density = 0.00022
		env.ssr_enabled = false
		sun.light_color = Color(1.0, 0.94, 0.80)
		sun.light_energy = 1.65
	elif idx == 2:
		sky_mat.sky_top_color = Color(0.12, 0.48, 0.98)
		sky_mat.sky_horizon_color = Color(0.48, 0.80, 1.0)
		sky_mat.ground_bottom_color = Color(0.22, 0.48, 0.26)
		sky_mat.ground_horizon_color = Color(0.56, 0.80, 0.94)
		env.fog_light_color = Color(0.74, 0.88, 0.96)
		env.fog_density = 0.00020
		env.ssr_enabled = false
		sun.light_color = Color(1.0, 0.95, 0.78)
		sun.light_energy = 1.70
	else:
		# Deep alpine cobalt sky matching PAW Patrol snow track
		sky_mat.sky_top_color = Color(0.05, 0.16, 0.48)
		sky_mat.sky_horizon_color = Color(0.30, 0.56, 0.92)
		sky_mat.ground_bottom_color = Color(0.62, 0.78, 0.96)
		sky_mat.ground_horizon_color = Color(0.58, 0.78, 0.98)
		env.fog_light_color = Color(0.68, 0.82, 0.98)
		env.fog_density = 0.00024
		env.ssr_enabled = true
		env.ssr_max_steps = 32
		sun.light_color = Color(0.98, 0.97, 1.0)
		sun.light_energy = 1.60

func _build_world() -> void:
	if world_root != null and is_instance_valid(world_root):
		world_root.free()
		world_root = null
	bobber_base_y.clear()
	world_root = Node3D.new()
	world_root.name = "World"
	world_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world_root)
	_apply_track_atmosphere(selected_track)
	if selected_track == 2:
		track = track2
		road_container = track2.build_road(world_root)
		track2.build(world_root)
		WorldBuilderScript.build_track2(world_root, track2)
	elif selected_track == 3:
		track = track3
		road_container = null
		track3.build(world_root)
		WorldBuilderScript.build_track3(world_root, track3)
	else:
		track = track1
		road_container = null
		track1.build(world_root)
		WorldBuilderScript.build(world_root, track1)

	if world_root.has_meta("animated_bobbers"):
		for b in world_root.get_meta("animated_bobbers"):
			bobber_base_y.append((b as Node3D).position.y)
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
	for tid in track_buttons.keys():
		(track_buttons[tid] as Button).button_pressed = (tid == selected_track)
	var names := {1: "Pista 1 — Vila", 2: "Pista 2 — Jardim", 3: "Pista 3 — Neve"}
	_toast(names.get(selected_track, "Pista"))

func _on_select_track(idx: int) -> void:
	_switch_track(idx)

func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	track1 = RaceTrackScript.new()
	print("Track 1 check: ", track1.check_no_overlap())
	track2 = Track2Script.new()
	print("Track 2 check: ", track2.check_no_overlap())
	track3 = Track3Script.new()
	print("Track 3 check: ", track3.check_no_overlap())

	_setup_environment()
	_build_world()
	camera.fov = 50.0
	_build_racers()
	_build_items()
	_build_pickup_burst()

	ui_layer = CanvasLayer.new()
	ui_layer.name = "UI"
	ui_layer.layer = 2
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	_build_hud()
	_build_menu()
	_build_podium()
	_build_pause()
	_show_menu()
	_place_racers_at_start()

func _build_pickup_burst() -> void:
	pickup_burst = CPUParticles3D.new()
	pickup_burst.amount = 22
	pickup_burst.lifetime = 0.55
	pickup_burst.one_shot = true
	pickup_burst.explosiveness = 0.92
	pickup_burst.direction = Vector3(0, 1, 0)
	pickup_burst.spread = 70.0
	pickup_burst.gravity = Vector3(0, -3.5, 0)
	pickup_burst.initial_velocity_min = 3.0
	pickup_burst.initial_velocity_max = 6.0
	pickup_burst.emitting = false
	var sm := SphereMesh.new()
	sm.radius = 0.14; sm.height = 0.28
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.90, 0.28)
	sm.material = m
	pickup_burst.mesh = sm
	pickup_burst.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(pickup_burst)

# ---------------------------------------------------------------- racers

func _build_racers() -> void:
	for i in range(RACER_DEFS.size()):
		var animal: String = RACER_DEFS[i][0]
		var number: int = RACER_DEFS[i][1]
		var node: Node3D = KartFactoryScript.build_kart(animal, number)
		node.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(node)
		var info: Dictionary = KartFactoryScript.ANIMALS[animal]
		racers.append({
			"animal": animal, "name": info["name"], "number": number,
			"emblem": info["emblem"], "node": node, "color": info["kart"],
			"dist": 0.0, "lateral": 0.0, "speed": 0.0,
			"target_speed": CRUISE_SPEED * randf_range(0.88, 1.0),
			"lane": randf_range(-4.0, 4.0),
			"wobble_phase": randf_range(0, TAU),
			"lap": 1, "finished": false, "finish_time": 0.0,
			"slow_until": 0.0, "turbo_until": 0.0, "steer_last": 0.0,
		})

func _place_racers_at_start() -> void:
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
		r["slow_until"] = 0.0
		r["turbo_until"] = 0.0
		r["steer_last"] = 0.0
		_update_racer_node(r)

func _update_racer_node(r: Dictionary) -> void:
	var node: Node3D = r["node"]
	var c: Vector3 = track.point_at(r["dist"])
	var lat: Vector3 = track.lateral_at(r["dist"])
	var tan: Vector3 = track.tangent_at(r["dist"])
	node.position = c + lat * r["lateral"] + Vector3(0, 0.05, 0)
	var yaw := atan2(-tan.x, -tan.z)
	var slope_pitch := asin(clampf(tan.y, -0.45, 0.45))
	node.rotation = Vector3(slope_pitch, yaw, 0.0)

	var steer := clampf(float(r.get("steer_last", 0.0)), -1.0, 1.0)
	var is_turbo := (state == State.RACE and race_time < float(r["turbo_until"]))

	if node.has_meta("wheels"):
		var ang := -float(r["dist"]) / 0.43
		for w in node.get_meta("wheels"):
			(w as Node3D).rotation.x = ang

	if node.has_meta("front_wheels"):
		for fw in node.get_meta("front_wheels"):
			(fw as Node3D).rotation.y = lerpf((fw as Node3D).rotation.y, steer * 0.36, 0.25)

	if node.has_meta("body_tilt"):
		var bt: Node3D = node.get_meta("body_tilt")
		bt.rotation.z = lerpf(bt.rotation.z, steer * 0.08, 0.16)
		bt.rotation.x = lerpf(bt.rotation.x, 0.045 if is_turbo else 0.0, 0.15)

	if node.has_meta("driver"):
		var drv: Node3D = node.get_meta("driver")
		drv.rotation.y = lerpf(drv.rotation.y, steer * 0.22, 0.18)

	if node.has_meta("scarf"):
		var sc: Node3D = node.get_meta("scarf")
		sc.rotation.y = sin(anim_time * 9.0 + float(r["wobble_phase"])) * 0.18

	if node.has_meta("ears"):
		var ears: Array = node.get_meta("ears")
		var bases: Array = node.get_meta("ear_base")
		var sway := steer * 0.22
		var bob := sin(anim_time * 1.8 + float(r["wobble_phase"])) * 0.04
		for ei in range(ears.size()):
			var ear: Node3D = ears[ei]
			var base: Vector3 = bases[ei]
			ear.rotation = Vector3(base.x, base.y, base.z + sway + bob)

	if node.has_meta("boost_fx"):
		for bf in node.get_meta("boost_fx"):
			(bf as CPUParticles3D).emitting = is_turbo

	if node.has_meta("dust_fx"):
		var moving := (state == State.RACE and float(r["speed"]) > 4.0)
		for df in node.get_meta("dust_fx"):
			(df as CPUParticles3D).emitting = moving

func _total_progress(r: Dictionary) -> float:
	return (r["lap"] - 1) * track.total_length + fposmod(r["dist"], track.total_length)

# ---------------------------------------------------------------- items

func _make_star_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer := 0.92
	var inner := 0.40
	var pts: Array[Vector3] = []
	for i in range(10):
		var ang := -PI / 2.0 + i * PI / 5.0
		var rad := outer if i % 2 == 0 else inner
		pts.append(Vector3(cos(ang) * rad, sin(ang) * rad, 0))
	for i in range(10):
		var a := pts[i]
		var b := pts[(i + 1) % 10]
		st.add_vertex(Vector3(0, 0, -0.14))
		st.add_vertex(a + Vector3(0, 0, -0.14))
		st.add_vertex(b + Vector3(0, 0, -0.14))
		st.add_vertex(Vector3(0, 0, 0.14))
		st.add_vertex(b + Vector3(0, 0, 0.14))
		st.add_vertex(a + Vector3(0, 0, 0.14))
	st.generate_normals()
	return st.commit()

func _build_items() -> void:
	var star_mesh := _make_star_mesh()
	var star_mat := KartFactoryScript.mat(Color(1.0, 0.78, 0.08), 0.25, 0.45, Color(0.95, 0.65, 0.05))
	var star_back_mat := KartFactoryScript.mat(Color(0.75, 0.35, 0.05), 0.45, 0.0)
	var box_mat := ToyMaterialsScript.paint(Color(0.98, 0.56, 0.12))
	var puddle_mat := ToyMaterialsScript.water()
	var banana_mat := ToyMaterialsScript.paint(Color(1.0, 0.88, 0.18))
	var turbo_mat := ToyMaterialsScript.boost_pad()
	var L: float = track.total_length
	var placements := [
		["star", 0.07 * L, -3.0], ["star", 0.14 * L, 3.5], ["star", 0.22 * L, 0.0],
		["star", 0.30 * L, -4.0], ["star", 0.38 * L, 4.0], ["star", 0.46 * L, -2.0],
		["star", 0.54 * L, 2.5], ["star", 0.62 * L, -3.5], ["star", 0.70 * L, 3.0],
		["star", 0.78 * L, 0.0], ["star", 0.86 * L, -3.0], ["star", 0.93 * L, 2.5],
		["box", 0.11 * L, 0.0], ["box", 0.24 * L, -3.5], ["box", 0.36 * L, 3.0],
		["box", 0.50 * L, 0.0], ["box", 0.64 * L, -3.0], ["box", 0.76 * L, 3.5],
		["box", 0.90 * L, -2.0],
		["puddle", 0.19 * L, 2.0], ["puddle", 0.42 * L, -2.5],
		["puddle", 0.68 * L, 1.5], ["puddle", 0.84 * L, -2.0],
		["banana", 0.16 * L, 4.0], ["banana", 0.33 * L, -4.0],
		["banana", 0.58 * L, 2.0], ["banana", 0.81 * L, -3.5],
		["turbo", 0.09 * L, 0.0], ["turbo", 0.27 * L, 0.0],
		["turbo", 0.48 * L, 0.0], ["turbo", 0.66 * L, 0.0], ["turbo", 0.88 * L, 0.0],
	]
	for p in placements:
		var kind: String = p[0]
		var dist: float = p[1]
		var lat: float = p[2]
		var node := Node3D.new()
		var c: Vector3 = track.point_at(dist)
		var l: Vector3 = track.lateral_at(dist)
		var t_dir: Vector3 = track.tangent_at(dist)
		node.position = c + l * lat + Vector3(0, 0.06, 0)
		var iyaw := atan2(-t_dir.x, -t_dir.z)
		var ipitch := asin(clampf(t_dir.y, -0.45, 0.45)) if (kind == "turbo" or kind == "puddle") else 0.0
		node.rotation = Vector3(ipitch, iyaw, 0.0)
		if kind == "star":
			var back := MeshInstance3D.new()
			back.mesh = star_mesh
			back.material_override = star_back_mat
			back.position = Vector3(0, 1.15, 0.18)
			back.scale = Vector3(1.18, 1.18, 1.0)
			node.add_child(back)
			var mi := MeshInstance3D.new()
			mi.mesh = star_mesh
			mi.material_override = star_mat
			mi.position = Vector3(0, 1.15, 0)
			node.add_child(mi)
		elif kind == "box":
			var base := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(1.75, 0.35, 1.75)
			base.mesh = bb
			base.material_override = KartFactoryScript.mat(Color(0.55, 0.25, 0.0), 0.5, 0.0)
			base.position = Vector3(0, 0.35, 0)
			node.add_child(base)
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(1.68, 1.68, 1.68)
			mi.mesh = b
			mi.material_override = box_mat
			mi.position = Vector3(0, 1.15, 0)
			node.add_child(mi)
			var q := Label3D.new()
			q.text = "?"
			q.font_size = 160
			q.pixel_size = 0.01
			q.modulate = Color(1, 1, 1)
			q.outline_size = 14
			q.outline_modulate = Color(0.6, 0.3, 0)
			q.position = Vector3(0, 1.15, -0.88)
			node.add_child(q)
		elif kind == "puddle":
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 1.65; cyl.bottom_radius = 1.65; cyl.height = 0.08
			mi.mesh = cyl
			mi.material_override = puddle_mat
			mi.position = Vector3(0, 0.04, 0)
			mi.scale = Vector3(1.25, 1, 0.9)
			node.add_child(mi)
			for off in [Vector3(1.5, 0.04, 0.5), Vector3(-1.4, 0.04, -0.6), Vector3(0.6, 0.04, -1.1)]:
				var sat := MeshInstance3D.new()
				var sat_c := CylinderMesh.new()
				sat_c.top_radius = 0.55; sat_c.bottom_radius = 0.55; sat_c.height = 0.08
				sat.mesh = sat_c; sat.material_override = puddle_mat; sat.position = off
				node.add_child(sat)
		elif kind == "banana":
			var mi := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.28; tor.outer_radius = 1.05; tor.rings = 12; tor.ring_segments = 10
			mi.mesh = tor; mi.material_override = banana_mat
			mi.position = Vector3(0, 0.35, 0); mi.rotation = Vector3(PI / 2, 0, 0.6)
			node.add_child(mi)
			var mi2 := MeshInstance3D.new()
			var tor2 := TorusMesh.new()
			tor2.inner_radius = 0.22; tor2.outer_radius = 0.8; tor2.rings = 12; tor2.ring_segments = 10
			mi2.mesh = tor2; mi2.material_override = banana_mat
			mi2.position = Vector3(0.9, 0.3, 0.5); mi2.rotation = Vector3(PI / 2, 0, 1.4)
			node.add_child(mi2)
			var stem := MeshInstance3D.new()
			var stem_c := CylinderMesh.new()
			stem_c.top_radius = 0.09; stem_c.bottom_radius = 0.09; stem_c.height = 0.35
			stem.mesh = stem_c; stem.material_override = KartFactoryScript.mat(Color(0.4, 0.25, 0.1), 0.9)
			stem.position = Vector3(0.55, 0.45, 0.35); stem.rotation = Vector3(0, 0, 0.7)
			node.add_child(stem)
		elif kind == "turbo":
			var pad := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(5.2, 0.08, 3.6)
			pad.mesh = b
			pad.material_override = turbo_mat
			pad.position = Vector3(0, 0.05, 0)
			node.add_child(pad)
		add_child(node)
		items.append({
			"node": node, "base_y": node.position.y,
			"kind": kind, "dist": dist, "lateral": lat,
			"taken": false, "respawn": 0.0,
		})

# ---------------------------------------------------------------- UI helpers

func _big_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.12, 0.95))
	l.add_theme_constant_override("outline_size", 8)
	return l

func _arcade_style(bg: Color, border := Color(1, 1, 1, 0.92), radius := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.shadow_color = Color(0.02, 0.04, 0.10, 0.55)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	return sb

func _arcade_button(text: String, bg: Color, min_size := Vector2(280, 56), font_size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_stylebox_override("normal", _arcade_style(bg))
	b.add_theme_stylebox_override("hover", _arcade_style(bg.lightened(0.14)))
	b.add_theme_stylebox_override("pressed", _arcade_style(bg.darkened(0.12), Color(1, 0.9, 0.25)))
	var focus_sb := _arcade_style(bg.lightened(0.16), Color(1.0, 0.92, 0.22))
	focus_sb.set_border_width_all(5)
	b.add_theme_stylebox_override("focus", focus_sb)
	return b

func _centered_vbox(parent: Control, min_width: float) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(min_width, 0)
	vb.add_theme_constant_override("separation", 8)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(vb)
	return vb

# ---------------------------------------------------------------- HUD / Menu / Podium

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	hud.layer = 1
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)

	# Top-right: PAW Patrol GP style huge Rank + Lap pill
	var tr_box := VBoxContainer.new()
	tr_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_box.position = Vector2(-210, 12)
	tr_box.custom_minimum_size = Vector2(186, 0)
	tr_box.add_theme_constant_override("separation", 2)
	hud.add_child(tr_box)

	pos_label = _big_label("1º", 76, Color(1.0, 0.85, 0.16))
	pos_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr_box.add_child(pos_label)

	var lap_pill := PanelContainer.new()
	lap_pill.add_theme_stylebox_override("panel", _arcade_style(Color(0.08, 0.18, 0.38, 0.88), Color(0.32, 0.76, 1.0, 0.9), 12))
	tr_box.add_child(lap_pill)
	lap_label = _big_label("🏁 1/2", 26, Color(1, 1, 1))
	lap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lap_pill.add_child(lap_label)

	# Top-center: Sleek clickable Mode Pill
	var top_c := CenterContainer.new()
	top_c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_c.position = Vector2(0, 14)
	hud.add_child(top_c)
	mode_pill = _arcade_button("👀 Só assistindo (Espaço)", Color(0.12, 0.44, 0.86, 0.92), Vector2(360, 44), 20)
	mode_pill.focus_mode = Control.FOCUS_NONE
	mode_pill.pressed.connect(_on_toggle_auto)
	top_c.add_child(mode_pill)

	# Bottom-left: Circular Turbo & Star Gauge (PAW Patrol style)
	gauge_ctrl = BoostGaugeControl.new()
	gauge_ctrl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	gauge_ctrl.position = Vector2(18, -172)
	hud.add_child(gauge_ctrl)
	gauge_star_label = _big_label("⭐0", 24, Color(1, 1, 1))
	gauge_star_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gauge_star_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gauge_star_label.custom_minimum_size = Vector2(60, 40)
	gauge_star_label.position = Vector2(48, 62)
	gauge_ctrl.add_child(gauge_star_label)

	# Right-side Character Callout Card ("Tá Com tudo!" style)
	callout_panel = PanelContainer.new()
	callout_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	callout_panel.position = Vector2(-340, -56)
	callout_panel.custom_minimum_size = Vector2(316, 86)
	callout_panel.add_theme_stylebox_override("panel", _arcade_style(Color(0.08, 0.18, 0.38, 0.90), Color(0.28, 0.80, 1.0, 0.95), 14))
	callout_panel.visible = false
	hud.add_child(callout_panel)
	var chbox := HBoxContainer.new()
	chbox.add_theme_constant_override("separation", 12)
	callout_panel.add_child(chbox)
	callout_emblem = _big_label("🐾", 42, Color(1, 1, 1))
	chbox.add_child(callout_emblem)
	var cvbox := VBoxContainer.new()
	cvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	chbox.add_child(cvbox)
	callout_title = _big_label("Cachorro", 20, Color(0.45, 0.88, 1.0))
	cvbox.add_child(callout_title)
	callout_msg = _big_label("Tá com tudo!", 22, Color(1, 1, 1))
	cvbox.add_child(callout_msg)

	# Bottom-right: Floating Minimap + Pause pill
	minimap = MinimapScript.new()
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.position = Vector2(-220, -152)
	minimap.set_track(track.samples)
	hud.add_child(minimap)

	var pause_btn := _arcade_button("⏸ Pausa", Color(0.14, 0.22, 0.38, 0.90), Vector2(130, 42), 19)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pause_btn.position = Vector2(-364, -56)
	pause_btn.pressed.connect(_on_pause)
	hud.add_child(pause_btn)

	# Center countdown
	countdown_label = _big_label("", 150, Color(1, 0.88, 0.18))
	countdown_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(countdown_label)
	hud.visible = false

func _build_menu() -> void:
	menu_panel = Control.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(menu_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.12, 0.28, 0.38)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.add_child(dim)

	var vb := _centered_vbox(menu_panel, 820)
	var title := _big_label("🏁 Corrida dos Bichinhos", 42, Color(1.0, 0.86, 0.18))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var sub := _big_label("Escolha o seu bichinho:", 22, Color(1, 1, 1))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	for animal in SELECTABLE:
		var info: Dictionary = KartFactoryScript.ANIMALS[animal]
		var kart_col: Color = info["kart"]
		var b := _arcade_button(str(info["emblem"]) + " " + str(info["name"]), kart_col.darkened(0.35), Vector2(226, 52), 23)
		b.toggle_mode = true
		b.button_pressed = (animal == selected_animal)
		b.add_theme_stylebox_override("pressed", _arcade_style(kart_col, Color(1.0, 0.90, 0.22)))
		b.pressed.connect(_on_select_animal.bind(animal))
		row.add_child(b)
		animal_buttons[animal] = b

	var track_row := HBoxContainer.new()
	track_row.alignment = BoxContainer.ALIGNMENT_CENTER
	track_row.add_theme_constant_override("separation", 14)
	vb.add_child(track_row)
	var track_defs := [
		[1, "🏁 1. Vila", Color(0.95, 0.52, 0.14)],
		[2, "🌴 2. Jardim", Color(0.22, 0.72, 0.30)],
		[3, "❄️ 3. Neve", Color(0.18, 0.58, 0.96)],
	]
	for td in track_defs:
		var tid: int = td[0]
		var tcol: Color = td[2]
		var tb := _arcade_button(td[1], tcol.darkened(0.38), Vector2(215, 46), 21)
		tb.toggle_mode = true
		tb.button_pressed = (selected_track == tid)
		tb.add_theme_stylebox_override("pressed", _arcade_style(tcol, Color(1, 1, 1)))
		tb.pressed.connect(_on_select_track.bind(tid))
		track_row.add_child(tb)
		track_buttons[tid] = tb

	# Live 3D rotating showcase
	var preview_box := SubViewportContainer.new()
	preview_box.custom_minimum_size = Vector2(560, 200)
	preview_box.stretch = true
	vb.add_child(preview_box)
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(560, 200)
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
	pv_env_res.ambient_light_color = Color(0.92, 0.96, 1.0)
	pv_env_res.ambient_light_energy = 1.05
	pv_env_res.tonemap_mode = Environment.TONE_MAPPER_AGX
	pv_env_res.glow_enabled = true
	pv_env_res.glow_intensity = 0.25
	pv_env.environment = pv_env_res
	preview_root.add_child(pv_env)

	var pv_light := DirectionalLight3D.new()
	pv_light.rotation = Vector3(-0.65, -0.5, 0)
	pv_light.light_energy = 2.0
	preview_root.add_child(pv_light)
	var pv_fill := DirectionalLight3D.new()
	pv_fill.rotation = Vector3(-0.4, 2.2, 0)
	pv_fill.light_energy = 1.05
	pv_fill.shadow_enabled = false
	preview_root.add_child(pv_fill)

	var pv_ground := MeshInstance3D.new()
	var pv_disc := CylinderMesh.new()
	pv_disc.top_radius = 2.25; pv_disc.bottom_radius = 2.35; pv_disc.height = 0.12
	pv_ground.mesh = pv_disc
	pv_ground.position = Vector3(0, -0.04, 0)
	pv_ground.material_override = ToyMaterialsScript.paint(Color(0.22, 0.52, 0.88))
	preview_root.add_child(pv_ground)

	var pv_cam := Camera3D.new()
	pv_cam.position = Vector3(2.35, 1.50, -3.0)
	pv_cam.fov = 38.0
	pv_cam.current = true
	preview_root.add_child(pv_cam)
	pv_cam.look_at(Vector3(0, 0.62, 0), Vector3.UP)
	_build_preview(selected_animal)

	var note := _big_label("💛 Corrida calma e devagar para crianças. Modo assistir rola sozinho; manete/setas assumem quando quiser.", 17, Color(1, 1, 1))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(note)

	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 18)
	vb.add_child(action_row)
	var go := _arcade_button("▶ Começar a corrida", Color(0.18, 0.68, 0.28), Vector2(310, 58), 25)
	go.pressed.connect(_start_countdown)
	action_row.add_child(go)
	menu_start_btn = go
	var watch := _arcade_button("👀 Só assistir", Color(0.16, 0.48, 0.88), Vector2(260, 58), 25)
	watch.pressed.connect(_start_countdown)
	action_row.add_child(watch)

func _build_podium() -> void:
	podium_panel = Control.new()
	podium_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	podium_panel.visible = false
	ui_layer.add_child(podium_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.12, 0.28, 0.56)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	podium_panel.add_child(dim)
	var vb := _centered_vbox(podium_panel, 720)
	var title := _big_label("🏆 Fim da corrida!", 46, Color(1, 0.85, 0.2))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	podium_rows = VBoxContainer.new()
	podium_rows.add_theme_constant_override("separation", 7)
	podium_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(podium_rows)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)
	var again := _arcade_button("🔄 Correr de novo", Color(0.18, 0.68, 0.28), Vector2(270, 54), 24)
	again.pressed.connect(_on_race_again)
	btn_row.add_child(again)
	podium_again_btn = again
	var change := _arcade_button("🐾 Trocar bichinho", Color(0.18, 0.48, 0.88), Vector2(270, 54), 24)
	change.pressed.connect(_on_change_animal)
	btn_row.add_child(change)

	confetti = CPUParticles3D.new()
	confetti.amount = 90
	confetti.lifetime = 5.0
	confetti.direction = Vector3(0, -1, 0)
	confetti.spread = 20.0
	confetti.gravity = Vector3(0, -1.6, 0)
	confetti.initial_velocity_min = 0.5
	confetti.initial_velocity_max = 1.5
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confetti.emission_box_extents = Vector3(10, 1, 10)
	confetti.position = Vector3(0, 8, 0)
	confetti.emitting = false
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.85, 0.3))
	ramp.add_point(0.5, Color(0.95, 0.55, 0.6))
	ramp.add_point(1.0, Color(0.55, 0.75, 0.95))
	confetti.color_ramp = ramp
	var confetti_mesh := BoxMesh.new()
	confetti_mesh.size = Vector3(0.28, 0.02, 0.28)
	var confetti_mat := StandardMaterial3D.new()
	confetti_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	confetti_mat.albedo_color = Color(1, 1, 1)
	confetti_mesh.material = confetti_mat
	confetti.mesh = confetti_mesh
	confetti.process_mode = Node.PROCESS_MODE_PAUSABLE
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
	var vb := _centered_vbox(pause_panel, 460)
	var t := _big_label("⏸ Pausa", 48, Color(1, 1, 1))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var resume := _arcade_button("▶ Continuar", Color(0.18, 0.68, 0.28), Vector2(300, 60), 26)
	resume.pressed.connect(_on_pause)
	vb.add_child(resume)
	pause_resume_btn = resume
	var quit := _arcade_button("🏠 Voltar ao início", Color(0.22, 0.44, 0.82), Vector2(300, 60), 26)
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
	if menu_start_btn:
		menu_start_btn.grab_focus()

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
	preview_kart.rotation.y = -0.55
	preview_root.add_child(preview_kart)

func _on_select_animal(animal: String) -> void:
	selected_animal = animal
	_build_preview(animal)
	for a in animal_buttons.keys():
		(animal_buttons[a] as Button).button_pressed = (a == animal)
	for i in range(racers.size()):
		if racers[i]["animal"] == animal:
			player_index = i
			break

func _start_countdown() -> void:
	menu_panel.visible = false
	podium_panel.visible = false
	hud.visible = true
	state = State.COUNTDOWN
	countdown_t = 0.0
	countdown_shown = ""
	player_stars = 0
	race_time = 0.0
	callout_timer = 0.0
	callout_panel.visible = false
	finished_order.clear()
	auto_mode = true
	_place_racers_at_start()
	for it in items:
		it["taken"] = false
		it["node"].visible = true
	_update_mode_label()
	_update_hud()

func _on_race_again() -> void:
	_start_countdown()

func _on_change_animal() -> void:
	_show_menu()

func _on_toggle_auto() -> void:
	if state != State.RACE:
		return
	auto_mode = not auto_mode
	_update_mode_label()
	_toast("👀 Só assistindo!" if auto_mode else "🎮 Você está guiando!")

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
		if pause_resume_btn:
			pause_resume_btn.grab_focus()

func _update_mode_label() -> void:
	if mode_pill:
		mode_pill.text = "👀 Assistindo — Espaço p/ guiar" if auto_mode else "🎮 Guiando! — Espaço p/ assistir"

func _toast(text: String) -> void:
	if callout_panel == null:
		return
	var p: Dictionary = _player()
	callout_emblem.text = str(p["emblem"])
	callout_title.text = str(p["name"])
	callout_msg.text = text
	callout_panel.visible = true
	callout_timer = 3.2

func _player() -> Dictionary:
	return racers[player_index]

func _rank_of(r: Dictionary) -> int:
	var rank := 1
	for other in racers:
		if _total_progress(other) > _total_progress(r):
			rank += 1
	return rank

# ---------------------------------------------------------------- race loop

func _update_start_lights(step: int) -> void:
	if world_root == null or not world_root.has_meta("start_lights"):
		return
	var mats: Array = world_root.get_meta("start_lights")
	for i in range(mats.size()):
		var m: StandardMaterial3D = mats[i]
		if step >= 3:
			m.albedo_color = Color(0.18, 0.96, 0.34)
			m.emission_enabled = true
			m.emission = Color(0.18, 1.0, 0.36)
			m.emission_energy_multiplier = 2.4
		elif i <= step:
			m.albedo_color = Color(1.0, 0.22, 0.14) if step < 2 else Color(1.0, 0.80, 0.14)
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 2.2
		else:
			m.albedo_color = Color(0.18, 0.18, 0.22)
			m.emission_enabled = false

func _animate_world(delta: float) -> void:
	if world_root == null:
		return
	if world_root.has_meta("animated_spinners"):
		for s in world_root.get_meta("animated_spinners"):
			(s as Node3D).rotation.z += delta * 0.55
	if world_root.has_meta("animated_bobbers"):
		var bobbers: Array = world_root.get_meta("animated_bobbers")
		for bi in range(bobbers.size()):
			var b: Node3D = bobbers[bi]
			if bi < bobber_base_y.size():
				b.position.y = float(bobber_base_y[bi]) + sin(anim_time * 0.75 + float(bi) * 1.8) * 1.4

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game") or (state == State.PAUSED and event.is_action_pressed("ui_cancel")):
		if state == State.RACE or state == State.COUNTDOWN or state == State.PAUSED:
			_on_pause()
			get_viewport().set_input_as_handled()
		elif state == State.PODIUM:
			_show_menu()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if state == State.PAUSED:
		return
	anim_time += delta
	_animate_world(delta)

	if state == State.MENU:
		if preview_kart != null:
			preview_kart.rotation.y += delta * 0.55
		_update_camera(delta)
		return

	if state == State.COUNTDOWN:
		countdown_t += delta
		var step := int(countdown_t)
		var label := "3" if step == 0 else ("2" if step == 1 else ("1" if step == 2 else "VAI! 🏁"))
		_update_start_lights(step)
		if label != countdown_shown:
			countdown_shown = label
			countdown_label.text = label
		if countdown_t >= 3.6:
			countdown_label.text = ""
			state = State.RACE
			race_time = 0.0
			_toast("Tá com tudo! 🏁")
		_update_camera(delta)
		return

	if state == State.RACE:
		race_time += delta
		if callout_timer > 0.0:
			callout_timer -= delta
			if callout_timer <= 0.0:
				callout_panel.visible = false
		_handle_input(delta)
		_update_racers(delta)
		_update_items(delta)
		_update_hud()
		_update_camera(delta)
		_check_finish()
		return

	if state == State.PODIUM:
		_update_camera(delta)

func _handle_input(_delta: float) -> void:
	var steer := Input.get_axis("steer_left", "steer_right")
	var joy_steer := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(joy_steer) > 0.25:
		steer = joy_steer
	var throttle := Input.is_action_pressed("accelerate")
	var braking := Input.is_action_pressed("brake")
	if Input.is_action_just_pressed("toggle_auto"):
		_on_toggle_auto()

	if absf(steer) > 0.25 or throttle or braking:
		if auto_mode:
			auto_mode = false
			_update_mode_label()
			_toast("🎮 Você está guiando!")
		last_input_time = race_time
	elif not auto_mode and race_time - last_input_time > 8.0:
		auto_mode = true
		_update_mode_label()
		_toast("👀 Voltou a assistir!")

	var p: Dictionary = _player()
	if auto_mode:
		p["steer_input"] = 0.0
		p["throttle_input"] = true
		p["brake_input"] = false
	else:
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
			var lane_target: float = r["lane"] + sin(race_time * 0.25 + r["wobble_phase"]) * 1.5
			steer = clamp((lane_target - r["lateral"]) * 0.12, -1.0, 1.0)
		if race_time < r["slow_until"]:
			target = target * 0.55
		if race_time < r["turbo_until"]:
			target = TURBO_SPEED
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
			if is_player and r["lap"] == TOTAL_LAPS:
				_toast("Última volta! 🏁")
			if r["lap"] > TOTAL_LAPS and not r["finished"]:
				r["finished"] = true
				r["finish_time"] = race_time
				finished_order.append(r)
				if is_player:
					_toast("🏁 Você terminou!")
		_update_racer_node(r)

func _update_items(delta: float) -> void:
	var p: Dictionary = _player()
	for it in items:
		var node: Node3D = it["node"]
		if it["taken"]:
			it["respawn"] -= delta
			if it["respawn"] <= 0.0:
				it["taken"] = false
				node.visible = true
			continue
		if it["kind"] == "star" or it["kind"] == "box":
			node.rotation.y += delta * 1.15
			node.position.y = float(it["base_y"]) + sin(anim_time * 2.2 + float(it["dist"]) * 0.08) * 0.24
		var along := fposmod(it["dist"] - fposmod(p["dist"], track.total_length), track.total_length)
		if along > track.total_length * 0.5:
			along -= track.total_length
		if absf(along) < 2.5 and absf(float(it["lateral"]) - p["lateral"]) < 2.2:
			_collect_item(it, p)

func _collect_item(it: Dictionary, p: Dictionary) -> void:
	var kind: String = it["kind"]
	if kind == "star":
		player_stars += 1
		_toast("⭐ Estrela! (" + str(player_stars) + ")")
	elif kind == "box":
		player_stars += 1
		p["turbo_until"] = race_time + 2.2
		_toast("🎁 Surpresa! Turbo + ⭐!")
	elif kind == "turbo":
		p["turbo_until"] = race_time + 2.2
		_toast("⚡ Turbo!")
	elif kind == "puddle" or kind == "banana":
		p["slow_until"] = race_time + 1.2
		_toast("💧 Opa, devagarzinho..." if kind == "puddle" else "🍌 Banana! Devagar...")

	if pickup_burst and (kind == "star" or kind == "box" or kind == "turbo"):
		pickup_burst.position = (it["node"] as Node3D).position + Vector3(0, 1.0, 0)
		pickup_burst.restart()
		pickup_burst.emitting = true

	it["taken"] = true
	it["respawn"] = 6.0
	it["node"].visible = false

func _update_hud() -> void:
	var p: Dictionary = _player()
	var rank := _rank_of(p)
	pos_label.text = str(rank) + "º"
	var rank_cols := {
		1: Color(1.0, 0.85, 0.16),
		2: Color(0.86, 0.90, 0.96),
		3: Color(0.92, 0.58, 0.28),
	}
	pos_label.add_theme_color_override("font_color", rank_cols.get(rank, Color(0.58, 0.86, 1.0)))
	lap_label.text = "🏁 " + str(mini(p["lap"], TOTAL_LAPS)) + "/" + str(TOTAL_LAPS)

	if gauge_ctrl:
		gauge_ctrl.stars = player_stars
		gauge_ctrl.turbo_active = (state == State.RACE and race_time < float(p["turbo_until"]))
		gauge_ctrl.queue_redraw()
		gauge_star_label.text = "⚡" if gauge_ctrl.turbo_active else ("⭐" + str(player_stars))

	var dots: Array = []
	for r in racers:
		dots.append({"pos": Vector2(r["node"].position.x, r["node"].position.z),
					 "color": r["color"], "is_player": r == p})
	minimap.racer_dots = dots
	minimap.queue_redraw()

func _check_finish() -> void:
	var p: Dictionary = _player()
	if p["finished"] and state == State.RACE:
		var done := finished_order.size() >= 6 or race_time - float(p["finish_time"]) > 12.0
		if done:
			_show_podium()

func _show_podium() -> void:
	state = State.PODIUM
	hud.visible = false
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
	for child in podium_rows.get_children():
		child.queue_free()
	var medals := ["🥇", "🥈", "🥉"]
	var place_cols := [
		Color(0.85, 0.65, 0.15, 0.92), Color(0.62, 0.68, 0.76, 0.92),
		Color(0.72, 0.45, 0.24, 0.92), Color(0.10, 0.18, 0.34, 0.88),
	]
	for i in range(order.size()):
		var r: Dictionary = order[i]
		var medal: String = medals[i] if i < 3 else str(i + 1) + "º"
		var emblem: String = str(r["emblem"])
		var kart_col: Color = r["color"]
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(620, 48 if i < 3 else 40)
		var border := Color(1, 0.86, 0.2) if r == _player() else Color(1, 1, 1, 0.45)
		row.add_theme_stylebox_override("panel", _arcade_style(place_cols[i] if i < 3 else place_cols[3], border, 10))
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 12)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(inner)
		inner.add_child(_big_label(medal, 32 if i < 3 else 24, Color(1, 1, 1)))
		inner.add_child(_big_label(emblem, 32 if i < 3 else 24, Color(1, 1, 1)))
		inner.add_child(_big_label(str(r["name"]) + "  (#" + "%02d" % r["number"] + ")", 28 if i < 3 else 24, Color(1, 1, 1)))
		var chip := ColorRect.new()
		chip.color = kart_col
		chip.custom_minimum_size = Vector2(24, 24)
		inner.add_child(chip)
		if r == _player():
			inner.add_child(_big_label("← VOCÊ!", 24, Color(1, 0.86, 0.2)))
		podium_rows.add_child(row)
	podium_panel.visible = true
	if podium_again_btn:
		podium_again_btn.grab_focus()
	if confetti:
		confetti.position = Vector3(_player()["node"].position.x, 8, _player()["node"].position.z)
		confetti.emitting = true

# ---------------------------------------------------------------- camera

func _update_camera(_delta: float) -> void:
	var p: Dictionary = _player()
	var node: Node3D = p["node"]
	var tan: Vector3 = track.tangent_at(p["dist"])
	var flat_tan := Vector3(tan.x, 0.0, tan.z)
	flat_tan = flat_tan.normalized() if flat_tan.length() > 0.001 else Vector3.FORWARD
	var look: Vector3 = track.point_at(p["dist"] + 22.0)
	var desired := node.position - flat_tan * 7.9 + Vector3(0, 4.7, 0)
	camera.position = camera.position.lerp(desired, 0.18)
	camera.look_at(look + Vector3(0, 0.9, 0), Vector3.UP)
	var is_turbo := (state == State.RACE and race_time < float(p["turbo_until"]))
	camera.fov = lerpf(camera.fov, 55.5 if is_turbo else 50.0, 0.10)
	if sun:
		sun.position = node.position + Vector3(40, 80, 20)
