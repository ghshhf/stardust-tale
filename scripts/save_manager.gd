extends Node

# ===== 存档管理（user:// 本地存档，无需后端） =====
const SAVE_PATH := "user://starlit_save.json"

var data := {}

func _ready():
	load_game()

func default_data() -> Dictionary:
	return {
		"gem": 3000,        # 星石（抽卡）
		"gold": 20000,      # 金币（升级）
		"shard": 40,        # 碎片（升星）
		"material": 10,     # 装备材料
		"owned": ["mio", "akane", "tetsu", "hayato", "shiya", "hikari"],  # 初始 6 名，上阵 5 名全部可见
		"team": ["mio", "akane", "tetsu", "shiya", "hikari"],   # 5 人上阵（前3后2）
		"levels": {},       # id -> 等级
		"stars": {},        # id -> 星级
		"equip": {},        # id -> 装备等级
		"bond": {},         # id -> 好感度
		"chapter": 1,       # 当前章节
		"pity5": 0,         # 5星保底计数
		"pity4": 0,         # 4星保底计数
		"wins": 0,
		"mute": false,      # 音效开关
		"pending_battle": 0,  # 剧情进战斗时写入的章节号
		"cleared": {},      # 章节 -> 首通次数（0/1）
	}

func load_game():
	if not FileAccess.file_exists(SAVE_PATH):
		data = default_data()
		save_game()
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f:
		var txt = f.get_as_text()
		f.close()
		var parsed = JSON.parse_string(txt)
		if typeof(parsed) == TYPE_DICTIONARY:
			data = parsed
			var defaults = default_data()
			for k in defaults.keys():
				if not data.has(k):
					data[k] = defaults[k]
			# 旧档迁移：上阵但不在图鉴中的角色补齐所有权，避免幽灵角色
			for id in data.get("team", []):
				if id not in data.get("owned", []) and not GameData.get_char(str(id)).is_empty():
					data["owned"].append(id)
		else:
			data = default_data()
	else:
		data = default_data()

func save_game():
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
		f.close()

func reset_game():
	data = default_data()
	save_game()

func has_char(id: String) -> bool:
	return id in data.get("owned", [])

func level_of(id: String) -> int:
	return int(data.get("levels", {}).get(id, 1))

func star_of(id: String) -> int:
	return int(data.get("stars", {}).get(id, 1))
