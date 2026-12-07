extends Control

# ===== 5v5 自动战斗 =====
# 我方前3后2，敌方前3后2；全员自动行动：普攻攒TP(+30)，满100自动放UB
# UB 效果由 GameData 的 ubt/ubv 驱动：灼烧/眩晕/加防/加速/吸血/治疗/残血斩/多段/全体
# 3 波，每波末位为 Boss；可暂停、切换 1x/2x/4x 速度、撤退

class Unit:
	var id: String = ""
	var name: String = ""
	var ele: String = ""
	var pos: String = ""
	var hp: int = 0
	var max_hp: int = 0
	var atk: int = 0
	var defense: int = 0
	var tp: int = 0
	var ub: String = ""
	var ubt: String = ""
	var ubv: float = 1.0
	var spd: int = 100
	var is_enemy: bool = false
	var is_boss: bool = false
	var portrait_id: String = ""  # 专属立绘 id（Boss 用 boss01~boss10），空则回退到角色 id
	var burn_turns: int = 0
	var burn_dmg: int = 0
	var stun_turns: int = 0
	var def_buff: int = 0
	var spd_buff: int = 0
	var node: Control = null
	var hp_bar: ProgressBar = null
	var tp_bar: ProgressBar = null
	var label: Label = null
	var tag: Label = null
	var alive: bool = true

	func _init(_id: String, _name: String, _ele: String, _pos: String, _hp: int, _atk: int, _df: int, _spd: int, _ub: String, _ubt: String, _ubv: float, _enemy: bool, _boss: bool, _portrait_id: String = ""):
		id = _id
		name = _name
		ele = _ele
		pos = _pos
		max_hp = _hp
		hp = _hp
		atk = _atk
		defense = _df
		spd = _spd
		ub = _ub
		ubt = _ubt
		ubv = _ubv
		is_enemy = _enemy
		is_boss = _boss
		portrait_id = _portrait_id

	func eff_def() -> int:
		var d: float = float(defense)
		if def_buff > 0:
			d *= 1.6
		return int(d)

	func speed_value() -> int:
		var s: int = spd
		if spd_buff > 0:
			s = int(float(s) * 1.4)
		return s

var allies: Array[Unit] = []
var enemies: Array[Unit] = []
var wave: int = 1
var turn: int = 0
var busy: bool = false
var battle_over: bool = false
var paused: bool = false
var speed_idx: int = 0
var speeds: Array[float] = [1.0, 0.5, 0.25]
var speed_names: Array[String] = ["×1", "×2", "×4"]
var log_label: Label
var wave_label: Label
var control_box: HBoxContainer
var pause_btn: Button
var speed_btn: Button
var battle_bg: TextureRect
var battle_chapter: int = 1
var battle_info: Dictionary = {}
var battle_diff: float = 1.0
var first_clear: bool = true
var last_rewards: Dictionary = {}
var story_bonus: Dictionary = {}
var bonus_label: Label
# 深境之塔：局内祝福加成（从 TowerData 读取，仅本场生效）
var tower_buff: Dictionary = {}
var tower_mode: bool = false
var tower_won: bool = false
var tower_floor: int = 1
var tower_kind: String = "battle"
var bless_btn: Button
var bless_panel: Control
var training_mode: bool = false

func _ready():
	UIUtil.apply_theme(self, 18)
	SoundManager.play_bgm("battle")
	# 套用设置里的默认倍速（0=×1 1=×2 2=×4）
	speed_idx = clampi(int(SaveManager.data.get("battle_speed", 0)), 0, speeds.size() - 1)
	battle_chapter = int(SaveManager.data.get("pending_battle", 0))
	# 消费式读取：剧情战斗的章节号读完即清，否则会长期残留，
	# 导致训练场/重进战斗永远锁在那一章并重复发首通奖励
	if battle_chapter >= 1:
		SaveManager.data["pending_battle"] = 0
	if battle_chapter < 1:
		battle_chapter = int(SaveManager.data.get("chapter", 1))
	if battle_chapter < 1:
		battle_chapter = 1
	training_mode = bool(SaveManager.data.get("battle_training", false))
	SaveManager.data["battle_training"] = false
	battle_info = StoryData.battle_data(battle_chapter)
	battle_diff = float(battle_info.get("diff", 1.0))
	var cleared: Dictionary = SaveManager.data.get("cleared", {})
	first_clear = (not training_mode) and (not bool(cleared.get(str(battle_chapter), false)))
	story_bonus = SaveManager.data.get("battle_bonus", {})
	# 塔内战斗优先判定：阵容章节与难度都走塔的规则，不借用主线 pending_battle 字段
	tower_mode = TowerData.is_active() and bool(TowerData.run.get("battle_pending", false))
	if tower_mode:
		tower_buff = TowerData.accumulated()
		tower_floor = int(TowerData.run.get("battle_wave", 1))
		tower_kind = str(TowerData.run.get("battle_kind", "battle"))
		battle_chapter = int(TowerData.run.get("battle_chapter", 0))
		if battle_chapter < 1:
			battle_chapter = TowerData.enemy_chapter(tower_floor, tower_kind)
		battle_info = StoryData.battle_data(battle_chapter)
		battle_diff = 1.0  # 塔内自适应：进波时按双方真实战力换算，见 _tower_enemy_scale
		story_bonus = {}
		first_clear = false  # 塔内战斗不走主线首通奖励
	# 自建背景节点（按波次换纹理：竞技场 → 水晶洞窟 → 王座）
	battle_bg = TextureRect.new()
	battle_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	battle_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	battle_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	battle_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(battle_bg)
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.03, 0.04, 0.10, 0.5)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var head := "第%d章 · %s" % [battle_chapter, str(battle_info.get("name", "5v5 自动战斗"))]
	if tower_mode:
		var kn := {"battle": "战斗", "elite": "精英", "boss": "塔主"}
		var asc_v: int = int(TowerData.run.get("asc", 0))
		var asc_txt: String = (" · " + TowerData.asc_name(asc_v)) if asc_v > 0 else ""
		head = "深境之塔 · 第 %d 层 · %s%s" % [tower_floor, str(kn.get(tower_kind, "战斗")), asc_txt]
	var title := UIUtil.make_label(head, 28, Color(0.98, 0.9, 0.55))
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 16
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	wave_label = UIUtil.make_label("第 1 / 3 波", 20, Color(0.85, 0.9, 1.0))
	wave_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wave_label.position.y = 52
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(wave_label)

	var blabel: String = str(story_bonus.get("label", "无"))
	if blabel != "无" and blabel != "":
		bonus_label = UIUtil.make_label("剧情加成 · %s" % blabel, 15, Color(0.98, 0.82, 0.55))
		bonus_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
		bonus_label.position.y = 76
		bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(bonus_label)

	log_label = UIUtil.make_label("战斗开始，全员自动行动…", 16, Color(0.9, 0.92, 1.0))
	log_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	log_label.position.y = 104
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(log_label)

	control_box = HBoxContainer.new()
	control_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control_box.position = Vector2(430, 640)
	control_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(control_box)
	pause_btn = UIUtil.make_button("⏸ 暂停", Vector2(150, 48), Color(0.55, 0.75, 0.98))
	pause_btn.pressed.connect(func(): _toggle_pause())
	control_box.add_child(pause_btn)
	speed_btn = UIUtil.make_button("速度 " + speed_names[speed_idx], Vector2(150, 48), Color(0.98, 0.82, 0.45))
	speed_btn.pressed.connect(func(): _cycle_speed())
	control_box.add_child(speed_btn)

	var retreat := UIUtil.add_back_button(self, "◂ 撤退")
	retreat.pressed.connect(func():
		battle_over = true
		if tower_mode and TowerData.is_active():
			TowerData.finish_run(false))
	# 塔内：战斗中随时查看本局构筑
	if tower_mode:
		bless_btn = UIUtil.make_button("◈ 祝福", Vector2(150, 48), Color(0.72, 0.62, 0.98))
		bless_btn.position = Vector2(1090, 640)
		bless_btn.pressed.connect(func(): _toggle_bless_panel())
		add_child(bless_btn)
	_start_wave(1)

