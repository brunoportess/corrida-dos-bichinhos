extends Control

## Cores e Formas dos Bichinhos — Calm educational matching game (zero punishment).
## Supports touch, mouse, keyboard, gamepad, and Samsung BU8000 TV remote.

const UiIconsScript := preload("res://scripts/ui_icons.gd")
const KartFactoryScript := preload("res://scripts/kart_factory.gd")

const ANIMALS := ["dog", "cat", "sheep", "bunny", "fox", "panda", "turtle", "monkey"]
const COLORS := [
	{"id": "red",    "name": "Vermelho", "fem": "Vermelha", "col": Color(0.94, 0.22, 0.20)},
	{"id": "blue",   "name": "Azul",     "fem": "Azul",     "col": Color(0.18, 0.54, 0.96)},
	{"id": "yellow", "name": "Amarelo",  "fem": "Amarela",  "col": Color(1.0, 0.82, 0.14)},
	{"id": "green",  "name": "Verde",    "fem": "Verde",    "col": Color(0.20, 0.74, 0.30)},
	{"id": "purple", "name": "Roxo",     "fem": "Roxa",     "col": Color(0.62, 0.32, 0.90)},
]
const SHAPES := [
	{"id": "circle",   "name": "Círculo",   "art": "o", "fem": false},
	{"id": "square",   "name": "Quadrado",  "art": "o", "fem": false},
	{"id": "triangle", "name": "Triângulo", "art": "o", "fem": false},
	{"id": "star",     "name": "Estrela",   "art": "a", "fem": true},
	{"id": "heart",    "name": "Coração",   "art": "o", "fem": false},
]

enum Mode { BOTH, COLORS, SHAPES }

var _audio: Node = null
var _mode: int = Mode.BOTH
var _score := 0
var _locked := false
var _correct_idx := 0
var _last_key := ""
var _host_idx := 0
var _time := 0.0

var _mute_btn: Button
var _mode_btn: Button
var _score_lbl: Label
var _host_rect: TextureRect
var _target_preview: TextureRect
var _prompt_lbl: Label
var _feedback_lbl: Label
var _option_btns: Array[Button] = []
var _option_icons: Array[TextureRect] = []
var _option_lbls: Array[Label] = []
var _confetti: CPUParticles2D

