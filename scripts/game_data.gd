extends Node

# ===== 星屑物语 数据层 =====
# 六属性循环克制：火>风>土>水>火，光<->暗互克
const ELEMENTS := ["火", "风", "土", "水", "光", "暗"]
var elem_color := {
	"火": Color(0.95, 0.38, 0.32),
	"风": Color(0.42, 0.85, 0.55),
	"土": Color(0.78, 0.62, 0.34),
	"水": Color(0.35, 0.66, 0.95),
	"光": Color(0.98, 0.88, 0.48),
	"暗": Color(0.58, 0.42, 0.78),
}

# 12 名原创角色，每属性 2 名，分前卫(front)/后卫(back)
const CHARACTERS := [
# ubt = UB 效果类型，ubv = 效果强度；战斗脚本据此分派，不再硬编码角色 id
# 类型：aoe(全体) / single(单体) / burn(灼烧) / stun(眩晕) / defup(加防)
#       speedup(加速) / drain(吸血) / heal(治疗) / execute(残血斩) / multi(多段)
	{"id":"mio",      "name":"水无月 澪", "ele":"水", "pos":"front", "rar":4, "hp":1280, "atk":168, "def":142, "spd":92,  "ub":"潮汐圣咏", "ubd":"水属性全体伤害并回复己方前卫", "ubt":"heal", "ubv":1.5},
	{"id":"nagi",     "name":"汐见 凪",   "ele":"水", "pos":"back",  "rar":3, "hp":900,  "atk":212, "def":88,  "spd":104, "ub":"深渊回响", "ubd":"对单体造成高额水属性伤害", "ubt":"single", "ubv":2.6},
	{"id":"akane",    "name":"赤羽 茜",   "ele":"火", "pos":"front", "rar":4, "hp":1210, "atk":205, "def":120, "spd":96,  "ub":"绯红炎斩", "ubd":"火属性爆发伤害并附加灼烧", "ubt":"burn", "ubv":2.0},
	{"id":"hina",     "name":"焰崎 阳菜", "ele":"火", "pos":"back",  "rar":3, "hp":880,  "atk":228, "def":82,  "spd":100, "ub":"烈日陨星", "ubd":"对敌方全体造成火属性伤害", "ubt":"aoe", "ubv":1.8},
	{"id":"hayato",   "name":"风见 隼人", "ele":"风", "pos":"front", "rar":3, "hp":1120, "atk":182, "def":112, "spd":118, "ub":"疾风连斩", "ubd":"高速多段风属性攻击", "ubt":"multi", "ubv":0.9},
	{"id":"hayate",   "name":"青叶 疾风", "ele":"风", "pos":"back",  "rar":4, "hp":940,  "atk":214, "def":90,  "spd":126, "ub":"天翔风暴", "ubd":"风属性全体伤害并提升己方速度", "ubt":"speedup", "ubv":1.6},
	{"id":"tetsu",    "name":"岩守 铁平", "ele":"土", "pos":"front", "rar":4, "hp":1560, "atk":150, "def":198, "spd":72,  "ub":"磐石壁垒", "ubd":"大幅提升己方全体防御", "ubt":"defup", "ubv":0.5},
	{"id":"shizuka",  "name":"砂原 静香", "ele":"土", "pos":"back",  "rar":3, "hp":980,  "atk":196, "def":104, "spd":88,  "ub":"地裂冲击", "ubd":"土属性伤害并使敌方眩晕", "ubt":"stun", "ubv":2.0},
	{"id":"shiya",    "name":"白夜 汐月", "ele":"光", "pos":"front", "rar":5, "hp":1340, "atk":198, "def":150, "spd":100, "ub":"星辉恩泽", "ubd":"光属性伤害并回复全队生命", "ubt":"heal", "ubv":1.6},
	{"id":"hikari",   "name":"星野 辉",   "ele":"光", "pos":"back",  "rar":4, "hp":960,  "atk":232, "def":92,  "spd":110, "ub":"极光审判", "ubd":"对单体造成极高光属性伤害", "ubt":"single", "ubv":2.8},
	{"id":"yoru",     "name":"黑羽 夜兰", "ele":"暗", "pos":"front", "rar":5, "hp":1240, "atk":224, "def":128, "spd":108, "ub":"永夜吞噬", "ubd":"暗属性伤害并吸取敌方生命", "ubt":"drain", "ubv":2.2},
	{"id":"kage",     "name":"闇崎 影",   "ele":"暗", "pos":"back",  "rar":4, "hp":920,  "atk":240, "def":86,  "spd":116, "ub":"暗影突袭", "ubd":"对血量最低目标造成致命暗属性伤害", "ubt":"execute", "ubv":2.4},
	# ===== 扩充角色（图库精选立绘，每属性均衡分布） =====
	{"id":"r03", "name":"樱庭 美咲", "ele":"光", "pos":"back",  "rar":5, "hp":1000, "atk":238, "def":100, "spd":112, "ub":"樱华绚烂", "ubd":"光属性全体伤害并提升己方速度", "ubt":"speedup", "ubv":1.5},
	{"id":"r04", "name":"橘 真昼",   "ele":"火", "pos":"front", "rar":4, "hp":1300, "atk":198, "def":132, "spd":94,  "ub":"灼阳之剑", "ubd":"火属性单体伤害并附加灼烧", "ubt":"burn", "ubv":2.1},
	{"id":"r06", "name":"白银 汐",   "ele":"水", "pos":"front", "rar":4, "hp":1340, "atk":172, "def":148, "spd":90,  "ub":"潮汐守望", "ubd":"水属性全体伤害并回复己方", "ubt":"heal", "ubv":1.5},
	{"id":"r07", "name":"霜月 铃",   "ele":"水", "pos":"back",  "rar":5, "hp":960,  "atk":236, "def":96,  "spd":118, "ub":"极寒镜界", "ubd":"水属性单体高伤并眩晕", "ubt":"stun", "ubv":2.4},
	{"id":"r09", "name":"星宫 祈",   "ele":"光", "pos":"back", "rar":5, "hp":1020, "atk":248, "def":98, "spd":120, "ub":"星屑之愿", "ubd":"光属性全体高伤并回复全队", "ubt":"heal", "ubv":1.7},
	{"id":"r10", "name":"苍井 凛",   "ele":"风", "pos":"front", "rar":4, "hp":1180, "atk":190, "def":120, "spd":116, "ub":"苍穹裂斩", "ubd":"风属性多段攻击", "ubt":"multi", "ubv":0.95},
	{"id":"r11", "name":"葵 夏树",   "ele":"火", "pos":"back",  "rar":4, "hp":930,  "atk":226, "def":90,  "spd":106, "ub":"烈日花火", "ubd":"火属性全体伤害", "ubt":"aoe", "ubv":1.9},
	{"id":"r17", "name":"黑猫 艾琳", "ele":"暗", "pos":"front", "rar":4, "hp":1220, "atk":210, "def":126, "spd":104, "ub":"暗夜爪击", "ubd":"暗属性伤害并吸取生命", "ubt":"drain", "ubv":2.2},
	{"id":"r18", "name":"海咲 可怜", "ele":"水", "pos":"back",  "rar":3, "hp":900,  "atk":210, "def":88,  "spd":102, "ub":"潮汐低语", "ubd":"水属性单体伤害", "ubt":"single", "ubv":2.5},
	{"id":"r19", "name":"栗原 千夏", "ele":"土", "pos":"front", "rar":3, "hp":1440, "atk":160, "def":180, "spd":78,  "ub":"磐岩守护", "ubd":"土属性伤害并提升己方防御", "ubt":"defup", "ubv":0.55},
	{"id":"r20", "name":"红莲 由纪", "ele":"火", "pos":"front", "rar":4, "hp":1250, "atk":214, "def":122, "spd":98,  "ub":"绯炎绽放", "ubd":"火属性全体伤害并灼烧", "ubt":"burn", "ubv":1.8},
	{"id":"r23", "name":"猫耳 奈奈", "ele":"光", "pos":"back",  "rar":4, "hp":980,  "atk":228, "def":94,  "spd":114, "ub":"月光猫步", "ubd":"光属性单体高伤", "ubt":"single", "ubv":2.7},
	{"id":"r24", "name":"梦幻 爱丽丝", "ele":"光", "pos":"front", "rar":5, "hp":1300, "atk":220, "def":140, "spd":108, "ub":"梦境庇护", "ubd":"光属性伤害并回复全队生命", "ubt":"heal", "ubv":1.8},
	{"id":"r25", "name":"紫苑 MV",   "ele":"暗", "pos":"back",  "rar":4, "hp":940,  "atk":234, "def":92,  "spd":120, "ub":"紫电突袭", "ubd":"暗属性多段攻击", "ubt":"multi", "ubv":0.9},
	{"id":"r26", "name":"薄荷 翼",   "ele":"风", "pos":"front", "rar":3, "hp":1150, "atk":184, "def":116, "spd":118, "ub":"清风之翼", "ubd":"风属性全体伤害并加速", "ubt":"speedup", "ubv":1.4},
	{"id":"r29", "name":"绯海 露娜", "ele":"水", "pos":"back",  "rar":5, "hp":980,  "atk":242, "def":96,  "spd":116, "ub":"深蓝咏叹", "ubd":"水属性单体极高伤害", "ubt":"single", "ubv":2.9},
	{"id":"r30", "name":"苍穹 艾拉", "ele":"风", "pos":"front", "rar":4, "hp":1200, "atk":196, "def":124, "spd":112, "ub":"天翔斩", "ubd":"风属性伤害并残血斩", "ubt":"execute", "ubv":2.3},
	{"id":"r36", "name":"金发 莉莉", "ele":"光", "pos":"front", "rar":4, "hp":1280, "atk":206, "def":130, "spd":100, "ub":"光辉礼赞", "ubd":"光属性全体伤害", "ubt":"aoe", "ubv":1.8},
	{"id":"r38", "name":"星云 雪",   "ele":"暗", "pos":"back",  "rar":5, "hp":1000, "atk":244, "def":100, "spd":118, "ub":"星云坠击", "ubd":"暗属性全体高伤", "ubt":"aoe", "ubv":2.0},
	{"id":"r39", "name":"冰蓝 塞拉", "ele":"水", "pos":"back",  "rar":4, "hp":950,  "atk":230, "def":92,  "spd":110, "ub":"冰晶牢笼", "ubd":"水属性伤害并眩晕", "ubt":"stun", "ubv":2.0},
	{"id":"r46", "name":"初雪 米娅", "ele":"光", "pos":"front", "rar":4, "hp":1260, "atk":204, "def":132, "spd":102, "ub":"初雪之光", "ubd":"光属性伤害并回复前卫", "ubt":"heal", "ubv":1.5},
	{"id":"r47", "name":"海风 诺亚", "ele":"风", "pos":"back",  "rar":4, "hp":960,  "atk":228, "def":92,  "spd":116, "ub":"海风旋律", "ubd":"风属性多段攻击", "ubt":"multi", "ubv":0.92},
	{"id":"r52", "name":"咖啡 香织", "ele":"土", "pos":"front", "rar":3, "hp":1420, "atk":158, "def":178, "spd":80,  "ub":"大地恩赐", "ubd":"土属性伤害并加防", "ubt":"defup", "ubv":0.5},
	{"id":"r57", "name":"月见 遥",   "ele":"暗", "pos":"front", "rar":3, "hp":1200, "atk":206, "def":118, "spd":100, "ub":"月影斩", "ubd":"暗属性单体伤害", "ubt":"single", "ubv":2.4},
	{"id":"r58", "name":"红帽 小町", "ele":"火", "pos":"back",  "rar":3, "hp":920,  "atk":220, "def":86,  "spd":108, "ub":"赤帽火焰", "ubd":"火属性伤害并灼烧", "ubt":"burn", "ubv":1.9},
	# ===== 本轮新入库立绘（r59~r62） =====
	{"id":"r59", "name":"白石 纱夏", "ele":"风", "pos":"front", "rar":4, "hp":1200, "atk":196, "def":124, "spd":112, "ub":"跃动旋风", "ubd":"风属性多段攻击并加速", "ubt":"speedup", "ubv":1.5},
	{"id":"r60", "name":"金城 凛音", "ele":"火", "pos":"front", "rar":4, "hp":1260, "atk":212, "def":126, "spd":100, "ub":"赤焰斩击", "ubd":"火属性单体伤害并灼烧", "ubt":"burn", "ubv":2.0},
	{"id":"r61", "name":"紫苑 莉莉姆", "ele":"暗", "pos":"back", "rar":5, "hp":960, "atk":244, "def":98, "spd":118, "ub":"幽夜魔奏", "ubd":"暗属性全体高伤", "ubt":"aoe", "ubv":2.0},
	{"id":"r62", "name":"雪城 美羽", "ele":"光", "pos":"back", "rar":4, "hp":980, "atk":230, "def":94, "spd":108, "ub":"暖阳低语", "ubd":"光属性伤害并回复全队", "ubt":"heal", "ubv":1.6},
	# ===== 第3批手机图精选立绘（r63~r74，六属性各前后卫1名） =====
	{"id":"r63", "name":"橘 日向",   "ele":"火", "pos":"front", "rar":4, "hp":1260, "atk":210, "def":128, "spd":102, "ub":"烈阳向日葵", "ubd":"火属性全体伤害并附加灼烧", "ubt":"burn", "ubv":1.9},
	{"id":"r64", "name":"花咲 铃音", "ele":"光", "pos":"back",  "rar":5, "hp":1000, "atk":238, "def":100, "spd":114, "ub":"繁花圣咏", "ubd":"光属性伤害并回复全队生命", "ubt":"heal", "ubv":1.7},
	{"id":"r65", "name":"白鹭 汐",   "ele":"水", "pos":"front", "rar":4, "hp":1320, "atk":180, "def":150, "spd":92,  "ub":"澄澈之盾", "ubd":"水属性伤害并提升己方防御", "ubt":"defup", "ubv":0.55},
	{"id":"r66", "name":"苍井 小鸟", "ele":"风", "pos":"back",  "rar":3, "hp":940,  "atk":220, "def":90,  "spd":120, "ub":"风之轻语", "ubd":"风属性全体伤害并加速", "ubt":"speedup", "ubv":1.5},
	{"id":"r67", "name":"夜见 玛琳", "ele":"暗", "pos":"back",  "rar":4, "hp":960,  "atk":232, "def":94,  "spd":116, "ub":"静夜旋律", "ubd":"暗属性伤害并吸取生命", "ubt":"drain", "ubv":2.2},
	{"id":"r68", "name":"红莲 美咲", "ele":"火", "pos":"back",  "rar":4, "hp":950,  "atk":234, "def":92,  "spd":110, "ub":"绯色焰火", "ubd":"火属性全体伤害", "ubt":"aoe", "ubv":1.9},
	{"id":"r69", "name":"兔月 绫",   "ele":"光", "pos":"front", "rar":5, "hp":1300, "atk":222, "def":142, "spd":106, "ub":"月光跃击", "ubd":"光属性单体极高伤害", "ubt":"single", "ubv":2.8},
	{"id":"r70", "name":"墨鸦 澪",   "ele":"土", "pos":"back",  "rar":3, "hp":1000, "atk":200, "def":110, "spd":86,  "ub":"墨影束缚", "ubd":"土属性伤害并使敌方眩晕", "ubt":"stun", "ubv":2.0},
	{"id":"r71", "name":"炼狱 炎",   "ele":"暗", "pos":"front", "rar":4, "hp":1240, "atk":228, "def":124, "spd":108, "ub":"焚世黑炎", "ubd":"暗属性伤害并残血斩", "ubt":"execute", "ubv":2.4},
	{"id":"r72", "name":"若叶 翠",   "ele":"风", "pos":"front", "rar":4, "hp":1180, "atk":196, "def":122, "spd":114, "ub":"翠风连斩", "ubd":"风属性多段攻击", "ubt":"multi", "ubv":0.92},
	{"id":"r73", "name":"钢铁 艾妲", "ele":"土", "pos":"front", "rar":4, "hp":1520, "atk":160, "def":196, "spd":76,  "ub":"大地铠甲", "ubd":"大幅提升己方全体防御", "ubt":"defup", "ubv":0.55},
	{"id":"r74", "name":"白纱 姬",   "ele":"水", "pos":"back",  "rar":3, "hp":930,  "atk":218, "def":90,  "spd":104, "ub":"水镜祝福", "ubd":"水属性伤害并回复前卫", "ubt":"heal", "ubv":1.5},
]