# 塔内构筑一览（不暂停战斗，纯查看）
func _toggle_bless_panel():
	if bless_panel != null and is_instance_valid(bless_panel):
		bless_panel.queue_free()
		bless_panel = null
		return
	if not tower_mode or not TowerData.is_active():
		return
	SoundManager.play("click")
	bless_panel = Control.new()
	bless_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	bless_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bless_panel)
	var p := UIUtil.make_panel(Color(0.05, 0.07, 0.16, 0.97))
	p.position = Vector2(690, 120)
	p.custom_minimum_size = Vector2(510, 480)
	p.z_index = 60
	bless_panel.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	p.add_child(vb)

	var pid: String = str(TowerData.run.get("path", ""))
	var pinfo: Dictionary = TowerData.get_path_info(pid)
	var acc: Dictionary = TowerData.accumulated()
	var echo_n: int = int(acc.get("path_count", 0))
	var head := "命途 · %s" % str(pinfo.get("name", "?"))
	if echo_n >= 6:
		head += "　回响强化"
	elif echo_n >= 3:
		head += "　回响激活"
	var hl := UIUtil.make_label(head, 19, pinfo.get("color", Color(0.98, 0.88, 0.55)))
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hl)
	var sum := "攻击 +%d%%　生命 +%d%%　防御 +%d%%\n速度 +%d%%　UB 威力 +%d%%" % [
		int(float(acc.get("atk", 0.0)) * 100), int(float(acc.get("hp", 0.0)) * 100),
		int(float(acc.get("def", 0.0)) * 100), int(float(acc.get("spd", 0.0)) * 100),
		int(float(acc.get("ubv", 0.0)) * 100)]
	var sl := UIUtil.make_label(sum, 14, Color(0.84, 0.91, 1.0))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sl)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(470, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for bid in TowerData.run.get("blessings", []):
		var b: Dictionary = TowerData.get_blessing(str(bid))
		if b.is_empty():
			continue
		var bp: Dictionary = TowerData.get_path_info(str(b.get("path", "")))
		var l := UIUtil.make_label("%s★ %s　%s" % [str(b.get("rar", 1)), str(b.get("name", "?")), str(b.get("desc", ""))],
			14, bp.get("color", Color(0.9, 0.94, 1.0)))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(450, 0)
		list.add_child(l)
	for cid in TowerData.run.get("curios", []):
		var c: Dictionary = TowerData.get_curio(str(cid))
		if c.is_empty():
			continue
		var cl := UIUtil.make_label("◆ %s　%s" % [str(c.get("name", "?")), str(c.get("desc", ""))],
			14, Color(0.98, 0.86, 0.55))
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.custom_minimum_size = Vector2(450, 0)
		list.add_child(cl)
	var close := UIUtil.make_button("关 闭", Vector2(200, 40))
	close.add_theme_font_size_override("font_size", 16)
	close.pressed.connect(func(): _toggle_bless_panel())
	var cb := HBoxContainer.new()
	cb.alignment = BoxContainer.ALIGNMENT_CENTER
	cb.add_child(close)
	vb.add_child(cb)


func _toggle_pause():
	paused = not paused
	pause_btn.text = "▶ 继续" if paused else "⏸ 暂停"
	_battle_log("战斗已暂停" if paused else "战斗继续")

func _cycle_speed():
	speed_idx = (speed_idx + 1) % speeds.size()
	speed_btn.text = "速度 " + speed_names[speed_idx]

# 按倍速等待；暂停时挂起
# 战斗结束/场景释放后立刻返回，避免残留协程在已释放节点上写属性
func _beat(base: float):
	var t: float = base * speeds[speed_idx]
	var left: float = t
	while left > 0.0:
		if battle_over or not is_instance_valid(self):
			return
		if paused:
			await get_tree().create_timer(0.1).timeout
			if battle_over or not is_instance_valid(self):
				return
			continue
		var step: float = min(0.1, left)
		await get_tree().create_timer(step).timeout
		if battle_over or not is_instance_valid(self):
			return
		left -= step

# 10 章专属 Boss：立绘 id 对应 assets/portraits/boss01~boss10.jpg
# 名字沿用章节 Boss 身份，战斗数值仍取原阵容第 5 位角色（不改平衡）
const BOSS_NAMES := {
	1: "暗影刺客", 2: "星图守卫", 3: "扭曲之影", 4: "记忆低语", 5: "石之守卫",
	6: "光之试炼", 7: "疾风试炼", 8: "潮汐回响", 9: "赤焰审判", 10: "星核之主",
}

func _boss_id() -> String:
	return "boss%02d" % clampi(battle_chapter, 1, 10)

func _make_unit(c: Dictionary, enemy: bool, boss: bool) -> Unit:
	var sc: Dictionary = {"hp": c.hp, "atk": c.atk, "def": c.def, "spd": c.spd, "scale": 1.0}
	if not enemy:
		var eff: Dictionary = GameData.effective_stats(str(c.id))
		if not eff.is_empty():
			sc = eff
	# 我方：effective_stats 已把等级/星级/装备/好感折算进 hp/atk/def，
	# 这里不能再乘一次 scale（否则成长收益按平方膨胀，练级一路碾压）
	var scale: float = 1.0
	var wave_scale: float = 1.0 + float(wave - 1) * 0.15
	if enemy:
		scale = wave_scale * battle_diff * (0.92 + randf() * 0.16)
		if boss:
			scale *= 1.6
	var hp: int = int(float(sc.hp) * scale)
	var atk: int = int(float(sc.atk) * scale)
	var df: int = int(float(sc.def) * scale)
	if boss:
		atk = int(float(atk) * 1.15)
	var spd: int = int(sc.spd)
	if not enemy and bool(story_bonus.get("first", false)):
		spd = int(float(spd) * 1.25)
	var ubt: String = str(c.get("ubt", "single"))
	var ubv: float = float(c.get("ubv", 2.0))
	# 塔内祝福：按角色当前生命比例折算 hp，其余属性按比例加成
	if tower_mode and not enemy:
		var ratio: float = TowerData.hp_ratio(str(c.id))
		hp = maxi(1, int(float(hp) * (1.0 + float(tower_buff.get("hp", 0.0))) * maxf(ratio, 0.05)))
		atk = int(float(atk) * (1.0 + float(tower_buff.get("atk", 0.0))))
		df = int(float(df) * (1.0 + float(tower_buff.get("def", 0.0))))
		spd = int(float(spd) * (1.0 + float(tower_buff.get("spd", 0.0))))
		ubv += float(tower_buff.get("ubv", 0.0))
		# 控制类祝福只附加到攻击型 UB，不覆盖治疗/加防等辅助效果
		if ubt in ["single", "aoe", "multi", "execute"]:
			if int(tower_buff.get("burn", 0)) > 0:
				ubt = "burn"
			elif int(tower_buff.get("stun", 0)) > 0:
				ubt = "stun"
	# Boss：专属立绘 + 专属称号（数值与技能沿用原阵容末位，不动平衡）
	var unit_name: String = str(c.name)
	var portrait_id: String = ""
	if enemy and boss:
		portrait_id = _boss_id()
		unit_name = str(BOSS_NAMES.get(battle_chapter, c.name))
	return Unit.new(str(c.id), unit_name, str(c.ele), str(c.pos), hp, atk, df, spd, str(c.ub), ubt, ubv, enemy, boss, portrait_id)

func _start_wave(w: int):
	wave = w
	# 每波切换场景背景，营造推进感
	var scene_keys := ["arena", "crystal", "throne"]
	var key: String = scene_keys[clampi(w - 1, 0, scene_keys.size() - 1)]
	var bp := "res://assets/backgrounds/bg_%s.png" % key
	if battle_bg and ResourceLoader.exists(bp):
		battle_bg.texture = load(bp) as Texture2D
		if w > 1:
			var flash := ColorRect.new()
			flash.set_anchors_preset(Control.PRESET_FULL_RECT)
			flash.color = Color(0.6, 0.7, 1.0, 0.35)
			flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			flash.z_index = 5
			add_child(flash)
			var ftw := create_tween()
			ftw.tween_property(flash, "modulate:a", 0.0, 0.5)
			ftw.tween_callback(flash.queue_free)
	battle_over = false
	for u in allies:
		if u.node:
			u.node.queue_free()
	for u in enemies:
		if u.node:
			u.node.queue_free()
	allies.clear()
	enemies.clear()
	for ch in control_box.get_children():
		if ch != pause_btn and ch != speed_btn:
			ch.queue_free()

	# 我方：塔内用塔里选的 5 人，主线用上阵队伍；前卫排在前
	var team: Array = TowerData.run.get("team", []) if tower_mode else SaveManager.data.get("team", [])
	var lineup: Array = []
	for id in team:
		var c = GameData.get_char(str(id))
		if not c.is_empty() and str(c.pos) == "front":
			lineup.append(c)
	for id in team:
		var c2 = GameData.get_char(str(id))
		if not c2.is_empty() and str(c2.pos) == "back":
			lineup.append(c2)
	for c3 in GameData.CHARACTERS:
		if lineup.size() >= 5:
			break
		if not str(c3.id) in team:
			lineup.append(c3)
	for i in range(min(5, lineup.size())):
		var u = _make_unit(lineup[i], false, false)
		allies.append(u)
		_build_unit_card(u, i, true)

	# 敌方：关卡固定阵容（前3后2），末位 Boss；缺位用同位置角色补齐
	var ids: Array = battle_info.get("enemies", [])
	var eline: Array = []
	for id in ids:
		var ec = GameData.get_char(str(id))
		if not ec.is_empty():
			eline.append(ec)
	var need_front: int = 3
	var need_back: int = 2
	var have_front: int = 0
	var have_back: int = 0
	for c in eline:
		if str(c.pos) == "front":
			have_front += 1
		else:
			have_back += 1
	# 补齐时排除已在阵容里的角色，避免同名敌人出现两次
	var used_ids: Dictionary = {}
	for c in eline:
		used_ids[str(c.id)] = true
	var fill_pool: Array = GameData.CHARACTERS.duplicate()
	fill_pool.shuffle()
	for c in fill_pool:
		if have_front >= need_front and have_back >= need_back:
			break
		if used_ids.has(str(c.id)):
			continue
		if str(c.pos) == "front" and have_front < need_front:
			eline.append(c)
			used_ids[str(c.id)] = true
			have_front += 1
		elif str(c.pos) == "back" and have_back < need_back:
			eline.append(c)
			used_ids[str(c.id)] = true
			have_back += 1
	# 塔内：按双方真实战力把敌方缩放到当层目标比
	if tower_mode:
		battle_diff = _tower_enemy_scale(eline)
	for i in range(5):
		var boss: bool = (i == 4)
		var eu = _make_unit(eline[i], true, boss)
		enemies.append(eu)
		_build_unit_card(eu, i, false)

	if tower_mode:
		wave_label.text = "塔内战斗 · 单场决胜"
	else:
		wave_label.text = "第 %d / 3 波" % wave
	turn = 0
	busy = false
	# 跨波保留玩家的暂停/倍速选择，仅在首波回落到设置里的默认倍速
	if w == 1:
		paused = false
		speed_idx = clampi(int(SaveManager.data.get("battle_speed", 0)), 0, speeds.size() - 1)
	pause_btn.text = "▶ 继续" if paused else "⏸ 暂停"
	speed_btn.text = "速度 " + speed_names[speed_idx]
	_battle_log("第%d波开始！全员自动战斗" % wave)
	# Boss 入场演出：每波末位专属 Boss 亮相加持
	if not tower_mode:
		_boss_entrance()
	_run_battle()

func _build_unit_card(u: Unit, idx: int, ally: bool):
	var panel := UIUtil.make_panel()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	panel.add_child(hb)
	# Boss 用专属立绘（boss01~boss10），其余沿用角色 id
	var portrait_key: String = u.portrait_id if (u.portrait_id != "" and ResourceLoader.exists("res://assets/portraits/%s.jpg" % u.portrait_id)) else u.id
	var pic := UIUtil.make_portrait(portrait_key, Vector2(56, 84))
	# 专属立绘本身已足够辨识，Boss 只保留轻微暖金提亮；普通敌仍用暗紫剪影感
	if u.is_enemy:
		pic.modulate = Color(1.0, 0.92, 0.78) if (u.is_boss and u.portrait_id != "") else (Color(1.0, 0.62, 0.66) if u.is_boss else Color(0.62, 0.58, 0.78, 0.88))
	hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var nm_text := u.name
	if u.is_boss:
		nm_text = "◆ " + nm_text + " ★"
	elif u.is_enemy:
		nm_text = "· " + nm_text
	var nm := UIUtil.make_label(nm_text, 14, Color(1.0, 0.78, 0.42) if u.is_boss else (Color(1.0, 0.66, 0.66) if u.is_enemy else GameData.elem_color.get(u.ele, Color.WHITE)))
	vb.add_child(nm)
	u.tag = UIUtil.make_label("%s·%s" % [u.ele, "前" if u.pos == "front" else "后"], 11, Color(0.75, 0.82, 0.98))
	vb.add_child(u.tag)
	var hp := ProgressBar.new()
	hp.max_value = u.max_hp
	hp.value = u.hp
	hp.custom_minimum_size = Vector2(84, 14)
	hp.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.88, 0.32, 0.30) if u.is_enemy else Color(0.30, 0.80, 0.42)
	if u.is_boss:
		fg.bg_color = Color(1.0, 0.55, 0.18)
	fg.set_corner_radius_all(4)
	fg.border_width_left = 1
	fg.border_width_right = 1
	fg.border_color = Color(1.0, 0.95, 0.85, 0.35)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.13, 0.18, 0.95)
	bg.set_corner_radius_all(4)
	hp.add_theme_stylebox_override("fill", fg)
	hp.add_theme_stylebox_override("background", bg)
	vb.add_child(hp)
	var tp := ProgressBar.new()
	tp.max_value = 100
	tp.value = 0
	tp.custom_minimum_size = Vector2(84, 8)
	tp.show_percentage = false
	var tfg := StyleBoxFlat.new()
	tfg.bg_color = Color(0.45, 0.70, 1.0)
	tfg.set_corner_radius_all(3)
	var tbg := StyleBoxFlat.new()
	tbg.bg_color = Color(0.12, 0.13, 0.18, 0.95)
	tbg.set_corner_radius_all(3)
	tp.add_theme_stylebox_override("fill", tfg)
	tp.add_theme_stylebox_override("background", tbg)
	vb.add_child(tp)
	# 阵营色条：贴卡片底部，不改文字布局
	var stripe := ColorRect.new()
	stripe.color = Color(0.95, 0.42, 0.36) if u.is_enemy else Color(0.40, 0.78, 0.92)
	if u.is_boss:
		stripe.color = Color(1.0, 0.82, 0.30)
	stripe.position = Vector2(6, 90)
	stripe.size = Vector2(156, 3)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stripe)
	panel.custom_minimum_size = Vector2(168, 96)
	var x: float = 0.0
	if ally:
		x = 36.0 if u.pos == "front" else 224.0
	else:
		x = 1050.0 if u.pos == "front" else 862.0
	panel.position = Vector2(x, 168 + idx * 104)
	add_child(panel)
	u.node = panel
	u.hp_bar = hp
	u.tp_bar = tp
	u.label = nm

