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

	func _init(_id: String, _name: String, _ele: String, _pos: String, _hp: int, _atk: int, _df: int, _spd: int, _ub: String, _ubt: String, _ubv: float, _enemy: bool, _boss: bool):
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

func _ready():
	UIUtil.apply_theme(self, 18)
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
	var title := UIUtil.make_label("训 练 场 · 5v5 自 动 战 斗", 30, Color(0.98, 0.9, 0.55))
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 16
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	wave_label = UIUtil.make_label("第 1 / 3 波", 20, Color(0.85, 0.9, 1.0))
	wave_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wave_label.position.y = 58
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(wave_label)

	log_label = UIUtil.make_label("战斗开始，全员自动行动…", 16, Color(0.9, 0.92, 1.0))
	log_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	log_label.position.y = 88
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(log_label)

	control_box = HBoxContainer.new()
	control_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	control_box.position.y = 118
	control_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(control_box)
	pause_btn = UIUtil.make_button("⏸ 暂停", Vector2(150, 48), Color(0.55, 0.75, 0.98))
	pause_btn.pressed.connect(func(): _toggle_pause())
	control_box.add_child(pause_btn)
	speed_btn = UIUtil.make_button("速度 ×1", Vector2(150, 48), Color(0.98, 0.82, 0.45))
	speed_btn.pressed.connect(func(): _cycle_speed())
	control_box.add_child(speed_btn)

	UIUtil.add_back_button(self, "◂ 撤退")
	_start_wave(1)

func _toggle_pause():
	paused = not paused
	pause_btn.text = "▶ 继续" if paused else "⏸ 暂停"
	_battle_log("战斗已暂停" if paused else "战斗继续")

func _cycle_speed():
	speed_idx = (speed_idx + 1) % speeds.size()
	speed_btn.text = "速度 " + speed_names[speed_idx]

# 按倍速等待；暂停时挂起
func _beat(base: float):
	var t: float = base * speeds[speed_idx]
	var left: float = t
	while left > 0.0:
		if paused:
			await get_tree().create_timer(0.1).timeout
			continue
		var step: float = min(0.1, left)
		await get_tree().create_timer(step).timeout
		left -= step

func _make_unit(c: Dictionary, enemy: bool, boss: bool) -> Unit:
	var lv: int = 1
	if not enemy:
		lv = SaveManager.level_of(str(c.id))
	var st: int = 1 if enemy else SaveManager.star_of(str(c.id))
	var equip: int = 0 if enemy else int(SaveManager.data.get("equip", {}).get(str(c.id), 0))
	var bond: int = 0 if enemy else int(SaveManager.data.get("bond", {}).get(str(c.id), 0))
	var scale: float = 1.0 + float(lv - 1) * 0.06 + float(st - 1) * 0.10 + float(equip) * 0.05 + float(bond) * 0.015
	var wave_scale: float = 1.0 + float(wave - 1) * 0.15
	if enemy:
		scale = wave_scale * (0.85 + randf() * 0.3)
		if boss:
			scale *= 1.6
	var hp: int = int(float(c.hp) * scale)
	var atk: int = int(float(c.atk) * scale)
	var df: int = int(float(c.def) * scale)
	if boss:
		atk = int(float(atk) * 1.15)
	var ubt: String = str(c.get("ubt", "single"))
	var ubv: float = float(c.get("ubv", 2.0))
	return Unit.new(str(c.id), str(c.name), str(c.ele), str(c.pos), hp, atk, df, int(c.spd), str(c.ub), ubt, ubv, enemy, boss)

func _start_wave(w: int):
	wave = w
	# 每波切换场景背景，营造推进感
	var scene_keys := ["arena", "crystal", "throne"]
	var key: String = scene_keys[clampi(w - 1, 0, scene_keys.size() - 1)]
	var bp := "res://assets/backgrounds/bg_%s.png" % key
	if battle_bg and ResourceLoader.exists(bp):
		battle_bg.texture = load(bp) as Texture2D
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

	# 我方：按队伍顺序，前卫在后排前
	var team: Array = SaveManager.data.get("team", [])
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

	# 敌方：随机 5 名，前3后2，末位 Boss
	var pool = GameData.CHARACTERS.duplicate()
	pool.shuffle()
	var efront: Array = []
	var eback: Array = []
	for c in pool:
		if str(c.pos) == "front":
			efront.append(c)
		else:
			eback.append(c)
	var eline: Array = []
	for i in range(min(3, efront.size())):
		eline.append(efront[i])
	for i in range(min(2, eback.size())):
		eline.append(eback[i])
	for i in range(5):
		var boss: bool = (i == 4)
		var eu = _make_unit(eline[i], true, boss)
		enemies.append(eu)
		_build_unit_card(eu, i, false)

	wave_label.text = "第 %d / 3 波" % wave
	turn = 0
	busy = false
	paused = false
	pause_btn.text = "⏸ 暂停"
	_battle_log("第%d波开始！全员自动战斗" % wave)
	_run_battle()

