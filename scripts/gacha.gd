extends Control

var result_label: Label
var card_box: HBoxContainer
var one_btn: Button
var ten_btn: Button

func _ready():
	UIUtil.apply_theme(self, 20)
	UIUtil.add_background(self, "throne", 0.5)
	SoundManager.play_bgm("menu")

	var title := UIUtil.make_title("星 石 召 唤")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 45
	add_child(title)

	var d = SaveManager.data
	var gem_lbl := UIUtil.make_label("星石：%d    5星保底：%d/90    （十连必出4星以上）" % [int(d.get("gem",0)), int(d.get("pity5",0))], 18, Color(0.85,0.9,1.0))
	gem_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gem_lbl.position.y = 125
	gem_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(gem_lbl)
	gem_lbl.name = "GemLabel"

	card_box = HBoxContainer.new()
	card_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card_box.position.y = -40
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_box.custom_minimum_size = Vector2(0, 240)
	add_child(card_box)

	result_label = UIUtil.make_label("", 20, Color(0.98, 0.88, 0.55))
	result_label.set_anchors_preset(Control.PRESET_CENTER)
	result_label.position.y = 150
	result_label.custom_minimum_size = Vector2(1120, 0)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(result_label)

	var row := HBoxContainer.new()
	row.position = Vector2(400, 600)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)

	one_btn = UIUtil.make_button("单抽 · 300星石", Vector2(220, 56))
	one_btn.pressed.connect(func(): do_gacha(1))
	row.add_child(one_btn)
	ten_btn = UIUtil.make_button("十连 · 3000星石", Vector2(220, 56), Color(0.98,0.82,0.45))
	ten_btn.pressed.connect(func(): do_gacha(10))
	row.add_child(ten_btn)
	UIUtil.add_back_button(self)

func do_gacha(times: int):
	var cost = 300 * times
	var d = SaveManager.data
	if int(d.get("gem", 0)) < cost:
		result_label.text = "星石不足，去打主线战斗获取吧"
		SoundManager.play("deny")
		var tw := create_tween()
		tw.tween_property(one_btn, "position:x", one_btn.position.x + 8, 0.06)
		tw.chain().tween_property(one_btn, "position:x", one_btn.position.x, 0.06)
		tw.parallel().tween_property(ten_btn, "position:x", ten_btn.position.x + 8, 0.06)
		tw.chain().tween_property(ten_btn, "position:x", ten_btn.position.x, 0.06)
		return
	d.gem = int(d.gem) - cost
	for c in card_box.get_children():
		c.queue_free()

	var got: Array[Dictionary] = []
	for i in range(times):
		var c = roll_one()
		got.append(c)
		show_card(c, i)
	# 逐张翻牌：从隐藏缩放到位，单抽也走同一演出
	for i in range(card_box.get_child_count()):
		var card := card_box.get_child(i)
		card.scale = Vector2(0.2, 0.2)
		card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(card, "modulate:a", 1.0, 0.18)

	var names := []
	var top_rar := 0
	var highlights := []
	var counts := {3: 0, 4: 0, 5: 0}
	for c in got:
		var rar: int = int(c.rar)
		counts[rar] = int(counts.get(rar, 0)) + 1
		top_rar = maxi(top_rar, rar)
		if rar >= 4:
			highlights.append("%d★%s" % [rar, c.name])
	SoundManager.play("rare" if top_rar >= 5 else "pull")
	# 十连汇总成「5★×1 4★×2 3★×7」，再单列高稀有名字，避免 10 个名字撑爆一行
	var summary := "获得  "
	for r in [5, 4, 3]:
		if int(counts.get(r, 0)) > 0:
			summary += "%d★×%d  " % [r, int(counts[r])]
	if not highlights.is_empty():
		summary += "\n" + "  ".join(highlights)
	result_label.text = summary
	SaveManager.save_game()
	_update_gem()

func roll_one() -> Dictionary:
	var d = SaveManager.data
	var pity5 = int(d.get("pity5", 0)) + 1
	var pity4 = int(d.get("pity4", 0)) + 1
	var rar := 3
	var r = randf() * 100.0
	if pity5 >= 90 or r < GameData.RARITY_WEIGHT[5]:
		rar = 5
		pity5 = 0
		pity4 = 0
	elif pity4 >= 10 or r < GameData.RARITY_WEIGHT[5] + GameData.RARITY_WEIGHT[4]:
		rar = 4
		pity4 = 0
	d.pity5 = pity5
	d.pity4 = pity4
	var pool = GameData.chars_by_rarity(rar)
	if pool.is_empty():
		pool = GameData.chars_by_rarity(3)
	var c = pool[randi() % pool.size()]
	if not SaveManager.has_char(c.id):
		SaveManager.data.owned.append(c.id)
	else:
		# 重复角色转化为碎片，避免抽卡零收益
		var bonus := 8
		if int(c.rar) == 4:
			bonus = 15
		elif int(c.rar) == 5:
			bonus = 30
		SaveManager.data.shard = int(SaveManager.data.get("shard", 0)) + bonus
	return c

func show_card(c: Dictionary, idx: int):
	var panel := UIUtil.make_panel(Color(0.07,0.09,0.18,0.94))
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	# 立绘缩略
	var pic := UIUtil.make_portrait(c.id, Vector2(100, 128))
	vb.add_child(pic)
	var star := UIUtil.make_label("★".repeat(int(c.rar)), 17, Color(0.98, 0.85, 0.40))
	star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(star)
	var nm := UIUtil.make_label(c.name, 18 if c.name.length() <= 5 else 15, GameData.elem_color.get(c.ele, Color.WHITE))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(104, 0)
	vb.add_child(nm)
	var el := UIUtil.make_label("%s · %s" % [c.ele, "前卫" if c.pos == "front" else "后卫"], 14, Color(0.8,0.86,1.0))
	el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(el)
	panel.custom_minimum_size = Vector2(118, 232)
	card_box.add_child(panel)

func _update_gem():
	var lbl = get_node_or_null("GemLabel")
	if lbl:
		lbl.text = "星石：%d    5星保底：%d/90    （十连必出4星以上）" % [int(SaveManager.data.get("gem",0)), int(SaveManager.data.get("pity5",0))]
