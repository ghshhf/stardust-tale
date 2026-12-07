extends Control

# ===== 主界面（主页）=====
# 版式参照《公主链接》主页面：整屏主视觉 + 顶部资源栏 + 左侧活动入口
# + 右侧角色对话气泡 + 底部图标导航条。

const HOME_DIR := "res://assets/home/"
const NAV_ITEMS := [
	{"icon": "nav_home", "label": "主页", "active": true},
	{"icon": "nav_char", "label": "角色", "path": "res://scenes/roster.tscn"},
	{"icon": "nav_story", "label": "剧情", "path": "res://scenes/story.tscn"},
	{"icon": "nav_tower", "label": "深塔", "path": "res://scenes/tower.tscn"},
	{"icon": "nav_gacha", "label": "召唤", "path": "res://scenes/gacha.tscn"},
	{"icon": "nav_codex", "label": "图鉴", "path": "res://scenes/codex.tscn"},
	{"icon": "nav_train", "label": "训练", "path": "res://scenes/battle.tscn", "train": true},
	{"icon": "nav_settings", "label": "设置", "settings": true},
]

var _bg: TextureRect = null
var _bubble: PanelContainer = null
var _bubble_name: Label = null
var _bubble_text: Label = null
var _lines: Array = []
var _line_i := 0
var _settings_panel: Control = null

func _ready():
	UIUtil.apply_theme(self, 20)
	SoundManager.play_bgm("menu")
	# 启动时套用上次保存的窗口模式
	if bool(SaveManager.data.get("fullscreen", false)) and not _is_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_lines = _build_lines()

	_build_background()
	_build_petals()
	_build_player_card()
	_build_currency_row()
	_build_top_right()
	_build_brand()
	_build_banners()
	_build_story_ribbon()
	_build_dialogue()
	_build_nav()
	_build_sparkles()

# ---------------- 背景 ----------------
func _build_background():
	var kv := HOME_DIR + "home_kv.png"
	if ResourceLoader.exists(kv):
		var tex := load(kv) as Texture2D
		_bg = TextureRect.new()
		_bg.texture = tex
		_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg.resized.connect(func(): _bg.pivot_offset = _bg.size / 2.0)
		add_child(_bg)
		# 极缓慢推拉，静态图也有呼吸感
		var tw := create_tween().set_loops()
		tw.tween_property(_bg, "scale", Vector2(1.028, 1.028), 10.0).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_bg, "scale", Vector2(1.0, 1.0), 10.0).set_trans(Tween.TRANS_SINE)
	else:
		UIUtil.add_background(self, "observatory", 0.30)
	# 顶部压一点暖紫，给白色 HUD 文字垫底；底部收深，托住导航条
	var top_fade := UIUtil.make_fade(Color(0.16, 0.05, 0.16, 0.55), Color(0.16, 0.05, 0.16, 0.0))
	top_fade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_fade.offset_bottom = 200
	add_child(top_fade)
	var bot := UIUtil.make_fade(Color(0.07, 0.03, 0.10, 0.0), Color(0.06, 0.02, 0.09, 0.88))
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_top = -270
	add_child(bot)