func _alive(list: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in list:
		if u.alive and u.hp > 0:
			out.append(u)
	return out

func _pick_target(targets: Array[Unit]) -> Unit:
	var alive: Array[Unit] = _alive(targets)
	if alive.is_empty():
		return null
	for u in alive:
		if u.pos == "front":
			return u
	return alive[0]

func _weakest(targets: Array[Unit]) -> Unit:
	var alive: Array[Unit] = _alive(targets)
	if alive.is_empty():
		return null
	var best: Unit = alive[0]
	for u in alive:
		if u.hp < best.hp:
			best = u
	return best

func _sorted_actors(list: Array[Unit]) -> Array[Unit]:
	var arr: Array[Unit] = _alive(list)
	arr.sort_custom(func(a: Unit, b: Unit): return a.speed_value() > b.speed_value())
	return arr

# ---- 自动战斗主循环 ----
func _run_battle():
	busy = true
	while not battle_over and is_instance_valid(self):
		await _side_turn(allies, enemies, false)
		if battle_over or not is_instance_valid(self):
			return
		if _battle_finished():
			_finish_battle()
			return
		await _beat(0.25)
		if battle_over or not is_instance_valid(self):
			return
		await _side_turn(enemies, allies, true)
		if battle_over or not is_instance_valid(self):
			return
		if _battle_finished():
			_finish_battle()
			return
		_tick_status(allies)
		_tick_status(enemies)
		turn += 1
		_refresh_tags()
		if _battle_finished():
			_finish_battle()
			return
		_battle_log("第%d回合 · 自动战斗中" % (turn + 1))
		await _beat(0.2)

func _side_turn(actors: Array[Unit], foes: Array[Unit], is_enemy: bool):
	for u in _sorted_actors(actors):
		if battle_over:
			return
		if not u.alive or u.hp <= 0:
			continue
		if u.stun_turns > 0:
			u.stun_turns -= 1
			_battle_log("%s 眩晕，无法行动" % u.name)
			_float_text(u, "眩晕", Color(0.7, 0.6, 0.9))
			await _beat(0.35)
			continue
		if u.tp >= 100:
			u.tp = 0
			u.tp_bar.value = 0
			await _cast_ub(u, foes, actors, is_enemy)
		else:
			u.tp = min(100, u.tp + 30)
			u.tp_bar.value = u.tp
			var t: Unit = _pick_target(foes)
			if t:
				_do_attack(u, t, 1.0, false)
		await _beat(0.42)

func _cast_ub(u: Unit, foes: Array[Unit], friends: Array[Unit], is_enemy: bool):
	_battle_log("%s 释放必杀【%s】！" % [u.name, u.ub])
	_float_text(u, u.ub, Color(1.0, 0.85, 0.45))
	_ub_banner(u, is_enemy)
	SoundManager.play("ub", 0.8 if is_enemy else 1.0)
	_flash(Color(1.0, 0.92, 0.62, 0.34) if not is_enemy else Color(0.9, 0.4, 0.5, 0.3))
	await _beat(0.3)
	var kind: String = u.ubt
	var power: float = u.ubv
	var ally_list: Array[Unit] = friends
	var foe_list: Array[Unit] = foes
	# 敌方 UB 强度略降，避免三波后被秒
	if is_enemy:
		power *= 0.8
	match kind:
		"aoe":
			for e in _alive(foe_list):
				_do_attack(u, e, power, true)
		"single":
			var t: Unit = _pick_target(foe_list)
			if t:
				_do_attack(u, t, power, true)
		"burn":
			var t2: Unit = _pick_target(foe_list)
			if t2:
				_do_attack(u, t2, power, true)
				if t2.alive:
					t2.burn_turns = 3
					t2.burn_dmg = int(u.atk * 0.25)
					_battle_log("%s 被灼烧！" % t2.name)
					_float_text(t2, "灼烧", Color(1.0, 0.5, 0.2))
		"stun":
			var t3: Unit = _pick_target(foe_list)
			if t3:
				_do_attack(u, t3, power, true)
				if t3.alive:
					t3.stun_turns = 1
					_battle_log("%s 被眩晕！" % t3.name)
					_float_text(t3, "眩晕", Color(0.7, 0.6, 0.9))
		"defup":
			for a in _alive(ally_list):
				a.def_buff = 3
				_float_text(a, "防御↑", Color(0.5, 0.8, 1.0))
			_battle_log("%s 全队防御大幅提升！" % u.name)
		"speedup":
			for a in _alive(ally_list):
				a.spd_buff = 3
				_float_text(a, "加速", Color(0.5, 1.0, 0.8))
			for e in _alive(foe_list):
				_do_attack(u, e, power, true)
		"drain":
			var t4: Unit = _pick_target(foe_list)
			if t4:
				var before: int = t4.hp
				_do_attack(u, t4, power, true)
				var drained: int = int(float(before - t4.hp) * 0.5)
				u.hp = min(u.max_hp, u.hp + drained)
				_refresh_bar(u)
				_float_text(u, "+%d" % drained, Color(0.4, 0.95, 0.5))
				_battle_log("%s 吸取了 %d 生命" % [u.name, drained])
		"heal":
			SoundManager.play("heal")
			for e in _alive(foe_list):
				_do_attack(u, e, power * 0.7, true)
			var heal: int = int(float(u.atk) * power)
			# 治疗范围按角色描述决定：写"前卫"就只治前卫，否则治全队
			var cdata: Dictionary = GameData.get_char(str(u.id))
			var front_only: bool = str(cdata.get("ubd", "")).find("前卫") >= 0
			var targets: Array[Unit] = []
			if is_enemy:
				targets = _alive(ally_list)
			else:
				for a in _alive(ally_list):
					if front_only and a.pos != "front":
						continue
					targets.append(a)
			for a in targets:
				a.hp = min(a.max_hp, a.hp + heal)
				_refresh_bar(a)
				_float_text(a, "+%d" % heal, Color(0.4, 0.95, 0.5))
		"execute":
			var t5: Unit = _weakest(foe_list)
			if t5:
				var mult: float = power
				if float(t5.hp) < float(t5.max_hp) * 0.3:
					mult *= 1.8
					_battle_log("残血斩！触发致命一击")
				_do_attack(u, t5, mult, true)
		"multi":
			var t6: Unit = _pick_target(foe_list)
			if t6:
				for hit in range(3):
					if battle_over or not is_instance_valid(self):
						return
					_do_attack(u, t6, power, true)
					await _beat(0.15)
					if battle_over or not is_instance_valid(self) or not t6.alive:
						break
		_:
			var t7: Unit = _pick_target(foe_list)
			if t7:
				_do_attack(u, t7, power, true)

func _tick_status(list: Array[Unit]):
	for u in _alive(list):
		if u.burn_turns > 0:
			u.burn_turns -= 1
			u.hp = max(0, u.hp - u.burn_dmg)
			_refresh_bar(u)
			_float_text(u, "-%d 灼烧" % u.burn_dmg, Color(1.0, 0.5, 0.2))
			if u.hp <= 0:
				_kill(u)
		if u.def_buff > 0:
			u.def_buff -= 1
		if u.spd_buff > 0:
			u.spd_buff -= 1

func _do_attack(att: Unit, def: Unit, mult: float, is_ub: bool):
	if not def.alive or def.hp <= 0:
		return
	var base: float = float(att.atk) * mult
	var em: float = GameData.element_multiplier(att.ele, def.ele)
	var dmg: int = max(1, int(base * em - float(def.eff_def()) * 0.4))
	var crit := randf() < 0.12
	if crit:
		dmg = int(float(dmg) * 1.6)
		SoundManager.play("crit")
	elif not is_ub:
		SoundManager.play("attack", 0.55)
	def.hp = max(0, def.hp - dmg)
	_refresh_bar(def)
	# 塔内虚无祝福：普攻按概率附加灼烧/眩晕（描述写的是"普攻附加"，此前只挂在 UB 上）
	if tower_mode and not is_ub and not att.is_enemy and def.alive:
		if int(tower_buff.get("burn", 0)) > 0 and randf() < 0.30:
			def.burn_turns = maxi(def.burn_turns, 2)
			def.burn_dmg = maxi(def.burn_dmg, int(float(att.atk) * 0.12))
		if int(tower_buff.get("stun", 0)) > 0 and randf() < 0.15:
			def.stun_turns = maxi(def.stun_turns, 1)
	var col: Color = Color(1, 0.9, 0.5) if is_ub else Color(1, 0.5, 0.45)
	var mark: String = ""
	if em > 1.0:
		mark = " 克制!"
		col = Color(1.0, 0.95, 0.45)
	elif em < 1.0:
		mark = " 抗性"
		col = Color(0.65, 0.72, 0.82)
	if crit:
		col = Color(1.0, 0.72, 0.30)
		mark += " 暴击!"
	_float_text(def, "-%d%s" % [dmg, mark], col, 27 if crit else 20)
	_battle_log("%s → %s 造成 %d 伤害%s" % [att.name, def.name, dmg, mark])
	# 受击闪红：用 self_modulate（只染卡片自身，不压过敌我色调，也不与死亡变灰冲突）
	if def.node:
		def.node.self_modulate = Color(1.75, 0.72, 0.72)
		var ftw := create_tween()
		ftw.tween_property(def.node, "self_modulate", Color.WHITE, 0.24)
	if att.node and def.node:
		var orig: Vector2 = att.node.position
		var dir: Vector2 = (def.node.position - att.node.position).normalized() * 24
		var tw := create_tween()
		tw.tween_property(att.node, "position", orig + dir, 0.10)
		tw.tween_property(att.node, "position", orig, 0.16)
	if def.hp <= 0:
		_kill(def)

func _kill(u: Unit):
	u.alive = false
	_battle_log("%s 倒下！" % u.name)
	if u.node:
		# 淡出并轻微收缩，比瞬间变灰更有"倒下"的观感
		u.node.pivot_offset = u.node.size * 0.5
		var tw := create_tween()
		tw.tween_property(u.node, "modulate", Color(0.42, 0.42, 0.48, 0.28), 0.45)
		tw.parallel().tween_property(u.node, "scale", Vector2(0.86, 0.86), 0.45)

func _refresh_tags():
	for u in allies:
		_update_tag(u)
	for u in enemies:
		_update_tag(u)

func _update_tag(u: Unit):
	if not u.tag:
		return
	var s: String = "%s·%s" % [u.ele, "前" if u.pos == "front" else "后"]
	if u.burn_turns > 0:
		s += " [灼]"
	if u.stun_turns > 0:
		s += " [晕]"
	if u.def_buff > 0:
		s += " [防]"
	if u.spd_buff > 0:
		s += " [速]"
	u.tag.text = s

func _flash(c: Color):
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.color = c
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.z_index = 40
	add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "modulate:a", 0.0, 0.35)
	tw.tween_callback(rect.queue_free)

