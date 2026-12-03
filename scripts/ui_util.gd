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

# 开源素材：Themey/spacey 九宫格按钮与面板（CC-0，见 assets/ui 说明）
var _ui_tex := {}

func _tex(name: String) -> Texture2D:
	if _ui_tex.has(name):
		return _ui_tex[name]
	var p := "res://assets/ui/%s.png" % name
	var t := load(p) as Texture2D
	_ui_tex[name] = t
	return t

func _nine(tex_name: String, ml := 10.0, mt := 6.0, mr := 10.0, mb := 6.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _tex(tex_name)
	sb.texture_margin_left = ml
	sb.texture_margin_top = mt
	sb.texture_margin_right = mr
	sb.texture_margin_bottom = mb
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func make_button(text: String, min_size := Vector2(220, 54), accent := Color(0.55, 0.72, 0.98)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	# 九宫格素材替换纯色块；accent 通过 modulate 保留各按钮色调区分
	var sb := _nine("spacey_button")
	sb.modulate_color = Color(accent.r * 0.78 + 0.28, accent.g * 0.78 + 0.28, accent.b * 0.78 + 0.28, 1.0)
	b.add_theme_stylebox_override("normal", sb)
	var hov := _nine("spacey_button_hovered")
	hov.modulate_color = sb.modulate_color
	b.add_theme_stylebox_override("hover", hov)
	var pr := _nine("spacey_button_pressed")
	pr.modulate_color = sb.modulate_color
	b.add_theme_stylebox_override("pressed", pr)
	var dis := _nine("spacey_button")
	dis.modulate_color = Color(0.42, 0.44, 0.52, 0.85)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_font_size_override("font_size", 22)
	var f = cn_font()
	if f:
		b.add_theme_font_override("font", f)
	b.pressed.connect(func(): SoundManager.play("click"))
	return b

func make_panel(bg := Color(0.07, 0.09, 0.18, 0.94)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _nine("spacey_panel", 24.0, 8.0, 24.0, 8.0)
	sb.modulate_color = Color(bg.r * 0.35 + 0.68, bg.g * 0.35 + 0.73,
		bg.b * 0.35 + 0.82, clampf(bg.a + 0.08, 0.0, 1.0))
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	return p

# 图标 + 文本的行（结算奖励 / 资源说明复用）
func make_icon_label(icon_name: String, text: String, size := 18,
		color := Color(0.92, 0.95, 1.0), tint := Color.WHITE) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var tex := _tex(icon_name)
	if tex:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.custom_minimum_size = Vector2(22, 22)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = tint
		row.add_child(ic)
	row.add_child(make_label(text, size, color))
	return row

func make_label(text: String, size := 20, color := Color(0.93, 0.95, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	var f = cn_font()
	if f:
		l.add_theme_font_override("font", f)
	return l

# 顶部资源栏：带图标符号 + 配色数字，游戏化质感
# 返回一个 Control（已挂到 parent），可指定位置
func make_resource_bar(parent: Control, pos: Vector2, width := 1160) -> Control:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.position = pos
	bar.custom_minimum_size = Vector2(width, 46)
	var sb := _nine("spacey_panel", 24.0, 8.0, 24.0, 8.0)
	sb.modulate_color = Color(0.72, 0.82, 1.0, 0.90)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	bar.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 42)
	bar.add_child(row)
	var d = SaveManager.data
	var items := [
		{"ico": "gem", "k": "gem", "label": "星石", "c": Color(0.55, 0.78, 1.0)},
		{"ico": "coin", "k": "gold", "label": "金币", "c": Color(1.0, 0.86, 0.45)},
		{"ico": "star", "k": "shard", "label": "碎片", "c": Color(0.92, 0.65, 0.95)},
		{"ico": "gem", "k": "material", "label": "材料", "c": Color(0.62, 0.92, 0.72)},
	]
	for it in items:
		var seg := HBoxContainer.new()
		seg.add_theme_constant_override("separation", 6)
		row.add_child(seg)
		var tex := _tex(str(it.ico))
		if tex:
			var ic := TextureRect.new()
			ic.texture = tex
			ic.custom_minimum_size = Vector2(20, 20)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.modulate = it.c
			seg.add_child(ic)
		var lb := make_label("%s %d" % [it.label, int(d.get(it.k, 0))], 18, Color(0.92, 0.95, 1.0))
		seg.add_child(lb)
	parent.add_child(bar)
	return bar

# 装饰性信息面板底板：半透明玻璃质感 + 发光边
func make_info_panel(bg := Color(0.06, 0.09, 0.20, 0.80)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _nine("spacey_panel", 24.0, 8.0, 24.0, 8.0)
	sb.modulate_color = Color(bg.r * 0.35 + 0.65, bg.g * 0.35 + 0.72,
		bg.b * 0.35 + 0.82, clampf(bg.a + 0.08, 0.0, 1.0))
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", sb)
	return p

# 场景背景：铺满背景图 + 半透明遮罩保证文字可读
# scene_key 对应 res://assets/backgrounds/bg_<scene_key>.png
func add_background(parent: Control, scene_key: String, dim := 0.42) -> bool:
	var path := "res://assets/backgrounds/bg_%s.png" % scene_key
	if not ResourceLoader.exists(path):
		return false
	var tex := load(path) as Texture2D
	if tex == null:
		return false
	var bg := TextureRect.new()
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	# 半透明压暗层，保证标题/按钮/文字可读
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.03, 0.04, 0.10, dim)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(veil)
	return true

# 星空渐变背景：铺满的 ColorRect + 星点
# with_base=false 时不画不透明底色，可叠加在场景背景图之上
func add_starfield(parent: Control, with_base := true) -> void:
	if with_base:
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

# 通用场景淡出转场：黑幕渐入 → 切场景，消除瞬切断层
func transition_to(parent: Control, path: String, duration := 0.22) -> void:
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.02, 0.03, 0.08)
	veil.modulate.a = 0.0
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.z_index = 1000
	parent.add_child(veil)
	var tw := parent.create_tween()
	tw.tween_property(veil, "modulate:a", 1.0, duration)
	tw.tween_callback(func(): parent.get_tree().change_scene_to_file(path))

# 统一的返回键：固定左下角坐标，不依赖锚点，保证任何界面都可见可点
# 全项目共用同一配色/尺寸，仅文案由调用方指定
func add_back_button(parent: Control, text := "◂ 返回主菜单") -> Button:
	var b := make_button(text, Vector2(190, 52), Color(0.62, 0.72, 0.92))
	b.position = Vector2(30, 636)
	b.z_index = 100  # 永远在最上层，不被面板遮挡
	parent.add_child(b)
	b.pressed.connect(func(): transition_to(parent, "res://scenes/main_menu.tscn"))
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