# ---------------- 左上：等级卡 ----------------
func _build_player_card():
	var total_lv := _total_level()
	var lv := 1 + int(total_lv / 8.0)
	var lv_ratio := float(total_lv % 8) / 8.0

	var card := UIUtil.make_pill(Color(0.10, 0.07, 0.18, 0.52), 26, Color(1.0, 0.90, 0.70, 0.34))
	card.position = Vector2(16, 12)
	card.custom_minimum_size = Vector2(316, 78)
	add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var av_box := Control.new()
	av_box.custom_minimum_size = Vector2(58, 58)
	row.add_child(av_box)
	var ring := UIUtil.make_circle(58, Color(0.22, 0.12, 0.26, 0.55), Color(1.0, 0.88, 0.58, 0.95), 2)
	av_box.add_child(ring)
	var av_tex := load(HOME_DIR + "avatar.png") as Texture2D
	if av_tex:
		var av := UIUtil.round_icon(av_tex, 50)
		av.position = Vector2(4, 4)
		av_box.add_child(av)
	var lv_badge := UIUtil.make_pill(Color(0.92, 0.55, 0.72, 0.95), 9, Color(1, 1, 1, 0))
	lv_badge.position = Vector2(0, 42)
	lv_badge.add_child(UIUtil.make_label("Lv.%d" % lv, 11, Color(1, 1, 1)))
	av_box.add_child(lv_badge)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	info.add_child(name_row)
	name_row.add_child(UIUtil.make_outlined_label("星屑领航员", 17, Color(1.0, 0.97, 1.0), 4))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(spacer)
	name_row.add_child(UIUtil.make_label("EXP %d/8" % (total_lv % 8), 11, Color(0.95, 0.85, 0.72, 0.85)))

	info.add_child(_bar(Vector2(214, 7), lv_ratio, Color(0.62, 0.92, 1.0)))

	var sub := UIUtil.make_label("主线 第%d章   ·   塔最高 %d 层   ·   胜场 %d" % [
		int(SaveManager.data.get("chapter", 1)),
		int(SaveManager.data.get("tower_meta", {}).get("best_floor", 0)),
		int(SaveManager.data.get("wins", 0))], 11, Color(0.94, 0.90, 1.0, 0.92))
	info.add_child(sub)

func _total_level() -> int:
	var total := 0
	for id in SaveManager.data.get("owned", []):
		total += SaveManager.level_of(str(id))
	return total

# ---------------- 顶部货币 ----------------
func _build_currency_row():
	var d = SaveManager.data
	var defs := [
		{"ico": "gem", "k": "gem", "c": Color(0.62, 0.80, 1.0), "plus": "res://scenes/gacha.tscn"},
		{"ico": "coin", "k": "gold", "c": Color(1.0, 0.85, 0.42), "plus": "res://scenes/roster.tscn"},
		{"ico": "star", "k": "shard", "c": Color(0.96, 0.68, 0.92), "plus": ""},
	]
	var x := 348.0
	for it in defs:
		var pill := UIUtil.make_pill(Color(0.10, 0.07, 0.18, 0.50), 15, Color(1, 1, 1, 0.18))
		pill.position = Vector2(x, 20)
		pill.custom_minimum_size = Vector2(150, 34)
		add_child(pill)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		pill.add_child(row)
		var tex := load("res://assets/ui/%s.png" % str(it.ico)) as Texture2D
		if tex:
			var ic := TextureRect.new()
			ic.texture = tex
			ic.custom_minimum_size = Vector2(20, 20)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.modulate = it.c
			row.add_child(ic)
		row.add_child(UIUtil.make_outlined_label(_fmt(int(d.get(it.k, 0))), 16, Color.WHITE, 3))
		var plus: String = str(it.get("plus", ""))
		if plus != "":
			var pb := Button.new()
			pb.text = "+"
			pb.custom_minimum_size = Vector2(22, 22)
			pb.focus_mode = Control.FOCUS_NONE
			pb.add_theme_font_size_override("font_size", 15)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.95, 0.68, 0.30, 0.95)
			sb.set_corner_radius_all(11)
			pb.add_theme_stylebox_override("normal", sb)
			var hb := sb.duplicate() as StyleBoxFlat
			hb.bg_color = Color(1.0, 0.82, 0.45, 1.0)
			pb.add_theme_stylebox_override("hover", hb)
			pb.add_theme_stylebox_override("pressed", sb)
			pb.add_theme_color_override("font_color", Color(0.28, 0.14, 0.04))
			var target := plus
			pb.pressed.connect(func():
				SoundManager.play("click")
				UIUtil.transition_to(self, target))
			row.add_child(pb)
		x += 158.0

func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s.substr(i, 1) + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return out

# ---------------- 右上：状态 + 设置 ----------------
func _build_top_right():
	var pill := UIUtil.make_pill(Color(0.10, 0.07, 0.18, 0.52), 16, Color(0.62, 0.95, 0.78, 0.42))
	pill.position = Vector2(1052, 18)
	pill.custom_minimum_size = Vector2(148, 32)
	add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill.add_child(row)
	var dot := UIUtil.make_circle(9, Color(0.55, 0.95, 0.72), Color(0.55, 0.95, 0.72, 0.0), 0)
	row.add_child(dot)
	row.add_child(UIUtil.make_label("本地存档", 13, Color(0.92, 1.0, 0.94)))

	var gear := UIUtil.make_button("⚙", Vector2(52, 52), Color(0.92, 0.86, 0.72))
	gear.position = Vector2(1208, 12)
	gear.pressed.connect(_toggle_settings)
	add_child(gear)

