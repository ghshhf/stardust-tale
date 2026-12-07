extends Control

# ===== 深境之塔 · 界面层 =====
# 流程：选命途 → 选 5 人 → 5 层塔（每层三选一节点）→ 战斗/事件/休整/商店 → 塔主 → 结算
# 战斗完全复用 battle.gd：写 battle_pending 进战斗，battle 打完写回结果再回跳本场景

const NODE_INFO := {
	"battle": {"ico": "⚔", "name": "战斗", "desc": "胜利后选祝福", "color": Color(0.55, 0.72, 0.98)},
	"elite":  {"ico": "◆", "name": "精英", "desc": "强敌 · 额外奇物", "color": Color(0.98, 0.45, 0.42)},
	"event":  {"ico": "◈", "name": "事件", "desc": "未知的相遇", "color": Color(0.98, 0.82, 0.45)},
	"rest":   {"ico": "✚", "name": "休整", "desc": "全队回复 35%", "color": Color(0.45, 0.88, 0.62)},
	"shop":   {"ico": "▣", "name": "商店", "desc": "花星尘购物", "color": Color(0.82, 0.62, 0.98)},
	"boss":   {"ico": "★", "name": "塔主", "desc": "登顶决战", "color": Color(1.0, 0.62, 0.30)},
}

var page: Control
var stage: String = "entry"     # entry/team/map/pick/curio/event/rest/shop/result
var chosen_path: String = "destruction"
var picked_team: Array = []
var run_asc: int = 0
var pick_context: String = ""    # 祝福/奇物选完回哪："" 直接推进 / "shop" 回商店
var pending_curio: bool = false  # 精英/塔主战后：选完祝福再选奇物
var info_label: Label
var team_buttons: Dictionary = {}  # id -> Button
var abandon_armed: bool = false
var abandon_btn: Button
var _last_gain: Dictionary = {}
var _cur_event: Dictionary = {}

func _ready():
	UIUtil.apply_theme(self, 18)
	if not UIUtil.add_backdrop(self, "res://assets/tower/tower_bg.png", 0.55):
		UIUtil.add_background(self, "rift", 0.55)
	SoundManager.play_bgm("battle")
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	TowerData.sync_meta()
	# 从战斗回跳：只要内存里还有一局就继续，不再依赖 battle_pending
	if TowerData.is_active():
		_resume_from_battle()
	else:
		_show_entry()

# ---------------- 通用小工具 ----------------
func _clear():
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()
	team_buttons.clear()
	abandon_armed = false
	abandon_btn = null

func _heading(text: String, y: float, size := 40) -> Label:
	var l := UIUtil.make_label(text, size, Color(0.98, 0.90, 0.55))
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.position.y = y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0.45, 0.55, 0.95, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	page.add_child(l)
	return l

func _line(text: String, size: int, color: Color, y: float) -> Label:
	var l := UIUtil.make_label(text, size, color)
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.position.y = y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(l)
	return l

func _wrap_label(text: String, size: int, color: Color, width := 240.0) -> Label:
	var l := UIUtil.make_label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l

func _hp_bar(ratio: float, w: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.value = clampf(ratio, 0.0, 1.0)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(w, 14)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.17, 0.24)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.32, 0.80, 0.44) if ratio > 0.3 else Color(0.88, 0.34, 0.32)
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb

# 卡片：外部给容器，内部竖排若干行 + 底部按钮由调用方补
func _card(parent: Control, w: float, h: float, lines: Array, spacer := true,
		icon_kind := "", icon_id := "", icon_size := 40.0) -> VBoxContainer:
	var panel := UIUtil.make_solid_panel()
	panel.custom_minimum_size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	if icon_kind != "":
		var ic := UIUtil._icon_rect(icon_kind, icon_id, Vector2(icon_size, icon_size))
		if ic:
			vb.add_child(ic)
	for item in lines:
		var l := UIUtil.make_label(str(item.t), int(item.s), item.c)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if bool(item.get("wrap", false)):
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(w - 40.0, 0)
		vb.add_child(l)
	if spacer:
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(sp)
	parent.add_child(panel)
	return vb

