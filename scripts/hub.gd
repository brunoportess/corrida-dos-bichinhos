extends Control

## Vila dos Bichinhos — Central console-style hub connecting all 4 calm,
## kid-friendly games with touch, mouse, keyboard, gamepad, and TV remote support.

const UiIconsScript := preload("res://scripts/ui_icons.gd")
const KartFactoryScript := preload("res://scripts/kart_factory.gd")

const ANIMALS := ["dog", "cat", "sheep", "bunny", "fox", "panda", "turtle", "monkey"]

var _audio: Node = null
var _mute_btn: Button = null
var _first_card: Button = null
var _time := 0.0
var _clouds: Array = [
	{"x": 0.12, "y": 0.14, "s": 1.0, "v": 0.008},
	{"x": 0.52, "y": 0.09, "s": 0.85, "v": 0.006},
	{"x": 0.84, "y": 0.18, "s": 1.15, "v": 0.007},
	{"x": 0.30, "y": 0.28, "s": 0.70, "v": 0.005},
]

func _ready() -> void:
	_audio = get_node_or_null("/root/GameAudio")
	if _audio != null:
		_audio.set_bgm_ducked(false)
		_audio.update_engine(0.0, 14.0, false, false, 1.0)
		_audio.set_bgm_track(1)
	_build_ui()
	_sync_audio_ui()
	if _first_card != null:
		_first_card.grab_focus()

func _process(delta: float) -> void:
	_time += delta
	for c in _clouds:
		c["x"] = fposmod(float(c["x"]) + float(c["v"]) * delta + 0.15, 1.30) - 0.15
	queue_redraw()

func _input(event: InputEvent) -> void:
	if _audio != null:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			_audio.ensure_bgm_playing()

func _draw() -> void:
	var w := size.x
	var h := size.y
	# Soft sunlit sky gradient bands
	draw_rect(Rect2(0, 0, w, h), Color(0.24, 0.58, 0.96))
	draw_rect(Rect2(0, h * 0.22, w, h * 0.32), Color(0.36, 0.68, 0.98))
	draw_rect(Rect2(0, h * 0.48, w, h * 0.52), Color(0.54, 0.80, 1.0))

	# Gentle smiling sun glow in top-right
	var sun_pos := Vector2(w * 0.90, h * 0.15)
	draw_circle(sun_pos, 72.0, Color(1.0, 0.94, 0.56, 0.24))
	draw_circle(sun_pos, 46.0, Color(1.0, 0.90, 0.32, 0.88))

	# Drifting fluffy clouds
	for c in _clouds:
		var cp := Vector2(float(c["x"]) * w, float(c["y"]) * h)
		var sc := float(c["s"])
		var cc := Color(1, 1, 1, 0.82)
		draw_circle(cp, 34.0 * sc, cc)
		draw_circle(cp + Vector2(-28.0 * sc, 10.0 * sc), 24.0 * sc, cc)
		draw_circle(cp + Vector2(30.0 * sc, 8.0 * sc), 26.0 * sc, cc)

	# Rolling toy meadow hills at bottom
	draw_circle(Vector2(w * 0.18, h * 1.15), h * 0.48, Color(0.24, 0.68, 0.28))
	draw_circle(Vector2(w * 0.82, h * 1.18), h * 0.52, Color(0.20, 0.60, 0.24))
	draw_circle(Vector2(w * 0.50, h * 1.24), h * 0.50, Color(0.28, 0.74, 0.30))

func _big_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.18, 0.95))
	l.add_theme_constant_override("outline_size", 7)
	return l

func _style(bg: Color, border := Color(1, 1, 1, 0.92), radius := 20, bw := 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.shadow_color = Color(0.02, 0.06, 0.16, 0.45)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 4)
	return sb

func _icon_btn(icon_id: String, bg: Color, sz := Vector2(56, 46), icon_px := 26) -> Button:
	var b := Button.new()
	b.custom_minimum_size = sz
	b.icon = UiIconsScript.get_icon(icon_id, icon_px)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _style(bg, Color(1, 1, 1, 0.9), 14, 3))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.14), Color(1, 1, 1), 14, 3))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.12), Color(1, 0.9, 0.25), 14, 3))
	return b

