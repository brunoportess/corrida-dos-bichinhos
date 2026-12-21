extends Control

## Xilofone Musical dos Bichinhos — Rainbow 8-key toy xylophone with
## Free Play mode and Guided "Siga a Luzinha" classic melodies.

const UiIconsScript := preload("res://scripts/ui_icons.gd")

const NOTES := [
	{"label": "Dó",  "col": Color(0.95, 0.24, 0.22), "animal": "dog",    "h": 344},
	{"label": "Ré",  "col": Color(0.98, 0.52, 0.14), "animal": "cat",    "h": 329},
	{"label": "Mi",  "col": Color(1.00, 0.80, 0.14), "animal": "sheep",  "h": 314},
	{"label": "Fá",  "col": Color(0.24, 0.76, 0.30), "animal": "bunny",  "h": 299},
	{"label": "Sol", "col": Color(0.16, 0.68, 0.86), "animal": "fox",    "h": 284},
	{"label": "Lá",  "col": Color(0.22, 0.44, 0.94), "animal": "panda",  "h": 269},
	{"label": "Si",  "col": Color(0.58, 0.30, 0.88), "animal": "turtle", "h": 254},
	{"label": "Dó+", "col": Color(0.92, 0.32, 0.66), "animal": "monkey", "h": 239},
]

const SONGS := [
	{"name": "Brilha Estrelinha", "notes": [0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0]},
	{"name": "Parabéns",          "notes": [0, 0, 1, 0, 3, 2, 0, 0, 1, 0, 4, 3]},
	{"name": "Escala Alegre",     "notes": [0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1, 0]},
]

var _audio: Node = null
var _guided := false
var _song_idx := 0
var _step := 0
var _time := 0.0

var _mute_btn: Button
var _free_btn: Button
var _guide_btn: Button
var _song_btn: Button
var _status_lbl: Label
var _key_btns: Array[Button] = []
var _animal_rects: Array[TextureRect] = []
var _hint_stars: Array[TextureRect] = []
var _confetti: CPUParticles2D
var _active_touches: Dictionary = {}
var _last_play_ms: Array[int] = []

func _ready() -> void:
	_last_play_ms.resize(NOTES.size())
	_last_play_ms.fill(-1000)
	_audio = get_node_or_null("/root/GameAudio")
	if _audio != null:
		_audio.set_bgm_ducked(false)
		_audio.stop_bgm()
	_build_ui()
	_sync_audio_ui()
	_refresh_mode_ui()
	if _key_btns.size() > 0:
		_key_btns[0].grab_focus()

func _process(delta: float) -> void:
	_time += delta
	# Gentle pulsing on target hint star in Guided mode
	if _guided:
		var song: Array = SONGS[_song_idx]["notes"]
		if _step < song.size():
			var target: int = song[_step]
			var s_rect: TextureRect = _hint_stars[target]
			s_rect.pivot_offset = s_rect.size * 0.5
			var pulse := 1.0 + sin(_time * 6.5) * 0.16
			s_rect.scale = Vector2(pulse, pulse)
	queue_redraw()