# Boss 入场演出：顶部金字横幅 + Boss 卡片短暂放大发光，不阻塞战斗逻辑
func _boss_entrance():
	var boss_unit: Unit = null
	for e in enemies:
		if e.is_boss and e.alive:
			boss_unit = e
			break
	if not boss_unit:
		return
	var band := ColorRect.new()
	band.position = Vector2(0, 78)
	band.size = Vector2(1280, 38)
	band.color = Color(0.12, 0.06, 0.02, 0.86)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	var gl := UIUtil.make_label("★  BOSS 来袭  ·  %s  ★" % boss_unit.name, 26, Color(1.0, 0.84, 0.38))
	gl.position = Vector2(0, 82)
	gl.size = Vector2(1280, 32)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gl)
	band.modulate.a = 0.0
	gl.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(band, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(gl, "modulate:a", 1.0, 0.18)
	if boss_unit.node and is_instance_valid(boss_unit.node):
		var original_scale: Vector2 = boss_unit.node.scale
		tw.parallel().tween_property(boss_unit.node, "scale", original_scale * 1.16, 0.18)
		tw.tween_property(boss_unit.node, "scale", original_scale, 0.24)
	tw.tween_interval(0.45)
	tw.tween_property(band, "modulate:a", 0.0, 0.30)
	tw.parallel().tween_property(gl, "modulate:a", 0.0, 0.30)
	tw.tween_callback(func():
		if is_instance_valid(band):
			band.queue_free()
		if is_instance_valid(gl):
			gl.queue_free())

# 必杀横幅：占用标题与卡片之间的空隙（y≈120），不遮挡血条与操作栏
func _ub_banner(u: Unit, is_enemy: bool):
	var col: Color = Color(1.0, 0.62, 0.62) if is_enemy else Color(1.0, 0.89, 0.50)
	var band := ColorRect.new()
	band.position = Vector2(0, 120)
	band.size = Vector2(1280, 40)
	band.color = Color(0.02, 0.03, 0.09, 0.82)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	var l := UIUtil.make_label("【%s】   %s" % [u.ub, u.name], 24, col)
	l.position = Vector2(0, 124)
	l.size = Vector2(1280, 32)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	band.modulate.a = 0.0
	l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(band, "modulate:a", 1.0, 0.10)
	tw.parallel().tween_property(l, "modulate:a", 1.0, 0.10)
	tw.tween_interval(0.30)
	tw.tween_property(band, "modulate:a", 0.0, 0.30)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.30)
	tw.tween_callback(func():
		if is_instance_valid(band):
			band.queue_free()
		if is_instance_valid(l):
			l.queue_free())

