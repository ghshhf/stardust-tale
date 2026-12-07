extends Control

var detail: VBoxContainer
var team_bar: HBoxContainer
var selected := ""
var portrait_holder: Control
var notice: Label
var notice_timer: Timer

func _ready():
	UIUtil.apply_theme(self, 19)
	UIUtil.add_background(self, "academy", 0.55)
	SoundManager.play_bgm("menu")

	var title := UIUtil.make_title("编 队 / 养 成")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 30
	add_child(title)

	_update_res()

	# 操作提示栏（资源不足 / 操作成功都在这里反馈）
	notice = UIUtil.make_label("", 18, Color(1.0, 0.85, 0.55))
	notice.set_anchors_preset(Control.PRESET_TOP_LEFT)
	notice.position = Vector2(60, 402)
	notice.custom_minimum_size = Vector2(1160, 24)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(notice)
	notice_timer = Timer.new()
	notice_timer.one_shot = true
	notice_timer.wait_time = 1.8
	add_child(notice_timer)
	notice_timer.timeout.connect(func(): notice.text = "")

	# 队伍栏（上排）
	team_bar = HBoxContainer.new()
	team_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	team_bar.position = Vector2(0, 155)
	team_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(team_bar)

	# 角色列表（左上固定区域 y=195~405，4列滚动）
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scroll.position = Vector2(60, 192)
	scroll.custom_minimum_size = Vector2(712, 184)
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	scroll.add_child(grid)

	# 立绘展示区（右上固定区域）
	portrait_holder = Control.new()
	portrait_holder.set_anchors_preset(Control.PRESET_TOP_LEFT)
	portrait_holder.position = Vector2(800, 192)
	portrait_holder.custom_minimum_size = Vector2(420, 184)
	add_child(portrait_holder)
	for id in SaveManager.data.get("owned", []):
		var c = GameData.get_char(id)
		if c.is_empty():
			continue
		grid.add_child(_make_char_card(c))

	# 详情面板（下方固定区域 y=425 起，与上方角色列表/立绘分离）
	detail = VBoxContainer.new()
	detail.set_anchors_preset(Control.PRESET_TOP_LEFT)
	detail.position = Vector2(60, 430)
	detail.custom_minimum_size = Vector2(1160, 190)
	detail.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(detail)

	UIUtil.add_back_button(self)

	_rebuild_team_bar()
	if not SaveManager.data.get("owned", []).is_empty():
		_select(SaveManager.data.owned[0])

func _make_char_card(c: Dictionary) -> Control:
	var b := UIUtil.make_button("%s\n%d★ %s" % [c.name, c.rar, c.ele], Vector2(175, 96), GameData.elem_color.get(c.ele, Color.WHITE))
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(func(): _select(c.id))
	return b

func _select(id: String):
	selected = id
	for ch in detail.get_children():
		ch.queue_free()
	for ch in portrait_holder.get_children():
		ch.queue_free()
	var pic := UIUtil.make_portrait(id, Vector2(300, 210))
	portrait_holder.add_child(pic)
	var c = GameData.get_char(id)
	var lv = SaveManager.level_of(id)
	var st = SaveManager.star_of(id)
	var eq = int(SaveManager.data.get("equip", {}).get(id, 0))
	var bond = int(SaveManager.data.get("bond", {}).get(id, 0))
	var in_team = id in SaveManager.data.get("team", [])
	var head := UIUtil.make_label("%s   %d★   Lv.%d   星级%d   装备+%d   好感%d" % [
		c.name, c.rar, lv, st, eq, bond], 21, GameData.elem_color.get(c.ele, Color.WHITE))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(head)
	var ub := UIUtil.make_label("必杀【%s】：%s" % [c.ub, c.ubd], 16, Color(0.9,0.85,0.7))
	ub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(ub)
	var base_line := UIUtil.make_label("基础   HP %d   攻 %d   防 %d   速 %d" % [
		int(c.hp), int(c.atk), int(c.def), int(c.spd)], 14, Color(0.62,0.68,0.76))
	base_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(base_line)
	var eff := GameData.effective_stats(id)
	var stats := UIUtil.make_label("实战   HP %d   攻 %d   防 %d   速 %d   ·   %s   ·   加成 ×%.2f" % [
		int(eff.get("hp", c.hp)), int(eff.get("atk", c.atk)), int(eff.get("def", c.def)),
		int(eff.get("spd", c.spd)), "前卫" if c.pos=="front" else "后卫", float(eff.get("scale", 1.0))],
		16, Color(1.0,0.86,0.52))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(stats)

	var ops := HBoxContainer.new()
	ops.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_child(ops)
	var up := UIUtil.make_button("升级 · 2000金币", Vector2(160,46))
	up.pressed.connect(func(): _upgrade(id))
	ops.add_child(up)
	var star := UIUtil.make_button("升星 · 30碎片", Vector2(160,46), Color(0.98,0.82,0.45))
	star.pressed.connect(func(): _upgrade_star(id))
	ops.add_child(star)
	var equip_btn := UIUtil.make_button("装备强化 · 5材料", Vector2(165,46), Color(0.72,0.78,0.98))
	equip_btn.pressed.connect(func(): _equip_up(id))
	ops.add_child(equip_btn)
	var gift := UIUtil.make_button("送礼 · 1000金币", Vector2(160,46), Color(0.98,0.72,0.82))
	gift.pressed.connect(func(): _gift(id))
	ops.add_child(gift)
	var team_btn := UIUtil.make_button("移出队伍" if in_team else "加入队伍", Vector2(150,46), Color(0.55,0.85,0.6))
	team_btn.pressed.connect(func(): _toggle_team(id))
	ops.add_child(team_btn)