func _key_at_pos(pos: Vector2) -> int:
	for i in range(_key_btns.size()):
		if _key_btns[i].get_global_rect().has_point(pos):
			return i
	return -1

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game") or event.is_action_pressed("ui_cancel"):
		_go_home()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var ki := _key_at_pos(event.position)
			if ki != -1:
				_active_touches[event.index] = ki
				_play_key(ki)
				get_viewport().set_input_as_handled()
		else:
			_active_touches.erase(event.index)
		return
	if event is InputEventScreenDrag:
		var ki := _key_at_pos(event.position)
		if ki != -1 and int(_active_touches.get(event.index, -1)) != ki:
			_active_touches[event.index] = ki
			_play_key(ki)
			get_viewport().set_input_as_handled()
		elif ki == -1 and _active_touches.has(event.index):
			_active_touches[event.index] = -1
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		var map := {
			KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3,
			KEY_5: 4, KEY_6: 5, KEY_7: 6, KEY_8: 7,
			KEY_A: 0, KEY_S: 1, KEY_D: 2, KEY_F: 3,
			KEY_G: 4, KEY_H: 5, KEY_J: 6, KEY_K: 7,
		}
		if map.has(k):
			_play_key(int(map[k]))
			get_viewport().set_input_as_handled()

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), Color(0.18, 0.24, 0.54))
	draw_rect(Rect2(0, h * 0.40, w, h * 0.60), Color(0.28, 0.36, 0.68))
	# Warm glowing stage spotlights
	draw_circle(Vector2(w * 0.25, h * 0.15), 140.0, Color(1.0, 0.86, 0.38, 0.10))
	draw_circle(Vector2(w * 0.75, h * 0.15), 140.0, Color(0.45, 0.86, 1.0, 0.10))
	# Wooden toy frame rail beneath keys
	draw_rect(Rect2(w * 0.08, h * 0.87, w * 0.84, 24.0), Color(0.56, 0.34, 0.18))
	draw_rect(Rect2(w * 0.08, h * 0.87, w * 0.84, 6.0), Color(0.74, 0.48, 0.26))

func _big_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16, 0.95))
	l.add_theme_constant_override("outline_size", 6)
	return l

func _style(bg: Color, border := Color(1, 1, 1, 0.92), radius := 18, bw := 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.shadow_color = Color(0.02, 0.04, 0.12, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	return sb

func _btn(text: String, bg: Color, sz: Vector2, fs: int, icon_id := "", icon_px := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = sz
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16))
	b.add_theme_constant_override("outline_size", 5)
	if icon_id != "":
		b.icon = UiIconsScript.get_icon(icon_id, icon_px)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if text == "" else HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_stylebox_override("normal", _style(bg, Color(1, 1, 1, 0.92), 14, 3))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.12), Color(1, 1, 1), 14, 3))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.10), Color(1, 0.9, 0.22), 14, 3))
	b.add_theme_stylebox_override("focus", _style(bg.lightened(0.14), Color(1, 0.92, 0.22), 14, 5))
	return b