func _make_game_card(title_text: String, sub_text: String, icon_id: String, bg: Color, scene_path: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(436, 174)
	btn.add_theme_stylebox_override("normal", _style(bg, Color(1, 1, 1, 0.92), 24, 4))
	btn.add_theme_stylebox_override("hover", _style(bg.lightened(0.11), Color(1, 1, 1), 24, 5))
	btn.add_theme_stylebox_override("pressed", _style(bg.darkened(0.10), Color(1.0, 0.90, 0.22), 24, 5))
	btn.add_theme_stylebox_override("focus", _style(bg.lightened(0.12), Color(1.0, 0.92, 0.22), 24, 6))

	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_bottom", 16)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(pad)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(hbox)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(96, 96)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.55), 22, 2))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(badge)
	var icon_rect := UiIconsScript.make_icon_rect(icon_id, 68)
	icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.add_child(icon_rect)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(vbox)

	var tl := _big_label(title_text, 28, Color(1, 1, 1))
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(tl)
	var sl := _big_label(sub_text, 18, Color(1.0, 0.96, 0.80))
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(sl)

	btn.pressed.connect(func(): _open_game(scene_path, btn))
	return btn

func _build_ui() -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(920, 0)
	vb.add_theme_constant_override("separation", 18)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(vb)

	# Header
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 14)
	vb.add_child(header)
	header.add_child(UiIconsScript.make_icon_rect("paw", 44))
	header.add_child(_big_label("Vila dos Bichinhos", 46, Color(1.0, 0.88, 0.20)))
	_mute_btn = _icon_btn("sound_on", Color(0.14, 0.34, 0.62, 0.92))
	_mute_btn.pressed.connect(_on_toggle_mute)
	header.add_child(_mute_btn)
	var fs_btn := _icon_btn("fullscreen", Color(0.14, 0.34, 0.62, 0.92))
	fs_btn.pressed.connect(_on_toggle_fullscreen)
	header.add_child(fs_btn)

	var sub := _big_label("Escolha uma brincadeira:", 22, Color(1, 1, 1))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	# 2x2 Game Cards
	var grid_c := CenterContainer.new()
	vb.add_child(grid_c)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 20)
	grid_c.add_child(grid)

	var c1 := _make_game_card("Corrida dos Bichinhos", "Correr de kart e assistir", "kart_classic", Color(0.90, 0.26, 0.16), "res://scenes/main.tscn")
	var c2 := _make_game_card("Cores e Formas", "Encontre a cor e a forma", "shapes", Color(0.18, 0.66, 0.32), "res://scenes/game_shapes.tscn")
	var c3 := _make_game_card("Memória dos Bichinhos", "Ache os pares fofinhos", "cards", Color(0.16, 0.48, 0.88), "res://scenes/game_memory.tscn")
	var c4 := _make_game_card("Xilofone Musical", "Toque e siga a luzinha", "xylophone", Color(0.56, 0.28, 0.82), "res://scenes/game_xylophone.tscn")
	grid.add_child(c1)
	grid.add_child(c2)
	grid.add_child(c3)
	grid.add_child(c4)
	_first_card = c1

	# Interactive Animal Choir Row at bottom
	var choir_c := CenterContainer.new()
	vb.add_child(choir_c)
	var choir := HBoxContainer.new()
	choir.add_theme_constant_override("separation", 12)
	choir_c.add_child(choir)
	for animal in ANIMALS:
		var info: Dictionary = KartFactoryScript.ANIMALS[animal]
		var col: Color = info["kart"]
		var ab := Button.new()
		ab.custom_minimum_size = Vector2(64, 64)
		ab.icon = UiIconsScript.get_icon("animal_" + animal, 48)
		ab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ab.focus_mode = Control.FOCUS_NONE
		ab.add_theme_stylebox_override("normal", _style(col.lightened(0.10), Color(1, 1, 1, 0.90), 32, 3))
		ab.add_theme_stylebox_override("hover", _style(col.lightened(0.22), Color(1, 1, 1), 32, 3))
		ab.add_theme_stylebox_override("pressed", _style(col, Color(1, 0.9, 0.25), 32, 4))
		ab.pressed.connect(func(): _on_animal_tap(animal, ab))
		choir.add_child(ab)

func _on_animal_tap(animal: String, btn: Button) -> void:
	if _audio != null:
		_audio.play_animal_voice(animal)
	btn.pivot_offset = btn.size * 0.5
	btn.scale = Vector2(1.24, 1.24)
	var tw := create_tween()
	tw.tween_property(btn, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _open_game(scene_path: String, _btn: Button) -> void:
	if _audio != null:
		_audio.play_sfx("ui_click")
	get_tree().change_scene_to_file(scene_path)

func _sync_audio_ui() -> void:
	if _audio == null or _mute_btn == null:
		return
	var icon_id := "sound_off" if _audio.muted else "sound_on"
	_mute_btn.icon = UiIconsScript.get_icon(icon_id, 26)

func _on_toggle_mute() -> void:
	if _audio == null:
		return
	_audio.set_muted(not _audio.muted)
	_audio.save_audio_settings()
	_sync_audio_ui()
	if not _audio.muted:
		_audio.play_sfx("ui_click")

func _on_toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if _audio != null:
		_audio.play_sfx("ui_click")
