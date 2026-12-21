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
const AudioManagerScript := preload("res://scripts/audio_manager.gd")
const UiIconsScript := preload("res://scripts/ui_icons.gd")

const SETTINGS_PATH := "user://settings.cfg"
const TOTAL_LAPS := 2
const CRUISE_SPEED := 10.0
const MAX_SPEED := 14.0
const TURBO_SPEED := 18.0
const SUPER_TURBO_SPEED := 20.5
const STARS_FOR_SUPER := 10
const ACCEL := 3.0
const BRAKE := 6.0
const STEER_LATERAL := 5.5

const RACER_DEFS := [
	["dog", 1], ["cat", 2], ["sheep", 3], ["bunny", 4],
	["fox", 5], ["panda", 6], ["turtle", 7], ["monkey", 8],
]
const SELECTABLE := ["dog", "cat", "sheep", "bunny", "fox", "panda", "turtle", "monkey"]

enum State { MENU, COUNTDOWN, RACE, PODIUM, PAUSED }

class BoostGaugeControl extends Control:
	var stars := 0
	var turbo_active := false
	var super_turbo_active := false
	var pulse_t := 0.0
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
		var filled := segments if (turbo_active or super_turbo_active) else mini(stars, segments)

		# Outer backing halo
		draw_circle(center, 41.0, Color(0.06, 0.12, 0.26, 0.85))
		var halo_col := Color(1.0, 0.88, 0.22, 0.98) if super_turbo_active else Color(0.28, 0.72, 1.0, 0.92)
		draw_arc(center, 41.0, 0, TAU, 32, halo_col, 3.0)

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
			if super_turbo_active:
				var hue := fposmod(pulse_t * 0.55 + float(i) / float(segments), 1.0)
				col = Color.from_hsv(hue, 0.78, 1.0, 0.98)
			elif turbo_active:
				col = Color(1.0, 0.56, 0.12, 0.98) if i % 2 == 0 else Color(1.0, 0.88, 0.22, 0.98)
			elif i < filled:
				col = Color(0.22, 0.78, 1.0, 0.96) if i < 6 else Color(1.0, 0.82, 0.18, 0.98)
			draw_colored_polygon(pts, col)
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.05, 0.08, 0.16, 0.85), 1.6)

		var badge_col := Color(1.0, 0.82, 0.16) if super_turbo_active else (Color(1.0, 0.62, 0.12) if turbo_active else Color(0.18, 0.54, 0.94))
		draw_circle(center, 27.0, badge_col)
		draw_arc(center, 27.0, 0, TAU, 24, Color(1, 1, 1, 0.95), 2.5)

var track  # RaceTrack, Track2, or Track3
var track1: RaceTrack
var track2: Track2
var track3: Track3
var world_root: Node3D
var road_container: RoadContainer
var audio: Node  # AudioManager (loaded via AudioManagerScript)
var selected_track := 1
var track_buttons: Dictionary = {}
var animal_buttons: Dictionary = {}
var style_buttons: Dictionary = {}
var state: int = State.MENU
var state_before_pause: int = State.RACE
var selected_animal := "dog"
var selected_kart_style := "classic"
var auto_mode := true
var last_start_auto := true
var countdown_t := 0.0
var countdown_shown := ""
var race_time := 0.0
var anim_time := 0.0
var last_input_time := 0.0
var last_honk_time := -10.0
var honk_toggle := false
var player_stars := 0
var gauge_stars := 0
var star_combo := 0
var last_star_time := -10.0
var last_player_rank := 8
var preview_hop_t := 0.0
var finished_order: Array = []

var racers: Array = []
var player_index := 0
var items: Array = []
var confetti: CPUParticles3D
var pickup_burst: CPUParticles3D
var water_splash: CPUParticles3D
var ambient_weather: CPUParticles3D
var splash_rings: Array = []
var floating_icons: Array = []
var bobber_base_y: Array = []

var podium_stage: Node3D = null
var podium_karts: Array = []
var podium_orbit_t := 0.0
var callout_tween: Tween = null
var countdown_tween: Tween = null
var rank_tween: Tween = null

@onready var camera: Camera3D = $Camera3D
@onready var sun: DirectionalLight3D = $Sun
@onready var world_env: WorldEnvironment = $WorldEnvironment

var ui_layer: CanvasLayer
var hud: CanvasLayer
var pos_label: Label
var lap_label: Label
var gauge_ctrl: BoostGaugeControl
var gauge_icon: TextureRect
var gauge_star_label: Label
var mode_pill: Button
var hud_mute_btn: Button
var menu_mute_btn: Button
var pause_mute_btn: Button
var fullscreen_btn: Button
var pause_btn_ref: Button = null
var touch_controls_root: Control = null
var touch_left_btn: Button = null
var touch_right_btn: Button = null
var touch_honk_btn: Button = null
var active_touch_points: Dictionary = {}
var touch_steer_left := false
var touch_steer_right := false
var touch_ui_active := false
var sfx_slider: HSlider
var bgm_slider: HSlider
var callout_panel: PanelContainer
var callout_icon: TextureRect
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

func _is_lite_mode() -> bool:
	return OS.has_feature("web") or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")

func _setup_environment() -> void:
	var lite := _is_lite_mode()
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
	env.glow_enabled = not lite
	env.glow_intensity = 0.34
	env.glow_strength = 0.95
	env.glow_bloom = 0.14
	env.ssao_enabled = not lite
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.05
	env.ssao_power = 1.5
	env.ssao_detail = 0.6
	env.ssil_enabled = not lite
	env.ssil_radius = 2.0
	env.ssil_intensity = 0.65
	env.fog_enabled = true
	world_env.environment = env

	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	if lite:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 130.0
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	else:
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
		env.ssr_enabled = not _is_lite_mode()
		env.ssr_max_steps = 32
		sun.light_color = Color(0.98, 0.97, 1.0)
		sun.light_energy = 1.60

func _build_world() -> void:
	if world_root != null and is_instance_valid(world_root):
		world_root.free()
		world_root = null
	ambient_weather = null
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

	_build_ambient_weather(selected_track)
	if world_root.has_meta("animated_bobbers"):
		for b in world_root.get_meta("animated_bobbers"):
			bobber_base_y.append((b as Node3D).position.y)
	if minimap != null:
		minimap.set_track(track.samples)
	if audio != null:
		audio.set_bgm_track(selected_track)

func _build_ambient_weather(track_idx: int) -> void:
	if world_root == null:
		return
	var wp := CPUParticles3D.new()
	wp.name = "AmbientWeather"
	wp.local_coords = false
	wp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wp.emission_box_extents = Vector3(28, 8, 28)
	wp.preprocess = 2.0
	wp.spread = 30.0
	var ramp := Gradient.new()
	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.vertex_color_use_as_albedo = true
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	if track_idx == 2:
		# Track 2 (Jardim): floating colorful flower petals
		wp.amount = 30 if _is_lite_mode() else 52
		wp.lifetime = 5.0
		wp.direction = Vector3(0.25, -1.0, 0.1)
		wp.gravity = Vector3(0.35, -0.85, 0.2)
		wp.initial_velocity_min = 0.4
		wp.initial_velocity_max = 1.2
		wp.angular_velocity_min = -45.0
		wp.angular_velocity_max = 45.0
		ramp.set_color(0, Color(1.0, 0.72, 0.84, 0.0))
		ramp.add_point(0.15, Color(1.0, 0.82, 0.34, 0.88))
		ramp.add_point(0.55, Color(0.84, 0.72, 1.0, 0.85))
		ramp.add_point(0.85, Color(1.0, 0.94, 0.96, 0.75))
		ramp.add_point(1.0, Color(1.0, 0.96, 0.98, 0.0))
		var bm := BoxMesh.new()
		bm.size = Vector3(0.18, 0.02, 0.12)
		bm.material = wmat
		wp.mesh = bm
	elif track_idx == 3:
		# Track 3 (Neve): gentle falling snowflakes
		wp.amount = 48 if _is_lite_mode() else 85
		wp.lifetime = 4.8
		wp.direction = Vector3(0.15, -1.0, 0.1)
		wp.gravity = Vector3(0.4, -1.6, 0.25)
		wp.initial_velocity_min = 0.5
		wp.initial_velocity_max = 1.4
		wp.scale_amount_min = 0.65
		wp.scale_amount_max = 1.25
		ramp.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
		ramp.add_point(0.15, Color(0.98, 0.99, 1.0, 0.92))
		ramp.add_point(0.80, Color(0.95, 0.98, 1.0, 0.82))
		ramp.add_point(1.0, Color(0.92, 0.97, 1.0, 0.0))
		var sm := SphereMesh.new()
		sm.radius = 0.09; sm.height = 0.18; sm.radial_segments = 8; sm.rings = 5
		sm.material = wmat
		wp.mesh = sm
	else:
		# Track 1 (Vila): dreamy sunlit soap bubbles / soft glowing motes
		wp.amount = 24 if _is_lite_mode() else 42
		wp.lifetime = 5.5
		wp.direction = Vector3(0.1, -0.35, 0.05)
		wp.gravity = Vector3(0.15, -0.35, 0.1)
		wp.initial_velocity_min = 0.25
		wp.initial_velocity_max = 0.75
		wp.scale_amount_min = 0.65
		wp.scale_amount_max = 1.35
		ramp.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
		ramp.add_point(0.20, Color(0.76, 0.93, 1.0, 0.60))
		ramp.add_point(0.55, Color(1.0, 0.96, 0.76, 0.62))
		ramp.add_point(0.85, Color(1.0, 1.0, 1.0, 0.50))
		ramp.add_point(1.0, Color(1.0, 1.0, 1.0, 0.0))
		var sp := SphereMesh.new()
		sp.radius = 0.11; sp.height = 0.22; sp.radial_segments = 10; sp.rings = 6
		sp.material = wmat
		wp.mesh = sp

	wp.color_ramp = ramp
	wp.emitting = true
	wp.position = Vector3(0, 12, 0)
	world_root.add_child(wp)
	ambient_weather = wp