func _build_ui() -> void:
	var root_v := VBoxContainer.new()
	root_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_v.add_theme_constant_override("separation", 12)
	add_child(root_v)

	# Top bar
	var top_pad := MarginContainer.new()
	top_pad.add_theme_constant_override("margin_left", 24)
	top_pad.add_theme_constant_override("margin_right", 24)
	top_pad.add_theme_constant_override("margin_top", 18)
	root_v.add_child(top_pad)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top_pad.add_child(top)

	var back := _btn("Jogos", Color(0.14, 0.34, 0.68), Vector2(140, 48), 20, "back", 24)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_go_home)
	top.add_child(back)

	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp1)

	_free_btn = _btn("Modo Livre", Color(0.18, 0.62, 0.34), Vector2(190, 46), 19, "music", 24)
	_free_btn.toggle_mode = true
	_free_btn.focus_mode = Control.FOCUS_NONE
	_free_btn.add_theme_stylebox_override("pressed", _style(Color(0.22, 0.74, 0.38), Color(1, 0.9, 0.22), 14, 4))
	_free_btn.pressed.connect(func(): _set_guided(false))
	top.add_child(_free_btn)

	_guide_btn = _btn("Siga a Luzinha", Color(0.86, 0.56, 0.14), Vector2(215, 46), 19, "bulb", 24)
	_guide_btn.toggle_mode = true
	_guide_btn.focus_mode = Control.FOCUS_NONE
	_guide_btn.add_theme_stylebox_override("pressed", _style(Color(0.96, 0.66, 0.14), Color(1, 0.9, 0.22), 14, 4))
	_guide_btn.pressed.connect(func(): _set_guided(true))
	top.add_child(_guide_btn)

	_song_btn = _btn("Brilha Estrelinha", Color(0.56, 0.28, 0.82), Vector2(225, 46), 18, "retry", 22)
	_song_btn.focus_mode = Control.FOCUS_NONE
	_song_btn.pressed.connect(_on_next_song)
	top.add_child(_song_btn)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp2)

	_mute_btn = _btn("", Color(0.14, 0.34, 0.68), Vector2(56, 48), 20, "sound_on", 26)
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.pressed.connect(_on_toggle_mute)
	top.add_child(_mute_btn)

	_status_lbl = _big_label("Toque nas teclas coloridas!", 28, Color(1.0, 0.94, 0.45))
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_status_lbl)

	# 8 Rainbow Xylophone Keys
	var keys_c := CenterContainer.new()
	keys_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(keys_c)
	var keys_h := HBoxContainer.new()
	keys_h.alignment = BoxContainer.ALIGNMENT_CENTER
	keys_h.add_theme_constant_override("separation", 18)
	keys_c.add_child(keys_h)

	for i in range(NOTES.size()):
		var nd: Dictionary = NOTES[i]
		var col: Color = nd["col"]
		var kh: int = nd["h"]

		var col_v := VBoxContainer.new()
		col_v.alignment = BoxContainer.ALIGNMENT_END
		col_v.add_theme_constant_override("separation", 10)
		col_v.custom_minimum_size = Vector2(114, 480)
		keys_h.add_child(col_v)

		var star_r := UiIconsScript.make_icon_rect("super_star", 44)
		star_r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		star_r.modulate.a = 0.0
		col_v.add_child(star_r)
		_hint_stars.append(star_r)

		var anim_r := UiIconsScript.make_icon_rect("animal_" + str(nd["animal"]), 68)
		anim_r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col_v.add_child(anim_r)
		_animal_rects.append(anim_r)

		var kb := Button.new()
		kb.custom_minimum_size = Vector2(114, kh)
		kb.pivot_offset = Vector2(57, kh * 0.5)
		kb.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		kb.add_theme_stylebox_override("normal", _style(col, Color(1, 1, 1, 0.90), 22, 4))
		kb.add_theme_stylebox_override("hover", _style(col.lightened(0.14), Color(1, 1, 1), 22, 5))
		kb.add_theme_stylebox_override("pressed", _style(col.lightened(0.28), Color(1, 0.92, 0.22), 22, 6))
		kb.add_theme_stylebox_override("focus", _style(col.lightened(0.12), Color(1, 0.92, 0.22), 22, 6))
		var kv := VBoxContainer.new()
		kv.set_anchors_preset(Control.PRESET_FULL_RECT)
		kv.alignment = BoxContainer.ALIGNMENT_END
		kv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kb.add_child(kv)
		var kl := _big_label(str(nd["label"]), 26, Color(1, 1, 1))
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kv.add_child(kl)
		var kpad := Control.new()
		kpad.custom_minimum_size = Vector2(0, 18)
		kv.add_child(kpad)

		kb.pressed.connect(func(): _play_key(i))
		col_v.add_child(kb)
		_key_btns.append(kb)

	var bot_pad := Control.new()
	bot_pad.custom_minimum_size = Vector2(0, 26)
	root_v.add_child(bot_pad)

	_confetti = CPUParticles2D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.explosiveness = 0.88
	_confetti.amount = 64
	_confetti.lifetime = 2.0
	_confetti.position = Vector2(640, 240)
	_confetti.direction = Vector2(0, -1)
	_confetti.spread = 110.0
	_confetti.gravity = Vector2(0, 320)
	_confetti.initial_velocity_min = 220.0
	_confetti.initial_velocity_max = 480.0
	_confetti.scale_amount_min = 8.0
	_confetti.scale_amount_max = 15.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.86, 0.16))
	ramp.add_point(0.5, Color(0.28, 0.82, 1.0))
	ramp.add_point(1.0, Color(1.0, 0.42, 0.68, 0.0))
	_confetti.color_ramp = ramp
	add_child(_confetti)

func _set_guided(enabled: bool) -> void:
	_guided = enabled
	_step = 0
	if _audio != null:
		_audio.play_sfx("ui_click")
	_refresh_mode_ui()

func _on_next_song() -> void:
	_song_idx = (_song_idx + 1) % SONGS.size()
	_step = 0
	if _audio != null:
		_audio.play_sfx("ui_click")
	_refresh_mode_ui()

