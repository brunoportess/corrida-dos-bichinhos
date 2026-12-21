extends Control

## Memória dos Bichinhos — Gentle matching card game with smooth flips,
## animal voices on reveal, 3 kid-friendly sizes, and joyful celebration.

const UiIconsScript := preload("res://scripts/ui_icons.gd")
const KartFactoryScript := preload("res://scripts/kart_factory.gd")

const ANIMALS := ["dog", "cat", "sheep", "bunny", "fox", "panda", "turtle", "monkey"]

var _audio: Node = null
var _pair_count := 3 # Default: Médio (6 cards / 3 pairs)
var _cards: Array = []
var _first_idx := -1
var _second_idx := -1
var _busy := false
var _matches := 0
var _time := 0.0

var _mute_btn: Button
var _diff_btns: Dictionary = {}
var _grid: GridContainer
var _status_lbl: Label
var _victory_panel: PanelContainer
var _confetti: CPUParticles2D

func _ready() -> void:
	randomize()
	_audio = get_node_or_null("/root/GameAudio")
	if _audio != null:
		_audio.set_bgm_ducked(false)
		_audio.set_bgm_track(1)
	_build_ui()
	_sync_audio_ui()
	_new_game(_pair_count)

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
	draw_rect(Rect2(0, 0, w, h), Color(0.20, 0.50, 0.88))
	draw_rect(Rect2(0, h * 0.42, w, h * 0.58), Color(0.38, 0.68, 0.96))
	draw_circle(Vector2(w * 0.88, h * 0.16), 54.0, Color(1.0, 0.92, 0.44, 0.25))
	var cx := fposmod(_time * 14.0, w + 180.0) - 90.0
	draw_circle(Vector2(cx, h * 0.20), 28.0, Color(1, 1, 1, 0.42))
	draw_circle(Vector2(cx + 26.0, h * 0.22), 20.0, Color(1, 1, 1, 0.42))
	draw_circle(Vector2(w * 0.20, h * 1.18), h * 0.42, Color(0.22, 0.66, 0.32))
	draw_circle(Vector2(w * 0.80, h * 1.22), h * 0.44, Color(0.18, 0.58, 0.28))

func _big_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16, 0.95))
	l.add_theme_constant_override("outline_size", 6)
	return l