func _toggle_settings():
	if _settings_panel and is_instance_valid(_settings_panel):
		_close_settings()
		return
	# 点空白处关闭：整屏透明按钮垫在面板下面
	var veil := Button.new()
	veil.flat = true
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		veil.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	veil.z_index = 49
	veil.pressed.connect(_close_settings)
	add_child(veil)

	var p := UIUtil.make_pill(Color(0.10, 0.07, 0.18, 0.96), 16, Color(1, 0.90, 0.70, 0.36))
	p.position = Vector2(964, 70)
	p.custom_minimum_size = Vector2(296, 0)
	p.z_index = 50
	add_child(p)
	_settings_panel = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)

	var head := UIUtil.make_outlined_label("设 置", 16, Color(1.0, 0.92, 0.72), 3, Color(0.05, 0.03, 0.10, 0.8))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)

	# 音量：左右两个按钮调档，中间显示当前档位
	v.add_child(_vol_row("音乐", "bgm_vol", func(): return SoundManager.bgm_vol,
		func(n: int): SoundManager.set_bgm_vol(n)))
	v.add_child(_vol_row("音效", "sfx_vol", func(): return SoundManager.sfx_vol,
		func(n: int): SoundManager.set_sfx_vol(n)))

	var mute := UIUtil.make_button("♪  总开关：开" if not SoundManager.muted else "♪  总开关：关", Vector2(268, 38))
	mute.pressed.connect(func():
		SoundManager.set_mute(not SoundManager.muted)
		mute.text = "♪  总开关：关" if SoundManager.muted else "♪  总开关：开")
	v.add_child(mute)

	var spd := UIUtil.make_button("战斗倍速：" + ["×1", "×2", "×4"][clampi(int(SaveManager.data.get("battle_speed", 0)), 0, 2)], Vector2(268, 38))
	spd.pressed.connect(func():
		var n := (int(SaveManager.data.get("battle_speed", 0)) + 1) % 3
		SaveManager.data["battle_speed"] = n
		SaveManager.save_game()
		spd.text = "战斗倍速：" + ["×1", "×2", "×4"][n])
	v.add_child(spd)

	var cut := UIUtil.make_button("召唤演出：" + ("开" if bool(SaveManager.data.get("cutscene", true)) else "关"), Vector2(268, 38))
	cut.pressed.connect(func():
		var n := not bool(SaveManager.data.get("cutscene", true))
		SaveManager.data["cutscene"] = n
		SaveManager.save_game()
		cut.text = "召唤演出：" + ("开" if n else "关"))
	v.add_child(cut)

	var win := UIUtil.make_button("窗口：" + ("全屏" if _is_fullscreen() else "窗口"), Vector2(268, 38))
	win.pressed.connect(func():
		_set_fullscreen(not _is_fullscreen())
		win.text = "窗口：" + ("全屏" if _is_fullscreen() else "窗口"))
	v.add_child(win)

	var about := UIUtil.make_button("存档说明", Vector2(268, 38), Color(0.58, 0.76, 0.96))
	about.pressed.connect(_show_about)
	v.add_child(about)

	var reset := UIUtil.make_button("重置存档", Vector2(268, 38), Color(0.95, 0.58, 0.55))
	reset.pressed.connect(_confirm_reset)
	v.add_child(reset)

	var quit := UIUtil.make_button("退出游戏", Vector2(268, 38), Color(0.70, 0.72, 0.82))
	quit.pressed.connect(func(): get_tree().quit())
	v.add_child(quit)