func _float_text(u: Unit, text: String, color: Color, size := 20):
	if not u.node:
		return
	var l := UIUtil.make_label(text, size, color)
	l.position = u.node.position + Vector2(30, 40)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 45, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)

func _refresh_bar(u: Unit):
	if u.hp_bar:
		u.hp_bar.value = u.hp
		if float(u.hp) < float(u.max_hp) * 0.3:
			var fg := u.hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
			if fg != null and fg.bg_color != Color(0.9, 0.3, 0.3):
				fg.bg_color = Color(0.9, 0.3, 0.3)

func _battle_finished() -> bool:
	return _alive(enemies).is_empty() or _alive(allies).is_empty()

# 单一战力指标：攻击为主，防/血/速折算。Boss 与 _make_unit 的加成保持一致
func _unit_power(hp: float, atk: float, df: float, spd: float, boss := false) -> float:
	var k: float = 1.6 if boss else 1.0
	var a: float = atk * k * (1.15 if boss else 1.0)
	return a + df * k * 0.6 + hp * k * 0.12 + spd * 0.6

# 敌方缩放 = 我方基础战力 × 当层目标比 / 敌方原始战力
# 我方只算角色成长（effective_stats），祝福/奇物/局外升级不计入 —— 那些才是真增益
func _tower_enemy_scale(eline: Array) -> float:
	var ally_power := 0.0
	for id in TowerData.run.get("team", []):
		var st: Dictionary = GameData.effective_stats(str(id))
		if st.is_empty():
			continue
		# 战斗里我方直接用 effective_stats 的数值（成长只折算一次），战力按同一套算
		ally_power += _unit_power(float(st.get("hp", 0)), float(st.get("atk", 0)), float(st.get("def", 0)), float(st.get("spd", 0)))
	if ally_power <= 0.0:
		return 1.0
	var e_power := 0.0
	for i in range(eline.size()):
		var c: Dictionary = eline[i]
		e_power += _unit_power(float(c.get("hp", 0)), float(c.get("atk", 0)), float(c.get("def", 0)), float(c.get("spd", 0)), i == 4)
	if e_power <= 0.0:
		return 1.0
	var target: float = TowerData.power_target(tower_floor, tower_kind)
	return clampf(ally_power * target / e_power, 0.35, 4.0)

