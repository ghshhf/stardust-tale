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
	{"id":"mio",      "name":"水无月 澪", "ele":"水", "pos":"front", "rar":4, "hp":1280, "atk":168, "def":142, "spd":92,  "ub":"潮汐圣咏", "ubd":"水属性大范围伤害并回复己方前卫"},
	{"id":"nagi",     "name":"汐见 凪",   "ele":"水", "pos":"back",  "rar":3, "hp":900,  "atk":212, "def":88,  "spd":104, "ub":"深渊回响", "ubd":"对单体造成高额水属性伤害"},
	{"id":"akane",    "name":"赤羽 茜",   "ele":"火", "pos":"front", "rar":4, "hp":1210, "atk":205, "def":120, "spd":96,  "ub":"绯红炎斩", "ubd":"火属性爆发伤害并附加灼烧"},
	{"id":"hina",     "name":"焰崎 阳菜", "ele":"火", "pos":"back",  "rar":3, "hp":880,  "atk":228, "def":82,  "spd":100, "ub":"烈日陨星", "ubd":"对敌方全体造成火属性伤害"},
	{"id":"hayato",   "name":"风见 隼人", "ele":"风", "pos":"front", "rar":3, "hp":1120, "atk":182, "def":112, "spd":118, "ub":"疾风连斩", "ubd":"高速多段风属性攻击"},
	{"id":"hayate",   "name":"青叶 疾风", "ele":"风", "pos":"back",  "rar":4, "hp":940,  "atk":214, "def":90,  "spd":126, "ub":"天翔风暴", "ubd":"风属性全体伤害并提升己方速度"},
	{"id":"tetsu",    "name":"岩守 铁平", "ele":"土", "pos":"front", "rar":4, "hp":1560, "atk":150, "def":198, "spd":72,  "ub":"磐石壁垒", "ubd":"大幅提升己方全体防御"},
	{"id":"shizuka",  "name":"砂原 静香", "ele":"土", "pos":"back",  "rar":3, "hp":980,  "atk":196, "def":104, "spd":88,  "ub":"地裂冲击", "ubd":"土属性伤害并使敌方眩晕"},
	{"id":"shiya",    "name":"白夜 汐月", "ele":"光", "pos":"front", "rar":5, "hp":1340, "atk":198, "def":150, "spd":100, "ub":"星辉恩泽", "ubd":"光属性伤害并回复全队生命"},
	{"id":"hikari",   "name":"星野 辉",   "ele":"光", "pos":"back",  "rar":4, "hp":960,  "atk":232, "def":92,  "spd":110, "ub":"极光审判", "ubd":"对单体造成极高光属性伤害"},
	{"id":"yoru",     "name":"黑羽 夜兰", "ele":"暗", "pos":"front", "rar":5, "hp":1240, "atk":224, "def":128, "spd":108, "ub":"永夜吞噬", "ubd":"暗属性伤害并吸取敌方生命"},
	{"id":"kage",     "name":"闇崎 影",   "ele":"暗", "pos":"back",  "rar":4, "hp":920,  "atk":240, "def":86,  "spd":116, "ub":"暗影突袭", "ubd":"对血量最低目标造成致命暗属性伤害"},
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
