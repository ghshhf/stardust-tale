extends Control

# ===== 5v5 回合制战斗 =====
# 我方前3后2，敌方前3后2；普攻攒TP(每回合+30)，满100手动放必杀
# 前卫优先被攻击；属性克制 1.5 / 0.75；3 波敌人

class Unit:
	var id: String
	var name: String
	var ele: String
	var pos: String
	var hp: int
	var max_hp: int
	var atk: int
	var defense: int
	var tp: int = 0
	var ub: String
	var is_enemy: bool
	var node: Control = null
	var hp_bar: ProgressBar = null
	var tp_bar: ProgressBar = null
	var label: Label = null
	var alive: bool = true
	func _init(_id, _name, _ele, _pos, _hp, _atk, _def, _ub, _enemy):
		id=_id; name=_name; ele=_ele; pos=_pos
		max_hp=_hp; hp=_hp; atk=_atk; defense=_def; ub=_ub; is_enemy=_enemy

var allies: Array[Unit] = []
var enemies: Array[Unit] = []
var wave := 1
var turn := 0
var busy := false
var log_label: Label
var wave_label: Label
var action_box: HBoxContainer
var ub_buttons: Array[Button] = []

func _ready():
	UIUtil.apply_theme(self, 18)
	UIUtil.add_starfield(self)
	var title := UIUtil.make_label("训 练 场 · 5v5", 30, Color(0.98,0.9,0.55))
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 18
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	wave_label = UIUtil.make_label("第 1 / 3 波", 20, Color(0.85,0.9,1.0))
	wave_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wave_label.position.y = 62
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(wave_label)

	log_label = UIUtil.make_label("我方回合：点击角色普攻，或点【必杀】释放UB", 16, Color(0.9,0.92,1.0))
	log_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	log_label.position.y = 92
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(log_label)

	action_box = HBoxContainer.new()
	action_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	action_box.position.y = 120
	action_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(action_box)

	UIUtil.add_back_button(self, "◂ 撤退")

	_battle_log("战斗开始！")
	_start_wave(1)

func _make_unit(c: Dictionary, enemy: bool) -> Unit:
	var lv := 1
	if not enemy:
		lv = SaveManager.level_of(c.id)
	var st: int = 1 if enemy else SaveManager.star_of(c.id)
	var scale: float = 1.0 + (lv - 1) * 0.06 + (st - 1) * 0.10
	var wave_scale: float = 1.0 + (wave - 1) * 0.15
	if enemy:
		scale = wave_scale * (0.85 + randf() * 0.3)
	var hp = int(c.hp * scale)
	var atk = int(c.atk * scale)
	var df = int(c.def * scale)
	return Unit.new(c.id, c.name, c.ele, c.pos, hp, atk, df, c.ub, enemy)

func _start_wave(w: int):
	wave = w
	for u in allies:
		if u.node: u.node.queue_free()
	for u in enemies:
		if u.node: u.node.queue_free()
	allies.clear(); enemies.clear()
	ub_buttons.clear()
	for ch in action_box.get_children():
		ch.queue_free()

	# 我方：按队伍顺序，前3后2（用队伍里 pos 分类，不足则按顺序补）
	var team: Array = SaveManager.data.get("team", [])
	var front: Array = []
	var back: Array = []
	for id in team:
		var c = GameData.get_char(id)
		if c.is_empty(): continue
		if c.pos == "front": front.append(c)
		else: back.append(c)
	var lineup: Array = []
	for c in front: lineup.append(c)
	for c in back: lineup.append(c)
	# 若前卫不足从后卫补
	for c in GameData.CHARACTERS:
		if lineup.size() >= 5: break
		if not c.id in team and c.pos == "front": lineup.append(c)
	for i in range(min(5, lineup.size())):
		var u = _make_unit(lineup[i], false)
		allies.append(u)
		_build_unit_card(u, i, true)

	# 敌方：随机 5 名，按前3后2
	var pool = GameData.CHARACTERS.duplicate()
	pool.shuffle()
	var efront: Array = []
	var eback: Array = []
	for c in pool:
		if c.pos == "front": efront.append(c)
		else: eback.append(c)
	var eline: Array = []
	for i in range(min(3, efront.size())): eline.append(efront[i])
	for i in range(min(2, eback.size())): eline.append(eback[i])
	for i in range(5):
		var u = _make_unit(eline[i], true)
		enemies.append(u)
		_build_unit_card(u, i, false)

	wave_label.text = "第 %d / 3 波" % wave
	_build_action_buttons()
	turn = 0
	busy = false
	_battle_log("第%d波开始！点击我方角色普攻，满TP可放必杀" % wave)