func _switch_track(idx: int) -> void:
	if idx == selected_track:
		return
	selected_track = idx
	_clear_splash_rings()
	_clear_floating_icons()
	_clear_podium_stage()
	_build_world()
	for it in items:
		(it["node"] as Node).free()
	items.clear()
	_build_items()
	_place_racers_at_start()
	_update_camera(0.0)
	for tid in track_buttons.keys():
		(track_buttons[tid] as Button).button_pressed = (tid == selected_track)
	if audio != null:
		audio.play_sfx("ui_click")
	_save_settings()
	var names := {1: "Pista 1 — Vila", 2: "Pista 2 — Jardim", 3: "Pista 3 — Neve"}
	_toast(names.get(selected_track, "Pista"))

func _on_select_track(idx: int) -> void:
	_switch_track(idx)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	var saved_animal := str(cfg.get_value("game", "animal", selected_animal))
	if KartFactoryScript.ANIMALS.has(saved_animal) and SELECTABLE.has(saved_animal):
		selected_animal = saved_animal
	var saved_style := str(cfg.get_value("game", "kart_style", selected_kart_style))
	if saved_style == "classic" or saved_style == "buggy":
		selected_kart_style = saved_style
	var saved_track := int(cfg.get_value("game", "track", selected_track))
	if saved_track in [1, 2, 3]:
		selected_track = saved_track
	if audio != null:
		audio.set_muted(bool(cfg.get_value("audio", "muted", false)))
		audio.set_sfx_volume(float(cfg.get_value("audio", "sfx_volume", 0.85)))
		audio.set_bgm_volume(float(cfg.get_value("audio", "bgm_volume", 0.45)))

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("game", "animal", selected_animal)
	cfg.set_value("game", "kart_style", selected_kart_style)
	cfg.set_value("game", "track", selected_track)
	if audio != null:
		cfg.set_value("audio", "muted", audio.muted)
		cfg.set_value("audio", "sfx_volume", audio.sfx_volume)
		cfg.set_value("audio", "bgm_volume", audio.bgm_volume)
	cfg.save(SETTINGS_PATH)

func _go_to_hub() -> void:
	get_tree().paused = false
	touch_steer_left = false
	touch_steer_right = false
	_clear_splash_rings()
	_clear_floating_icons()
	_clear_podium_stage()
	if audio != null:
		audio.set_bgm_ducked(false)
		audio.update_engine(0.0, MAX_SPEED, false, false, 1.0)
		audio.play_sfx("ui_click")
	get_tree().change_scene_to_file("res://scenes/hub.tscn")

func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shared_audio := get_node_or_null("/root/GameAudio")
	if shared_audio != null:
		audio = shared_audio
	else:
		audio = AudioManagerScript.new()
		audio.name = "AudioManager"
		add_child(audio)
	_load_settings()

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
	for i in range(racers.size()):
		if racers[i]["animal"] == selected_animal:
			player_index = i
			break
	if selected_kart_style != str(KartFactoryScript.ANIMALS[selected_animal].get("style", "classic")):
		_rebuild_player_kart()
	_build_items()
	_build_pickup_burst()
	_build_water_splash()

	ui_layer = CanvasLayer.new()
	ui_layer.name = "UI"
	ui_layer.layer = 2
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	_build_hud()
	_build_menu()
	_build_podium()
	_build_pause()
	_sync_audio_ui()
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

func _build_water_splash() -> void:
	water_splash = CPUParticles3D.new()
	water_splash.amount = 56
	water_splash.lifetime = 0.70
	water_splash.one_shot = true
	water_splash.explosiveness = 0.92
	water_splash.direction = Vector3(0, 1, 0)
	water_splash.spread = 48.0
	water_splash.gravity = Vector3(0, -14.0, 0)
	water_splash.initial_velocity_min = 7.2
	water_splash.initial_velocity_max = 12.0
	water_splash.scale_amount_min = 0.55
	water_splash.scale_amount_max = 1.15
	water_splash.emitting = false
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.22, 0.78, 1.0, 0.95))
	ramp.add_point(0.5, Color(0.72, 0.94, 1.0, 0.88))
	ramp.add_point(1.0, Color(0.92, 0.99, 1.0, 0.0))
	water_splash.color_ramp = ramp
	var sm := SphereMesh.new()
	sm.radius = 0.09; sm.height = 0.24; sm.radial_segments = 10; sm.rings = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	water_splash.mesh = sm
	water_splash.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(water_splash)

func _trigger_water_splash(pos: Vector3) -> void:
	if water_splash:
		water_splash.position = pos + Vector3(0, 0.35, 0)
		water_splash.restart()
		water_splash.emitting = true
	var ring_root := Node3D.new()
	ring_root.position = pos + Vector3(0, 0.12, 0)
	ring_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.42, 0.88, 1.0, 0.84)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.25; cm.bottom_radius = 0.72; cm.height = 1.15
	cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 24
	crown.mesh = cm; crown.position = Vector3(0, 0.56, 0); crown.material_override = smat
	ring_root.add_child(crown)

	var foam := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95; tm.outer_radius = 1.32; tm.rings = 24; tm.ring_segments = 8
	foam.mesh = tm; foam.position = Vector3(0, 0.20, 0); foam.material_override = smat
	ring_root.add_child(foam)

	add_child(ring_root)
	splash_rings.append({"node": ring_root, "mat": smat, "t": 0.0})

func _clear_splash_rings() -> void:
	for sr in splash_rings:
		var node: Node3D = sr["node"]
		if is_instance_valid(node):
			node.queue_free()
	splash_rings.clear()

func _spawn_floating_icon(world_pos: Vector3, icon_id: String, col: Color) -> void:
	var spr := Sprite3D.new()
	spr.texture = UiIconsScript.get_icon(icon_id, 64)
	spr.pixel_size = 0.022
	spr.modulate = col
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.position = world_pos
	spr.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(spr)
	floating_icons.append({"node": spr, "base_y": world_pos.y, "t": 0.0})

func _clear_floating_icons() -> void:
	for fi in floating_icons:
		var node: Node3D = fi["node"]
		if is_instance_valid(node):
			node.queue_free()
	floating_icons.clear()

func _update_floating_icons(delta: float) -> void:
	for i in range(floating_icons.size() - 1, -1, -1):
		var fi: Dictionary = floating_icons[i]
		fi["t"] = float(fi["t"]) + delta
		var u := float(fi["t"]) / 0.85
		var spr: Sprite3D = fi["node"]
		if u >= 1.0 or not is_instance_valid(spr):
			if is_instance_valid(spr):
				spr.queue_free()
			floating_icons.remove_at(i)
			continue
		spr.position.y = float(fi["base_y"]) + u * 1.85
		var sc := 1.0 + sin(minf(u * 2.5, 1.0) * PI) * 0.25
		spr.scale = Vector3.ONE * sc
		var a := 1.0 - smoothstep(0.45, 1.0, u)
		spr.modulate.a = a

func _rumble(weak: float, strong: float, duration: float) -> void:
	if Input.get_connected_joypads().size() > 0:
		Input.start_joy_vibration(0, weak, strong, duration)
	if OS.has_feature("mobile") or OS.has_feature("android"):
		Input.vibrate_handheld(int(clampf(duration * 350.0, 20.0, 80.0)))