# 音量行：[−] 名称 当前档位 [+]
func _vol_row(label: String, _key: String, getter: Callable, setter: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var minus := UIUtil.make_button("−", Vector2(40, 38))
	var mid := UIUtil.make_label("", 16, Color(0.94, 0.95, 1.0))
	mid.custom_minimum_size = Vector2(176, 38)
	mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plus := UIUtil.make_button("+", Vector2(40, 38))
	var refresh := func(): mid.text = "%s  %d / 10" % [label, int(getter.call())]
	minus.pressed.connect(func():
		setter.call(int(getter.call()) - 1)
		refresh.call())
	plus.pressed.connect(func():
		setter.call(int(getter.call()) + 1)
		refresh.call())
	refresh.call()
	row.add_child(minus)
	row.add_child(mid)
	row.add_child(plus)
	return row

func _is_fullscreen() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

func _set_fullscreen(on: bool):
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	SaveManager.data["fullscreen"] = on
	SaveManager.save_game()

func _close_settings():
	for n in get_children():
		if n is Button and n.z_index == 49:
			n.queue_free()
	if _settings_panel and is_instance_valid(_settings_panel):
		_settings_panel.queue_free()
	_settings_panel = null

func _show_about():
	var dlg := AcceptDialog.new()
	dlg.title = "存档说明"
	dlg.dialog_text = "进度保存在本机（user://starlit_save.json），不上传、不联网。\n主线的星石、塔里的祝福、角色等级都会自动存档。"
	add_child(dlg)
	dlg.popup_centered()

func _confirm_reset():
	var dlg := ConfirmationDialog.new()
	dlg.title = "重置存档"
	dlg.dialog_text = "确定清空全部进度并重新开始？此操作不可撤销。"
	dlg.confirmed.connect(func():
		SaveManager.reset_game()
		UIUtil.transition_to(self, "res://scenes/main_menu.tscn"))
	add_child(dlg)
	dlg.popup_centered()

# ---------------- 顶部品牌 ----------------
func _build_brand():
	var wrap := Control.new()
	wrap.position = Vector2(846, 14)
	wrap.size = Vector2(196, 52)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wrap)
	var t := UIUtil.make_outlined_label("星 屑 物 语", 21, Color(1.0, 0.95, 0.78), 5, Color(0.38, 0.10, 0.24, 0.92))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(196, 28)
	wrap.add_child(t)
	var s := UIUtil.make_outlined_label("S T A R L I T   T A L E", 9, Color(1.0, 0.90, 0.72, 0.95), 3, Color(0.38, 0.10, 0.24, 0.75))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.position.y = 28
	s.size = Vector2(196, 14)
	wrap.add_child(s)

# ---------------- 左侧活动入口 ----------------
func _build_banners():
	var best_floor := int(SaveManager.data.get("tower_meta", {}).get("best_floor", 0))
	var tower_sub := "六命途 · 二十四祝福"
	if best_floor > 0:
		tower_sub = "已抵第 %d 层 · 命途祝福" % best_floor
	_banner(Vector2(24, 250), "banner_tower", "深境之塔", tower_sub,
		Color(0.72, 0.58, 0.98), "res://scenes/tower.tscn", "挑战")
	_banner(Vector2(24, 402), "banner_newbie", "星之旅程", "主线剧情 · 第 %d 章" % int(SaveManager.data.get("chapter", 1)),
		Color(0.98, 0.72, 0.55), "res://scenes/story.tscn", "继续")