func _ready() -> void:
	randomize()
	_audio = get_node_or_null("/root/GameAudio")
	if _audio != null:
		_audio.set_bgm_ducked(false)
		_audio.set_bgm_track(2)
	_build_ui()
	_sync_audio_ui()
	_next_round()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _input(event: InputEvent) -> void:
	if _audio != null:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			_audio.ensure_bgm_playing()
	if event.is_action_pressed("pause_game") or event.is_action_pressed("ui_cancel"):
		_go_home()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), Color(0.28, 0.72, 0.96))
	draw_rect(Rect2(0, h * 0.35, w, h * 0.65), Color(0.56, 0.86, 1.0))
	draw_circle(Vector2(w * 0.14, h * 0.18), 52.0, Color(1.0, 0.92, 0.44, 0.35))
	var cx := fposmod(_time * 18.0, w + 180.0) - 90.0
	draw_circle(Vector2(cx, h * 0.16), 30.0, Color(1, 1, 1, 0.72))
	draw_circle(Vector2(cx + 28.0, h * 0.18), 22.0, Color(1, 1, 1, 0.72))
	draw_circle(Vector2(w * 0.25, h * 1.18), h * 0.44, Color(0.26, 0.72, 0.32))
	draw_circle(Vector2(w * 0.78, h * 1.20), h * 0.46, Color(0.22, 0.66, 0.28))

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
	sb.shadow_color = Color(0.02, 0.06, 0.16, 0.42)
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
	root_v.add_theme_constant_override("separation", 18)
	add_child(root_v)

	# Top bar
	var top_pad := MarginContainer.new()
	top_pad.add_theme_constant_override("margin_left", 24)
	top_pad.add_theme_constant_override("margin_right", 24)
	top_pad.add_theme_constant_override("margin_top", 18)
	root_v.add_child(top_pad)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top_pad.add_child(top)

	var back := _btn("Jogos", Color(0.14, 0.34, 0.68), Vector2(140, 48), 20, "back", 24)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_go_home)
	top.add_child(back)

	var spacer_l := Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer_l)

	_mode_btn = _btn("Cores e Formas", Color(0.18, 0.64, 0.30), Vector2(260, 48), 21, "shapes", 26)
	_mode_btn.focus_mode = Control.FOCUS_NONE
	_mode_btn.pressed.connect(_on_cycle_mode)
	top.add_child(_mode_btn)

	var spacer_r := Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer_r)

	var score_pill := PanelContainer.new()
	score_pill.add_theme_stylebox_override("panel", _style(Color(0.08, 0.20, 0.42, 0.90), Color(1.0, 0.86, 0.22), 14, 3))
	top.add_child(score_pill)
	var score_h := HBoxContainer.new()
	score_h.add_theme_constant_override("separation", 6)
	score_h.alignment = BoxContainer.ALIGNMENT_CENTER
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 14)
	sm.add_theme_constant_override("margin_right", 14)
	score_pill.add_child(sm)
	sm.add_child(score_h)
	score_h.add_child(UiIconsScript.make_icon_rect("star", 26))
	_score_lbl = _big_label("0", 26, Color(1.0, 0.90, 0.22))
	score_h.add_child(_score_lbl)

	_mute_btn = _btn("", Color(0.14, 0.34, 0.68), Vector2(56, 48), 20, "sound_on", 26)
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.pressed.connect(_on_toggle_mute)
	top.add_child(_mute_btn)

	# Prompt Banner
	var banner_c := CenterContainer.new()
	root_v.add_child(banner_c)
	var banner := PanelContainer.new()
	banner.custom_minimum_size = Vector2(820, 122)
	banner.add_theme_stylebox_override("panel", _style(Color(0.08, 0.22, 0.46, 0.92), Color(1, 1, 1, 0.95), 24, 4))
	banner_c.add_child(banner)
	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 24)
	bm.add_theme_constant_override("margin_right", 24)
	banner.add_child(bm)
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 20)
	bm.add_child(bh)
	_host_rect = UiIconsScript.make_icon_rect("animal_dog", 82)
	bh.add_child(_host_rect)
	_prompt_lbl = _big_label("Encontre!", 34, Color(1, 1, 1))
	_prompt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bh.add_child(_prompt_lbl)
	_target_preview = TextureRect.new()
	_target_preview.custom_minimum_size = Vector2(78, 78)
	_target_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_target_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_target_preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(_target_preview)

	# Feedback message
	_feedback_lbl = _big_label("", 30, Color(1.0, 0.92, 0.24))
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.custom_minimum_size = Vector2(0, 40)
	root_v.add_child(_feedback_lbl)

	# 3 giant choice cards
	var opts_c := CenterContainer.new()
	opts_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(opts_c)
	var opts_h := HBoxContainer.new()
	opts_h.alignment = BoxContainer.ALIGNMENT_CENTER
	opts_h.add_theme_constant_override("separation", 34)
	opts_c.add_child(opts_h)

	for i in range(3):
		var b := Button.new()
		b.custom_minimum_size = Vector2(276, 252)
		b.add_theme_stylebox_override("normal", _style(Color(0.96, 0.98, 1.0, 0.96), Color(0.18, 0.42, 0.78), 26, 5))
		b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1), Color(0.28, 0.68, 1.0), 26, 6))
		b.add_theme_stylebox_override("pressed", _style(Color(1, 0.98, 0.88), Color(1.0, 0.84, 0.16), 26, 6))
		b.add_theme_stylebox_override("focus", _style(Color(1, 1, 1), Color(1.0, 0.86, 0.16), 26, 7))
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 12)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(132, 132)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ic)
		var lb := _big_label("", 24, Color(0.12, 0.22, 0.42))
		lb.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.85))
		lb.add_theme_constant_override("outline_size", 3)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lb)
		b.pressed.connect(func(): _on_choose(i))
		opts_h.add_child(b)
		_option_btns.append(b)
		_option_icons.append(ic)
		_option_lbls.append(lb)

	# 2D Celebration Confetti
	_confetti = CPUParticles2D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.explosiveness = 0.92
	_confetti.amount = 38
	_confetti.lifetime = 1.3
	_confetti.direction = Vector2(0, -1)
	_confetti.spread = 75.0
	_confetti.gravity = Vector2(0, 420)
	_confetti.initial_velocity_min = 240.0
	_confetti.initial_velocity_max = 460.0
	_confetti.scale_amount_min = 8.0
	_confetti.scale_amount_max = 14.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.86, 0.16))
	ramp.add_point(0.5, Color(0.28, 0.82, 1.0))
	ramp.add_point(1.0, Color(1.0, 0.42, 0.68, 0.0))
	_confetti.color_ramp = ramp
	add_child(_confetti)

func _on_cycle_mode() -> void:
	_mode = (_mode + 1) % 3
	var names := {Mode.BOTH: "Cores e Formas", Mode.COLORS: "Só Cores", Mode.SHAPES: "Só Formas"}
	_mode_btn.text = str(names[_mode])
	if _audio != null:
		_audio.play_sfx("ui_click")
	_next_round()