func _style(bg: Color, border := Color(1, 1, 1, 0.92), radius := 16, bw := 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.shadow_color = Color(0.02, 0.06, 0.16, 0.45)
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

	for spec in [[2, "Fácil (4)", Color(0.20, 0.68, 0.34)], [3, "Médio (6)", Color(0.92, 0.56, 0.14)], [4, "Grande (8)", Color(0.62, 0.30, 0.86)]]:
		var pc: int = spec[0]
		var col: Color = spec[2]
		var db := _btn(spec[1], col.darkened(0.36), Vector2(150, 46), 19)
		db.toggle_mode = true
		db.focus_mode = Control.FOCUS_NONE
		db.add_theme_stylebox_override("pressed", _style(col, Color(1, 0.9, 0.22), 14, 4))
		db.pressed.connect(func(): _on_select_diff(pc))
		top.add_child(db)
		_diff_btns[pc] = db

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp2)

	var restart := _btn("Novo", Color(0.18, 0.66, 0.32), Vector2(124, 48), 20, "retry", 22)
	restart.focus_mode = Control.FOCUS_NONE
	restart.pressed.connect(func(): _new_game(_pair_count))
	top.add_child(restart)

	_mute_btn = _btn("", Color(0.14, 0.34, 0.68), Vector2(56, 48), 20, "sound_on", 26)
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.pressed.connect(_on_toggle_mute)
	top.add_child(_mute_btn)

	_status_lbl = _big_label("Ache os pares dos bichinhos!", 28, Color(1, 1, 1))
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_status_lbl)

	var grid_c := CenterContainer.new()
	grid_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(grid_c)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 20)
	grid_c.add_child(_grid)

	# Victory overlay card
	var vic_center := CenterContainer.new()
	vic_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	vic_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vic_center)
	_victory_panel = PanelContainer.new()
	_victory_panel.visible = false
	_victory_panel.custom_minimum_size = Vector2(540, 260)
	_victory_panel.add_theme_stylebox_override("panel", _style(Color(0.08, 0.22, 0.48, 0.96), Color(1.0, 0.86, 0.20), 28, 6))
	vic_center.add_child(_victory_panel)
	var vm := MarginContainer.new()
	vm.add_theme_constant_override("margin_left", 28)
	vm.add_theme_constant_override("margin_right", 28)
	vm.add_theme_constant_override("margin_top", 24)
	vm.add_theme_constant_override("margin_bottom", 24)
	_victory_panel.add_child(vm)
	var vv := VBoxContainer.new()
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	vv.add_theme_constant_override("separation", 18)
	vm.add_child(vv)
	var vt := HBoxContainer.new()
	vt.alignment = BoxContainer.ALIGNMENT_CENTER
	vt.add_theme_constant_override("separation", 12)
	vv.add_child(vt)
	vt.add_child(UiIconsScript.make_icon_rect("trophy", 48))
	vt.add_child(_big_label("Parabéns!", 42, Color(1.0, 0.88, 0.20)))
	var vsub := _big_label("Você achou todos os bichinhos!", 22, Color(1, 1, 1))
	vsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vv.add_child(vsub)
	var vbtns := HBoxContainer.new()
	vbtns.alignment = BoxContainer.ALIGNMENT_CENTER
	vbtns.add_theme_constant_override("separation", 18)
	vv.add_child(vbtns)
	var again := _btn("Jogar de novo", Color(0.18, 0.68, 0.30), Vector2(230, 54), 22, "retry", 24)
	again.pressed.connect(func(): _new_game(_pair_count))
	vbtns.add_child(again)
	var home := _btn("Trocar jogo", Color(0.56, 0.30, 0.82), Vector2(220, 54), 22, "home", 24)
	home.pressed.connect(_go_home)
	vbtns.add_child(home)

	_confetti = CPUParticles2D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.explosiveness = 0.90
	_confetti.amount = 64
	_confetti.lifetime = 2.2
	_confetti.position = Vector2(640, 260)
	_confetti.direction = Vector2(0, -1)
	_confetti.spread = 110.0
	_confetti.gravity = Vector2(0, 320)
	_confetti.initial_velocity_min = 240.0
	_confetti.initial_velocity_max = 520.0
	_confetti.scale_amount_min = 8.0
	_confetti.scale_amount_max = 15.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.86, 0.16))
	ramp.add_point(0.5, Color(0.28, 0.82, 1.0))
	ramp.add_point(1.0, Color(1.0, 0.42, 0.68, 0.0))
	_confetti.color_ramp = ramp
	add_child(_confetti)

func _on_select_diff(pc: int) -> void:
	if _audio != null:
		_audio.play_sfx("ui_click")
	_new_game(pc)

func _new_game(pairs: int) -> void:
	_pair_count = clampi(pairs, 2, 4)
	for k in _diff_btns.keys():
		(_diff_btns[k] as Button).button_pressed = (k == _pair_count)
	_first_idx = -1
	_second_idx = -1
	_busy = false
	_matches = 0
	_victory_panel.visible = false
	_status_lbl.text = "Ache os pares dos bichinhos! (0/" + str(_pair_count) + ")"

	for ch in _grid.get_children():
		ch.queue_free()
	_cards.clear()

	_grid.columns = _pair_count
	var card_sz := Vector2(178, 178) if _pair_count <= 3 else Vector2(166, 166)
	var pool: Array = ANIMALS.duplicate()
	pool.shuffle()
	var deck: Array = []
	for i in range(_pair_count):
		var a: String = pool[i]
		deck.append(a)
		deck.append(a)
	deck.shuffle()

	for i in range(deck.size()):
		var animal: String = deck[i]
		var btn := Button.new()
		btn.custom_minimum_size = card_sz
		btn.pivot_offset = card_sz * 0.5
		btn.add_theme_stylebox_override("normal", _style(Color(0.14, 0.36, 0.76), Color(1.0, 0.88, 0.24), 22, 4))
		btn.add_theme_stylebox_override("hover", _style(Color(0.20, 0.46, 0.88), Color(1, 1, 1), 22, 5))
		btn.add_theme_stylebox_override("pressed", _style(Color(0.12, 0.30, 0.66), Color(1, 0.9, 0.22), 22, 5))
		btn.add_theme_stylebox_override("focus", _style(Color(0.22, 0.50, 0.92), Color(1.0, 0.92, 0.20), 22, 6))

		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(v)

		var ic := TextureRect.new()
		ic.texture = UiIconsScript.get_icon("card_back", 104)
		ic.custom_minimum_size = Vector2(106, 106)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ic)

		var lb := _big_label("", 18, Color(0.12, 0.22, 0.44))
		lb.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.90))
		lb.add_theme_constant_override("outline_size", 3)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.visible = false
		v.add_child(lb)

		btn.pressed.connect(func(): _on_card_pressed(i))
		_grid.add_child(btn)
		_cards.append({
			"animal": animal,
			"btn": btn,
			"icon": ic,
			"label": lb,
			"revealed": false,
			"matched": false,
		})

	if _cards.size() > 0:
		(_cards[0]["btn"] as Button).grab_focus()