# ---------------- 阶段1：选命途 + 局外成长 ----------------
func _show_entry():
	stage = "entry"
	_clear()
	var title := UIUtil.make_title("深 境 之 塔")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 8
	page.add_child(title)
	_line("选命途 · 5 层登塔 · 战后选祝福 · 同命途祝福达 3 个激活回响", 16, Color(0.78, 0.85, 0.98), 88)

	# 深境层级：通关一次解锁下一档
	var unlocked: int = TowerData.max_asc()
	run_asc = clampi(run_asc, 0, unlocked)
	var dbox := HBoxContainer.new()
	dbox.position = Vector2(390, 114)
	dbox.custom_minimum_size = Vector2(500, 0)
	dbox.alignment = BoxContainer.ALIGNMENT_CENTER
	dbox.add_theme_constant_override("separation", 10)
	page.add_child(dbox)
	var prev := UIUtil.make_button("◂", Vector2(46, 34))
	prev.add_theme_font_size_override("font_size", 16)
	prev.disabled = run_asc <= 0
	prev.pressed.connect(func(): _set_asc(run_asc - 1))
	dbox.add_child(prev)
	var asc_lbl := UIUtil.make_label("%s　%s" % [TowerData.asc_name(run_asc), TowerData.asc_desc(run_asc)],
		16, Color(0.98, 0.86, 0.55) if run_asc > 0 else Color(0.82, 0.88, 1.0))
	asc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dbox.add_child(asc_lbl)
	var nxt := UIUtil.make_button("▸", Vector2(46, 34))
	nxt.add_theme_font_size_override("font_size", 16)
	nxt.disabled = run_asc >= unlocked
	nxt.pressed.connect(func(): _set_asc(run_asc + 1))
	dbox.add_child(nxt)
	if unlocked <= 0:
		dbox.add_child(UIUtil.make_label("（通关后解锁 Ⅱ）", 13, Color(0.66, 0.74, 0.90)))

	var box := HBoxContainer.new()
	box.position = Vector2(64, 156)
	box.custom_minimum_size = Vector2(1152, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	for pid in TowerData.PATH_IDS:
		var p: Dictionary = TowerData.get_path_info(pid)
		var b := UIUtil.make_icon_card("path", pid, str(p.name), str(p.desc),
			Vector2(180, 160), p.color, Vector2(74, 74))
		b.pressed.connect(func(): _on_path_chosen(pid))
		box.add_child(b)

	_line("永久星尘 %d   ·   最高层 %d   ·   挑战 %d 次" % [
		int(TowerData.meta.get("dust", 0)), int(TowerData.meta.get("best_floor", 0)),
		int(TowerData.meta.get("runs", 0))], 17, Color(0.92, 0.88, 0.65), 326)

	# 局外成长：永久星尘换塔内开局加成
	var ubox := HBoxContainer.new()
	ubox.position = Vector2(75, 354)
	ubox.custom_minimum_size = Vector2(1130, 0)
	ubox.alignment = BoxContainer.ALIGNMENT_CENTER
	ubox.add_theme_constant_override("separation", 8)
	page.add_child(ubox)
	for u in TowerData.UPGRADES:
		var uid: String = str(u.id)
		var lv: int = TowerData.up_level(uid)
		var maxlv: int = int(u.max)
		var vb := _card(ubox, 368, 150, [
			{"t": str(u.name), "s": 19, "c": Color(0.98, 0.86, 0.55)},
			{"t": "Lv.%d / %d" % [lv, maxlv], "s": 15, "c": Color(0.80, 0.88, 1.0)},
			{"t": str(u.desc), "s": 14, "c": Color(0.78, 0.86, 0.98), "wrap": true},
		])
		if lv >= maxlv:
			var full := UIUtil.make_button("已满级", Vector2(300, 38))
			full.disabled = true
			full.add_theme_font_size_override("font_size", 16)
			vb.add_child(full)
		else:
			var cost: int = TowerData.upgrade_cost(uid)
			var ub := UIUtil.make_button("升级 · %d 星尘" % cost, Vector2(300, 38), Color(0.98, 0.82, 0.45))
			ub.add_theme_font_size_override("font_size", 16)
			ub.pressed.connect(func(): _on_buy_upgrade(uid))
			vb.add_child(ub)

	_line("永久星尘只用于塔内成长，与主线资产互不影响。", 14, Color(0.68, 0.76, 0.92), 514)
	var codex := UIUtil.make_button("祝 福 图 鉴", Vector2(180, 44), Color(0.72, 0.62, 0.98))
	codex.position = Vector2(1054, 620)
	codex.add_theme_font_size_override("font_size", 16)
	codex.pressed.connect(_show_codex)
	page.add_child(codex)
	UIUtil.add_back_button(page)

# ---------------- 图鉴 ----------------
func _codex_cell(parent: Control, w: float, h: float, title: String, desc: String,
		color: Color, known: bool, icon_kind := "", icon_id := "", icon_size := 34.0) -> void:
	var panel := UIUtil.make_solid_panel()
	panel.custom_minimum_size = Vector2(w, h)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	if icon_kind != "":
		var ic := UIUtil._icon_rect(icon_kind, icon_id, Vector2(icon_size, icon_size))
		if ic:
			if not known:
				ic.modulate = Color(0.25, 0.28, 0.36, 0.9)
			row.add_child(ic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(vb)
	vb.add_child(UIUtil.make_label(title if known else "？？？", 15,
		color if known else Color(0.56, 0.62, 0.74)))
	if known and desc != "":
		var dl := UIUtil.make_label(desc, 12, Color(0.84, 0.90, 1.0))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(w - 80.0, 0)
		vb.add_child(dl)
	if not known:
		panel.modulate = Color(1, 1, 1, 0.6)

func _show_codex():
	stage = "codex"
	_clear()
	_heading("祝 福 图 鉴", 18)
	var sb: Array = TowerData.seen_blessings()
	var sc: Array = TowerData.seen_curios()
	_line("祝福 %d / %d　·　奇物 %d / %d　·　每局结束自动记录" % [
		sb.size(), TowerData.BLESSINGS.size(), sc.size(), TowerData.CURIOS.size()],
		17, Color(0.92, 0.88, 0.65), 78)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(50, 116)
	scroll.custom_minimum_size = Vector2(1180, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	list.add_child(UIUtil.make_label("祝福", 19, Color(0.98, 0.88, 0.55)))
	var g1 := GridContainer.new()
	g1.columns = 4
	g1.add_theme_constant_override("h_separation", 10)
	g1.add_theme_constant_override("v_separation", 10)
	list.add_child(g1)
	for b in TowerData.BLESSINGS:
		var bp: Dictionary = TowerData.get_path_info(str(b.path))
		var known: bool = str(b.id) in sb
		_codex_cell(g1, 278, 84, "%d★ %s" % [int(b.rar), str(b.name)], str(b.desc),
			bp.get("color", Color.WHITE), known, "path", str(b.path), 38)

	list.add_child(UIUtil.make_label("奇物", 19, Color(0.98, 0.88, 0.55)))
	var g2 := GridContainer.new()
	g2.columns = 3
	g2.add_theme_constant_override("h_separation", 10)
	g2.add_theme_constant_override("v_separation", 10)
	list.add_child(g2)
	for c in TowerData.CURIOS:
		var known2: bool = str(c.id) in sc
		_codex_cell(g2, 372, 78, str(c.name), str(c.desc), Color(0.98, 0.86, 0.55), known2,
			"curio", str(c.id), 44)

	var back := UIUtil.make_button("◂ 返 回", Vector2(160, 46))
	back.position = Vector2(1064, 630)
	back.add_theme_font_size_override("font_size", 17)
	back.pressed.connect(_show_entry)
	page.add_child(back)

func _on_buy_upgrade(uid: String):
	if TowerData.buy_upgrade(uid):
		SoundManager.play("confirm")
		_show_entry()
	else:
		SoundManager.play("deny")

func _on_path_chosen(pid: String):
	chosen_path = pid
	SoundManager.play("confirm")
	_show_team()

# ---------------- 阶段2：选 5 人 ----------------
func _show_team():
	stage = "team"
	_clear()
	var p: Dictionary = TowerData.get_path_info(chosen_path)
	_heading("编 成 队 伍", 20)
	_line("命途 %s · %s" % [str(p.name), str(p.desc)], 18, p.color, 74)
	info_label = UIUtil.make_label("已选 0 / 5", 17, Color(0.98, 0.88, 0.55))
	info_label.position = Vector2(80, 112)
	page.add_child(info_label)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(80, 146)
	scroll.custom_minimum_size = Vector2(860, 474)
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for c in GameData.CHARACTERS:
		var cid: String = str(c.id)
		if not SaveManager.has_char(cid):
			continue
		var b := UIUtil.make_button("", Vector2(202, 84), GameData.elem_color.get(str(c.ele), Color.WHITE))
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func(): _toggle_pick(cid))
		grid.add_child(b)
		team_buttons[cid] = b

	var panel := UIUtil.make_panel()
	panel.position = Vector2(960, 146)
	panel.custom_minimum_size = Vector2(250, 330)
	page.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var start := UIUtil.make_button("登 塔", Vector2(210, 54), Color(0.98, 0.82, 0.45))
	start.pressed.connect(_on_start)
	vb.add_child(start)
	vb.add_child(_wrap_label("从已拥有角色里选 5 名。塔内祝福只在本局生效，不影响主线养成数值。", 14, Color(0.76, 0.84, 0.98), 210))
	var back := UIUtil.make_button("◂ 重选命途", Vector2(210, 44))
	back.add_theme_font_size_override("font_size", 17)
	back.pressed.connect(_show_entry)
	vb.add_child(back)
	_refresh_team()

func _refresh_team():
	for cid in team_buttons.keys():
		var c: Dictionary = GameData.get_char(str(cid))
		if c.is_empty():
			continue
		var eff: Dictionary = GameData.effective_stats(str(cid))
		var sel: bool = str(cid) in picked_team
		var mark: String = "✔ " if sel else "　 "
		team_buttons[cid].text = "%s%d★ %s\nHP%d 攻%d 防%d 速%d" % [
			mark, int(c.rar), str(c.name), int(eff.get("hp", 0)),
			int(eff.get("atk", 0)), int(eff.get("def", 0)), int(eff.get("spd", 0))]
		team_buttons[cid].modulate = Color(1.28, 1.22, 1.0) if sel else Color.WHITE
	if info_label:
		info_label.text = "已选 %d / 5" % picked_team.size()

func _toggle_pick(id: String):
	if id in picked_team:
		picked_team.erase(id)
		SoundManager.play("click")
	elif picked_team.size() < 5:
		picked_team.append(id)
		SoundManager.play("confirm")
	else:
		SoundManager.play("deny")
		info_label.text = "已满 5 人，先取消一个（已选 5 / 5）"
		return
	_refresh_team()

func _on_start():
	if picked_team.size() != 5:
		SoundManager.play("deny")
		info_label.text = "需要恰好 5 名角色（当前 %d）" % picked_team.size()
		return
	TowerData.start_run(chosen_path, picked_team, run_asc)
	SoundManager.play("confirm")
	_show_map()

# 切换深境层级（只能选已解锁的）
func _set_asc(n: int):
	run_asc = clampi(n, 0, TowerData.max_asc())
	SoundManager.play("click")
	_show_entry()

# ---------------- 阶段3：塔内地图 ----------------
func _show_map():
	stage = "map"
	_clear()
	var p: Dictionary = TowerData.get_path_info(str(TowerData.run.get("path", "")))
	var f: int = TowerData.floor_index()
	var f_asc: int = int(TowerData.run.get("asc", 0))
	var acc: Dictionary = TowerData.accumulated()
	var n_bless: int = TowerData.run.get("blessings", []).size()
	var echo_n: int = int(acc.get("path_count", 0))

	_heading("深 境 之 塔" + ("　·　%s" % TowerData.asc_name(f_asc) if f_asc > 0 else ""), 18)
	_line("第 %d / %d 层    ·    命途 %s    ·    祝福 %d（回响 %s）    ·    星尘 %d" % [
		f + 1, TowerData.TOTAL_FLOORS, str(p.name), n_bless,
		"已激活" if echo_n >= 3 else "%d/3" % echo_n,
		int(TowerData.run.get("shards", 0))], 17, Color(0.92, 0.88, 0.65), 70)

	_tower_stack(f)
	_panel_team(f)
	_panel_status(acc, n_bless, echo_n)

	var abandon := UIUtil.make_button("放弃本局", Vector2(150, 42), Color(0.92, 0.58, 0.55))
	abandon.position = Vector2(1100, 640)
	abandon.add_theme_font_size_override("font_size", 17)
	abandon.pressed.connect(_on_abandon)
	page.add_child(abandon)
	abandon_btn = abandon
	UIUtil.add_back_button(page, "◂ 返回主菜单")

# 塔体：从下（第1层）往上（塔主），当前层是可点的节点按钮
func _tower_stack(f: int):
	for fi in range(TowerData.TOTAL_FLOORS):
		var y: float = 150.0 + float(TowerData.TOTAL_FLOORS - 1 - fi) * 94.0
		if fi == f:
			var hb := HBoxContainer.new()
			hb.position = Vector2(330, y)
			hb.custom_minimum_size = Vector2(620, 82)
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 8)
			page.add_child(hb)
			var nodes: Array = TowerData.current_nodes()
			for i in range(nodes.size()):
				var kind: String = str(nodes[i])
				var info: Dictionary = NODE_INFO.get(kind, NODE_INFO.battle)
				var bw: float = 620.0 / float(maxi(nodes.size(), 1)) - 8.0
				var b := UIUtil.make_icon_button("node", kind, str(info.name), str(info.desc),
					Vector2(bw, 82), info.color, Vector2(44, 44))
				b.pressed.connect(func(): _on_node(i))
				hb.add_child(b)
			continue
		var cell := UIUtil.make_solid_panel(Color(0.05, 0.065, 0.14, 0.9),
			Color(0.55, 0.42, 0.30, 0.75) if fi == TowerData.TOTAL_FLOORS - 1 else Color(0.42, 0.52, 0.78, 0.35))
		cell.position = Vector2(330, y)
		cell.custom_minimum_size = Vector2(620, 82)
		page.add_child(cell)
		var hb2 := HBoxContainer.new()
		hb2.alignment = BoxContainer.ALIGNMENT_CENTER
		hb2.add_theme_constant_override("separation", 8)
		hb2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(hb2)
		var txt := ""
		var vk: String = ""
		if fi < f:
			vk = TowerData.visited_kind(fi)
			var vinfo: Dictionary = NODE_INFO.get(vk, {"name": "已通过", "ico": ""})
			txt = "第 %d 层 · 已通过 · %s" % [fi + 1, str(vinfo.name)]
			var vic := UIUtil._icon_rect("node", vk, Vector2(34, 34))
			if vic:
				hb2.add_child(vic)
		else:
			txt = "第 %d 层 · 未探索" % (fi + 1)
			if fi == TowerData.TOTAL_FLOORS - 1:
				txt = "第 %d 层 · 塔主 · 登顶决战" % (fi + 1)
				var bic := UIUtil._icon_rect("node", "boss", Vector2(34, 34))
				if bic:
					hb2.add_child(bic)
		var l := UIUtil.make_label(txt, 17, Color(0.86, 0.90, 1.0))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb2.add_child(l)
		cell.modulate = Color(1, 1, 1, 0.75 if fi < f else 0.55)

func _panel_team(f: int):
	var p := UIUtil.make_panel()
	p.position = Vector2(46, 150)
	p.custom_minimum_size = Vector2(272, 464)
	page.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	p.add_child(vb)
	vb.add_child(UIUtil.make_label("队伍状态", 18, Color(0.98, 0.88, 0.55)))
	var acc: Dictionary = TowerData.accumulated()
	var hp_buff: float = 1.0 + float(acc.get("hp", 0.0))
	for id in TowerData.run.get("team", []):
		var c: Dictionary = GameData.get_char(str(id))
		if c.is_empty():
			continue
		var ratio: float = TowerData.hp_ratio(str(id))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		vb.add_child(hb)
		hb.add_child(UIUtil.make_portrait(str(id), Vector2(46, 62)))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		hb.add_child(cv)
		var nm := UIUtil.make_label("%s %s" % ["✔" if ratio > 0.05 else "×", str(c.name)], 15, GameData.elem_color.get(str(c.ele), Color.WHITE))
		cv.add_child(nm)
		cv.add_child(_hp_bar(ratio, 150))
		var eff: Dictionary = GameData.effective_stats(str(id))
		var hpv: int = int(float(eff.get("hp", 0)) * hp_buff * maxf(ratio, 0.05))
		cv.add_child(UIUtil.make_label("HP %d · %d%%" % [hpv, int(ratio * 100)], 12, Color(0.78, 0.86, 0.98)))

func _panel_status(acc: Dictionary, n_bless: int, echo_n: int):
	var p := UIUtil.make_panel()
	p.position = Vector2(962, 150)
	p.custom_minimum_size = Vector2(272, 464)
	page.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)

	var sum := "攻击 +%d%%   生命 +%d%%\n防御 +%d%%   速度 +%d%%\nUB 威力 +%d%%" % [
		int(float(acc.get("atk", 0.0)) * 100), int(float(acc.get("hp", 0.0)) * 100),
		int(float(acc.get("def", 0.0)) * 100), int(float(acc.get("spd", 0.0)) * 100),
		int(float(acc.get("ubv", 0.0)) * 100)]
	vb.add_child(UIUtil.make_label("本局加成", 18, Color(0.98, 0.88, 0.55)))
	vb.add_child(_wrap_label(sum, 14, Color(0.82, 0.90, 1.0), 232))

	var echo_txt := "回响 %d/3（同命途祝福再攒 %d 个）" % [echo_n, maxi(3 - echo_n, 0)]
	if echo_n >= 6:
		echo_txt = "回响强化：攻击 +20% / 生命 +20% / UB +30%"
	elif echo_n >= 3:
		echo_txt = "回响已激活：攻击 +20% / UB +15%"
	vb.add_child(UIUtil.make_label(echo_txt, 14, Color(0.98, 0.82, 0.45) if echo_n >= 3 else Color(0.74, 0.82, 0.96)))

	vb.add_child(UIUtil.make_label("祝福 %d" % n_bless, 17, Color(0.98, 0.88, 0.55)))
	var names: Array = []
	for bid in TowerData.run.get("blessings", []):
		var b: Dictionary = TowerData.get_blessing(str(bid))
		names.append(str(b.get("name", "?")))
	vb.add_child(_wrap_label("、".join(names) if not names.is_empty() else "（无）", 14, Color(0.82, 0.90, 1.0), 232))

	vb.add_child(UIUtil.make_label("奇物", 17, Color(0.98, 0.88, 0.55)))
	var cnames: Array = []
	for cid in TowerData.run.get("curios", []):
		cnames.append(str(TowerData.get_curio(str(cid)).get("name", "?")))
	vb.add_child(_wrap_label("、".join(cnames) if not cnames.is_empty() else "（无）", 14, Color(0.82, 0.90, 1.0), 232))

