extends Node

# ===== 深境之塔 · 数据层 =====
# 参考模拟宇宙：命途 / 祝福 / 奇物 / 事件 / 局外成长
# 局内效果全部只在本局生效，不写主线养成数值；仅 tower_meta（永久星尘 + 塔内升级）落盘

const PATHS := {
	"destruction": {"name": "毁灭", "ico": "●", "desc": "攻击与爆发", "color": Color(0.95, 0.40, 0.35)},
	"hunt":        {"name": "巡猎", "ico": "▲", "desc": "速度与先手", "color": Color(0.45, 0.85, 0.55)},
	"erudition":   {"name": "智识", "ico": "★", "desc": "必杀与范围", "color": Color(0.40, 0.70, 0.98)},
	"preservation":{"name": "存护", "ico": "■", "desc": "防御与生存", "color": Color(0.85, 0.70, 0.40)},
	"abundance":   {"name": "丰饶", "ico": "♥", "desc": "治疗与回复", "color": Color(0.95, 0.65, 0.80)},
	"nihility":    {"name": "虚无", "ico": "◇", "desc": "减益与控制", "color": Color(0.65, 0.50, 0.85)},
}
const PATH_IDS := ["destruction", "hunt", "erudition", "preservation", "abundance", "nihility"]

# 祝福：effect 键 atk/hp/def/spd/ubv/heal/burn/stun（比例为小数）
const BLESSINGS := [
	{"id":"b01","name":"烈焰之志","path":"destruction","rar":1,"desc":"全队攻击 +12%","effect":{"atk":0.12}},
	{"id":"b02","name":"破军","path":"destruction","rar":2,"desc":"全队攻击 +20%","effect":{"atk":0.20}},
	{"id":"b03","name":"焚尽","path":"destruction","rar":3,"desc":"全队攻击 +28%，UB 威力 +15%","effect":{"atk":0.28,"ubv":0.15}},
	{"id":"b04","name":"疾行","path":"hunt","rar":1,"desc":"全队速度 +10%","effect":{"spd":0.10}},
	{"id":"b05","name":"追猎","path":"hunt","rar":2,"desc":"全队速度 +16%，攻击 +8%","effect":{"spd":0.16,"atk":0.08}},
	{"id":"b06","name":"先手必胜","path":"hunt","rar":3,"desc":"全队速度 +24%，UB 威力 +15%","effect":{"spd":0.24,"ubv":0.15}},
	{"id":"b07","name":"星图","path":"erudition","rar":1,"desc":"全队攻击 +8%，UB 威力 +8%","effect":{"atk":0.08,"ubv":0.08}},
	{"id":"b08","name":"群星咏叹","path":"erudition","rar":2,"desc":"UB 威力 +20%","effect":{"ubv":0.20}},
	{"id":"b09","name":"银河崩落","path":"erudition","rar":3,"desc":"UB 威力 +32%，攻击 +10%","effect":{"ubv":0.32,"atk":0.10}},
	{"id":"b10","name":"磐石","path":"preservation","rar":1,"desc":"全队防御 +15%","effect":{"def":0.15}},
	{"id":"b11","name":"铁壁","path":"preservation","rar":2,"desc":"全队防御 +25%","effect":{"def":0.25}},
	{"id":"b12","name":"不动城","path":"preservation","rar":3,"desc":"全队防御 +35%，生命 +15%","effect":{"def":0.35,"hp":0.15}},
	{"id":"b13","name":"甘霖","path":"abundance","rar":1,"desc":"全队生命 +12%","effect":{"hp":0.12}},
	{"id":"b14","name":"复苏","path":"abundance","rar":2,"desc":"全队生命 +20%，战后回复 8%","effect":{"hp":0.20,"heal":0.08}},
	{"id":"b15","name":"永生之泉","path":"abundance","rar":3,"desc":"全队生命 +30%，战后回复 15%","effect":{"hp":0.30,"heal":0.15}},
	{"id":"b16","name":"侵蚀","path":"nihility","rar":1,"desc":"攻击 +8%，普攻附加灼烧","effect":{"atk":0.08,"burn":1}},
	{"id":"b17","name":"沉默","path":"nihility","rar":2,"desc":"攻击 +14%，普攻附加眩晕","effect":{"atk":0.14,"stun":1}},
	{"id":"b18","name":"深渊低语","path":"nihility","rar":3,"desc":"攻击 +20%，灼烧与眩晕强化","effect":{"atk":0.20,"burn":1,"stun":1}},
	{"id":"b19","name":"星尘护佑","path":"destruction","rar":2,"desc":"全队攻击 +15%，生命 +10%","effect":{"atk":0.15,"hp":0.10}},
	{"id":"b20","name":"月影","path":"hunt","rar":2,"desc":"全队速度 +12%，生命 +10%","effect":{"spd":0.12,"hp":0.10}},
	{"id":"b21","name":"辉光","path":"erudition","rar":2,"desc":"UB 威力 +14%，全队攻击 +8%","effect":{"ubv":0.14,"atk":0.08}},
	{"id":"b22","name":"守誓","path":"preservation","rar":2,"desc":"全队防御 +18%，生命 +12%","effect":{"def":0.18,"hp":0.12}},
	{"id":"b23","name":"花信","path":"abundance","rar":2,"desc":"全队生命 +16%，速度 +8%","effect":{"hp":0.16,"spd":0.08}},
	{"id":"b24","name":"虚数","path":"nihility","rar":2,"desc":"全队攻击 +12%，UB 威力 +10%","effect":{"atk":0.12,"ubv":0.10}},
]