func _banner(pos: Vector2, tex_name: String, title: String, sub: String,
		accent: Color, target: String, tag: String):
	var b := Button.new()
	b.position = pos
	b.custom_minimum_size = Vector2(300, 138)
	b.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_stylebox_override("focus", empty)
	add_child(b)

	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.10, 0.07, 0.18, 0.30)
	fsb.set_corner_radius_all(14)
	fsb.border_color = accent.lightened(0.25)
	fsb.set_border_width_all(2)
	fsb.shadow_color = Color(0.05, 0.02, 0.10, 0.45)
	fsb.shadow_size = 8
	frame.add_theme_stylebox_override("panel", fsb)
	b.add_child(frame)

	var tex := load(HOME_DIR + tex_name + ".png") as Texture2D
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 3
		tr.offset_top = 3
		tr.offset_right = -3
		tr.offset_bottom = -3
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)

	var shade := UIUtil.make_fade(Color(0.08, 0.04, 0.14, 0.0), Color(0.08, 0.04, 0.14, 0.92), Vector2(0, 0.35), Vector2(0, 1))
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = 3
	shade.offset_top = 3
	shade.offset_right = -3
	shade.offset_bottom = -3
	b.add_child(shade)

	var tag_pill := UIUtil.make_pill(accent.darkened(0.15), 9, Color(1, 1, 1, 0.35))
	tag_pill.position = Vector2(10, 10)
	tag_pill.add_child(UIUtil.make_label(tag, 11, Color.WHITE))
	b.add_child(tag_pill)

	var title_lb := UIUtil.make_outlined_label(title, 23, Color(1, 1, 1), 5, Color(0.24, 0.10, 0.10, 0.85))
	title_lb.position = Vector2(12, 76)
	b.add_child(title_lb)
	var sub_lb := UIUtil.make_outlined_label(sub, 12, accent.lightened(0.35), 4, Color(0.20, 0.08, 0.12, 0.85))
	sub_lb.position = Vector2(13, 107)
	b.add_child(sub_lb)

	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.mouse_entered.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.12))
	b.mouse_exited.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.pressed.connect(func():
		SoundManager.play("click")
		UIUtil.transition_to(self, target))

# ---------------- 右侧剧情丝带 ----------------
func _build_story_ribbon():
	var holder := Control.new()
	holder.position = Vector2(1010, 192)
	holder.size = Vector2(250, 96)
	holder.pivot_offset = Vector2(125, 40)
	holder.rotation = -0.07
	add_child(holder)

	var b := Button.new()
	b.position = Vector2.ZERO
	b.size = Vector2(244, 70)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.87, 0.56)
	sb.set_corner_radius_all(12)
	sb.border_color = Color(1.0, 0.98, 0.90, 0.95)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0.45, 0.18, 0.10, 0.42)
	sb.shadow_size = 9
	sb.shadow_offset = Vector2(0, 3)
	b.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = Color(1.0, 0.93, 0.70)
	b.add_theme_stylebox_override("hover", hov)
	var pr := sb.duplicate() as StyleBoxFlat
	pr.bg_color = Color(0.92, 0.77, 0.46)
	b.add_theme_stylebox_override("pressed", pr)
	var fo := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("focus", fo)
	holder.add_child(b)

	var tl := UIUtil.make_label("主线 · 剧情", 26, Color(0.36, 0.17, 0.06))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.position = Vector2(6, 5)
	tl.size = Vector2(200, 38)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tl)
	var sl := UIUtil.make_label("S T O R Y", 10, Color(0.55, 0.30, 0.12, 0.9))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.position = Vector2(6, 43)
	sl.size = Vector2(200, 16)
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sl)
	var chev := UIUtil.make_label("›", 30, Color(0.42, 0.20, 0.08))
	chev.position = Vector2(202, 12)
	chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(chev)

	# 翻页点会暗示「还有别的页」，实际只有一张主页，不放假入口，故不画。

	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.mouse_entered.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(1.035, 1.035), 0.12))
	b.mouse_exited.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.pressed.connect(func():
		SoundManager.play("confirm", 0.6)
		UIUtil.transition_to(self, "res://scenes/story.tscn"))

# ---------------- 右下：角色对话 ----------------
func _build_dialogue():
	var p := PanelContainer.new()
	p.position = Vector2(864, 396)
	p.custom_minimum_size = Vector2(390, 152)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.975, 0.985, 0.95)
	sb.set_corner_radius_all(14)
	sb.border_color = Color(0.98, 0.72, 0.82, 0.95)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0.25, 0.05, 0.18, 0.35)
	sb.shadow_size = 10
	sb.content_margin_left = 16
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	_bubble = p

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	_bubble_name = UIUtil.make_label("水无月 澪", 16, Color(0.82, 0.24, 0.42))
	head.add_child(_bubble_name)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var voice := Button.new()
	voice.text = "♪"
	voice.custom_minimum_size = Vector2(24, 24)
	voice.focus_mode = Control.FOCUS_NONE
	var vsb := StyleBoxFlat.new()
	vsb.bg_color = Color(0.96, 0.62, 0.74, 0.9)
	vsb.set_corner_radius_all(12)
	voice.add_theme_stylebox_override("normal", vsb)
	voice.add_theme_color_override("font_color", Color.WHITE)
	voice.add_theme_font_size_override("font_size", 13)
	voice.pressed.connect(func(): SoundManager.play("confirm", 0.5))
	head.add_child(voice)

	_bubble_text = UIUtil.make_label("", 14, Color(0.20, 0.16, 0.24))
	_bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_text.custom_minimum_size = Vector2(358, 84)
	_bubble_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	v.add_child(_bubble_text)

	var hint := UIUtil.make_label("点击继续  ▾", 11, Color(0.55, 0.48, 0.58, 0.9))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(hint)

	# 面板自身接管点击（不做全屏遮罩按钮，免得压住 ♪）
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_next_line())

	_next_line()