func _refresh_mode_ui() -> void:
	_free_btn.button_pressed = not _guided
	_guide_btn.button_pressed = _guided
	_song_btn.visible = _guided
	_song_btn.text = str(SONGS[_song_idx]["name"])
	for i in range(NOTES.size()):
		var nd: Dictionary = NOTES[i]
		var col: Color = nd["col"]
		_hint_stars[i].modulate.a = 0.0
		_key_btns[i].add_theme_stylebox_override("normal", _style(col, Color(1, 1, 1, 0.90), 22, 4))
	if _guided:
		var song: Array = SONGS[_song_idx]["notes"]
		if _step < song.size():
			var t: int = song[_step]
			var tcol: Color = NOTES[t]["col"]
			_hint_stars[t].modulate.a = 1.0
			_key_btns[t].add_theme_stylebox_override("normal", _style(tcol.lightened(0.18), Color(1.0, 0.92, 0.18), 22, 7))
			_status_lbl.text = str(SONGS[_song_idx]["name"]) + " — toque a estrela! (" + str(_step) + "/" + str(song.size()) + ")"
	else:
		_status_lbl.text = "Modo Livre — toque nas teclas ou nos números 1 a 8!"

func _spawn_note_pop(idx: int) -> void:
	var anim_r: TextureRect = _animal_rects[idx]
	var pop := UiIconsScript.make_icon_rect("music", 36)
	pop.global_position = anim_r.global_position + Vector2(16, -8)
	add_child(pop)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pop, "position:y", pop.position.y - 72.0, 0.65)
	tw.tween_property(pop, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(pop.queue_free)

func _play_key(idx: int) -> void:
	if idx < 0 or idx >= _key_btns.size():
		return
	var now_ms := Time.get_ticks_msec()
	if idx < _last_play_ms.size() and now_ms - _last_play_ms[idx] < 55:
		return
	if idx < _last_play_ms.size():
		_last_play_ms[idx] = now_ms
	if _audio != null:
		_audio.play_note(idx)

	var kb: Button = _key_btns[idx]
	kb.pivot_offset = kb.size * 0.5
	kb.scale = Vector2(0.95, 0.95)
	var tw := create_tween()
	tw.tween_property(kb, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var ar: TextureRect = _animal_rects[idx]
	ar.pivot_offset = ar.size * 0.5
	ar.scale = Vector2(1.26, 1.26)
	var atw := create_tween()
	atw.tween_property(ar, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_spawn_note_pop(idx)

	if _guided:
		var song: Array = SONGS[_song_idx]["notes"]
		if _step < song.size() and idx == int(song[_step]):
			_step += 1
			if _step >= song.size():
				_on_song_complete()
			else:
				_refresh_mode_ui()

func _on_song_complete() -> void:
	_status_lbl.text = "Bravo! Linda música!"
	for i in range(NOTES.size()):
		_hint_stars[i].modulate.a = 0.0
		var ar: TextureRect = _animal_rects[i]
		ar.pivot_offset = ar.size * 0.5
		var tw := create_tween()
		tw.tween_interval(float(i) * 0.06)
		tw.tween_property(ar, "scale", Vector2(1.30, 1.30), 0.16)
		tw.tween_property(ar, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _confetti:
		_confetti.position = size * Vector2(0.5, 0.30)
		_confetti.restart()
		_confetti.emitting = true
	if _audio != null:
		_audio.play_sfx("podium")
	await get_tree().create_timer(1.8).timeout
	if is_inside_tree() and _guided:
		_step = 0
		_refresh_mode_ui()

func _sync_audio_ui() -> void:
	if _audio == null or _mute_btn == null:
		return
	_mute_btn.icon = UiIconsScript.get_icon("sound_off" if _audio.muted else "sound_on", 26)

func _on_toggle_mute() -> void:
	if _audio == null:
		return
	_audio.set_muted(not _audio.muted)
	_audio.save_audio_settings()
	_sync_audio_ui()
	if not _audio.muted:
		_audio.play_sfx("ui_click")

func _go_home() -> void:
	if _audio != null:
		_audio.play_sfx("ui_click")
	get_tree().change_scene_to_file("res://scenes/hub.tscn")