# 奇物：局内被动
const CURIOS := [
	{"id":"c01","name":"星尘罐","desc":"每场战斗额外获得 20 星尘"},
	{"id":"c02","name":"破碎沙漏","desc":"全队速度 +8%"},
	{"id":"c03","name":"血色勋章","desc":"战后回复 5% 生命"},
	{"id":"c04","name":"幸运币","desc":"祝福选择从 3 个变 4 个"},
	{"id":"c05","name":"铁壁符","desc":"全队防御 +12%"},
	{"id":"c06","name":"狂热之种","desc":"全队攻击 +18%，防御 -8%"},
]

# 事件：文本 + 选项，outcome 由 tower.gd 解释（k 决定分支）
const EVENTS := [
	{"id":"e01","title":"星泉","text":"一汪泛着微光的泉水，似乎能抚平伤痛。",
	 "options":[{"t":"饮用 · 全队回复 25% 生命","k":"heal","v":0.25},{"t":"汲取 · 全队攻击 +10%","k":"atk","v":0.10}]},
	{"id":"e02","title":"古代遗迹","text":"石碑上刻着模糊的符文，靠近时微微发烫。",
	 "options":[{"t":"解读 · 获得 1 个随机祝福","k":"bless","v":1},{"t":"撬取 · 获得 60 星尘","k":"shard","v":60}]},
	{"id":"e03","title":"流浪商人","text":"「稀有货，只收星尘。要看看吗？」",
	 "options":[{"t":"购买 · 花 40 星尘换 1 个祝福","k":"buy","v":40},{"t":"离开","k":"none","v":0}]},
	{"id":"e04","title":"失落的宝箱","text":"锁扣已经锈蚀，轻轻一碰就开了。",
	 "options":[{"t":"取走 · 获得 80 星尘","k":"shard","v":80},{"t":"封存 · 全队生命 +12%","k":"hp","v":0.12}]},
	{"id":"e05","title":"星之祭坛","text":"献上生命之力，换取未知的馈赠。",
	 "options":[{"t":"献祭 · 失去 15% 生命，获得 1 个祝福","k":"sacrifice","v":0.15},{"t":"无视","k":"none","v":0}]},
	{"id":"e06","title":"镜中回响","text":"镜面里映出与你相同的身影，正默默注视。",
	 "options":[{"t":"对话 · 全队速度 +12%","k":"spd","v":0.12},{"t":"击碎 · 获得 50 星尘","k":"shard","v":50}]},
]

const TOTAL_FLOORS := 5
# 深境层级：通关一次解锁下一层，敌方更硬、永久星尘更多（0..MAX_ASC）
const MAX_ASC := 4
const ASC_STEP_ATK := 0.12
const ASC_STEP_DUST := 0.35
const ASC_NAMES := ["Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ", "Ⅴ"]

func asc_name(a: int) -> String:
	return "深境 %s" % ASC_NAMES[clampi(a, 0, MAX_ASC)]

func asc_desc(a: int) -> String:
	if a <= 0:
		return "标准难度"
	return "敌方战力 +%d%%　·　星尘 +%d%%" % [
		int(ASC_STEP_ATK * float(a) * 100.0), int(ASC_STEP_DUST * float(a) * 100.0)]

func max_asc() -> int:
	return clampi(int(meta.get("max_asc", 0)), 0, MAX_ASC)