func _next_line():
	if _lines.is_empty():
		return
	var item: Dictionary = _lines[_line_i % _lines.size()]
	_line_i += 1
	_bubble_name.text = str(item.get("n", "澪"))
	_bubble_text.text = str(item.get("t", ""))
	_bubble.pivot_offset = _bubble.size / 2.0
	var tw := create_tween()
	_bubble.scale = Vector2(0.985, 0.985)
	tw.tween_property(_bubble, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)

func _build_lines() -> Array:
	var best := int(SaveManager.data.get("tower_meta", {}).get("best_floor", 0))
	var chapter := int(SaveManager.data.get("chapter", 1))
	var owned: Array = SaveManager.data.get("owned", [])
	var mate := "水无月 澪"
	if owned.size() > 1:
		var c: Dictionary = GameData.get_char(str(owned[1]))
		if not c.is_empty():
			mate = str(c.get("name", mate))
	var arr: Array = []
	arr.append({"n": "水无月 澪", "t": "欢迎回来，领航员。今天的星屑，好像比昨天更亮了一点。"})
	if best > 0:
		arr.append({"n": "水无月 澪", "t": "深境之塔已经推到第 %d 层了。上面的风……有点冷呢。" % best})
	else:
		arr.append({"n": "水无月 澪", "t": "港口那座旧塔里，藏着一整片星空。要不要去看看？"})
	if chapter > 1:
		arr.append({"n": "水无月 澪", "t": "第 %d 章的路已经开了。大家都在等你下令。" % chapter})
	else:
		arr.append({"n": "水无月 澪", "t": "故事才刚开始。第一场战斗，我会站在你前面。"})
	arr.append({"n": mate, "t": "装备和等级都还能再练。别急着冲塔，先把队伍喂饱。"})
	arr.append({"n": "水无月 澪", "t": "抽卡池的星光今天很安静……也许是在攒一次大的。"})
	arr.append({"n": mate, "t": "听说塔里的祝福每次都不一样。选命途的时候，别只看伤害。"})
	return arr

# ---------------- 底部导航 ----------------
func _build_nav():
	var strip := ColorRect.new()
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_top = -116
	strip.color = Color(0.07, 0.035, 0.11, 0.80)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	var line := ColorRect.new()
	line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -116
	line.offset_bottom = -114
	line.color = Color(1.0, 0.86, 0.56, 0.42)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -114
	row.offset_bottom = -4
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	for it in NAV_ITEMS:
		row.add_child(_nav_item(it))