func _trigger_honk() -> void:
	if race_time - last_honk_time < 0.45:
		return
	last_honk_time = race_time
	var p: Dictionary = _player()
	p["joy_hop_until"] = race_time + 0.55
	if audio != null:
		audio.play_sfx("horn")
		if honk_toggle:
			audio.play_animal_voice(str(p["animal"]))
	honk_toggle = not honk_toggle
	var icon_id := "music" if honk_toggle else "heart"
	_spawn_floating_icon((p["node"] as Node3D).position + Vector3(0, 2.0, 0), icon_id, Color(1, 1, 1))
	_rumble(0.18, 0.22, 0.12)

func _update_splash_rings(delta: float) -> void:
	for i in range(splash_rings.size() - 1, -1, -1):
		var sr: Dictionary = splash_rings[i]
		sr["t"] = float(sr["t"]) + delta
		var u := float(sr["t"]) / 0.55
		var node: Node3D = sr["node"]
		if u >= 1.0:
			if is_instance_valid(node):
				node.queue_free()
			splash_rings.remove_at(i)
			continue
		var s := lerpf(0.55, 2.75, 1.0 - pow(1.0 - u, 2.0))
		var sy := sin(u * PI) * 1.45 + 0.15
		node.scale = Vector3(s, sy, s)
		var smat: StandardMaterial3D = sr["mat"]
		smat.albedo_color.a = (1.0 - u) * 0.78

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
			"slow_until": 0.0, "turbo_until": 0.0, "super_turbo_until": 0.0,
			"spin_until": 0.0, "splash_until": 0.0, "joy_hop_until": 0.0,
			"steer_last": 0.0,
		})

func _place_racers_at_start() -> void:
	for i in range(racers.size()):
		var r: Dictionary = racers[i]
		(r["node"] as Node3D).visible = true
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
		r["super_turbo_until"] = 0.0
		r["spin_until"] = 0.0
		r["splash_until"] = 0.0
		r["joy_hop_until"] = 0.0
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
		for w in node.get_meta("wheels"):
			var wr := float(w.get_meta("radius", 0.43))
			(w as Node3D).rotation.x = -float(r["dist"]) / wr

	if node.has_meta("front_wheels"):
		for fw in node.get_meta("front_wheels"):
			(fw as Node3D).rotation.y = lerpf((fw as Node3D).rotation.y, steer * 0.36, 0.25)

	if node.has_meta("body_tilt"):
		var bt: Node3D = node.get_meta("body_tilt")
		bt.rotation.z = lerpf(bt.rotation.z, steer * 0.08, 0.16)
		bt.rotation.x = lerpf(bt.rotation.x, 0.045 if is_turbo else 0.0, 0.15)
		if state == State.RACE and race_time < float(r.get("spin_until", 0.0)):
			var spin_t := clampf(1.0 - (float(r["spin_until"]) - race_time) / 0.90, 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - spin_t, 2.2)
			bt.rotation.y = eased * TAU * 2.0
			bt.position.y = sin(spin_t * PI) * 0.45
		else:
			bt.rotation.y = 0.0
			bt.position.y = 0.0

	if node.has_meta("driver"):
		var drv: Node3D = node.get_meta("driver")
		drv.rotation.y = lerpf(drv.rotation.y, steer * 0.22, 0.18)
		var base_y := float(node.get_meta("driver_base_y", drv.position.y))
		if state == State.RACE and race_time < float(r.get("joy_hop_until", 0.0)):
			var hop_u := clampf(1.0 - (float(r["joy_hop_until"]) - race_time) / 0.55, 0.0, 1.0)
			drv.position.y = base_y + sin(hop_u * PI) * 0.28
		else:
			drv.position.y = base_y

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
	var banana_mat := ToyMaterialsScript.paint(Color(1.0, 0.86, 0.08))
	var banana_inner_mat := ToyMaterialsScript.paint(Color(1.0, 0.96, 0.78))
	var banana_stem_mat := KartFactoryScript.mat(Color(0.34, 0.18, 0.06), 0.75, 0.0)
	var banana_petal_mesh := KartMeshes.banana_petal()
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
			# Standing Mario Kart-style Banana Peel: 4 splayed curved petals,
			# cream inner lining, dark brown tips & stem, cute cartoon eyes!
			var sh := MeshInstance3D.new()
			var sp := PlaneMesh.new()
			sp.size = Vector2(1.85, 1.85)
			sh.mesh = sp; sh.position = Vector3(0, 0.025, 0); sh.material_override = ToyMaterialsScript.contact_shadow()
			node.add_child(sh)
			for pi in range(4):
				var p_pivot := Node3D.new()
				p_pivot.rotation.y = float(pi) * (PI * 0.5)
				node.add_child(p_pivot)
				var outer_p := MeshInstance3D.new()
				outer_p.mesh = banana_petal_mesh; outer_p.material_override = banana_mat
				p_pivot.add_child(outer_p)
				var inner_p := MeshInstance3D.new()
				inner_p.mesh = banana_petal_mesh; inner_p.material_override = banana_inner_mat
				inner_p.scale = Vector3(0.74, 0.96, 0.95); inner_p.position = Vector3(0, -0.022, -0.015)
				p_pivot.add_child(inner_p)
				var btip := MeshInstance3D.new()
				var bts := SphereMesh.new()
				bts.radius = 0.036; bts.height = 0.072
				btip.mesh = bts; btip.material_override = banana_stem_mat
				btip.position = Vector3(0, 0.26, 0.90); btip.scale = Vector3(1.1, 0.65, 1.1)
				p_pivot.add_child(btip)
			var neck := MeshInstance3D.new()
			var nc := CylinderMesh.new()
			nc.top_radius = 0.13; nc.bottom_radius = 0.22; nc.height = 0.34
			neck.mesh = nc; neck.material_override = banana_mat; neck.position = Vector3(0, 0.98, 0)
			node.add_child(neck)
			var stem := MeshInstance3D.new()
			var sc := CylinderMesh.new()
			sc.top_radius = 0.06; sc.bottom_radius = 0.10; sc.height = 0.28
			stem.mesh = sc; stem.material_override = banana_stem_mat
			stem.position = Vector3(0.03, 1.24, 0.03); stem.rotation = Vector3(0.18, 0, -0.22)
			node.add_child(stem)
			var eye_w := KartFactoryScript.mat(Color(1, 1, 1), 0.15, 0.0)
			var eye_b := ToyMaterialsScript.glossy_eye()
			for ex in [-0.075, 0.075]:
				var ew := MeshInstance3D.new()
				var ews := SphereMesh.new()
				ews.radius = 0.052; ews.height = 0.11
				ew.mesh = ews; ew.material_override = eye_w
				ew.position = Vector3(ex, 0.96, 0.17); ew.scale = Vector3(0.9, 1.15, 0.55)
				node.add_child(ew)
				var ep := MeshInstance3D.new()
				var eps := SphereMesh.new()
				eps.radius = 0.028; eps.height = 0.06
				ep.mesh = eps; ep.material_override = eye_b
				ep.position = Vector3(ex, 0.96, 0.195); ep.scale = Vector3(0.9, 1.15, 0.5)
				node.add_child(ep)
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