# 每层敌方阵容从主线章节里抽（阵容先借用，塔有独立难度曲线）
const FLOOR_CHAPTERS := [[1, 2], [2, 4], [4, 6], [6, 8], [9, 10]]
# 难度：敌方总战力相对我方基础战力的目标比（我方战力只算角色成长，不算祝福/升级）
# 这样任何养成程度的账号面对同一层都是同一难度，祝福与局外升级才是真增益
const POWER_TARGET := [0.78, 0.88, 1.00, 1.12, 1.34]
const BATTLE_SHARDS := {"battle": 15, "elite": 35, "boss": 60}

# 局外成长：永久星尘换塔内开局加成（不影响主线）
const UPGRADES := [
	{"id":"u_vigor","name":"星辉体魄","desc":"塔内开局全队生命 +6% / 级","per":0.06,"max":5},
	{"id":"u_power","name":"星辉锋芒","desc":"塔内开局全队攻击 +4% / 级","per":0.04,"max":5},
	{"id":"u_purse","name":"星辉钱袋","desc":"塔内开局星尘 +20 / 级","per":20.0,"max":5},
]

var run: Dictionary = {}       # 局内状态（不落盘，退出即弃）
var meta: Dictionary = {}      # 局外永久成长（存 SaveManager.data.tower_meta）

func _ready():
	sync_meta()

# 主菜单重置存档后，内存里的 meta 必须重新对齐
func sync_meta() -> void:
	var m = SaveManager.data.get("tower_meta", {})
	meta = m if typeof(m) == TYPE_DICTIONARY else {}

func get_path_info(pid: String) -> Dictionary:
	return PATHS.get(pid, {"name": "?", "ico": "◆", "desc": "", "color": Color.WHITE})

func get_blessing(bid: String) -> Dictionary:
	for b in BLESSINGS:
		if b.id == bid:
			return b
	# 事件产生的临时增益（无命途归属，不计入回响）
	if bid == "ev_atk":
		return {"id": bid, "name": "事件·攻击", "path": "", "rar": 1, "desc": "攻击 +10%", "effect": {"atk": 0.10}}
	if bid == "ev_spd":
		return {"id": bid, "name": "事件·速度", "path": "", "rar": 1, "desc": "速度 +12%", "effect": {"spd": 0.12}}
	return {}

func get_curio(cid: String) -> Dictionary:
	for c in CURIOS:
		if c.id == cid:
			return c
	return {}

# ---------- 局外成长 ----------
func get_upgrade(uid: String) -> Dictionary:
	for u in UPGRADES:
		if u.id == uid:
			return u
	return {}

func up_level(uid: String) -> int:
	return int(meta.get("up", {}).get(uid, 0))

func upgrade_cost(uid: String) -> int:
	var lv: int = up_level(uid)
	return 30 + lv * 30

func buy_upgrade(uid: String) -> bool:
	var u: Dictionary = get_upgrade(uid)
	if u.is_empty():
		return false
	var lv: int = up_level(uid)
	if lv >= int(u.max):
		return false
	var cost: int = upgrade_cost(uid)
	if int(meta.get("dust", 0)) < cost:
		return false
	var ups: Dictionary = meta.get("up", {})
	ups[uid] = lv + 1
	meta.up = ups
	meta.dust = int(meta.get("dust", 0)) - cost
	SaveManager.data.tower_meta = meta
	SaveManager.save_game()
	return true

# ---------- 一局 ----------
func start_run(path_id: String, team: Array, asc := 0):
	run = {
		"active": true,
		"path": path_id,
		"team": team.duplicate(),
		"floor": 0,
		"blessings": [],
		"curios": [],
		"shards": up_level("u_purse") * 20,
		"hp": {},
		"node_pool": [],
		"visited": [],
		"reached": 0,
		"asc": clampi(asc, 0, MAX_ASC),
	}
	for id in team:
		run.hp[str(id)] = 1.0
	_roll_floor()

func is_active() -> bool:
	return bool(run.get("active", false))

func floor_index() -> int:
	return int(run.get("floor", 0))

func floor_no() -> int:
	return floor_index() + 1