func _on_node(idx: int):
	var nodes: Array = TowerData.current_nodes()
	if idx < 0 or idx >= nodes.size():
		return
	var kind: String = str(nodes[idx])
	# 战斗类节点先看敌情再开打，让"打不打"成为玩家的决策
	if kind == "battle" or kind == "elite" or kind == "boss":
		SoundManager.play("click")
		_show_enemy_preview(idx, kind)
		return
	TowerData.choose_node(idx)
	SoundManager.play("click")
	match kind:
		"event":
			_show_event()
		"rest":
			_show_rest()
		"shop":
			_show_shop()
		_:
			_show_map()

# 敌情侦察：敌方 5 人阵容 + 预估难度，确认后才锁定节点
func _show_enemy_preview(idx: int, kind: String):
	stage = "preview"
	_clear()
	var ch: int = TowerData.enemy_chapter(TowerData.floor_no(), kind)
	var bd: Dictionary = StoryData.battle_data(ch)
	var info: Dictionary = NODE_INFO.get(kind, NODE_INFO.battle)
	_heading("敌 情 侦 察", 20)
	_line("第 %d 层 · %s　敌方阵容「%s」" % [TowerData.floor_no(), str(info.name), str(bd.get("name", ""))],
		17, info.color, 78)

	var box := HBoxContainer.new()
	box.position = Vector2(120, 122)
	box.custom_minimum_size = Vector2(1040, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	page.add_child(box)
	var els: Array = bd.get("enemies", [])
	for i in range(els.size()):
		var c: Dictionary = GameData.get_char(str(els[i]))
		if c.is_empty():
			continue
		var boss: bool = (i == els.size() - 1)
		var cell := UIUtil.make_panel()
		cell.custom_minimum_size = Vector2(190, 306)
		box.add_child(cell)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		cell.add_child(vb)
		var pic := UIUtil.make_portrait(str(c.id), Vector2(152, 190))
		pic.modulate = Color(1.0, 0.62, 0.66) if boss else Color(0.68, 0.64, 0.82, 0.92)
		vb.add_child(pic)
		var nm := UIUtil.make_label(("◆ " if boss else "") + str(c.name), 14,
			Color(1.0, 0.78, 0.42) if boss else GameData.elem_color.get(str(c.ele), Color.WHITE))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(nm)
		var sub := UIUtil.make_label("%s · %s%s" % [str(c.ele), "前" if str(c.pos) == "front" else "后",
			" · BOSS" if boss else ""], 12, Color(0.76, 0.82, 0.96))
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(sub)

	var t: float = TowerData.power_target(TowerData.floor_no(), kind)
	var danger := "势均力敌"
	var dcol := Color(0.72, 0.92, 0.74)
	if t >= 1.30:
		danger = "极度危险"
		dcol = Color(1.0, 0.48, 0.44)
	elif t >= 1.10:
		danger = "颇为艰难"
		dcol = Color(1.0, 0.74, 0.44)
	elif t <= 0.85:
		danger = "相对轻松"
		dcol = Color(0.64, 0.92, 0.74)
	_line("预估难度：%s　·　敌方总战力约为你方的 %.2f 倍" % [danger, t], 19, dcol, 462)
	_line("战斗结束后按真实剩余血量带队，留够休整余量。", 14, Color(0.74, 0.82, 0.96), 498)

	var go := UIUtil.make_button("开 战", Vector2(200, 54), Color(0.98, 0.82, 0.45))
	go.position = Vector2(400, 546)
	go.pressed.connect(func(): _confirm_battle(idx, kind, ch))
	page.add_child(go)
	var back := UIUtil.make_button("再看看别的", Vector2(200, 54), Color(0.62, 0.72, 0.92))
	back.position = Vector2(680, 546)
	back.pressed.connect(_show_map)
	page.add_child(back)

# 确认开战：锁定节点、固化敌方章节，然后进战斗
func _confirm_battle(idx: int, kind: String, ch: int):
	TowerData.choose_node(idx)
	TowerData.run.battle_chapter = ch
	SoundManager.play("confirm")
	_start_tower_battle(kind)

func _on_abandon():
	if not abandon_armed:
		abandon_armed = true
		SoundManager.play("click")
		if abandon_btn:
			abandon_btn.text = "再点一次 · 确认放弃"
			abandon_btn.add_theme_font_size_override("font_size", 15)
		return
	TowerData.finish_run(false)
	_show_entry()

# ---------------- 战斗节点 ----------------
func _start_tower_battle(kind: String):
	TowerData.run.battle_pending = true
	TowerData.run.battle_kind = kind
	TowerData.run.battle_wave = TowerData.floor_index() + 1
	UIUtil.transition_to(self, "res://scenes/battle.tscn")

# 由 battle.gd 打完回跳后进入（_ready 里调用）
func _resume_from_battle():
	TowerData.run.battle_pending = false
	var kind: String = str(TowerData.run.get("battle_kind", "battle"))
	var won: bool = bool(TowerData.run.get("battle_won", false))
	if not won:
		SoundManager.play("lose")
		_show_result(false)
		return
	var ratio: float = float(TowerData.run.get("battle_alive_ratio", 1.0))
	var gain: Dictionary = TowerData.after_battle(ratio, kind)
	pending_curio = (kind == "elite" or kind == "boss")
	pick_context = ""
	_last_gain = gain
	_show_blessing_pick()

# ---------------- 战后祝福 ----------------
func _show_blessing_pick(ctx := ""):
	stage = "pick"
	pick_context = ctx
	_clear()
	var p: Dictionary = TowerData.get_path_info(str(TowerData.run.get("path", "")))
	_heading("选 择 祝 福", 28)
	var sub := "同命途祝福累计 3 个激活回响 · 6 个强化"
	if not _last_gain.is_empty() and ctx == "":
		sub = "战斗胜利 · 回复 %d%% 生命 · 获得 %d 星尘        %s" % [
			int(float(_last_gain.get("heal", 0.0)) * 100), int(_last_gain.get("shards", 0)), sub]
	_line(sub, 15, Color(0.80, 0.88, 1.0), 104)

	var choices: Array = TowerData.blessing_choices()
	if choices.is_empty():
		_line("祝福已全部收集 · 折算 60 星尘", 20, Color(0.98, 0.88, 0.55), 240)
		TowerData.add_shards(60)
		_continue_button("继 续", 320, _finish_pick)
		return

	var box := HBoxContainer.new()
	box.position = Vector2(70, 138)
	box.custom_minimum_size = Vector2(1140, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	page.add_child(box)
	var cw: float = 272.0 if choices.size() >= 4 else 300.0
	for b in choices:
		var bp: Dictionary = TowerData.get_path_info(str(b.path))
		var lines := [
			{"t": str(b.name), "s": 19, "c": bp.color},
			{"t": "%d★  稀有" % int(b.rar), "s": 13, "c": Color(0.86, 0.90, 1.0)},
			{"t": str(b.desc), "s": 14, "c": Color(0.92, 0.95, 1.0), "wrap": true},
			{"t": "【%s】" % str(bp.name), "s": 13, "c": bp.color},
		]
		var vb := _card(box, cw, 248, lines, true, "path", str(b.path), 44)
		var bid: String = str(b.id)
		var pick := UIUtil.make_button("选 择", Vector2(cw - 60.0, 40), bp.color)
		pick.add_theme_font_size_override("font_size", 17)
		pick.pressed.connect(func(): _on_blessing_chosen(bid))
		vb.add_child(pick)

	var skip := UIUtil.make_button("跳过 · 折 30 星尘", Vector2(220, 40))
	skip.position = Vector2(530, 402)
	skip.add_theme_font_size_override("font_size", 16)
	skip.pressed.connect(func():
		TowerData.add_shards(30)
		_finish_pick())
	page.add_child(skip)

func _continue_button(text: String, y: float, cb: Callable):
	var b := UIUtil.make_button(text, Vector2(220, 52), Color(0.98, 0.82, 0.45))
	b.position = Vector2(530, y)
	b.pressed.connect(cb)
	page.add_child(b)

func _on_blessing_chosen(bid: String):
	var before: int = int(TowerData.accumulated().get("path_count", 0))
	TowerData.add_blessing(bid)
	SoundManager.play("confirm")
	var after: int = int(TowerData.accumulated().get("path_count", 0))
	var tier: int = 0
	if after >= 6 and before < 6:
		tier = 2
	elif after >= 3 and before < 3:
		tier = 1
	if tier > 0:
		await _play_echo(tier)
	if not is_instance_valid(self):
		return
	_finish_pick()

# 命途回响激活/强化的全屏演出
func _play_echo(tier: int) -> void:
	SoundManager.play("rare")
	var p: Dictionary = TowerData.get_path_info(str(TowerData.run.get("path", "")))
	var col: Color = p.get("color", Color(0.98, 0.88, 0.55))
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(layer)
	var ve := ColorRect.new()
	ve.set_anchors_preset(Control.PRESET_FULL_RECT)
	ve.color = Color(col.r, col.g, col.b, 0.0)
	layer.add_child(ve)

	var title := "命 途 回 响"
	var sub := "激活 · 全队攻击 +20% / UB 威力 +15%"
	if tier >= 2:
		title = "回 响 强 化"
		sub = "全队生命 +20% / UB 威力再 +15%"
	var tl := UIUtil.make_label(title, 54, col.lightened(0.28))
	tl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tl.position.y = 276
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_color_override("font_shadow_color", Color(col.r, col.g, col.b, 0.9))
	tl.add_theme_constant_override("shadow_offset_x", 4)
	tl.add_theme_constant_override("shadow_offset_y", 4)
	tl.modulate.a = 0.0
	layer.add_child(tl)
	var sl := UIUtil.make_label("%s 命途    %s" % [str(p.name), sub], 20, Color(0.95, 0.97, 1.0))
	sl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sl.position.y = 356
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.modulate.a = 0.0
	layer.add_child(sl)

	var tw := create_tween()
	tw.tween_property(ve, "color:a", 0.32, 0.22)
	tw.parallel().tween_property(tl, "modulate:a", 1.0, 0.26)
	tw.parallel().tween_property(sl, "modulate:a", 1.0, 0.30)
	tw.tween_interval(1.0 if tier >= 2 else 0.75)
	tw.tween_property(ve, "color:a", 0.0, 0.45)
	tw.parallel().tween_property(tl, "modulate:a", 0.0, 0.38)
	tw.parallel().tween_property(sl, "modulate:a", 0.0, 0.38)
	await tw.finished
	if is_instance_valid(layer):
		layer.queue_free()

func _finish_pick():
	if pending_curio:
		pending_curio = false
		_show_curio_pick()
		return
	if pick_context == "shop":
		pick_context = ""
		_show_shop()
		return
	_last_gain = {}
	_advance()

# ---------------- 奇物 ----------------
func _show_curio_pick():
	stage = "curio"
	_clear()
	_heading("奇 物 发 现", 34)
	_line("精英与塔主额外掉落 · 奇物本局永久生效", 15, Color(0.80, 0.88, 1.0), 100)
	var pool: Array = TowerData.curio_choices(3)
	if pool.is_empty():
		_line("奇物已全部收集 · 折算 50 星尘", 20, Color(0.98, 0.88, 0.55), 240)
		TowerData.add_shards(50)
		_continue_button("继 续", 320, _finish_curio)
		return
	var box := HBoxContainer.new()
	box.position = Vector2(140, 160)
	box.custom_minimum_size = Vector2(1000, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	for c in pool:
		var cid: String = str(c.id)
		var vb := _card(box, 320, 236, [
			{"t": str(c.name), "s": 20, "c": Color(0.98, 0.86, 0.55)},
			{"t": str(c.desc), "s": 15, "c": Color(0.92, 0.95, 1.0), "wrap": true},
		], true, "curio", cid, 58)
		var pick := UIUtil.make_button("收 下", Vector2(240, 44), Color(0.98, 0.82, 0.45))
		pick.add_theme_font_size_override("font_size", 17)
		pick.pressed.connect(func(): _on_curio_chosen(cid))
		vb.add_child(pick)

func _on_curio_chosen(cid: String):
	TowerData.add_curio(cid)
	SoundManager.play("confirm")
	_finish_curio()

func _finish_curio():
	if pick_context == "shop":
		pick_context = ""
		_show_shop()
		return
	_advance()

# ---------------- 事件 ----------------
func _show_event(fresh := true):
	stage = "event"
	_clear()
	# 星尘不足时不能重抽事件（否则可以靠"买不起"刷新事件池）
	if fresh or _cur_event.is_empty():
		_cur_event = TowerData.random_event()
	var ev: Dictionary = _cur_event
	_heading(str(ev.title), 46)
	var txt := _wrap_label(str(ev.text), 20, Color(0.92, 0.95, 1.0), 900)
	txt.set_anchors_preset(Control.PRESET_TOP_WIDE)
	txt.position.y = 116
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(txt)
	var box := VBoxContainer.new()
	box.position = Vector2(340, 240)
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 12)
	page.add_child(box)
	for o in ev.options:
		var ob := UIUtil.make_button(str(o.t), Vector2(600, 62), Color(0.62, 0.78, 0.98))
		ob.add_theme_font_size_override("font_size", 18)
		ob.pressed.connect(func(): _on_event_option(o))
		box.add_child(ob)

func _on_event_option(o: Dictionary):
	var k: String = str(o.k)
	var v = o.v
	match k:
		"heal", "hp":
			TowerData.heal_team(float(v))
		"atk", "spd":
			TowerData.add_blessing("ev_" + k)
		"shard":
			TowerData.add_shards(int(v))
		"bless":
			_last_gain = {}
			_show_blessing_pick()
			return
		"buy":
			if int(TowerData.run.get("shards", 0)) < int(v):
				SoundManager.play("deny")
				_show_event(false)
				return
			TowerData.add_shards(-int(v))
			_last_gain = {}
			_show_blessing_pick()
			return
		"sacrifice":
			TowerData.hurt_team(float(v))
			_last_gain = {}
			_show_blessing_pick()
			return
		_:
			pass
	SoundManager.play("confirm")
	_advance()

# ---------------- 休整 / 商店 ----------------
func _show_rest():
	stage = "rest"
	TowerData.heal_team(0.35)
	SoundManager.play("confirm")
	_clear()
	_heading("休 整", 60)
	_line("火光映着石壁，队伍短暂地歇了下来。", 19, Color(0.86, 0.92, 1.0), 150)
	_line("全队回复 35% 生命", 24, Color(0.52, 0.90, 0.62), 210)
	_continue_button("继 续 登 塔", 300, _advance)

func _show_shop():
	stage = "shop"
	_clear()
	_heading("星 尘 商 店", 40)
	_line("持有星尘 %d" % int(TowerData.run.get("shards", 0)), 19, Color(0.98, 0.88, 0.55), 104)
	var box := VBoxContainer.new()
	box.position = Vector2(390, 170)
	box.custom_minimum_size = Vector2(500, 0)
	box.add_theme_constant_override("separation", 12)
	page.add_child(box)
	var items := [
		{"t": "祝福 · 随机 1 个　　40 星尘", "cost": 40, "k": "bless"},
		{"t": "奇物 · 随机 1 个　　60 星尘", "cost": 60, "k": "curio"},
		{"t": "全队回复 30% 生命　　30 星尘", "cost": 30, "k": "heal"},
	]
	for it in items:
		var b := UIUtil.make_button(str(it.t), Vector2(500, 60), Color(0.98, 0.82, 0.45))
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func(): _on_shop_buy(it))
		box.add_child(b)
	var leave := UIUtil.make_button("离开商店", Vector2(500, 54))
	leave.add_theme_font_size_override("font_size", 18)
	leave.pressed.connect(func():
		pending_curio = false
		_advance())
	box.add_child(leave)

func _on_shop_buy(it: Dictionary):
	var cost: int = int(it.cost)
	if int(TowerData.run.get("shards", 0)) < cost:
		SoundManager.play("deny")
		return
	var k: String = str(it.k)
	if k == "curio" and TowerData.curio_choices(1).is_empty():
		SoundManager.play("deny")
		return
	TowerData.add_shards(-cost)
	SoundManager.play("confirm")
	pick_context = "shop"
	_last_gain = {}
	match k:
		"bless":
			_show_blessing_pick("shop")
		"curio":
			_show_curio_pick()
		"heal":
			TowerData.heal_team(0.30)
			_show_shop()

# ---------------- 推进 / 结算 ----------------
func _advance():
	var f: int = TowerData.floor_index()
	if f >= TowerData.TOTAL_FLOORS - 1:
		_show_result(true)
		return
	TowerData.advance_floor()
	_show_map()

func _show_result(cleared: bool):
	stage = "result"
	_clear()
	var dust: int = TowerData.finish_run(cleared)
	var reached: int = int(TowerData.run.get("reached", 1))
	var t := UIUtil.make_title("登 塔 成 功" if cleared else "挑 战 失 败")
	t.set_anchors_preset(Control.PRESET_TOP_WIDE)
	t.position.y = 44
	page.add_child(t)

	if cleared:
		_line("征服全塔 %d 层 · 塔主已伏" % reached, 22, Color(0.96, 0.90, 0.62), 150)
	else:
		_line("止步第 %d 层" % reached, 22, Color(0.96, 0.90, 0.62), 150)
	_line("本局星尘 %d → 结算 +%d 永久星尘　·　%s　·　最高层 %d　·　挑战 %d 次" % [
		int(TowerData.run.get("shards", 0)), dust,
		TowerData.asc_name(int(TowerData.run.get("asc", 0))),
		int(TowerData.meta.get("best_floor", 0)), int(TowerData.meta.get("runs", 0))],
		17, Color(0.86, 0.92, 1.0), 190)

	# 本局路线：5 层各自走过的节点
	var route := HBoxContainer.new()
	route.position = Vector2(220, 226)
	route.custom_minimum_size = Vector2(840, 0)
	route.alignment = BoxContainer.ALIGNMENT_CENTER
	route.add_theme_constant_override("separation", 8)
	page.add_child(route)
	for fi in range(TowerData.TOTAL_FLOORS):
		var kind: String = TowerData.visited_kind(fi)
		var col := Color(0.52, 0.58, 0.70)
		var txt := "未抵达"
		if kind != "":
			var ni: Dictionary = NODE_INFO.get(kind, {})
			txt = str(ni.get("name", ""))
			col = ni.get("color", col)
		var cell := UIUtil.make_panel()
		cell.custom_minimum_size = Vector2(160, 74)
		route.add_child(cell)
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 1)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cv)
		if kind != "":
			var cic := UIUtil._icon_rect("node", kind, Vector2(28, 28))
			if cic:
				cv.add_child(cic)
		var cl := UIUtil.make_label("第 %d 层 %s" % [fi + 1, txt], 12, col)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(cl)

	var info := VBoxContainer.new()
	info.position = Vector2(120, 310)
	info.custom_minimum_size = Vector2(1040, 0)
	info.add_theme_constant_override("separation", 5)
	page.add_child(info)
	if cleared:
		var cur_asc2: int = int(TowerData.run.get("asc", 0))
		var unl: int = TowerData.max_asc()
		if unl > cur_asc2:
			info.add_child(UIUtil.make_label("★ 已解锁 %s　·　敌方更强，永久星尘更多" % TowerData.asc_name(unl),
				15, Color(1.0, 0.80, 0.42)))
	var bs: Array = []
	for bid in TowerData.run.get("blessings", []):
		var b: Dictionary = TowerData.get_blessing(str(bid))
		if not b.is_empty():
			bs.append("%d★%s" % [int(b.rar), str(b.name)])
	var bsl := UIUtil.make_label("祝福 %d 个：%s" % [bs.size(), "、".join(bs) if not bs.is_empty() else "（无）"],
		14, Color(0.86, 0.92, 1.0))
	bsl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bsl.custom_minimum_size = Vector2(1040, 0)
	info.add_child(bsl)
	var cs: Array = []
	for cid in TowerData.run.get("curios", []):
		var c: Dictionary = TowerData.get_curio(str(cid))
		if not c.is_empty():
			cs.append(str(c.name))
	var csl := UIUtil.make_label("奇物 %d 个：%s" % [cs.size(), "、".join(cs) if not cs.is_empty() else "（无）"],
		14, Color(0.98, 0.86, 0.55))
	csl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	csl.custom_minimum_size = Vector2(1040, 0)
	info.add_child(csl)

	var again := UIUtil.make_button("再次挑战", Vector2(220, 54), Color(0.98, 0.82, 0.45))
	again.position = Vector2(410, 466)
	again.pressed.connect(_show_entry)
	page.add_child(again)
	var up := UIUtil.make_button("返回主菜单", Vector2(220, 54), Color(0.62, 0.72, 0.92))
	up.position = Vector2(650, 466)
	up.pressed.connect(func(): UIUtil.transition_to(self, "res://scenes/main_menu.tscn"))
	page.add_child(up)