func _arcade_button(text: String, bg: Color, min_size := Vector2(280, 56), font_size := 24, icon_name := "", icon_px := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	b.add_theme_constant_override("outline_size", 5)
	if icon_name != "":
		b.icon = UiIconsScript.get_icon(icon_name, icon_px)
		b.expand_icon = false
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if text == "" else HORIZONTAL_ALIGNMENT_LEFT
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
	var lap_row := HBoxContainer.new()
	lap_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lap_row.add_theme_constant_override("separation", 8)
	lap_pill.add_child(lap_row)
	lap_row.add_child(UiIconsScript.make_icon_rect("flag", 24))
	lap_label = _big_label("1/2", 26, Color(1, 1, 1))
	lap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lap_row.add_child(lap_label)

	# Top-center: Sleek clickable Mode Pill
	var top_c := CenterContainer.new()
	top_c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_c.position = Vector2(0, 14)
	hud.add_child(top_c)
	mode_pill = _arcade_button("Só assistindo (Espaço)", Color(0.12, 0.44, 0.86, 0.92), Vector2(360, 44), 20, "watch", 24)
	mode_pill.focus_mode = Control.FOCUS_NONE
	mode_pill.pressed.connect(_on_toggle_auto)
	top_c.add_child(mode_pill)

	# Bottom-left: Circular Turbo & Star Gauge (PAW Patrol style)
	gauge_ctrl = BoostGaugeControl.new()
	gauge_ctrl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	gauge_ctrl.position = Vector2(18, -172)
	hud.add_child(gauge_ctrl)
	var gauge_center := HBoxContainer.new()
	gauge_center.alignment = BoxContainer.ALIGNMENT_CENTER
	gauge_center.add_theme_constant_override("separation", 2)
	gauge_center.custom_minimum_size = Vector2(54, 40)
	gauge_center.position = Vector2(51, 62)
	gauge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge_ctrl.add_child(gauge_center)
	gauge_icon = UiIconsScript.make_icon_rect("star", 22)
	gauge_center.add_child(gauge_icon)
	gauge_star_label = _big_label("0", 22, Color(1, 1, 1))
	gauge_star_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gauge_star_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gauge_center.add_child(gauge_star_label)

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
	var icon_pad := MarginContainer.new()
	icon_pad.add_theme_constant_override("margin_left", 8)
	chbox.add_child(icon_pad)
	callout_icon = UiIconsScript.make_icon_rect("animal_dog", 50)
	icon_pad.add_child(callout_icon)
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

	var pause_btn := _arcade_button("Pausa", Color(0.14, 0.22, 0.38, 0.90), Vector2(130, 42), 19, "pause", 22)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pause_btn.position = Vector2(-364, -56)
	pause_btn.pressed.connect(_on_pause)
	hud.add_child(pause_btn)
	pause_btn_ref = pause_btn

	hud_mute_btn = _arcade_button("", Color(0.14, 0.28, 0.48, 0.90), Vector2(58, 42), 20, "sound_on", 26)
	hud_mute_btn.focus_mode = Control.FOCUS_NONE
	hud_mute_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hud_mute_btn.position = Vector2(-432, -56)
	hud_mute_btn.pressed.connect(_on_toggle_mute)
	hud.add_child(hud_mute_btn)

	# Touch controls (shown automatically on mobile/tablet or first screen touch)
	touch_controls_root = Control.new()
	touch_controls_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(touch_controls_root)

	var left_btn := _arcade_button("", Color(0.16, 0.46, 0.88, 0.80), Vector2(124, 96), 44, "arrow_left", 52)
	left_btn.focus_mode = Control.FOCUS_NONE
	left_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_btn.position = Vector2(18, -112)
	left_btn.button_down.connect(func(): touch_steer_left = true)
	left_btn.button_up.connect(func(): touch_steer_left = false)
	touch_controls_root.add_child(left_btn)
	touch_left_btn = left_btn

	var right_btn := _arcade_button("", Color(0.16, 0.46, 0.88, 0.80), Vector2(124, 96), 44, "arrow_right", 52)
	right_btn.focus_mode = Control.FOCUS_NONE
	right_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_btn.position = Vector2(-142, -112)
	right_btn.button_down.connect(func(): touch_steer_right = true)
	right_btn.button_up.connect(func(): touch_steer_right = false)
	touch_controls_root.add_child(right_btn)
	touch_right_btn = right_btn

	var honk_btn := _arcade_button("", Color(0.94, 0.62, 0.14, 0.85), Vector2(104, 84), 38, "horn", 46)
	honk_btn.focus_mode = Control.FOCUS_NONE
	honk_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	honk_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	honk_btn.position = Vector2(-260, -104)
	honk_btn.pressed.connect(_trigger_honk)
	touch_controls_root.add_child(honk_btn)
	touch_honk_btn = honk_btn

	# Center countdown
	countdown_label = _big_label("", 150, Color(1, 0.88, 0.18))
	countdown_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(countdown_label)
	hud.visible = false
	_set_touch_ui(DisplayServer.is_touchscreen_available())

func _set_touch_ui(enabled: bool) -> void:
	touch_ui_active = enabled
	if touch_controls_root != null:
		touch_controls_root.visible = enabled
	if enabled:
		if gauge_ctrl:
			gauge_ctrl.position = Vector2(18, -280)
		if minimap:
			minimap.position = Vector2(-220, -264)
		if pause_btn_ref:
			pause_btn_ref.set_anchors_preset(Control.PRESET_TOP_LEFT)
			pause_btn_ref.position = Vector2(16, 14)
		if hud_mute_btn:
			hud_mute_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
			hud_mute_btn.position = Vector2(154, 14)
	else:
		if gauge_ctrl:
			gauge_ctrl.position = Vector2(18, -172)
		if minimap:
			minimap.position = Vector2(-220, -152)
		if pause_btn_ref:
			pause_btn_ref.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			pause_btn_ref.position = Vector2(-364, -56)
		if hud_mute_btn:
			hud_mute_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			hud_mute_btn.position = Vector2(-432, -56)

func _build_menu() -> void:
	menu_panel = Control.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(menu_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.12, 0.28, 0.38)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.add_child(dim)

	var vb := _centered_vbox(menu_panel, 840)
	vb.add_theme_constant_override("separation", 6)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 12)
	vb.add_child(title_row)
	var back_hub_btn := _arcade_button("Jogos", Color(0.14, 0.34, 0.62, 0.92), Vector2(126, 42), 18, "back", 22)
	back_hub_btn.focus_mode = Control.FOCUS_NONE
	back_hub_btn.pressed.connect(_go_to_hub)
	title_row.add_child(back_hub_btn)
	title_row.add_child(UiIconsScript.make_icon_rect("flag", 38))
	var title := _big_label("Corrida dos Bichinhos", 38, Color(1.0, 0.86, 0.18))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_row.add_child(title)
	menu_mute_btn = _arcade_button("", Color(0.14, 0.34, 0.62, 0.92), Vector2(58, 42), 20, "sound_on", 26)
	menu_mute_btn.focus_mode = Control.FOCUS_NONE
	menu_mute_btn.pressed.connect(_on_toggle_mute)
	title_row.add_child(menu_mute_btn)
	fullscreen_btn = _arcade_button("", Color(0.14, 0.34, 0.62, 0.92), Vector2(58, 42), 20, "fullscreen", 26)
	fullscreen_btn.focus_mode = Control.FOCUS_NONE
	fullscreen_btn.pressed.connect(_on_toggle_fullscreen)
	title_row.add_child(fullscreen_btn)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 12)
	vb.add_child(sub_row)
	var sub := _big_label("Escolha o seu bichinho:", 20, Color(1, 1, 1))
	sub_row.add_child(sub)
	for s_def in [["classic", "Kart Clássico", Color(0.84, 0.22, 0.18), "kart_classic"], ["buggy", "Buggy Fofo", Color(0.18, 0.56, 0.92), "kart_buggy"]]:
		var sid: String = s_def[0]
		var scol: Color = s_def[2]
		var sicon: String = s_def[3]
		var sb_btn := _arcade_button(s_def[1], scol.darkened(0.40), Vector2(198, 36), 17, sicon, 24)
		sb_btn.toggle_mode = true
		sb_btn.button_pressed = (selected_kart_style == sid)
		sb_btn.add_theme_stylebox_override("pressed", _arcade_style(scol, Color(1.0, 0.90, 0.22)))
		sb_btn.pressed.connect(_on_select_style.bind(sid))
		sub_row.add_child(sb_btn)
		style_buttons[sid] = sb_btn

	var grid_center := CenterContainer.new()
	vb.add_child(grid_center)
	var animal_grid := GridContainer.new()
	animal_grid.columns = 4
	animal_grid.add_theme_constant_override("h_separation", 10)
	animal_grid.add_theme_constant_override("v_separation", 7)
	grid_center.add_child(animal_grid)
	for animal in SELECTABLE:
		var info: Dictionary = KartFactoryScript.ANIMALS[animal]
		var kart_col: Color = info["kart"]
		var b := _arcade_button(str(info["name"]), kart_col.darkened(0.35), Vector2(190, 42), 19, "animal_" + animal, 28)
		b.toggle_mode = true
		b.button_pressed = (animal == selected_animal)
		b.add_theme_stylebox_override("pressed", _arcade_style(kart_col, Color(1.0, 0.90, 0.22)))
		b.pressed.connect(_on_select_animal.bind(animal))
		animal_grid.add_child(b)
		animal_buttons[animal] = b

	var track_row := HBoxContainer.new()
	track_row.alignment = BoxContainer.ALIGNMENT_CENTER
	track_row.add_theme_constant_override("separation", 14)
	vb.add_child(track_row)
	var track_defs := [
		[1, "1. Vila", Color(0.95, 0.52, 0.14), "flag"],
		[2, "2. Jardim", Color(0.22, 0.72, 0.30), "palm"],
		[3, "3. Neve", Color(0.18, 0.58, 0.96), "snow"],
	]
	for td in track_defs:
		var tid: int = td[0]
		var tcol: Color = td[2]
		var ticon: String = td[3]
		var tb := _arcade_button(td[1], tcol.darkened(0.38), Vector2(210, 42), 20, ticon, 26)
		tb.toggle_mode = true
		tb.button_pressed = (selected_track == tid)
		tb.add_theme_stylebox_override("pressed", _arcade_style(tcol, Color(1, 1, 1)))
		tb.pressed.connect(_on_select_track.bind(tid))
		track_row.add_child(tb)
		track_buttons[tid] = tb

	# Live 3D rotating showcase
	var preview_box := SubViewportContainer.new()
	preview_box.custom_minimum_size = Vector2(540, 175)
	preview_box.stretch = true
	vb.add_child(preview_box)
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(540, 175)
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
	pv_cam.position = Vector3(2.45, 1.55, -3.15)
	pv_cam.fov = 38.0
	pv_cam.current = true
	preview_root.add_child(pv_cam)
	pv_cam.look_at(Vector3(0, 0.68, 0), Vector3.UP)
	_build_preview(selected_animal)

	var note_row := HBoxContainer.new()
	note_row.alignment = BoxContainer.ALIGNMENT_CENTER
	note_row.add_theme_constant_override("separation", 8)
	vb.add_child(note_row)
	note_row.add_child(UiIconsScript.make_icon_rect("heart", 20))
	var note := _big_label("Corrida calma para crianças. Setas/manete guiam · B/Y buzina! Espaço alterna assistir/guiar.", 16, Color(1, 1, 1))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_row.add_child(note)

	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 18)
	vb.add_child(action_row)
	var go := _arcade_button("Começar a corrida", Color(0.18, 0.68, 0.28), Vector2(310, 54), 24, "play", 24)
	go.pressed.connect(_start_countdown.bind(false))
	action_row.add_child(go)
	menu_start_btn = go
	var watch := _arcade_button("Só assistir", Color(0.16, 0.48, 0.88), Vector2(250, 54), 24, "watch", 26)
	watch.pressed.connect(_start_countdown.bind(true))
	action_row.add_child(watch)