func _notify(t: String):
	if notice == null:
		return
	SoundManager.play("deny" if "不足" in t or "上限" in t else "confirm")
	notice.text = t
	notice_timer.start()

func _upgrade(id: String):
	var d = SaveManager.data
	if SaveManager.level_of(id) >= SaveManager.MAX_LV:
		_notify("已达等级上限 Lv.%d" % SaveManager.MAX_LV)
		return
	if int(d.get("gold",0)) < 2000:
		_notify("金币不足 · 去战斗获取")
		return
	d.gold = int(d.gold) - 2000
	d.levels[id] = SaveManager.level_of(id) + 1
	SaveManager.save_game()
	_update_res()
	_select(id)
	_notify("升级成功！Lv.%d" % SaveManager.level_of(id))

func _upgrade_star(id: String):
	var d = SaveManager.data
	if SaveManager.star_of(id) >= SaveManager.MAX_STAR:
		_notify("已达星级上限 %d★" % SaveManager.MAX_STAR)
		return
	if int(d.get("shard",0)) < 30:
		_notify("碎片不足 · 去战斗获取")
		return
	d.shard = int(d.shard) - 30
	d.stars[id] = SaveManager.star_of(id) + 1
	SaveManager.save_game()
	_update_res()
	_select(id)
	_notify("升星成功！%d★" % SaveManager.star_of(id))

func _equip_up(id: String):
	var d = SaveManager.data
	var eq: Dictionary = d.get("equip", {})
	if int(eq.get(id, 0)) >= SaveManager.MAX_EQ:
		_notify("装备已满强化 +%d" % SaveManager.MAX_EQ)
		return
	if int(d.get("material",0)) < 5:
		_notify("材料不足 · 去战斗获取")
		return
	d.material = int(d.material) - 5
	eq[id] = int(eq.get(id, 0)) + 1
	d.equip = eq
	SaveManager.save_game()
	_update_res()
	_select(id)
	_notify("装备强化成功！+%d" % int(eq[id]))

func _gift(id: String):
	var d = SaveManager.data
	var bond: Dictionary = d.get("bond", {})
	# 好感满额后不能再扣金币（此前会白花 1000 金币换 0 好感）
	if int(bond.get(id, 0)) >= SaveManager.MAX_BOND:
		_notify("好感已满 %d · 无需再送" % SaveManager.MAX_BOND)
		return
	if int(d.get("gold",0)) < 1000:
		_notify("金币不足 · 去战斗获取")
		return
	d.gold = int(d.gold) - 1000
	bond[id] = min(SaveManager.MAX_BOND, int(bond.get(id, 0)) + 1)
	d.bond = bond
	SaveManager.save_game()
	_update_res()
	_select(id)
	_notify("送礼成功！好感 %d" % int(bond[id]))

func _toggle_team(id: String):
	var d = SaveManager.data
	var team: Array = d.get("team", [])
	if id in team:
		if team.size() <= 1:
			_notify("至少保留一名角色上阵")
			return
		team.erase(id)
	else:
		if team.size() >= 5:
			_notify("队伍已满，先移出一名角色")
			return
		team.append(id)
	SoundManager.play("confirm")
	d.team = team
	SaveManager.save_game()
	_rebuild_team_bar()
	_select(id)

func _rebuild_team_bar():
	for ch in team_bar.get_children():
		ch.queue_free()
	var team: Array = SaveManager.data.get("team", [])
	var lbl := UIUtil.make_label("当前上阵（前3后2）：", 16, Color(0.8,0.86,1.0))
	team_bar.add_child(lbl)
	for i in range(5):
		var nm = "—"
		if i < team.size():
			var c = GameData.get_char(team[i])
			nm = c.name if not c.is_empty() else "—"
		var slot := UIUtil.make_button(nm, Vector2(120, 44), Color(0.5,0.6,0.85))
		slot.disabled = true
		team_bar.add_child(slot)

func _update_res():
	var old = get_node_or_null("ResBar")
	if old:
		old.queue_free()
	var bar = UIUtil.make_resource_bar(self, Vector2(60, 100))
	bar.name = "ResBar"
