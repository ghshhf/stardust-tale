extends Control

# ===== 剧情演出：章节数据 + 打字机 + 场景背景 + 说话人立绘 =====

var chapter: int = 1
var step: int = 0
var lines: Array = []
var data: Dictionary = {}
var speaker_label: Label
var text_label: Label
var choices_box: VBoxContainer
var portrait_panel: Control
var bg: TextureRect
var next_btn: Button
var typing: bool = false
var full_text: String = ""

const BRAVE_FLAGS := ["brave", "explore", "protect", "fight", "charge", "dawn", "strike", "advance"]
const CAUTIOUS_FLAGS := ["cautious", "record", "lure", "cover", "treasure", "guard", "observe"]

func _ready():
	UIUtil.apply_theme(self, 20)
	SoundManager.play_bgm("menu")
	chapter = int(SaveManager.data.get("chapter", 1))
	data = StoryData.chapter_data(chapter)

	# 场景背景（铺满，半透明压暗）
	bg = TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var scene_key: String = str(data.get("scene", "harbor"))
	var bp: String = "res://assets/backgrounds/bg_%s.png" % scene_key
	if ResourceLoader.exists(bp):
		bg.texture = load(bp) as Texture2D
		bg.modulate = Color(0.55, 0.58, 0.68)
	add_child(bg)
	UIUtil.add_starfield(self, false)  # 星点叠在背景图之上，不再被完全遮住

	# 标题（章节名，固定坐标）
	var title := UIUtil.make_title(str(data.get("title", "第 %d 章" % chapter)))
	title.position = Vector2(240, 20)
	title.custom_minimum_size = Vector2(800, 70)
	title.add_theme_font_size_override("font_size", 40)
	add_child(title)

	# 立绘区（左侧）
	portrait_panel = Control.new()
	portrait_panel.position = Vector2(48, 110)
	portrait_panel.custom_minimum_size = Vector2(350, 460)
	add_child(portrait_panel)

	# 对话框（右侧）
	var dlg := UIUtil.make_panel(Color(0.05, 0.07, 0.15, 0.92))
	dlg.position = Vector2(430, 130)
	dlg.custom_minimum_size = Vector2(800, 420)
	add_child(dlg)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg.add_child(vb)

	speaker_label = UIUtil.make_label("", 26, Color(0.98, 0.85, 0.5))
	vb.add_child(speaker_label)
	text_label = UIUtil.make_label("", 20, Color(0.92, 0.95, 1.0))
	text_label.custom_minimum_size = Vector2(750, 180)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(text_label)
	choices_box = VBoxContainer.new()
	vb.add_child(choices_box)

	# 返回键
	UIUtil.add_back_button(self)

	# 继续/跳过按钮
	next_btn = UIUtil.make_button("继续 ▸", Vector2(170, 52), Color(0.55, 0.75, 0.98))
	next_btn.position = Vector2(1080, 640)
	next_btn.name = "NextBtn"
	next_btn.pressed.connect(func(): _on_next())
	add_child(next_btn)

	lines = data.get("lines", [])
	step = 0
	_show_line()

func _show_line():
	if step >= lines.size():
		_show_choices()
		return
	var l: Dictionary = lines[step]
	var who: String = str(l.get("who", "旁白"))
	speaker_label.text = who
	full_text = str(l.get("text", ""))
	text_label.text = ""
	typing = true
	next_btn.text = "跳过 ▸"

	# 说话人立绘
	for ch in portrait_panel.get_children():
		ch.queue_free()
	var role_id: String = _role_of(who)
	if role_id == "":
		var owned: Array = SaveManager.data.get("owned", [])
		role_id = str(owned[0]) if owned.size() > 0 else "mio"
	var pic := UIUtil.make_portrait(role_id, Vector2(340, 430))
	var emo: String = str(l.get("emo", ""))
	if emo == "":
		emo = _guess_emo(full_text)
	var tone: Color = Color(1, 1, 1)
	var sz: float = 1.0
	match emo:
		"serious":
			tone = Color(0.78, 0.84, 0.98)
		"angry":
			tone = Color(1.0, 0.72, 0.68)
			sz = 1.03
		"joyful":
			tone = Color(1.0, 0.96, 0.80)
		"shy":
			tone = Color(1.0, 0.80, 0.88)
			sz = 0.97
	if who == "？？？":
		tone = Color(0.55, 0.6, 0.8, 0.7)
	pic.modulate = tone
	pic.scale = Vector2(sz, sz)
	portrait_panel.add_child(pic)
	var tag := UIUtil.make_label("— %s —" % str(data.get("title", "")), 15, Color(0.86, 0.90, 1.0))
	tag.position = Vector2(20, 440)
	portrait_panel.add_child(tag)