# 每层随机出 3 个不同节点，至少保 1 个战斗类；顶层固定塔主
func _roll_floor() -> void:
	var f: int = floor_index()
	if f >= TOTAL_FLOORS - 1:
		run.node_pool = ["boss"]
		return
	var kinds: Array = ["battle", "event", "rest", "shop"]
	if f >= 1:
		kinds.append("elite")
	kinds.shuffle()
	var picked: Array = [kinds[0], kinds[1], kinds[2]]
	var has_combat: bool = ("battle" in picked) or ("elite" in picked)
	if not has_combat:
		picked[0] = "elite" if (f >= 1 and randf() < 0.35) else "battle"
	picked.shuffle()
	run.node_pool = picked

func current_nodes() -> Array:
	return run.get("node_pool", [])

func choose_node(idx: int) -> String:
	var pool: Array = run.get("node_pool", [])
	if idx < 0 or idx >= pool.size():
		return ""
	var kind: String = str(pool[idx])
	run.visited.append({"floor": floor_index(), "kind": kind})
	return kind

func visited_kind(f: int) -> String:
	for v in run.get("visited", []):
		if int(v.get("floor", -1)) == f:
			return str(v.get("kind", ""))
	return ""

func advance_floor() -> void:
	run.floor = floor_index() + 1
	_roll_floor()

# 塔内敌方阵容：按层从主线章节抽；塔主固定打最高章
func enemy_chapter(floor_no_v: int, kind: String) -> int:
	var fi: int = clampi(floor_no_v - 1, 0, TOTAL_FLOORS - 1)
	var band: Array = FLOOR_CHAPTERS[fi]
	if kind == "boss":
		return int(band[1])
	return randi_range(int(band[0]), int(band[1]))

# 当层目标战力比：精英更硬，塔主是顶层；深境层级整体抬升
func power_target(floor_no_v: int, kind: String) -> float:
	var fi: int = clampi(floor_no_v - 1, 0, TOTAL_FLOORS - 1)
	var t: float = float(POWER_TARGET[fi])
	if kind == "elite":
		t *= 1.08
	t *= 1.0 + ASC_STEP_ATK * float(int(run.get("asc", 0)))
	return t

# ---------- 汇总 ----------
func accumulated() -> Dictionary:
	var total := {"atk": 0.0, "hp": 0.0, "def": 0.0, "spd": 0.0, "ubv": 0.0, "heal": 0.0, "burn": 0, "stun": 0}
	for bid in run.get("blessings", []):
		var b: Dictionary = get_blessing(str(bid))
		var eff: Dictionary = b.get("effect", {})
		for k in eff.keys():
			total[k] = float(total.get(k, 0)) + float(eff[k])
	for cid in run.get("curios", []):
		match str(cid):
			"c02": total.spd += 0.08
			"c05": total.def += 0.12
			"c06":
				total.atk += 0.18
				total.def -= 0.08
	# 局外升级
	total.hp += up_level("u_vigor") * 0.06
	total.atk += up_level("u_power") * 0.04
	# 命途回响：同命途祝福 >= 3 激活，>= 6 强化
	var pid: String = str(run.get("path", ""))
	var count := 0
	for bid in run.get("blessings", []):
		if str(get_blessing(str(bid)).get("path", "")) == pid:
			count += 1
	if count >= 3:
		total.atk += 0.20
		total.ubv += 0.15
	if count >= 6:
		total.hp += 0.20
		total.ubv += 0.15
	total.path_count = count
	return total

func path_echo_active() -> bool:
	return int(accumulated().get("path_count", 0)) >= 3

# ---------- 抽取（带权重，避免每次都给同一批） ----------
func _choice_weight(b: Dictionary, pid: String) -> float:
	var rar: int = int(b.rar)
	var rw: float = 6.0 if rar <= 1 else (3.0 if rar == 2 else 1.0)
	if str(b.path) == pid:
		rw *= 3.0
	return rw

func _weighted_take(pool: Array, pid: String) -> Dictionary:
	var total := 0.0
	for b in pool:
		total += _choice_weight(b, pid)
	var roll := randf() * total
	for b in pool:
		roll -= _choice_weight(b, pid)
		if roll <= 0.0:
			return b
	return pool[pool.size() - 1]

# 三选一（幸运币变四选一）；优先给本命途 2 个，保证回响能激活
func blessing_choices() -> Array:
	var count: int = 4 if "c04" in run.get("curios", []) else 3
	var pid: String = str(run.get("path", ""))
	var owned: Array = run.get("blessings", [])
	var pool: Array = []
	for b in BLESSINGS:
		if not str(b.id) in owned:
			pool.append(b.duplicate(true))
	var out: Array = []
	# 前两个从本命途里抽（没有就退回全池）
	for i in range(2):
		if out.size() >= count:
			break
		var own: Array = pool.filter(func(b): return str(b.path) == pid)
		if own.is_empty():
			break
		var pick: Dictionary = _weighted_take(own, pid)
		out.append(pick)
		pool.erase(pick)
	while not pool.is_empty() and out.size() < count:
		var pick2: Dictionary = _weighted_take(pool, pid)
		out.append(pick2)
		pool.erase(pick2)
	out.shuffle()
	return out