func _build_podium() -> void:
	podium_panel = Control.new()
	podium_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	podium_panel.visible = false
	ui_layer.add_child(podium_panel)

	# Keep center open so the 3D podium + 3 bouncing winners + confetti shine vividly
	var top_bar := CenterContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.position = Vector2(0, 14)
	podium_panel.add_child(top_bar)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 12)
	top_bar.add_child(title_row)
	title_row.add_child(UiIconsScript.make_icon_rect("trophy", 44))
	var title := _big_label("Fim da corrida!", 48, Color(1, 0.86, 0.2))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_row.add_child(title)

	var side_card := PanelContainer.new()
	side_card.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	side_card.position = Vector2(-378, -198)
	side_card.custom_minimum_size = Vector2(360, 0)
	side_card.add_theme_stylebox_override("panel", _arcade_style(Color(0.05, 0.12, 0.26, 0.78), Color(1, 0.88, 0.28, 0.85), 14))
	podium_panel.add_child(side_card)
	var side_pad := MarginContainer.new()
	side_pad.add_theme_constant_override("margin_left", 10)
	side_pad.add_theme_constant_override("margin_right", 10)
	side_pad.add_theme_constant_override("margin_top", 10)
	side_pad.add_theme_constant_override("margin_bottom", 10)
	side_card.add_child(side_pad)
	podium_rows = VBoxContainer.new()
	podium_rows.add_theme_constant_override("separation", 5)
	side_pad.add_child(podium_rows)

	var bottom_bar := CenterContainer.new()
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.position = Vector2(0, -76)
	podium_panel.add_child(bottom_bar)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	bottom_bar.add_child(btn_row)
	var again := _arcade_button("Correr de novo", Color(0.18, 0.68, 0.28), Vector2(270, 54), 24, "retry", 24)
	again.pressed.connect(_on_race_again)
	btn_row.add_child(again)
	podium_again_btn = again
	var change := _arcade_button("Trocar bichinho", Color(0.18, 0.48, 0.88), Vector2(270, 54), 24, "paw", 24)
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
	var pause_title_row := HBoxContainer.new()
	pause_title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_title_row.add_theme_constant_override("separation", 12)
	vb.add_child(pause_title_row)
	pause_title_row.add_child(UiIconsScript.make_icon_rect("pause", 38))
	var t := _big_label("Pausa", 48, Color(1, 1, 1))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title_row.add_child(t)

	var audio_card := PanelContainer.new()
	audio_card.custom_minimum_size = Vector2(360, 0)
	audio_card.add_theme_stylebox_override("panel", _arcade_style(Color(0.08, 0.16, 0.34, 0.90), Color(0.35, 0.78, 1.0, 0.85), 14))
	vb.add_child(audio_card)
	var am := MarginContainer.new()
	am.add_theme_constant_override("margin_left", 16)
	am.add_theme_constant_override("margin_right", 16)
	am.add_theme_constant_override("margin_top", 12)
	am.add_theme_constant_override("margin_bottom", 12)
	audio_card.add_child(am)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 10)
	am.add_child(avb)

	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 8)
	avb.add_child(sfx_row)
	sfx_row.add_child(UiIconsScript.make_icon_rect("bell", 22))
	var sfx_lbl := _big_label("Efeitos", 19, Color(1, 1, 1))
	sfx_lbl.custom_minimum_size = Vector2(92, 0)
	sfx_row.add_child(sfx_lbl)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.step = 5.0
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sfx_slider.value = audio.sfx_volume * 100.0 if audio != null else 85.0
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	sfx_row.add_child(sfx_slider)

	var bgm_row := HBoxContainer.new()
	bgm_row.add_theme_constant_override("separation", 8)
	avb.add_child(bgm_row)
	bgm_row.add_child(UiIconsScript.make_icon_rect("music", 22))
	var bgm_lbl := _big_label("Música", 19, Color(1, 1, 1))
	bgm_lbl.custom_minimum_size = Vector2(92, 0)
	bgm_row.add_child(bgm_lbl)
	bgm_slider = HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 100.0
	bgm_slider.step = 5.0
	bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bgm_slider.value = audio.bgm_volume * 100.0 if audio != null else 45.0
	bgm_slider.value_changed.connect(_on_bgm_volume_changed)
	bgm_row.add_child(bgm_slider)

	pause_mute_btn = _arcade_button("Som ligado", Color(0.16, 0.44, 0.78), Vector2(300, 44), 20, "sound_on", 24)
	pause_mute_btn.pressed.connect(_on_toggle_mute)
	avb.add_child(pause_mute_btn)

	var resume := _arcade_button("Continuar", Color(0.18, 0.68, 0.28), Vector2(300, 56), 25, "play", 24)
	resume.pressed.connect(_on_pause)
	vb.add_child(resume)
	pause_resume_btn = resume
	var quit := _arcade_button("Voltar ao início", Color(0.22, 0.44, 0.82), Vector2(300, 52), 23, "home", 22)
	quit.pressed.connect(_show_menu)
	vb.add_child(quit)
	var switch_game := _arcade_button("Trocar jogo", Color(0.56, 0.30, 0.80), Vector2(300, 50), 22, "back", 22)
	switch_game.pressed.connect(_go_to_hub)
	vb.add_child(switch_game)

func _sync_audio_ui() -> void:
	if audio == null:
		return
	var icon_id := "sound_off" if audio.muted else "sound_on"
	if hud_mute_btn:
		hud_mute_btn.text = ""
		hud_mute_btn.icon = UiIconsScript.get_icon(icon_id, 26)
	if menu_mute_btn:
		menu_mute_btn.text = ""
		menu_mute_btn.icon = UiIconsScript.get_icon(icon_id, 26)
	if pause_mute_btn:
		pause_mute_btn.text = "Som desligado" if audio.muted else "Som ligado"
		pause_mute_btn.icon = UiIconsScript.get_icon(icon_id, 24)
	if sfx_slider:
		sfx_slider.set_value_no_signal(audio.sfx_volume * 100.0)
	if bgm_slider:
		bgm_slider.set_value_no_signal(audio.bgm_volume * 100.0)

func _on_toggle_mute() -> void:
	if audio == null:
		return
	audio.set_muted(not audio.muted)
	_sync_audio_ui()
	_save_settings()
	if not audio.muted:
		audio.play_sfx("ui_click")

func _on_toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if audio != null:
		audio.play_sfx("ui_click")

func _on_sfx_volume_changed(val: float) -> void:
	if audio == null:
		return
	audio.set_sfx_volume(val / 100.0)
	_save_settings()
	audio.play_sfx("ui_click")