# 属性克制倍率：克制=1.5，被克=0.75，其余=1.0
func element_multiplier(atk_ele: String, def_ele: String) -> float:
	if atk_ele == def_ele:
		return 1.0
	var cycle := {"火":"风", "风":"土", "土":"水", "水":"火"}
	if cycle.get(atk_ele, "") == def_ele:
		return 1.5
	if cycle.get(def_ele, "") == atk_ele:
		return 0.75
	if (atk_ele == "光" and def_ele == "暗") or (atk_ele == "暗" and def_ele == "光"):
		return 1.5
	return 1.0

func get_char(id: String) -> Dictionary:
	for c in CHARACTERS:
		if c.id == id:
			return c
	return {}

func chars_by_rarity(rar: int) -> Array:
	var out := []
	for c in CHARACTERS:
		if c.rar == rar:
			out.append(c)
	return out

# 抽卡权重
const RARITY_WEIGHT := {3: 74, 4: 23, 5: 3}

# 养成后的实际战斗数值：编队详情与战斗结算共用同一公式
func effective_stats(id: String) -> Dictionary:
	var c := get_char(id)
	if c.is_empty():
		return {}
	var lv: int = mini(SaveManager.level_of(id), SaveManager.MAX_LV)
	var st: int = mini(SaveManager.star_of(id), SaveManager.MAX_STAR)
	var eq: int = mini(int(SaveManager.data.get("equip", {}).get(id, 0)), SaveManager.MAX_EQ)
	var bond: int = mini(int(SaveManager.data.get("bond", {}).get(id, 0)), SaveManager.MAX_BOND)
	var scale: float = 1.0 + float(lv - 1) * 0.06 + float(st - 1) * 0.10 + float(eq) * 0.05 + float(bond) * 0.015
	return {
		"hp": int(float(c.hp) * scale),
		"atk": int(float(c.atk) * scale),
		"def": int(float(c.def) * scale),
		"spd": int(c.spd),
		"scale": scale,
	}
