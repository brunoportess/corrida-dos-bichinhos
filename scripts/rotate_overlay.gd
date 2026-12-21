extends CanvasLayer

## Gentle, non-blocking portrait-mode hint telling mobile players they can
## rotate their phone horizontally for a bigger, more comfortable view.

const UiIconsScript := preload("res://scripts/ui_icons.gd")

var _banner: CenterContainer = null
var _dismissed := false
var _last_size := Vector2.ZERO

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_banner()
	var vp := get_viewport()
	if vp != null:
		vp.size_changed.connect(_check_orientation)
	_check_orientation()

func _process(_delta: float) -> void:
	var vp := get_viewport()
	if vp != null:
		var s := vp.get_visible_rect().size
		if s != _last_size:
			_check_orientation()

func _build_banner() -> void:
	_banner = CenterContainer.new()
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.position = Vector2(0, 12)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	add_child(_banner)

	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.18, 0.40, 0.94)
	sb.border_color = Color(1.0, 0.86, 0.20, 0.96)
	sb.set_border_width_all(3)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	sb.shadow_size = 6
	pill.add_theme_stylebox_override("panel", sb)
	_banner.add_child(pill)

	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 14)
	mg.add_theme_constant_override("margin_right", 14)
	mg.add_theme_constant_override("margin_top", 8)
	mg.add_theme_constant_override("margin_bottom", 8)
	pill.add_child(mg)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mg.add_child(hb)

	hb.add_child(UiIconsScript.make_icon_rect("rotate_phone", 34))

	var lbl := Label.new()
	lbl.text = "Dica: gire o celular deitado para ficar maior!"
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	hb.add_child(lbl)

	var ok_btn := Button.new()
	ok_btn.text = "OK"
	ok_btn.custom_minimum_size = Vector2(62, 34)
	ok_btn.focus_mode = Control.FOCUS_NONE
	ok_btn.add_theme_font_size_override("font_size", 17)
	ok_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.18, 0.68, 0.30)
	bsb.corner_radius_top_left = 10
	bsb.corner_radius_top_right = 10
	bsb.corner_radius_bottom_left = 10
	bsb.corner_radius_bottom_right = 10
	ok_btn.add_theme_stylebox_override("normal", bsb)
	ok_btn.pressed.connect(func():
		_dismissed = true
		if _banner:
			_banner.visible = false
	)
	hb.add_child(ok_btn)

func _check_orientation() -> void:
	var vp := get_viewport()
	if vp == null or _banner == null:
		return
	var s := vp.get_visible_rect().size
	_last_size = s
	var is_portrait := s.x > 0.0 and s.y > s.x * 1.08
	if is_portrait:
		_banner.visible = not _dismissed
	else:
		_dismissed = false
		_banner.visible = false