func _on_bgm_volume_changed(val: float) -> void:
	if audio == null:
		return
	audio.set_bgm_volume(val / 100.0)
	_save_settings()

# ---------------------------------------------------------------- flow

func _show_menu() -> void:
	state = State.MENU
	active_touch_points.clear()
	touch_steer_left = false
	touch_steer_right = false
	hud.visible = false
	podium_panel.visible = false
	pause_panel.visible = false
	menu_panel.visible = true
	get_tree().paused = false
	_clear_splash_rings()
	_clear_floating_icons()
	_clear_podium_stage()
	if confetti:
		confetti.emitting = false
	if audio != null:
		audio.set_bgm_ducked(false)
		audio.update_engine(0.0, MAX_SPEED, false, false, 1.0)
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
	preview_kart = KartFactoryScript.build_kart(animal, number, selected_kart_style)
	preview_kart.rotation.y = -0.55
	preview_root.add_child(preview_kart)

func _rebuild_player_kart() -> void:
	if racers.is_empty():
		return
	var r: Dictionary = racers[player_index]
	var old_node: Node3D = r["node"]
	var new_node: Node3D = KartFactoryScript.build_kart(r["animal"], r["number"], selected_kart_style)
	new_node.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(new_node)
	r["node"] = new_node
	if old_node != null and is_instance_valid(old_node):
		old_node.queue_free()
	_update_racer_node(r)

func _on_select_style(style: String) -> void:
	selected_kart_style = style
	for sid in style_buttons.keys():
		(style_buttons[sid] as Button).button_pressed = (sid == style)
	_build_preview(selected_animal)
	_rebuild_player_kart()
	if audio != null:
		audio.play_sfx("ui_click")
	_save_settings()

func _on_select_animal(animal: String) -> void:
	selected_animal = animal
	selected_kart_style = str(KartFactoryScript.ANIMALS[animal].get("style", "classic"))
	for sid in style_buttons.keys():
		(style_buttons[sid] as Button).button_pressed = (sid == selected_kart_style)
	_build_preview(animal)
	preview_hop_t = 0.45
	for a in animal_buttons.keys():
		(animal_buttons[a] as Button).button_pressed = (a == animal)
	for i in range(racers.size()):
		if racers[i]["animal"] == animal:
			player_index = i
			break
	_rebuild_player_kart()
	if audio != null:
		audio.play_animal_voice(animal)
	_save_settings()

func _start_countdown(start_in_auto: bool = true) -> void:
	active_touch_points.clear()
	touch_steer_left = false
	touch_steer_right = false
	_clear_splash_rings()
	_clear_floating_icons()
	_clear_podium_stage()
	menu_panel.visible = false
	podium_panel.visible = false
	hud.visible = true
	state = State.COUNTDOWN
	countdown_t = 0.0
	countdown_shown = ""
	player_stars = 0
	gauge_stars = 0
	star_combo = 0
	last_star_time = -10.0
	last_player_rank = 8
	last_input_time = 0.0
	last_honk_time = -10.0
	race_time = 0.0
	callout_timer = 0.0
	callout_panel.visible = false
	finished_order.clear()
	last_start_auto = start_in_auto
	auto_mode = start_in_auto
	if audio != null:
		audio.set_bgm_ducked(false)
		audio.play_sfx("ui_click")
	_place_racers_at_start()
	for it in items:
		it["taken"] = false
		it["node"].visible = true
	_update_mode_label()
	_update_hud()

func _on_race_again() -> void:
	_start_countdown(last_start_auto)

func _on_change_animal() -> void:
	if audio != null:
		audio.play_sfx("ui_click")
	_show_menu()

func _on_toggle_auto() -> void:
	if state != State.RACE:
		return
	auto_mode = not auto_mode
	last_input_time = race_time
	if audio != null:
		audio.play_sfx("ui_click")
	_update_mode_label()
	_toast("Só assistindo!" if auto_mode else "Você está guiando!")

func _on_pause() -> void:
	if state == State.PAUSED:
		state = state_before_pause
		pause_panel.visible = false
		get_tree().paused = false
		if audio != null:
			audio.set_bgm_ducked(false)
			audio.play_sfx("ui_click")
	elif state == State.RACE or state == State.COUNTDOWN:
		active_touch_points.clear()
		touch_steer_left = false
		touch_steer_right = false
		state_before_pause = state
		state = State.PAUSED
		pause_panel.visible = true
		get_tree().paused = true
		if audio != null:
			audio.set_bgm_ducked(true)
			audio.update_engine(0.0, MAX_SPEED, false, false, 1.0)
			audio.play_sfx("ui_click")
		if pause_resume_btn:
			pause_resume_btn.grab_focus()

func _update_mode_label() -> void:
	if mode_pill:
		mode_pill.text = "Assistindo — Espaço p/ guiar" if auto_mode else "Guiando! — Espaço p/ assistir"
		mode_pill.icon = UiIconsScript.get_icon("watch" if auto_mode else "steer", 24)