func _build_unit_card(u: Unit, idx: int, ally: bool):
	var panel := UIUtil.make_panel()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	panel.add_child(hb)
	# 小立绘（横向卡左侧）
	var pic := UIUtil.make_portrait(u.id, Vector2(56, 84))
	hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var nm := UIUtil.make_label(u.name, 14, GameData.elem_color.get(u.ele, Color.WHITE))
	vb.add_child(nm)
	var tag := UIUtil.make_label("%s·%s" % [u.ele, "前" if u.pos=="front" else "后"], 11, Color(0.75,0.82,0.98))
	vb.add_child(tag)
	var hp := ProgressBar.new()
	hp.max_value = u.max_hp; hp.value = u.hp
	hp.custom_minimum_size = Vector2(84, 14)
	hp.show_percentage = false
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.30,0.80,0.42)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.18,0.18,0.22)
	hp.add_theme_stylebox_override("fill", fg)
	hp.add_theme_stylebox_override("background", bg)
	vb.add_child(hp)
	var tp := ProgressBar.new()
	tp.max_value = 100; tp.value = 0
	tp.custom_minimum_size = Vector2(84, 8)
	tp.show_percentage = false
	var tfg := StyleBoxFlat.new(); tfg.bg_color = Color(0.45,0.70,1.0)
	var tbg := StyleBoxFlat.new(); tbg.bg_color = Color(0.18,0.18,0.22)
	tp.add_theme_stylebox_override("fill", tfg)
	tp.add_theme_stylebox_override("background", tbg)
	vb.add_child(tp)
	panel.custom_minimum_size = Vector2(160, 96)
	# 位置：我方左侧两列，敌方右侧两列；前卫靠近中间
	var x := 0.0
	var y := 0.0
	if ally:
		x = 40 if u.pos == "front" else 220
	else:
		x = 1060 if u.pos == "front" else 880
	var row_in_pos = idx
	y = 170 + row_in_pos * 105
	panel.position = Vector2(x, y)
	add_child(panel)
	u.node = panel; u.hp_bar = hp; u.tp_bar = tp; u.label = nm

func _build_action_buttons():
	for i in range(allies.size()):
		var u = allies[i]
		var b := UIUtil.make_button("普攻·%s" % u.name, Vector2(118, 46), GameData.elem_color.get(u.ele, Color.WHITE))
		b.add_theme_font_size_override("font_size", 15)
		var idx = i
		b.pressed.connect(func(): _player_attack(idx))
		action_box.add_child(b)
		var ub := UIUtil.make_button("必杀", Vector2(64, 46), Color(0.98,0.82,0.45))
		ub.add_theme_font_size_override("font_size", 15)
		ub.disabled = true
		var idx2 = i
		ub.pressed.connect(func(): _player_ub(idx2))
		action_box.add_child(ub)
		ub_buttons.append(ub)

