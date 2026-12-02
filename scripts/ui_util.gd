extends Node

var _font: FontFile = null
var _font_loaded := false

# 加载系统中文字体（微软雅黑），导出时字体随包需另放；开发期走系统
func cn_font() -> FontFile:
	if _font_loaded:
		return _font
	_font_loaded = true
	for p in ["C:/Windows/Fonts/msyh.ttc", "C:/Windows/Fonts/msyhbd.ttc", "C:/Windows/Fonts/simhei.ttf"]:
		if FileAccess.file_exists(p):
			var f := FontFile.new()
			f.load_dynamic_font(p)
			_font = f
			break
	return _font

func apply_theme(ctrl: Control, size := 20) -> void:
	var t := Theme.new()
	var f = cn_font()
	if f:
		t.default_font = f
	t.default_font_size = size
	ctrl.theme = t

func make_button(text: String, min_size := Vector2(220, 54), accent := Color(0.55, 0.72, 0.98)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.17, 0.32, 0.96)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2)
	sb.border_color = accent
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	b.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate()
	hov.bg_color = Color(0.24, 0.30, 0.52, 1.0)
	b.add_theme_stylebox_override("hover", hov)
	var pr := sb.duplicate()
	pr.bg_color = Color(0.32, 0.40, 0.66, 1.0)
	b.add_theme_stylebox_override("pressed", pr)
	var dis := sb.duplicate()
	dis.bg_color = Color(0.10, 0.11, 0.16, 0.8)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_font_size_override("font_size", 22)
	var f = cn_font()
	if f:
		b.add_theme_font_override("font", f)
	return b

func make_panel(bg := Color(0.07, 0.09, 0.18, 0.94)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.38, 0.52, 0.82, 0.85)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	return p

func make_label(text: String, size := 20, color := Color(0.93, 0.95, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	var f = cn_font()
	if f:
		l.add_theme_font_override("font", f)
	return l

# 星空渐变背景：铺满的 ColorRect + 星点
func add_starfield(parent: Control) -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.05, 0.12)
	parent.add_child(bg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	for i in range(90):
		var star := ColorRect.new()
		var sz := rng.randf_range(1.0, 3.2)
		star.size = Vector2(sz, sz)
		star.position = Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720))
		var a := rng.randf_range(0.25, 0.9)
		star.color = Color(0.85, 0.92, 1.0, a)
		parent.add_child(star)

# 统一的返回键：固定左下角坐标，不依赖锚点，保证任何界面都可见可点
func add_back_button(parent: Control, text := "◂ 返回主菜单") -> Button:
	var b := make_button(text, Vector2(190, 52), Color(0.62, 0.72, 0.92))
	b.position = Vector2(30, 636)
	b.z_index = 100  # 永远在最上层，不被面板遮挡
	parent.add_child(b)
	b.pressed.connect(func(): parent.get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	return b

# 角色立绘：走 Godot 标准资源导入（load）
# 源图必须能被 Godot 解码；首次导入失败会留下 valid=false，需删 .import 重导
var _portrait_cache := {}
func portrait_texture(role_id: String) -> Texture2D:
	if _portrait_cache.has(role_id):
		return _portrait_cache[role_id]
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var p := "res://assets/portraits/%s.%s" % [role_id, ext]
		if ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex != null:
				_portrait_cache[role_id] = tex
				return tex
	return null

func make_portrait(role_id: String, size := Vector2(300, 400)) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = size
	tr.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := portrait_texture(role_id)
	if tex:
		tr.texture = tex
	return tr

# 标题发光字
func make_title(text: String) -> Label:
	var l := make_label(text, 64, Color(0.98, 0.90, 0.55))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0.45, 0.55, 0.95, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 4)
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l