func _toast(text: String) -> void:
	if callout_panel == null:
		return
	var p: Dictionary = _player()
	if callout_icon:
		callout_icon.texture = UiIconsScript.get_icon("animal_" + str(p["animal"]), 50)
	callout_title.text = str(p["name"])
	callout_msg.text = text
	callout_panel.visible = true
	callout_timer = 3.2
	callout_panel.pivot_offset = callout_panel.size * 0.5
	callout_panel.scale = Vector2(0.82, 0.82)
	callout_panel.modulate.a = 0.0
	if callout_tween != null and callout_tween.is_valid():
		callout_tween.kill()
	callout_tween = create_tween().set_parallel(true)
	callout_tween.tween_property(callout_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	callout_tween.tween_property(callout_panel, "modulate:a", 1.0, 0.16)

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

func _recompute_touch_steer() -> void:
	var left := false
	var right := false
	for pos in active_touch_points.values():
		var p: Vector2 = pos
		if touch_left_btn != null and touch_left_btn.get_global_rect().grow(26.0).has_point(p):
			left = true
		if touch_right_btn != null and touch_right_btn.get_global_rect().grow(26.0).has_point(p):
			right = true
	touch_steer_left = left
	touch_steer_right = right

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if not touch_ui_active:
			_set_touch_ui(true)
	if audio != null:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			audio.ensure_bgm_playing()
	if state == State.RACE and touch_ui_active:
		if event is InputEventScreenTouch:
			if event.pressed:
				if touch_honk_btn != null and touch_honk_btn.get_global_rect().grow(16.0).has_point(event.position):
					_trigger_honk()
					get_viewport().set_input_as_handled()
					return
				var hit_l: bool = touch_left_btn != null and touch_left_btn.get_global_rect().grow(26.0).has_point(event.position)
				var hit_r: bool = touch_right_btn != null and touch_right_btn.get_global_rect().grow(26.0).has_point(event.position)
				if hit_l or hit_r:
					active_touch_points[event.index] = event.position
					_recompute_touch_steer()
					get_viewport().set_input_as_handled()
					return
			else:
				if active_touch_points.has(event.index):
					active_touch_points.erase(event.index)
					_recompute_touch_steer()
					get_viewport().set_input_as_handled()
					return
		elif event is InputEventScreenDrag:
			if active_touch_points.has(event.index):
				active_touch_points[event.index] = event.position
				_recompute_touch_steer()
				return
	if event.is_action_pressed("pause_game") or (state == State.PAUSED and event.is_action_pressed("ui_cancel")):
		if state == State.RACE or state == State.COUNTDOWN or state == State.PAUSED:
			_on_pause()
			get_viewport().set_input_as_handled()
		elif state == State.PODIUM:
			_show_menu()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if state == State.PAUSED:
		if audio != null:
			audio.update_engine(0.0, MAX_SPEED, false, false, delta)
		return
	anim_time += delta
	_animate_world(delta)

	if state == State.MENU:
		if preview_kart != null:
			preview_kart.rotation.y += delta * 0.55
			if preview_hop_t > 0.0:
				preview_hop_t = maxf(0.0, preview_hop_t - delta)
				var u := 1.0 - preview_hop_t / 0.45
				preview_kart.position.y = sin(u * PI) * 0.34
			else:
				preview_kart.position.y = 0.0
		if audio != null:
			audio.update_engine(0.0, MAX_SPEED, false, false, delta)
		_update_camera(delta)
		return

	if state == State.COUNTDOWN:
		countdown_t += delta
		var step := int(countdown_t)
		var label := "3" if step == 0 else ("2" if step == 1 else ("1" if step == 2 else "VAI!"))
		_update_start_lights(step)
		if label != countdown_shown:
			countdown_shown = label
			countdown_label.text = label
			countdown_label.pivot_offset = countdown_label.size * 0.5
			countdown_label.scale = Vector2(1.45, 1.45)
			if countdown_tween != null and countdown_tween.is_valid():
				countdown_tween.kill()
			countdown_tween = create_tween()
			countdown_tween.tween_property(countdown_label, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if audio != null:
				if step < 3:
					audio.play_sfx("countdown_tick", 1.0 + float(step) * 0.08)
				else:
					audio.play_sfx("countdown_go")
		if countdown_t >= 3.6:
			countdown_label.text = ""
			state = State.RACE
			race_time = 0.0
			last_input_time = 0.0
			_toast("Tá com tudo!")
		if audio != null:
			audio.update_engine(0.0, MAX_SPEED, false, false, delta)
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
		_update_splash_rings(delta)
		_update_floating_icons(delta)
		_update_hud()
		_update_camera(delta)
		if audio != null:
			var p: Dictionary = _player()
			var p_turbo := (race_time < float(p["turbo_until"]) or race_time < float(p.get("super_turbo_until", 0.0)))
			audio.update_engine(float(p["speed"]), MAX_SPEED, p_turbo, true, delta)
		_check_finish()
		return

	if state == State.PODIUM:
		podium_orbit_t += delta
		for ki in range(podium_karts.size()):
			var pk: Node3D = podium_karts[ki]
			if not is_instance_valid(pk):
				continue
			if pk.has_meta("driver"):
				var drv: Node3D = pk.get_meta("driver")
				var base_y := float(pk.get_meta("driver_base_y", drv.position.y))
				drv.position.y = base_y + absf(sin(podium_orbit_t * 4.8 + float(ki) * 1.15)) * 0.16
			if pk.has_meta("scarf"):
				(pk.get_meta("scarf") as Node3D).rotation.y = sin(podium_orbit_t * 7.5 + float(ki)) * 0.22
			if pk.has_meta("ears"):
				var ears: Array = pk.get_meta("ears")
				var bases: Array = pk.get_meta("ear_base")
				var bob := sin(podium_orbit_t * 5.2 + float(ki) * 1.3) * 0.09
				for ei in range(ears.size()):
					var eb: Vector3 = bases[ei]
					(ears[ei] as Node3D).rotation = Vector3(eb.x, eb.y, eb.z + bob)
		if audio != null:
			audio.update_engine(0.0, MAX_SPEED, false, false, delta)
		_update_camera(delta)

func _handle_input(_delta: float) -> void:
	if Input.is_action_just_pressed("honk"):
		_trigger_honk()
	var steer := Input.get_axis("steer_left", "steer_right")
	var joy_steer := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(joy_steer) > 0.25:
		steer = joy_steer
	var throttle := Input.is_action_pressed("accelerate")
	var braking := Input.is_action_pressed("brake")
	if touch_steer_left:
		steer = -1.0
		throttle = true
	elif touch_steer_right:
		steer = 1.0
		throttle = true
	if Input.is_action_just_pressed("toggle_auto"):
		_on_toggle_auto()

	if absf(steer) > 0.25 or throttle or braking:
		if auto_mode:
			auto_mode = false
			_update_mode_label()
			_toast("Você está guiando!")
		last_input_time = race_time
	elif not auto_mode and race_time - last_input_time > 8.0:
		auto_mode = true
		_update_mode_label()
		_toast("Voltou a assistir!")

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
		if race_time < float(r.get("super_turbo_until", 0.0)):
			target = SUPER_TURBO_SPEED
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
				if audio != null:
					audio.play_sfx("lap")
				_toast("Última volta!")
			if r["lap"] > TOTAL_LAPS and not r["finished"]:
				r["finished"] = true
				r["finish_time"] = race_time
				finished_order.append(r)
				if is_player:
					if audio != null:
						audio.play_sfx("finish")
					_rumble(0.20, 0.28, 0.32)
					_toast("Você terminou!")
		_update_racer_node(r)

func _update_items(delta: float) -> void:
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
		var kind: String = it["kind"]
		var check_racers: Array = racers if (kind == "puddle" or kind == "banana") else [_player()]
		for r in check_racers:
			if r["finished"]:
				continue
			if kind == "puddle" and race_time < float(r.get("splash_until", 0.0)):
				continue
			if kind == "banana" and race_time < float(r.get("spin_until", 0.0)):
				continue
			var along := fposmod(it["dist"] - fposmod(r["dist"], track.total_length), track.total_length)
			if along > track.total_length * 0.5:
				along -= track.total_length
			if absf(along) < 2.5 and absf(float(it["lateral"]) - float(r["lateral"])) < 2.2:
				_collect_item(it, r)
				break

func _trigger_super_turbo(r: Dictionary) -> void:
	gauge_stars = 0
	r["super_turbo_until"] = race_time + 3.8
	r["turbo_until"] = maxf(float(r["turbo_until"]), race_time + 3.8)
	r["joy_hop_until"] = race_time + 0.85
	if audio != null:
		audio.play_sfx("super_turbo")
		audio.play_animal_voice(str(r["animal"]))
	_spawn_floating_icon((r["node"] as Node3D).position + Vector3(0, 2.0, 0), "super_star", Color(1, 1, 1))
	_rumble(0.26, 0.22, 0.32)
	_toast("SUPER TURBO ESTRELA!")

func _collect_item(it: Dictionary, r: Dictionary) -> void:
	var kind: String = it["kind"]
	var is_player := (r == _player())
	if kind == "star":
		if race_time - last_star_time < 4.0:
			star_combo = mini(star_combo + 1, 7)
		else:
			star_combo = 0
		last_star_time = race_time
		player_stars += 1
		gauge_stars += 1
		if audio != null:
			audio.play_sfx("star", 1.0 + float(star_combo) * 0.055)
		if gauge_stars >= STARS_FOR_SUPER:
			_trigger_super_turbo(r)
		else:
			_toast("Estrela! (" + str(player_stars) + ")")
	elif kind == "box":
		player_stars += 1
		gauge_stars += 1
		r["turbo_until"] = race_time + 2.2
		if audio != null:
			audio.play_sfx("box")
		_rumble(0.20, 0.14, 0.20)
		if gauge_stars >= STARS_FOR_SUPER:
			_trigger_super_turbo(r)
		else:
			_toast("Surpresa! Turbo + Estrela!")
	elif kind == "turbo":
		if race_time >= float(r.get("turbo_until", 0.0)) - 1.5:
			r["turbo_until"] = race_time + 2.2
			if is_player:
				if audio != null:
					audio.play_sfx("turbo")
				_rumble(0.20, 0.14, 0.20)
				_toast("Turbo!")
		return
	elif kind == "puddle":
		r["slow_until"] = race_time + 1.1
		r["splash_until"] = race_time + 0.85
		_trigger_water_splash((r["node"] as Node3D).position)
		if audio != null:
			audio.play_sfx("puddle", 1.0, 1.0 if is_player else 0.35)
		if is_player:
			_rumble(0.14, 0.26, 0.16)
			_toast("Splash! Poça d'água!")
		return
	elif kind == "banana":
		r["slow_until"] = race_time + 1.15
		r["spin_until"] = race_time + 0.90
		if audio != null:
			audio.play_sfx("banana", 1.0, 1.0 if is_player else 0.35)
		if is_player:
			_rumble(0.22, 0.18, 0.18)
			_toast("Escorregou! Uuui!")

	if pickup_burst and is_player and (kind == "star" or kind == "box" or kind == "banana"):
		pickup_burst.position = (r["node"] as Node3D).position + Vector3(0, 1.0, 0)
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
	if state == State.RACE and rank < last_player_rank:
		pos_label.pivot_offset = pos_label.size * 0.5
		pos_label.scale = Vector2(1.30, 1.30)
		if rank_tween != null and rank_tween.is_valid():
			rank_tween.kill()
		rank_tween = create_tween()
		rank_tween.tween_property(pos_label, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	last_player_rank = rank
	lap_label.text = str(mini(p["lap"], TOTAL_LAPS)) + "/" + str(TOTAL_LAPS)

	if gauge_ctrl:
		gauge_ctrl.stars = gauge_stars
		gauge_ctrl.super_turbo_active = (state == State.RACE and race_time < float(p.get("super_turbo_until", 0.0)))
		gauge_ctrl.turbo_active = (state == State.RACE and race_time < float(p["turbo_until"]))
		gauge_ctrl.pulse_t = anim_time
		gauge_ctrl.queue_redraw()
		if gauge_ctrl.super_turbo_active:
			gauge_icon.texture = UiIconsScript.get_icon("super_star", 34)
			gauge_icon.custom_minimum_size = Vector2(32, 32)
			gauge_star_label.visible = false
		elif gauge_ctrl.turbo_active:
			gauge_icon.texture = UiIconsScript.get_icon("bolt", 34)
			gauge_icon.custom_minimum_size = Vector2(30, 30)
			gauge_star_label.visible = false
		else:
			gauge_icon.texture = UiIconsScript.get_icon("star", 32)
			gauge_icon.custom_minimum_size = Vector2(22, 22)
			gauge_star_label.visible = true
			gauge_star_label.text = str(gauge_stars)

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

func _clear_podium_stage() -> void:
	if podium_stage != null and is_instance_valid(podium_stage):
		podium_stage.queue_free()
	podium_stage = null
	podium_karts.clear()

func _build_podium_stage(top3: Array) -> void:
	_clear_podium_stage()
	podium_orbit_t = 0.0
	podium_stage = Node3D.new()
	podium_stage.name = "PodiumStage"
	podium_stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	var base_c: Vector3 = track.point_at(10.0)
	var tan0: Vector3 = track.tangent_at(10.0)
	var flat_tan := Vector3(tan0.x, 0.0, tan0.z)
	flat_tan = flat_tan.normalized() if flat_tan.length() > 0.001 else Vector3.FORWARD
	var yaw := atan2(-flat_tan.x, -flat_tan.z)
	podium_stage.position = base_c + Vector3(0, 0.04, 0)
	podium_stage.rotation = Vector3(0.0, yaw, 0.0)
	add_child(podium_stage)

	var ped_specs := [
		[0.0, 1.15, 2.8, 3.8, Color(1.0, 0.80, 0.14), "1"],
		[-3.1, 0.72, 2.7, 3.6, Color(0.80, 0.85, 0.92), "2"],
		[3.1, 0.42, 2.7, 3.6, Color(0.82, 0.50, 0.24), "3"],
	]
	var side_mat := ToyMaterialsScript.paint(Color(0.14, 0.28, 0.62))
	var trim_mat := ToyMaterialsScript.paint(Color(0.98, 0.98, 1.0))

	for i in range(ped_specs.size()):
		var spec: Array = ped_specs[i]
		var px: float = spec[0]
		var top_y: float = spec[1]
		var w: float = spec[2]
		var d: float = spec[3]
		var top_col: Color = spec[4]
		var num_str: String = spec[5]

		var block := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, top_y, d)
		block.mesh = bm
		block.position = Vector3(px, top_y * 0.5, 0.0)
		block.material_override = side_mat
		podium_stage.add_child(block)

		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(w + 0.16, 0.12, d + 0.16)
		cap.mesh = cm
		cap.position = Vector3(px, top_y - 0.04, 0.0)
		cap.material_override = ToyMaterialsScript.paint(top_col)
		podium_stage.add_child(cap)

		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(w + 0.12, 0.08, d + 0.12)
		trim.mesh = tm
		trim.position = Vector3(px, 0.04, 0.0)
		trim.material_override = trim_mat
		podium_stage.add_child(trim)

		var num_lbl := Label3D.new()
		num_lbl.text = num_str
		num_lbl.font_size = 96
		num_lbl.pixel_size = 0.0085 if i == 0 else 0.0068
		num_lbl.modulate = top_col
		num_lbl.outline_size = 16
		num_lbl.outline_modulate = Color(0.05, 0.08, 0.14)
		num_lbl.position = Vector3(px, top_y * 0.50, d * 0.5 + 0.03)
		podium_stage.add_child(num_lbl)

		if i < top3.size():
			var r: Dictionary = top3[i]
			var style_use := selected_kart_style if r == _player() else ""
			var pk: Node3D = KartFactoryScript.build_kart(str(r["animal"]), int(r["number"]), style_use)
			pk.position = Vector3(px, top_y + 0.03, 0.0)
			# KartFactory faces -Z; rotate PI so winners face +Z toward podium camera
			pk.rotation.y = PI
			podium_stage.add_child(pk)
			podium_karts.append(pk)

	for r in racers:
		(r["node"] as Node3D).visible = false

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
	var place_cols := [
		Color(0.85, 0.65, 0.15, 0.94), Color(0.62, 0.68, 0.76, 0.94),
		Color(0.72, 0.45, 0.24, 0.94), Color(0.10, 0.18, 0.34, 0.88),
	]
	for i in range(order.size()):
		var r: Dictionary = order[i]
		var kart_col: Color = r["color"]
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(336, 38 if i < 3 else 32)
		var border := Color(1, 0.86, 0.2) if r == _player() else Color(1, 1, 1, 0.40)
		row.add_theme_stylebox_override("panel", _arcade_style(place_cols[i] if i < 3 else place_cols[3], border, 8))
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 8)
		inner.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_child(inner)
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(4, 0)
		inner.add_child(pad)
		if i < 3:
			inner.add_child(UiIconsScript.make_icon_rect("medal_" + str(i + 1), 24))
		else:
			var pl := _big_label(str(i + 1) + "º", 17, Color(1, 1, 1))
			pl.custom_minimum_size = Vector2(24, 0)
			pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			inner.add_child(pl)
		inner.add_child(UiIconsScript.make_icon_rect("animal_" + str(r["animal"]), 24))
		var name_lbl := _big_label(str(r["name"]), 20 if i < 3 else 17, Color(1, 1, 1))
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_child(name_lbl)
		var chip := ColorRect.new()
		chip.color = kart_col
		chip.custom_minimum_size = Vector2(18, 18)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(chip)
		if r == _player():
			inner.add_child(_big_label("VOCÊ", 15, Color(1, 0.86, 0.2)))
		var rpad := Control.new()
		rpad.custom_minimum_size = Vector2(4, 0)
		inner.add_child(rpad)
		podium_rows.add_child(row)

	var top3: Array = order.slice(0, mini(3, order.size()))
	_build_podium_stage(top3)
	podium_panel.visible = true
	if podium_again_btn:
		podium_again_btn.grab_focus()
	if confetti and podium_stage != null:
		confetti.position = podium_stage.global_position + Vector3(0, 7.5, 0)
		confetti.emitting = true
	if audio != null:
		audio.update_engine(0.0, MAX_SPEED, false, false, 1.0)
		audio.play_sfx("podium")
		if top3.size() > 0:
			audio.play_animal_voice(str(top3[0]["animal"]))

# ---------------------------------------------------------------- camera

func _update_camera(_delta: float) -> void:
	if state == State.PODIUM and podium_stage != null and is_instance_valid(podium_stage):
		var local_cam := Vector3(sin(podium_orbit_t * 0.35) * 3.6, 3.25, 9.2)
		var desired_p := podium_stage.to_global(local_cam)
		var target_p := podium_stage.to_global(Vector3(0.0, 1.35, 0.0))
		camera.position = camera.position.lerp(desired_p, 0.14)
		camera.look_at(target_p, Vector3.UP)
		camera.fov = lerpf(camera.fov, 46.0, 0.10)
		if sun:
			sun.position = podium_stage.global_position + Vector3(40, 80, 20)
		if ambient_weather != null and is_instance_valid(ambient_weather):
			ambient_weather.global_position = camera.global_position + Vector3(0, 10.0, 0) + (-camera.global_transform.basis.z * 16.0)
		return

	var p: Dictionary = _player()
	var node: Node3D = p["node"]
	var tan: Vector3 = track.tangent_at(p["dist"])
	var flat_tan := Vector3(tan.x, 0.0, tan.z)
	flat_tan = flat_tan.normalized() if flat_tan.length() > 0.001 else Vector3.FORWARD
	var look: Vector3 = track.point_at(p["dist"] + 22.0)
	var desired := node.position - flat_tan * 8.4 + Vector3(0, 4.7, 0)
	camera.position = camera.position.lerp(desired, 0.18)
	camera.look_at(look + Vector3(0, 0.9, 0), Vector3.UP)
	var is_super := (state == State.RACE and race_time < float(p.get("super_turbo_until", 0.0)))
	var is_turbo := (state == State.RACE and race_time < float(p["turbo_until"]))
	var target_fov := 58.0 if is_super else (55.5 if is_turbo else 50.0)
	camera.fov = lerpf(camera.fov, target_fov, 0.10)
	if sun:
		sun.position = node.position + Vector3(40, 80, 20)
	if ambient_weather != null and is_instance_valid(ambient_weather):
		ambient_weather.global_position = camera.global_position + Vector3(0, 10.0, 0) + (-camera.global_transform.basis.z * 16.0)