func _next_round() -> void:
	_locked = false
	_feedback_lbl.text = ""
	_host_idx = (_host_idx + 1) % ANIMALS.size()
	var host: String = ANIMALS[_host_idx]
	_host_rect.texture = UiIconsScript.get_icon("animal_" + host, 82)
	var host_name: String = str(KartFactoryScript.ANIMALS[host]["name"])

	var target_c: Dictionary = COLORS[randi() % COLORS.size()]
	var target_s: Dictionary = SHAPES[randi() % SHAPES.size()]
	var key: String = str(_mode) + "_" + str(target_c["id"]) + "_" + str(target_s["id"])
	if key == _last_key:
		target_c = COLORS[(COLORS.find(target_c) + 1) % COLORS.size()]
		target_s = SHAPES[(SHAPES.find(target_s) + 1) % SHAPES.size()]
	_last_key = str(_mode) + "_" + str(target_c["id"]) + "_" + str(target_s["id"])

	var choices: Array = []
	var target_item := {"c": target_c, "s": target_s}
	choices.append(target_item)

	if _mode == Mode.COLORS:
		target_s = SHAPES[0] # circle for pure color focus
		target_item["s"] = target_s
		var pool_c: Array = COLORS.duplicate()
		pool_c.shuffle()
		for c in pool_c:
			if c["id"] != target_c["id"] and choices.size() < 3:
				choices.append({"c": c, "s": target_s})
		_prompt_lbl.text = host_name + ": encontre a cor " + str(target_c["name"]) + "!"
	elif _mode == Mode.SHAPES:
		var pool_s: Array = SHAPES.duplicate()
		pool_s.shuffle()
		for s in pool_s:
			if s["id"] != target_s["id"] and choices.size() < 3:
				choices.append({"c": target_c, "s": s})
		_prompt_lbl.text = host_name + ": encontre " + str(target_s["art"]) + " " + str(target_s["name"]) + "!"
	else:
		var tries := 0
		while choices.size() < 3 and tries < 40:
			tries += 1
			var rc: Dictionary = COLORS[randi() % COLORS.size()]
			var rs: Dictionary = SHAPES[randi() % SHAPES.size()]
			var dup := false
			for existing in choices:
				if existing["c"]["id"] == rc["id"] and existing["s"]["id"] == rs["id"]:
					dup = true
					break
			if not dup:
				choices.append({"c": rc, "s": rs})
		var c_word: String = str(target_c["fem"] if target_s["fem"] else target_c["name"])
		_prompt_lbl.text = host_name + ": encontre " + str(target_s["art"]) + " " + str(target_s["name"]) + " " + c_word + "!"

	choices.shuffle()
	_correct_idx = choices.find(target_item)
	_target_preview.texture = UiIconsScript.get_shape_icon(str(target_s["id"]), target_c["col"], 96)

	for i in range(3):
		var ch: Dictionary = choices[i]
		var btn: Button = _option_btns[i]
		btn.scale = Vector2.ONE
		btn.add_theme_stylebox_override("normal", _style(Color(0.96, 0.98, 1.0, 0.96), Color(0.18, 0.42, 0.78), 26, 5))
		_option_icons[i].texture = UiIconsScript.get_shape_icon(str(ch["s"]["id"]), ch["c"]["col"], 144)
		if _mode == Mode.COLORS:
			_option_lbls[i].text = str(ch["c"]["name"])
		elif _mode == Mode.SHAPES:
			_option_lbls[i].text = str(ch["s"]["name"])
		else:
			var cw: String = str(ch["c"]["fem"] if ch["s"]["fem"] else ch["c"]["name"])
			_option_lbls[i].text = str(ch["s"]["name"]) + " " + cw

	if _option_btns.size() > 0:
		_option_btns[0].grab_focus()

func _on_choose(idx: int) -> void:
	if _locked:
		return
	var btn: Button = _option_btns[idx]
	if idx == _correct_idx:
		_locked = true
		_score += 1
		_score_lbl.text = str(_score)
		btn.add_theme_stylebox_override("normal", _style(Color(1.0, 0.98, 0.84), Color(0.20, 0.80, 0.32), 26, 7))
		btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(1.16, 1.16)
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		_host_rect.pivot_offset = _host_rect.size * 0.5
		_host_rect.scale = Vector2(1.22, 1.22)
		var htw := create_tween()
		htw.tween_property(_host_rect, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		if _confetti:
			_confetti.position = btn.global_position + btn.size * 0.5
			_confetti.restart()
			_confetti.emitting = true

		if _audio != null:
			if _score % 5 == 0:
				_audio.play_sfx("podium")
				_feedback_lbl.text = "Muito bem! Que legal!"
			else:
				_audio.play_sfx("star", 1.0 + float(_score % 5) * 0.05)
				_audio.play_animal_voice(ANIMALS[_host_idx])
				_feedback_lbl.text = "Isso mesmo! Parabéns!"

		await get_tree().create_timer(1.15).timeout
		if is_inside_tree():
			_next_round()
	else:
		if _audio != null:
			_audio.play_sfx("hint")
		_feedback_lbl.text = "Quase lá! Tente de novo!"
		# Gentle horizontal wiggle (never punishing)
		var orig_x := btn.position.x
		var wtw := create_tween()
		wtw.tween_property(btn, "position:x", orig_x - 10.0, 0.07)
		wtw.tween_property(btn, "position:x", orig_x + 10.0, 0.08)
		wtw.tween_property(btn, "position:x", orig_x, 0.07)
		# Soft golden hint highlight on the right choice
		var right_btn: Button = _option_btns[_correct_idx]
		right_btn.add_theme_stylebox_override("normal", _style(Color(1.0, 0.99, 0.88), Color(1.0, 0.82, 0.14), 26, 7))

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
