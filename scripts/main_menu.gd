extends Control

func _ready():
	UIUtil.apply_theme(self, 20)
	UIUtil.add_background(self, "observatory", 0.38)
	SoundManager.play_bgm("menu")

	# 标题
	var title := UIUtil.make_title("星 屑 物 语")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 70
	add_child(title)

	var sub := UIUtil.make_label("STARLIT TALE · 单机离线二次元卡牌养成", 20, Color(0.70, 0.80, 0.98))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.position.y = 150
	add_child(sub)

	# 存档信息：游戏化资源栏 + 章节进度
	UIUtil.make_resource_bar(self, Vector2(60, 185), 660)
	var d = SaveManager.data
	var info := UIUtil.make_label("主线 第%d章   ·   胜场 %d" % [
		int(d.get("chapter", 1)), int(d.get("wins", 0))], 17, Color(0.82, 0.88, 1.0))
	info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	info.position.y = 240
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(info)

	# 主视觉立绘（右侧固定坐标，1280x720 视口；半透明避免压住文字）
	var hero := UIUtil.make_portrait("shiya", Vector2(300, 440))
	hero.position = Vector2(890, 150)
	hero.modulate.a = 0.88
	add_child(hero)

	# 按钮列（左侧固定坐标）
	var box := VBoxContainer.new()
	box.position = Vector2(120, 300)
	box.custom_minimum_size = Vector2(300, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)

	var buttons := [
		{"t": "开始冒险 · 主线剧情", "s": "res://scenes/story.tscn"},
		{"t": "编队 / 角色养成", "s": "res://scenes/roster.tscn"},
		{"t": "星石召唤", "s": "res://scenes/gacha.tscn"},
		{"t": "训练场 · 5v5 战斗", "s": "res://scenes/battle.tscn"},
	]
	for item in buttons:
		var b := UIUtil.make_button(item.t, Vector2(300, 58))
		var target = item.s
		b.pressed.connect(func(): _goto(target))
		box.add_child(b)

	# 音效开关（固定坐标）
	var mute_btn := UIUtil.make_button("♪ 音效：开" if not SoundManager.muted else "♪ 音效：关", Vector2(150, 44))
	mute_btn.position = Vector2(1090, 640)
	mute_btn.pressed.connect(func():
		SoundManager.set_mute(not SoundManager.muted)
		mute_btn.text = "♪ 音效：关" if SoundManager.muted else "♪ 音效：开")
	add_child(mute_btn)

	# 重置存档（二次确认，避免误触）
	var reset_btn := UIUtil.make_button("重置存档", Vector2(150, 44), Color(0.95, 0.58, 0.55))
	reset_btn.position = Vector2(1090, 590)
	reset_btn.pressed.connect(func():
		var dlg := ConfirmationDialog.new()
		dlg.title = "重置存档"
		dlg.dialog_text = "确定清空全部进度并重新开始？此操作不可撤销。"
		dlg.confirmed.connect(func():
			SaveManager.reset_game()
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
		add_child(dlg)
		dlg.popup_centered())
	add_child(reset_btn)

	# 底部提示（固定坐标）
	var foot := UIUtil.make_label("提示：主线战斗胜利可获得星石，用于召唤新角色。进度自动保存在本机。", 15, Color(0.62, 0.70, 0.88))
	foot.position = Vector2(90, 680)
	foot.custom_minimum_size = Vector2(960, 24)
	add_child(foot)

func _goto(path: String):
	get_tree().change_scene_to_file(path)