func _finish_battle():
	# 先锁住循环，避免在换波 await 期间被旧协程再次触发
	battle_over = true
	# 塔内战斗：写回结果后回跳塔界面，不走主线结算
	if tower_mode:
		busy = false
		var alive_count: int = _alive(allies).size()
		# 写回真实平均血量（不是存活人数比例），让战斗消耗与休整/治疗有意义
		var hp_sum := 0.0
		for u in allies:
			hp_sum += (float(u.hp) / float(maxi(u.max_hp, 1))) if u.alive else 0.0
		var ratio: float = hp_sum / float(maxi(allies.size(), 1))
		TowerData.run.battle_won = alive_count > 0
		TowerData.run.battle_alive_ratio = ratio
		TowerData.run.battle_pending = false
		SoundManager.play("win" if alive_count > 0 else "lose")
		await get_tree().create_timer(0.9).timeout
		if is_instance_valid(self):
			UIUtil.transition_to(self, "res://scenes/tower.tscn")
		return
	if _alive(allies).is_empty():
		busy = false
		_battle_log("全员倒下，战斗失败！可调整编队后重试")
		SoundManager.play("lose")
		_show_defeat_panel()
		return
	if wave < 3:
		_battle_log("第%d波清空！进入下一波…" % wave)
		await _beat(1.0)
		_start_wave(wave + 1)
		return
	busy = false
	# 训练场：只练手，不结算奖励、不写章节通关记录
	if training_mode:
		last_rewards = {}
		_battle_log("训练场 · 全部胜利！本次不结算奖励")
		SoundManager.play("win")
		SaveManager.save_game()
		_show_result_panel()
		return
	var mult: float = 1.0 if first_clear else 0.3
	var rw: Dictionary = {
		"gem": int(int(battle_info.get("gem", 300)) * mult),
		"gold": int(int(battle_info.get("gold", 1500)) * mult),
		"shard": int(int(battle_info.get("shard", 10)) * mult) + int(story_bonus.get("shard", 0)),
		"material": int(int(battle_info.get("material", 8)) * mult),
	}
	last_rewards = rw
	_battle_log("全 部 胜 利 ! 获得 %d星石 + %d金币 + %d碎片 + %d材料%s" % [
		int(rw.gem), int(rw.gold), int(rw.shard), int(rw.material),
		"" if first_clear else "（重打奖励 30%）"])
	SoundManager.play("win")
	SaveManager.data.gem = int(SaveManager.data.get("gem", 0)) + int(rw.gem)
	SaveManager.data.gold = int(SaveManager.data.get("gold", 0)) + int(rw.gold)
	SaveManager.data.shard = int(SaveManager.data.get("shard", 0)) + int(rw.shard)
	SaveManager.data.material = int(SaveManager.data.get("material", 0)) + int(rw.material)
	SaveManager.data.wins = int(SaveManager.data.get("wins", 0)) + 1
	var cleared: Dictionary = SaveManager.data.get("cleared", {})
	cleared[str(battle_chapter)] = true
	SaveManager.data.cleared = cleared
	SaveManager.save_game()
	_show_result_panel()