func _nav_item(it: Dictionary) -> Control:
	var active: bool = bool(it.get("active", false))
	var b := Button.new()
	b.custom_minimum_size = Vector2(150, 100)
	b.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, empty)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	if active:
		var glow := UIUtil.make_circle(78, Color(1.0, 0.86, 0.56, 0.20), Color(1.0, 0.86, 0.56, 0.0), 0)
		glow.position = Vector2(36, -2)
		b.add_child(glow)
		var bar := ColorRect.new()
		bar.position = Vector2(40, 92)
		bar.size = Vector2(70, 3)
		bar.color = Color(1.0, 0.86, 0.52, 0.95)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bar)

	var ring_col := Color(1.0, 0.87, 0.58, 0.98) if active else Color(0.92, 0.94, 1.0, 0.42)
	var ring := UIUtil.make_circle(60, Color(0.10, 0.07, 0.18, 0.62), ring_col, 2 if active else 1)
	ring.position = Vector2(45, 2)
	b.add_child(ring)

	var tex := load(HOME_DIR + str(it.icon) + ".png") as Texture2D
	if tex:
		var ic := UIUtil.round_icon(tex, 52)
		ic.position = Vector2(49, 6)
		b.add_child(ic)

	var lb := UIUtil.make_outlined_label(str(it.label), 15,
		Color(1.0, 0.93, 0.72) if active else Color(0.94, 0.95, 1.0), 4)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.position = Vector2(0, 64)
	lb.size = Vector2(150, 22)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lb)

	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.mouse_entered.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.10))
	b.mouse_exited.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.10))

	if bool(it.get("settings", false)):
		b.pressed.connect(func():
			SoundManager.play("click")
			_toggle_settings())
	elif bool(it.get("train", false)):
		b.pressed.connect(func():
			SoundManager.play("click")
			SaveManager.data["battle_training"] = true
			UIUtil.transition_to(self, "res://scenes/battle.tscn"))
	elif not active and it.has("path"):
		var target := str(it.path)
		b.pressed.connect(func():
			SoundManager.play("click")
			UIUtil.transition_to(self, target))
	elif active:
		b.pressed.connect(func():
			SoundManager.play("click")
			_next_line())
	return b

# ---------------- 飘浮光点 ----------------
func _build_sparkles():
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203
	for i in range(14):
		var s := ColorRect.new()
		var sz := rng.randf_range(4.0, 9.0)
		s.color = Color(1.0, 0.95, 0.80, rng.randf_range(0.25, 0.6))
		s.size = Vector2(sz, sz)
		s.rotation = PI / 4.0
		s.position = Vector2(rng.randf_range(40, 1240), rng.randf_range(80, 600))
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		var dur := rng.randf_range(3.0, 6.5)
		var rise := rng.randf_range(26.0, 70.0)
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "position:y", s.position.y - rise, dur).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(s, "modulate:a", 0.15, dur)
		tw.tween_property(s, "position:y", s.position.y, dur).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(s, "modulate:a", 1.0, dur)

# ---------------- 飘落花瓣 ----------------
var _petals: Array = []

func _build_petals():
	var rng := RandomNumberGenerator.new()
	rng.seed = 771
	for i in range(10):
		var p := Panel.new()
		p.size = Vector2(rng.randf_range(7, 13), rng.randf_range(4, 7))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.62, 0.78, rng.randf_range(0.30, 0.62))
		sb.set_corner_radius_all(8)
		p.add_theme_stylebox_override("panel", sb)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.rotation = rng.randf_range(0.0, TAU)
		p.position = Vector2(rng.randf_range(0, 1280), rng.randf_range(-140, 640))
		add_child(p)
		_petals.append({
			"n": p,
			"vx": rng.randf_range(12.0, 34.0),
			"vy": rng.randf_range(14.0, 32.0),
			"vr": rng.randf_range(-0.7, 0.7),
		})

func _process(delta: float):
	for it in _petals:
		var p: Control = it["n"]
		if not is_instance_valid(p):
			continue
		p.position = p.position + Vector2(float(it["vx"]), float(it["vy"])) * delta
		p.rotation = p.rotation + float(it["vr"]) * delta
		if p.position.y > 740.0 or p.position.x > 1300.0:
			p.position = Vector2(randf_range(-220.0, 400.0), -30.0)

# ---------------- 通用进度条 ----------------
func _bar(sz: Vector2, ratio: float, fill: Color) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = sz
	var bg := Panel.new()
	bg.size = sz
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.18, 0.12, 0.24, 0.65)
	bsb.set_corner_radius_all(int(sz.y / 2.0))
	bg.add_theme_stylebox_override("panel", bsb)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var fg := Panel.new()
	fg.size = Vector2(max(sz.x * clampf(ratio, 0.02, 1.0), sz.y), sz.y)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = fill
	fsb.set_corner_radius_all(int(sz.y / 2.0))
	fg.add_theme_stylebox_override("panel", fsb)
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fg)
	return holder