func curio_choices(n := 3) -> Array:
	var owned: Array = run.get("curios", [])
	var pool: Array = []
	for c in CURIOS:
		if not str(c.id) in owned:
			pool.append(c.duplicate(true))
	pool.shuffle()
	var out: Array = []
	for i in range(mini(n, pool.size())):
		out.append(pool[i])
	return out

func random_event() -> Dictionary:
	var seen: Array = run.get("events_seen", [])
	var pool: Array = []
	for e in EVENTS:
		if not str(e.id) in seen:
			pool.append(e)
	if pool.is_empty():
		pool = EVENTS.duplicate()
	var ev: Dictionary = pool[randi() % pool.size()]
	run.events_seen = seen + [str(ev.id)]
	return ev

func add_blessing(bid: String):
	if bid not in run.get("blessings", []):
		run.blessings.append(bid)

func add_curio(cid: String):
	if cid not in run.get("curios", []):
		run.curios.append(cid)

func add_shards(n: int):
	run.shards = maxi(0, int(run.get("shards", 0)) + n)

func heal_team(amount: float):
	for id in run.get("team", []):
		run.hp[str(id)] = clampf(float(run.hp.get(str(id), 1.0)) + amount, 0.0, 1.0)

func hurt_team(amount: float):
	for id in run.get("team", []):
		run.hp[str(id)] = clampf(float(run.hp.get(str(id), 1.0)) - amount, 0.05, 1.0)

# 战斗结束：写回存活比例 + 战后回复 + 星尘收入
func after_battle(alive_ratio: float, kind: String) -> Dictionary:
	var team: Array = run.get("team", [])
	for id in team:
		run.hp[str(id)] = clampf(alive_ratio, 0.0, 1.0)
	var heal: float = float(accumulated().get("heal", 0.0))
	if "c03" in run.get("curios", []):
		heal += 0.05
	if heal > 0.0:
		heal_team(heal)
	var shards: int = int(BATTLE_SHARDS.get(kind, 15))
	if "c01" in run.get("curios", []):
		shards += 20
	add_shards(shards)
	return {"heal": heal, "shards": shards}

func hp_ratio(id: String) -> float:
	return clampf(float(run.get("hp", {}).get(id, 1.0)), 0.0, 1.0)

# 塔结算：星尘折算永久资源，记录最高层；重复调用只结一次
func finish_run(cleared: bool) -> int:
	if not is_active():
		return 0
	var reached: int = TOTAL_FLOORS if cleared else floor_index() + 1
	run.reached = reached
	var asc: int = int(run.get("asc", 0))
	var dust: int = int(int(run.get("shards", 0)) / 5) + reached * 10
	if cleared:
		dust += 40
	dust = int(float(dust) * (1.0 + ASC_STEP_DUST * float(asc)))
	meta.dust = int(meta.get("dust", 0)) + dust
	meta.runs = int(meta.get("runs", 0)) + 1
	meta.best_floor = maxi(int(meta.get("best_floor", 0)), reached)
	# 通关即解锁下一层深境
	if cleared:
		meta.max_asc = maxi(int(meta.get("max_asc", 0)), mini(asc + 1, MAX_ASC))
		meta.best_asc = maxi(int(meta.get("best_asc", 0)), asc)
	# 图鉴：记录本局拿到的祝福与奇物（事件临时增益 ev_* 不入图鉴）
	var sb: Array = meta.get("seen_b", [])
	for bid in run.get("blessings", []):
		var s: String = str(bid)
		if s.begins_with("b") and not s in sb:
			sb.append(s)
	meta.seen_b = sb
	var sc: Array = meta.get("seen_c", [])
	for cid in run.get("curios", []):
		if not str(cid) in sc:
			sc.append(str(cid))
	meta.seen_c = sc
	SaveManager.data.tower_meta = meta
	SaveManager.save_game()
	run.active = false
	return dust

func seen_blessings() -> Array:
	return meta.get("seen_b", [])

func seen_curios() -> Array:
	return meta.get("seen_c", [])