func _show_defeat_panel():
	var panel := UIUtil.make_panel(Color(0.14, 0.06, 0.08, 0.97))
	panel.position = Vector2(410, 220)
	panel.custom_minimum_size = Vector2(460, 250)
	panel.z_index = 50
	add_child(panel)
	panel.scale = Vector2(0.86, 0.86)
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(panel, "modulate:a", 1.0, 0.22)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var head := UIUtil.make_label("战 斗 失 败", 30, Color(1.0, 0.62, 0.58))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(head)
	var sub := UIUtil.make_label("第%d章 · 第%d波" % [battle_chapter, wave], 17, Color(0.85, 0.82, 0.88))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var tip := UIUtil.make_label("提示：升级、升星或强化装备可提升战力", 15, Color(0.82, 0.80, 0.72))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(tip)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btns)
	var retry := UIUtil.make_button("重新挑战", Vector2(170, 46), Color(0.98, 0.82, 0.45))
	retry.pressed.connect(func(): _start_wave(1))
	btns.add_child(retry)
	var roster := UIUtil.make_button("调整编队", Vector2(170, 46), Color(0.55, 0.85, 0.6))
	roster.pressed.connect(func(): UIUtil.transition_to(self, "res://scenes/roster.tscn"))
	btns.add_child(roster)