func _process(delta: float):
	if typing:
		var shown: int = text_label.text.length()
		if shown < full_text.length():
			# 每帧多打几个字，标点停顿
			var add: int = 2
			var next_char: String = full_text.substr(shown, 1)
			if next_char in ["。", "！", "？", "，", "…"]:
				add = 1
			text_label.text = full_text.substr(0, min(shown + add, full_text.length()))
		else:
			typing = false
			next_btn.text = "继续 ▸"

func _on_next():
	if typing:
		text_label.text = full_text
		typing = false
		next_btn.text = "继续 ▸"
		return
	step += 1
	_show_line()

func _guess_emo(txt: String) -> String:
	if txt.find("……") >= 0 or txt.find("沉默") >= 0:
		return "serious"
	if txt.find("！") >= 0 or txt.find("战") >= 0 or txt.find("怒") >= 0:
		return "angry"
	if txt.find("笑") >= 0 or txt.find("回家") >= 0 or txt.find("久违") >= 0:
		return "joyful"
	return ""

func _role_of(name: String) -> String:
	if name in ["旁白", "？？？", "全体"]:
		return ""
	for c in GameData.CHARACTERS:
		if str(c.name) == name:
			return str(c.id)
	return ""

func _show_choices():
	speaker_label.text = "选择"
	text_label.text = "面对眼前的局面，你将如何应对？"
	next_btn.visible = false
	for ch in choices_box.get_children():
		ch.queue_free()
	var opts: Array = data.get("choices", [])
	for o in opts:
		var od: Dictionary = o
		var b := UIUtil.make_button(str(od.get("text", "")), Vector2(620, 48))
		b.add_theme_font_size_override("font_size", 17)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(620, 48)
		var captured: Dictionary = od
		b.pressed.connect(func(): _choose(captured))
		choices_box.add_child(b)

func _choose(o: Dictionary):
	SaveManager.data.gem = int(SaveManager.data.get("gem", 0)) + int(o.get("gem", 0))
	SaveManager.data.shard = int(SaveManager.data.get("shard", 0)) + int(o.get("shard", 0))
	var flags: Dictionary = SaveManager.data.get("story_flags", {})
	var flag_key: String = str(o.get("flag", ""))
	if flag_key != "":
		flags[flag_key] = true
		SaveManager.data.story_flags = flags
	# 剧情选择转化为战斗加成：进攻类先手，稳健类额外碎片
	var bonus: Dictionary = {"flag": flag_key, "first": false, "shard": 0, "label": "无"}
	if flag_key in BRAVE_FLAGS:
		bonus.first = true
		bonus.label = "先手·开局加速"
	elif flag_key in CAUTIOUS_FLAGS:
		bonus.shard = 15
		bonus.label = "洞察·额外碎片+15"
	SaveManager.data["battle_bonus"] = bonus
	if bool(o.get("next", false)):
		var total: int = StoryData.total_chapters()
		SaveManager.data.chapter = int(SaveManager.data.get("chapter", 1)) + 1
		if int(SaveManager.data.chapter) > total:
			SaveManager.data.chapter = 1
	SaveManager.save_game()
	for ch in choices_box.get_children():
		ch.queue_free()
	if bool(o.get("next", false)):
		speaker_label.text = "剧情推进"
		text_label.text = "你的选择带来了转机。主线推进到第 %d 章。" % int(SaveManager.data.get("chapter", 1))
		var cleared_ch: int = int(SaveManager.data.get("chapter", 1)) - 1
		if cleared_ch < 1:
			cleared_ch = 1
		var go := UIUtil.make_button("进入第%d章战斗 ▸" % cleared_ch, Vector2(260, 50), Color(0.98, 0.82, 0.45))
		go.pressed.connect(func():
			SaveManager.data["pending_battle"] = cleared_ch
			SaveManager.save_game()
			UIUtil.transition_to(self, "res://scenes/battle.tscn"))
		choices_box.add_child(go)
	else:
		speaker_label.text = "暂缓"
		text_label.text = "你选择了观望。剧情停在这一章，可以随时重来。"
		var again := UIUtil.make_button("重温本章", Vector2(200, 50))
		again.pressed.connect(func(): UIUtil.transition_to(self, "res://scenes/story.tscn"))
		choices_box.add_child(again)