func _set_card_face(idx: int, face_up: bool, matched := false) -> void:
	var c: Dictionary = _cards[idx]
	c["revealed"] = face_up
	c["matched"] = matched
	var btn: Button = c["btn"]
	var ic: TextureRect = c["icon"]
	var lb: Label = c["label"]
	var animal: String = c["animal"]
	if face_up:
		var border := Color(1.0, 0.84, 0.16) if matched else Color(0.28, 0.72, 1.0)
		var bg := Color(1.0, 0.98, 0.86) if matched else Color(0.97, 0.98, 1.0)
		btn.add_theme_stylebox_override("normal", _style(bg, border, 22, 6 if matched else 5))
		ic.texture = UiIconsScript.get_icon("animal_" + animal, 108)
		lb.text = str(KartFactoryScript.ANIMALS[animal]["name"])
		lb.visible = true
	else:
		btn.add_theme_stylebox_override("normal", _style(Color(0.14, 0.36, 0.76), Color(1.0, 0.88, 0.24), 22, 4))
		ic.texture = UiIconsScript.get_icon("card_back", 104)
		lb.visible = false

func _animate_flip(idx: int, face_up: bool, matched := false) -> void:
	var btn: Button = _cards[idx]["btn"]
	btn.pivot_offset = btn.size * 0.5
	var tw := create_tween()
	tw.tween_property(btn, "scale:x", 0.06, 0.11)
	tw.tween_callback(func(): _set_card_face(idx, face_up, matched))
	tw.tween_property(btn, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_card_pressed(idx: int) -> void:
	if _busy:
		return
	var c: Dictionary = _cards[idx]
	if bool(c["revealed"]) or bool(c["matched"]):
		return

	_animate_flip(idx, true, false)
	if _audio != null:
		_audio.play_sfx("flip")
		_audio.play_animal_voice(str(c["animal"]))

	if _first_idx == -1:
		_first_idx = idx
		return

	_second_idx = idx
	_busy = true
	var a1: String = _cards[_first_idx]["animal"]
	var a2: String = _cards[_second_idx]["animal"]

	if a1 == a2:
		await get_tree().create_timer(0.32).timeout
		if not is_inside_tree():
			return
		_set_card_face(_first_idx, true, true)
		_set_card_face(_second_idx, true, true)
		for mi in [_first_idx, _second_idx]:
			var mb: Button = _cards[mi]["btn"]
			mb.pivot_offset = mb.size * 0.5
			mb.scale = Vector2(1.14, 1.14)
			var btw := create_tween()
			btw.tween_property(mb, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_matches += 1
		_status_lbl.text = "Isso! Achou o par! (" + str(_matches) + "/" + str(_pair_count) + ")"
		if _audio != null:
			_audio.play_sfx("match")
		_first_idx = -1
		_second_idx = -1
		_busy = false
		if _matches >= _pair_count:
			_on_victory()
	else:
		await get_tree().create_timer(1.10).timeout
		if not is_inside_tree():
			return
		_animate_flip(_first_idx, false, false)
		_animate_flip(_second_idx, false, false)
		_first_idx = -1
		_second_idx = -1
		_busy = false

func _on_victory() -> void:
	_status_lbl.text = "Todos os pares encontrados!"
	_victory_panel.visible = true
	if _confetti:
		_confetti.position = size * Vector2(0.5, 0.36)
		_confetti.restart()
		_confetti.emitting = true
	if _audio != null:
		_audio.play_sfx("podium")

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