func _show_result_panel():
	var panel := UIUtil.make_panel(Color(0.06, 0.08, 0.18, 0.97))
	panel.position = Vector2(410, 200)
	panel.custom_minimum_size = Vector2(460, 300)
	panel.z_index = 50
	add_child(panel)
	panel.scale = Vector2(0.86, 0.86)
	panel.modulate.a = 0.0
	var enter_tw := create_tween()
	enter_tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	enter_tw.parallel().tween_property(panel, "modulate:a", 1.0, 0.22)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head := UIUtil.make_label("战 斗 结 算", 30, Color(0.98, 0.86, 0.5))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(head)
	var sub := UIUtil.make_label("第%d章 · %s" % [battle_chapter, str(battle_info.get("name", ""))], 17, Color(0.82, 0.88, 1.0))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var tag: String = "主线首通" if first_clear else "重打 30%"
	var extra_shard: int = int(story_bonus.get("shard", 0))
	var rows := [
		{"ico": "gem", "text": "星石  +%d   · %s" % [int(last_rewards.get("gem", 0)), tag], "color": Color(0.55, 0.78, 1.0)},
		{"ico": "coin", "text": "金币  +%d   · %s" % [int(last_rewards.get("gold", 0)), tag], "color": Color(1.0, 0.86, 0.45)},
		{"ico": "star", "text": "碎片  +%d%s" % [int(last_rewards.get("shard", 0)), ("   · 剧情+" + str(extra_shard)) if extra_shard > 0 else ""], "color": Color(0.92, 0.65, 0.95)},
		{"ico": "gem", "text": "材料  +%d   · %s" % [int(last_rewards.get("material", 0)), tag], "color": Color(0.62, 0.92, 0.72)},
	]
	for r in rows:
		vb.add_child(UIUtil.make_icon_label(str(r.ico), str(r.text), 18, r.color, r.color))
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btns)
	var back := UIUtil.make_button("◂ 返回主菜单", Vector2(180, 46), Color(0.62, 0.72, 0.92))
	back.pressed.connect(func(): UIUtil.transition_to(self, "res://scenes/main_menu.tscn"))
	btns.add_child(back)
	var again := UIUtil.make_button("再打一次", Vector2(150, 46), Color(0.98, 0.82, 0.45))
	again.pressed.connect(func(): UIUtil.transition_to(self, "res://scenes/battle.tscn"))
	btns.add_child(again)

func _battle_log(t: String):
	if log_label:
		log_label.text = t