func _alive(list: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in list:
		if u.alive and u.hp > 0: out.append(u)
	return out

func _pick_target(targets: Array[Unit]) -> Unit:
	var alive = _alive(targets)
	if alive.is_empty(): return null
	# 优先前卫
	for u in alive:
		if u.pos == "front": return u
	return alive[0]

func _player_attack(idx: int):
	if busy: return
	var u = allies[idx]
	if not u.alive: return
	var target = _pick_target(enemies)
	if not target: return
	busy = true
	u.tp = min(100, u.tp + 30)
	u.tp_bar.value = u.tp
	_do_attack(u, target, 1.0, false)
	_after_player_action()

func _player_ub(idx: int):
	if busy: return
	var u = allies[idx]
	if u.tp < 100 or not u.alive: return
	busy = true
	u.tp = 0
	u.tp_bar.value = 0
	_battle_log("%s 释放必杀【%s】！" % [u.name, u.ub])
	# UB：全体敌人 or 单体视角色
	if u.id in ["hina", "hayate", "shiya"]:
		for e in _alive(enemies):
			_do_attack(u, e, 1.8, true)
	else:
		var t = _pick_target(enemies)
		if t: _do_attack(u, t, 2.4, true)
	# 治疗类
	if u.id in ["mio", "shiya"]:
		for a in _alive(allies):
			var heal = int(u.atk * 1.5)
			a.hp = min(a.max_hp, a.hp + heal)
			_float_text(a, "+%d" % heal, Color(0.4,0.95,0.5))
			_refresh_bar(a)
	_after_player_action()

func _do_attack(att: Unit, def: Unit, mult: float, is_ub: bool):
	var base = att.atk * mult
	var em = GameData.element_multiplier(att.ele, def.ele)
	var dmg = max(1, int(base * em - def.defense * 0.4))
	if randf() < 0.12: dmg = int(dmg * 1.6)  # 暴击
	def.hp = max(0, def.hp - dmg)
	_refresh_bar(def)
	var col := Color(1,0.9,0.5) if is_ub else Color(1,0.5,0.45)
	var mark := ""
	if em > 1.0: mark = " 克制!"
	elif em < 1.0: mark = " 抗性"
	_float_text(def, "-%d%s" % [dmg, mark], col)
	_battle_log("%s → %s 造成 %d 伤害%s" % [att.name, def.name, dmg, mark])
	# 攻击位移动画
	if att.node and def.node:
		var orig = att.node.position
		var dir: Vector2 = (def.node.position - att.node.position).normalized() * 26
		var tw := create_tween()
		tw.tween_property(att.node, "position", orig + dir, 0.10)
		tw.tween_property(att.node, "position", orig, 0.16)
	if def.hp <= 0:
		def.alive = false
		_battle_log("%s 倒下！" % def.name)
		if def.node:
			def.node.modulate = Color(0.4,0.4,0.45,0.6)

func _float_text(u: Unit, text: String, color: Color):
	if not u.node: return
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
		if u.hp < u.max_hp * 0.3:
			var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.9,0.3,0.3)
			u.hp_bar.add_theme_stylebox_override("fill", fg)

func _after_player_action():
	if _alive(enemies).is_empty():
		_on_wave_clear()
		return
	_enemy_turn()

func _enemy_turn():
	await get_tree().create_timer(0.55).timeout
	for e in _alive(enemies):
		var target = _pick_target(allies)
		if not target: break
		e.tp = min(100, e.tp + 30)
		_do_attack(e, target, 1.0, false)
		await get_tree().create_timer(0.35).timeout
	# 回合结算：全体TP自然增长
	for u in _alive(allies):
		if u.tp < 100:
			u.tp = min(100, u.tp + 5)
			u.tp_bar.value = u.tp
	turn += 1
	for i in range(ub_buttons.size()):
		if i < allies.size():
			ub_buttons[i].disabled = allies[i].tp < 100 or not allies[i].alive
	busy = false
	if _alive(allies).is_empty():
		_battle_log("全员倒下，战斗失败！可点击撤退返回")
	else:
		_battle_log("第%d回合 · 我方行动" % (turn+1))

func _on_wave_clear():
	if wave < 3:
		_battle_log("第%d波清空！进入下一波…" % wave)
		await get_tree().create_timer(1.2).timeout
		_start_wave(wave + 1)
	else:
		_battle_log("全 部 胜 利 ! 获得 500星石 + 2000金币 + 20碎片")
		SaveManager.data.gem = int(SaveManager.data.get("gem",0)) + 500
		SaveManager.data.gold = int(SaveManager.data.get("gold",0)) + 2000
		SaveManager.data.shard = int(SaveManager.data.get("shard",0)) + 20
		SaveManager.data.wins = int(SaveManager.data.get("wins",0)) + 1
		SaveManager.save_game()
		busy = false

func _battle_log(t: String):
	if log_label: log_label.text = t
