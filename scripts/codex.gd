extends Control

# ===== 图鉴：全角色收集一览 =====
# 已获得显示立绘与完整资料，未获得显示剪影并隐藏姓名/必杀/小传

var grid: GridContainer
var detail: VBoxContainer
var progress_label: Label
var selected := ""

func _ready():
	UIUtil.apply_theme(self, 19)
	UIUtil.add_background(self, "observatory", 0.55)
	SoundManager.play_bgm("menu")

	var title := UIUtil.make_title("图 鉴")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 30
	add_child(title)

	progress_label = UIUtil.make_label("", 17, Color(0.92, 0.94, 1.0))
	progress_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	progress_label.position.y = 108
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(progress_label)

	# 左：角色网格
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scroll.position = Vector2(40, 146)
	scroll.custom_minimum_size = Vector2(612, 470)
	add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	# 右：详情面板
	var holder := UIUtil.make_panel(Color(0.07, 0.09, 0.18, 0.92))
	holder.set_anchors_preset(Control.PRESET_TOP_LEFT)
	holder.position = Vector2(676, 146)
	holder.custom_minimum_size = Vector2(564, 470)
	add_child(holder)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	holder.add_child(detail)

	UIUtil.add_back_button(self)

	_rebuild()
	if not GameData.CHARACTERS.is_empty():
		_select(str(GameData.CHARACTERS[0].id))

func _owned() -> Array:
	return SaveManager.data.get("owned", [])

func _rebuild():
	for ch in grid.get_children():
		ch.queue_free()
	var owned := _owned()
	var total := GameData.CHARACTERS.size()
	var got := 0
	var by_rar := {3: [0, 0], 4: [0, 0], 5: [0, 0]}
	for c in GameData.CHARACTERS:
		var has := str(c.id) in owned
		if has:
			got += 1
		var r: int = int(c.rar)
		by_rar[r][1] = int(by_rar[r][1]) + 1
		if has:
			by_rar[r][0] = int(by_rar[r][0]) + 1
		grid.add_child(_make_card(c, has))
	progress_label.text = "收集进度  %d / %d      5★ %d/%d    4★ %d/%d    3★ %d/%d" % [
		got, total,
		int(by_rar[5][0]), int(by_rar[5][1]),
		int(by_rar[4][0]), int(by_rar[4][1]),
		int(by_rar[3][0]), int(by_rar[3][1])]

func _make_card(c: Dictionary, has: bool) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(144, 150)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.11, 0.22, 0.92) if has else Color(0.06, 0.07, 0.13, 0.92)
	sb.set_corner_radius_all(10)
	var border: Color = GameData.elem_color.get(c.ele, Color.WHITE) if has else Color(0.35, 0.38, 0.50, 0.7)
	sb.border_color = border
	sb.set_border_width_all(2 if has else 1)
	b.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = sb.bg_color.lightened(0.10)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", sb)

	var pic := UIUtil.make_portrait(str(c.id), Vector2(108, 108))
	pic.position = Vector2(18, 8)
	if not has:
		# 未获得：整张压成剪影
		pic.modulate = Color(0.02, 0.02, 0.05, 1.0)
	b.add_child(pic)

	var nm := UIUtil.make_label(str(c.name) if has else "？？？", 14,
		Color(0.95, 0.96, 1.0) if has else Color(0.55, 0.58, 0.70))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.position = Vector2(4, 118)
	nm.size = Vector2(136, 18)
	nm.clip_text = true
	b.add_child(nm)

	var star := UIUtil.make_label("★".repeat(int(c.rar)), 12, Color(0.98, 0.85, 0.40))
	star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star.position = Vector2(4, 134)
	star.size = Vector2(136, 14)
	b.add_child(star)

	b.pressed.connect(func():
		SoundManager.play("click")
		_select(str(c.id)))
	return b

func _select(id: String):
	selected = id
	for ch in detail.get_children():
		ch.queue_free()
	var c := GameData.get_char(id)
	if c.is_empty():
		return
	var has := id in _owned()

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	detail.add_child(head)

	var pic := UIUtil.make_portrait(id, Vector2(190, 240))
	if not has:
		pic.modulate = Color(0.02, 0.02, 0.05, 1.0)
	head.add_child(pic)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)

	var nm := UIUtil.make_label(str(c.name) if has else "？？？", 24,
		GameData.elem_color.get(c.ele, Color.WHITE) if has else Color(0.6, 0.63, 0.75))
	info.add_child(nm)
	info.add_child(UIUtil.make_label("%s   ·   %s" % [
		"★".repeat(int(c.rar)), "已获得" if has else "未获得"], 16, Color(0.98, 0.85, 0.40)))
	info.add_child(UIUtil.make_label("属性 %s   ·   %s" % [c.ele, "前卫" if c.pos == "front" else "后卫"],
		16, Color(0.85, 0.90, 1.0)))

	if has:
		info.add_child(UIUtil.make_label("必杀【%s】" % c.ub, 17, Color(1.0, 0.86, 0.52)))
		var ubd := UIUtil.make_label(str(c.ubd), 15, Color(0.90, 0.92, 1.0))
		ubd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ubd.custom_minimum_size = Vector2(330, 0)
		info.add_child(ubd)
		info.add_child(UIUtil.make_label("基础  HP %d  攻 %d  防 %d  速 %d" % [
			int(c.hp), int(c.atk), int(c.def), int(c.spd)], 14, Color(0.62, 0.68, 0.76)))
	else:
		var tip := UIUtil.make_label("尚未获得\n前往「召唤」抽取，或在主线与深境之塔中积累星石。",
			15, Color(0.62, 0.66, 0.78))
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size = Vector2(330, 0)
		info.add_child(tip)

	var lore := UIUtil.make_label(CodexData.lore_of(id) if has else "获得该角色后解锁人物小传。",
		15, Color(0.88, 0.90, 0.98) if has else Color(0.50, 0.54, 0.66))
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.custom_minimum_size = Vector2(540, 0)
	detail.add_child(lore)