func _build_unit_card(u: Unit, idx: int, ally: bool):
	var panel := UIUtil.make_panel()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	panel.add_child(hb)
	var pic := UIUtil.make_portrait(u.id, Vector2(56, 84))
	hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var nm := UIUtil.make_label(u.name + (" ★" if u.is_boss else ""), 14, Color(1.0, 0.78, 0.42) if u.is_boss else GameData.elem_color.get(u.ele, Color.WHITE))
	vb.add_child(nm)
	u.tag = UIUtil.make_label("%s·%s" % [u.ele, "前" if u.pos == "front" else "后"], 11, Color(0.75, 0.82, 0.98))
	vb.add_child(u.tag)
	var hp := ProgressBar.new()
	hp.max_value = u.max_hp
	hp.value = u.hp
	hp.custom_minimum_size = Vector2(84, 14)
	hp.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.30, 0.80, 0.42)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.18, 0.18, 0.22)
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
	var tbg := StyleBoxFlat.new()
	tbg.bg_color = Color(0.18, 0.18, 0.22)
	tp.add_theme_stylebox_override("fill", tfg)
	tp.add_theme_stylebox_override("background", tbg)
	vb.add_child(tp)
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
	while not battle_over:
		await _side_turn(allies, enemies, false)
		if _battle_finished():
			_finish_battle()
			return
		await _beat(0.25)
		await _side_turn(enemies, allies, true)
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
			for e in _alive(foe_list):
				_do_attack(u, e, power * 0.7, true)
			var heal: int = int(float(u.atk) * power)
			var targets: Array[Unit] = []
			if is_enemy:
				targets = _alive(ally_list)
			else:
				for a in _alive(ally_list):
					if str(u.id) == "mio" and a.pos == "front":
						targets.append(a)
					elif str(u.id) != "mio":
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
					_do_attack(u, t6, power, true)
					await _beat(0.15)
					if not t6.alive:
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
	if randf() < 0.12:
		dmg = int(float(dmg) * 1.6)
	def.hp = max(0, def.hp - dmg)
	_refresh_bar(def)
	var col: Color = Color(1, 0.9, 0.5) if is_ub else Color(1, 0.5, 0.45)
	var mark: String = ""
	if em > 1.0:
		mark = " 克制!"
	elif em < 1.0:
		mark = " 抗性"
	_float_text(def, "-%d%s" % [dmg, mark], col)
	_battle_log("%s → %s 造成 %d 伤害%s" % [att.name, def.name, dmg, mark])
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
		u.node.modulate = Color(0.4, 0.4, 0.45, 0.6)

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

func _float_text(u: Unit, text: String, color: Color):
	if not u.node:
		return
	var l := UIUtil.make_label(text, 20, color)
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
			var fg := StyleBoxFlat.new()
			fg.bg_color = Color(0.9, 0.3, 0.3)
			u.hp_bar.add_theme_stylebox_override("fill", fg)

func _battle_finished() -> bool:
	return _alive(enemies).is_empty() or _alive(allies).is_empty()

func _finish_battle():
	# 先锁住循环，避免在换波 await 期间被旧协程再次触发
	battle_over = true
	if _alive(allies).is_empty():
		busy = false
		_battle_log("全员倒下，战斗失败！可点撤退返回")
		var again := UIUtil.make_button("重新挑战", Vector2(180, 46), Color(0.98, 0.82, 0.45))
		again.pressed.connect(func(): _start_wave(wave))
		control_box.add_child(again)
		return
	if wave < 3:
		_battle_log("第%d波清空！进入下一波…" % wave)
		await _beat(1.0)
		_start_wave(wave + 1)
		return
	busy = false
	_battle_log("全 部 胜 利 ! 获得 500星石 + 2000金币 + 20碎片 + 15材料")
	SaveManager.data.gem = int(SaveManager.data.get("gem", 0)) + 500
	SaveManager.data.gold = int(SaveManager.data.get("gold", 0)) + 2000
	SaveManager.data.shard = int(SaveManager.data.get("shard", 0)) + 20
	SaveManager.data.material = int(SaveManager.data.get("material", 0)) + 15
	SaveManager.data.wins = int(SaveManager.data.get("wins", 0)) + 1
	SaveManager.save_game()
	var back := UIUtil.make_button("返回主菜单", Vector2(180, 46), Color(0.55, 0.85, 0.6))
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	control_box.add_child(back)

func _battle_log(t: String):
	if log_label:
		log_label.text = t
