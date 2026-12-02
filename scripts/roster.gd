extends Control

var detail: VBoxContainer
var team_bar: HBoxContainer
var selected := ""
var portrait_holder: Control

func _ready():
	UIUtil.apply_theme(self, 19)
	UIUtil.add_starfield(self)

	var title := UIUtil.make_title("编 队 / 养 成")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 30
	add_child(title)

	var res := UIUtil.make_label("", 18, Color(0.85,0.9,1.0))
	res.set_anchors_preset(Control.PRESET_TOP_WIDE)
	res.position.y = 108
	res.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res.name = "ResLabel"
	add_child(res)
	_update_res()

	# 队伍栏（上排）
	team_bar = HBoxContainer.new()
	team_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	team_bar.position = Vector2(0, 155)
	team_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(team_bar)

	# 角色列表（中间偏左，滚动）
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_CENTER)
	scroll.position = Vector2(-300, 30)
	scroll.custom_minimum_size = Vector2(720, 330)
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	scroll.add_child(grid)

	# 立绘展示区（中间偏右）
	portrait_holder = Control.new()
	portrait_holder.set_anchors_preset(Control.PRESET_CENTER)
	portrait_holder.position = Vector2(390, 25)
	portrait_holder.custom_minimum_size = Vector2(330, 330)
	add_child(portrait_holder)
	for id in SaveManager.data.get("owned", []):
		var c = GameData.get_char(id)
		if c.is_empty():
			continue
		grid.add_child(_make_char_card(c))

	# 详情面板（下排）
	detail = VBoxContainer.new()
	detail.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	detail.position.y = -160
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
	var pic := UIUtil.make_portrait(id, Vector2(320, 330))
	portrait_holder.add_child(pic)
	var c = GameData.get_char(id)
	var lv = SaveManager.level_of(id)
	var st = SaveManager.star_of(id)
	var in_team = id in SaveManager.data.get("team", [])
	var head := UIUtil.make_label("%s   %d★   Lv.%d   星级%d   %s   %s" % [
		c.name, c.rar, lv, st, c.ele, "前卫" if c.pos=="front" else "后卫"], 22, GameData.elem_color.get(c.ele, Color.WHITE))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(head)
	var ub := UIUtil.make_label("必杀【%s】：%s" % [c.ub, c.ubd], 16, Color(0.9,0.85,0.7))
	ub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(ub)

	var ops := HBoxContainer.new()
	ops.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_child(ops)
	var up := UIUtil.make_button("升级 · 2000金币", Vector2(190,48))
	up.pressed.connect(func(): _upgrade(id))
	ops.add_child(up)
	var star := UIUtil.make_button("升星 · 30碎片", Vector2(190,48), Color(0.98,0.82,0.45))
	star.pressed.connect(func(): _upgrade_star(id))
	ops.add_child(star)
	var team_btn := UIUtil.make_button("移出队伍" if in_team else "加入队伍", Vector2(170,48), Color(0.55,0.85,0.6))
	team_btn.pressed.connect(func(): _toggle_team(id))
	ops.add_child(team_btn)

func _upgrade(id: String):
	var d = SaveManager.data
	if int(d.get("gold",0)) < 2000:
		return
	d.gold = int(d.gold) - 2000
	d.levels[id] = SaveManager.level_of(id) + 1
	SaveManager.save_game()
	_update_res()
	_select(id)

func _upgrade_star(id: String):
	var d = SaveManager.data
	if int(d.get("shard",0)) < 30:
		return
	d.shard = int(d.shard) - 30
	d.stars[id] = SaveManager.star_of(id) + 1
	SaveManager.save_game()
	_update_res()
	_select(id)

func _toggle_team(id: String):
	var d = SaveManager.data
	var team: Array = d.get("team", [])
	if id in team:
		if team.size() <= 1:
			return
		team.erase(id)
	else:
		if team.size() >= 5:
			return
		team.append(id)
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
	var lbl = get_node_or_null("ResLabel")
	if lbl:
		var d = SaveManager.data
		lbl.text = "星石 %d   金币 %d   碎片 %d   材料 %d" % [int(d.get("gem",0)), int(d.get("gold",0)), int(d.get("shard",0)), int(d.get("material",0))]
