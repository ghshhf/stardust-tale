extends Control

# ===== 本地 AI 剧情生成器 =====
# 按 章节/角色/场景/冲突 现编对白，零成本离线；带分支选项影响数值与战斗

var chapter: int = 1
var step: int = 0
var lines: Array[Dictionary] = []
var speaker_label: Label
var text_label: Label
var choices_box: VBoxContainer
var portrait_panel: PanelContainer

const SCENES := [
	"夜幕降临的星屑港，海风裹着咸味掠过灯柱",
	"废弃的观测台里，星图正无声地转动",
	"学园中庭，樱花在午后的光里缓缓飘落",
	"临界裂隙边缘，空间像水面一样泛起涟漪",
	"王座大厅，破碎的穹顶漏下冷白色的星光",
]
const CONFLICTS := [
	"沉睡的星核突然发出不稳定的脉动",
	"一支陌生的舰队封锁了港口",
	"失踪的同伴留下了一段残缺的讯息",
	"裂缝中涌出了不属于这个世界的影子",
	"守护者提出了难以接受的条件",
]

func _ready():
	UIUtil.apply_theme(self, 20)
	UIUtil.add_starfield(self)
	chapter = int(SaveManager.data.get("chapter", 1))

	# 标题（固定坐标，1280x720 视口）
	var title := UIUtil.make_title("第 %d 章 · 星屑物语" % chapter)
	title.position = Vector2(300, 22)
	title.custom_minimum_size = Vector2(680, 76)
	add_child(title)

	# 立绘面板（左侧固定位置）：透明容器，直接放角色立绘
	portrait_panel = PanelContainer.new()
	portrait_panel.position = Vector2(48, 90)
	portrait_panel.custom_minimum_size = Vector2(360, 470)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0,0,0,0)
	portrait_panel.add_theme_stylebox_override("panel", psb)
	add_child(portrait_panel)

	# 对话框（右侧固定位置）
	var dlg := UIUtil.make_panel(Color(0.06,0.08,0.16,0.95))
	dlg.position = Vector2(440, 120)
	dlg.custom_minimum_size = Vector2(790, 430)
	add_child(dlg)
	var vb := VBoxContainer.new()
	dlg.add_child(vb)

	speaker_label = UIUtil.make_label("", 24, Color(0.98,0.85,0.5))
	vb.add_child(speaker_label)
	text_label = UIUtil.make_label("", 19, Color(0.92,0.95,1.0))
	text_label.custom_minimum_size = Vector2(730, 190)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(text_label)
	choices_box = VBoxContainer.new()
	vb.add_child(choices_box)

	# 返回按钮（左下固定，永远可见）
	UIUtil.add_back_button(self)

	# 继续按钮（右下固定）
	var next := UIUtil.make_button("继续 ▸", Vector2(170, 52), Color(0.55,0.75,0.98))
	next.position = Vector2(1080, 636)
	next.name = "NextBtn"
	next.pressed.connect(func(): _advance())
	add_child(next)

	_generate_story()

func _generate_story():
	lines.clear()
	var scene = SCENES[(chapter - 1) % SCENES.size()]
	var conflict = CONFLICTS[(chapter - 1) % CONFLICTS.size()]
	var owned: Array = SaveManager.data.get("owned", [])
	var lead = GameData.get_char(owned[0] if owned.size()>0 else "mio")
	var second = GameData.get_char(owned[1] if owned.size()>1 else "akane")

	lines.append({"who":"旁白", "text":scene + "。" + conflict + "。"})
	lines.append({"who":lead.name, "text":"「不对劲……这股波动，和之前那次完全不同。」"})
	lines.append({"who":second.name, "text":"「别擅自行动。先确认周围有没有敌人。」"})
	lines.append({"who":"旁白", "text":"就在这时，影子从裂隙里爬了出来，发出低低的嘶鸣。"})
	lines.append({"who":lead.name, "text":"「来了。全体，准备战斗！」"})
	step = 0
	_show_line()

func _show_line():
	if step >= lines.size():
		_show_choices()
		return
	var l = lines[step]
	speaker_label.text = l.who
	text_label.text = l.text
	var next = get_node_or_null("NextBtn")
	if next: next.visible = true
	for ch in portrait_panel.get_children():
		ch.queue_free()
	# 说话人立绘：按名字反查角色 id，旁白显示主角
	var role_id := ""
	for c in GameData.CHARACTERS:
		if c.name == l.who:
			role_id = c.id
			break
	if role_id == "":
		var owned: Array = SaveManager.data.get("owned", [])
		role_id = owned[0] if owned.size() > 0 else "mio"
	var pic := UIUtil.make_portrait(role_id, Vector2(340, 440))
	portrait_panel.add_child(pic)
	var tag := UIUtil.make_label("— 第 %d 章 · %s —" % [chapter, l.who], 15, Color(0.86,0.90,1.0))
	tag.position = Vector2(70, 452)
	portrait_panel.add_child(tag)

func _advance():
	step += 1
	_show_line()

func _show_choices():
	speaker_label.text = "选择"
	text_label.text = "面对眼前的危机，你将如何应对？"
	var next = get_node_or_null("NextBtn")
	if next: next.visible = false
	for ch in choices_box.get_children():
		ch.queue_free()
	var opts := [
		{"t":"正面迎击（获得额外星石）", "gem":200, "win":true},
		{"t":"迂回侦察（获得额外碎片）", "shard":15, "win":true},
		{"t":"暂且撤退（下次再战）", "gem":0, "win":false},
	]
	for o in opts:
		var b := UIUtil.make_button(o.t, Vector2(620, 48))
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func(): _choose(o))
		choices_box.add_child(b)

func _choose(o: Dictionary):
	SaveManager.data.gem = int(SaveManager.data.get("gem",0)) + int(o.get("gem",0))
	SaveManager.data.shard = int(SaveManager.data.get("shard",0)) + int(o.get("shard",0))
	if bool(o.get("win", false)):
		SaveManager.data.chapter = int(SaveManager.data.get("chapter",1)) + 1
	SaveManager.save_game()
	if bool(o.get("win", false)):
		text_label.text = "你的选择带来了转机。主线推进到第 %d 章，接下来进入战斗！" % SaveManager.data.chapter
		for ch in choices_box.get_children(): ch.queue_free()
		var go := UIUtil.make_button("进入战斗 ▸", Vector2(240,50), Color(0.98,0.82,0.45))
		go.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/battle.tscn"))
		choices_box.add_child(go)
	else:
		text_label.text = "你选择暂时撤退，保存实力。可以随时再来。"
