extends Node

# ===== 章节剧情数据 =====
# 每章：title 标题 / scene 场景key / lines 对话 / choices 分支
# scene 对应 assets/backgrounds/bg_<scene>.png
# line: who=说话人, text=对白, emo=立绘情绪(可选)
# choice: text 选项, gem/shard 奖励, next 是否推进章节, flag 记录标记

const CHAPTERS := [
	{
		"title": "序章 · 星屑港的夜",
		"scene": "harbor",
		"lines": [
			{"who":"旁白", "text":"夜幕降临星屑港，海风裹着咸味掠过灯柱。你站在码头，看着一艘无人飞船缓缓靠岸。"},
			{"who":"水无月 澪", "text":"「……又来了。每隔十七年，这艘船就会带回同样的东西。」", "emo":"serious"},
			{"who":"赤羽 茜", "text":"「澪，你认识它？这船舱里到底是什么？」"},
			{"who":"水无月 澪", "text":"「星核。沉睡在港口地下的那块碎片，正在苏醒。」"},
			{"who":"旁白", "text":"话音未落，码头的水面泛起不自然的涟漪，一道影子从船舱里爬了出来。"},
			{"who":"赤羽 茜", "text":"「来了！全体，准备战斗！」"},
		],
		"choices": [
			{"text":"正面迎击（获得额外星石）", "gem":200, "shard":0, "next":true, "flag":"brave"},
			{"text":"先掩护澪观察星核（获得碎片）", "gem":0, "shard":15, "next":true, "flag":"cautious"},
			{"text":"暂时撤退，从长计议", "gem":0, "shard":0, "next":false, "flag":"retreat"},
		],
	},
	{
		"title": "第一章 · 观星台的秘密",
		"scene": "observatory",
		"lines": [
			{"who":"旁白", "text":"废弃的观测台里，星图正无声地转动。灰尘在月光里悬浮，像一群微小的星屑。"},
			{"who":"星野 辉", "text":"「这块星图上标的位置，和星核的脉动完全吻合。有人早就知道它会醒。」"},
			{"who":"白夜 汐月", "text":"「知道，并且等了十七年。我们恐怕只是被安排好的一枚棋子。」"},
			{"who":"星野 辉", "text":"「那我们就做一枚会反抗的棋子。」"},
			{"who":"旁白", "text":"星图骤然加速旋转，投影在地面上的光路指向一道隐藏的阶梯。"},
			{"who":"白夜 汐月", "text":"「……下面有东西在等我们。」"},
		],
		"choices": [
			{"text":"立刻下阶梯探查（星石+250）", "gem":250, "shard":0, "next":true, "flag":"explore"},
			{"text":"先记录星图再行动（碎片+20）", "gem":0, "shard":20, "next":true, "flag":"record"},
			{"text":"转身离开，不涉险", "gem":0, "shard":0, "next":false, "flag":"leave"},
		],
	},
	{
		"title": "第二章 · 樱色午后",
		"scene": "academy",
		"lines": [
			{"who":"旁白", "text":"学园中庭，樱花在午后的光里缓缓飘落。这里远离港口的骚动，仿佛另一个世界。"},
			{"who":"焰崎 阳菜", "text":"「难得能喘口气。你们说，打完之后想做什么？」"},
			{"who":"青叶 疾风", "text":"「回去睡三天三夜。」"},
			{"who":"焰崎 阳菜", "text":"「就知道你会这么说……」"},
			{"who":"旁白", "text":"一片樱花落在阳菜肩头，她忽然沉默了。远处的钟声敲了三下，中庭的影子开始扭曲。"},
			{"who":"焰崎 阳菜", "text":"「……它追到这里来了。」"},
		],
		"choices": [
			{"text":"守住中庭，保护学园（星石+250）", "gem":250, "shard":0, "next":true, "flag":"protect"},
			{"text":"引导影子离开学园（碎片+20）", "gem":0, "shard":20, "next":true, "flag":"lure"},
			{"text":"躲进教学楼拖延时间", "gem":0, "shard":0, "next":false, "flag":"hide"},
		],
	},
	{
		"title": "第三章 · 裂隙之影",
		"scene": "rift",
		"lines": [
			{"who":"旁白", "text":"临界裂隙边缘，空间像水面一样泛起涟漪。空气里飘着不属于这个世界的低语。"},
			{"who":"黑羽 夜兰", "text":"「别听那些声音。它们会顺着你的记忆往里钻。」"},
			{"who":"闇崎 影", "text":"「你倒是很懂。」"},
			{"who":"黑羽 夜兰", "text":"「因为我试过。」"},
			{"who":"旁白", "text":"裂隙猛地张开，一只由碎片拼成的手探了出来，指向夜兰。"},
			{"who":"闇崎 影", "text":"「它认识你。先撤，我来断后。」"},
		],
		"choices": [
			{"text":"和夜兰一起正面迎战（星石+300）", "gem":300, "shard":0, "next":true, "flag":"fight"},
			{"text":"掩护影断后，全队后撤（碎片+25）", "gem":0, "shard":25, "next":true, "flag":"cover"},
			{"text":"观望裂隙的动静", "gem":0, "shard":0, "next":false, "flag":"watch"},
		],
	},
	{
		"title": "第四章 · 破碎王座",
		"scene": "throne",
		"lines": [
			{"who":"旁白", "text":"王座大厅，破碎的穹顶漏下冷白色的星光。王座上坐着一个与你一模一样的身影。"},
			{"who":"？？？", "text":"「你终于来了。我等了十七年，就是为了再见到我自己。」"},
			{"who":"白夜 汐月", "text":"「这不是你的敌人，这是……未来的你。」"},
			{"who":"？？？", "text":"「星核不会拯救任何人。它只会重来一遍，让所有人再失去一次。」"},
			{"who":"旁白", "text":"星核在王座脚下剧烈脉动，整个大厅开始崩塌。"},
			{"who":"白夜 汐月", "text":"「那我们就证明它错了。」"},
		],
		"choices": [
			{"text":"打碎星核，斩断循环（星石+400）", "gem":400, "shard":0, "next":true, "flag":"break"},
			{"text":"先听对方说完（碎片+30）", "gem":0, "shard":30, "next":true, "flag":"listen"},
			{"text":"后退，暂避锋芒", "gem":0, "shard":0, "next":false, "flag":"fallback"},
		],
	},
	{
		"title": "第五章 · 归港",
		"scene": "harbor",
		"lines": [
			{"who":"旁白", "text":"星屑港恢复了平静。海面上的灯影摇曳，仿佛那场骚动从未发生。"},
			{"who":"水无月 澪", "text":"「星核安静下来了。但安静不是结束，只是休眠。」"},
			{"who":"赤羽 茜", "text":"「那就等它下一次醒来。反正我们有的是时间。」"},
			{"who":"水无月 澪", "text":"「……你倒是乐观。」"},
			{"who":"旁白", "text":"远处，那艘无人飞船再次浮现，船舱里亮起新的光。"},
			{"who":"赤羽 茜", "text":"「看来，还没完呢。」"},
		],
		"choices": [
			{"text":"登船，追查源头（星石+400）", "gem":400, "shard":0, "next":true, "flag":"board"},
			{"text":"留在港口，加强戒备（碎片+30）", "gem":0, "shard":30, "next":true, "flag":"guard"},
			{"text":"先休息，改日再议", "gem":0, "shard":0, "next":false, "flag":"rest"},
		],
	},
	{
		"title": "第六章 · 星图之外",
		"scene": "observatory",
		"lines": [
			{"who":"旁白", "text":"观测台的星图被重新点亮，但这一次，多出了一颗从未见过的星。"},
			{"who":"星野 辉", "text":"「这颗星不在任何已知星表里。它在……向我们发送信号。」"},
			{"who":"白夜 汐月", "text":"「解码了吗？」"},
			{"who":"星野 辉", "text":"「只有一句：'别让它落地。'」"},
			{"who":"旁白", "text":"那颗星突然变亮，拖着尾焰坠向港口方向。"},
			{"who":"白夜 汐月", "text":"「拦截它。」"},
		],
		"choices": [
			{"text":"全队升空拦截（星石+450）", "gem":450, "shard":0, "next":true, "flag":"intercept"},
			{"text":"分析信号来源（碎片+35）", "gem":0, "shard":35, "next":true, "flag":"analyze"},
			{"text":"记录坐标，按兵不动", "gem":0, "shard":0, "next":false, "flag":"wait"},
		],
	},
	{
		"title": "第七章 · 坠星之夜",
		"scene": "rift",
		"lines": [
			{"who":"旁白", "text":"那颗星坠落在裂隙中心，撞出一圈扩散的光环。光环所过之处，空间纷纷碎裂。"},
			{"who":"黑羽 夜兰", "text":"「这次的东西不一样。它不是影子，是活的。」"},
			{"who":"闇崎 影", "text":"「活的更好。活着的东西，就能被杀死。」"},
			{"who":"黑羽 夜兰", "text":"「……你今天话很多。」"},
			{"who":"旁白", "text":"光环中央裂开一道口子，一个庞大的轮廓缓缓站起。"},
			{"who":"闇崎 影", "text":"「上吧。这次别想断后了。」"},
		],
		"choices": [
			{"text":"合力击碎坠星（星石+500）", "gem":500, "shard":0, "next":true, "flag":"smash"},
			{"text":"用星核波动反制（碎片+40）", "gem":0, "shard":40, "next":true, "flag":"counter"},
			{"text":"撤离裂隙区域", "gem":0, "shard":0, "next":false, "flag":"escape"},
		],
	},
	{
		"title": "第八章 · 真相的碎片",
		"scene": "crystal",
		"lines": [
			{"who":"旁白", "text":"破碎王座再次出现，但这一次，王座是空的。地上散落着无数记忆的碎片。"},
			{"who":"？？？", "text":"「你每次选择，都会留下一块碎片。这些，全是你的。」"},
			{"who":"白夜 汐月", "text":"「所以循环的不是星核，是我们自己。」"},
			{"who":"？？？", "text":"「现在你明白了。那么，还要再来一次吗？」"},
			{"who":"旁白", "text":"碎片开始汇聚，组成一条通往星核的路。"},
			{"who":"白夜 汐月", "text":"「这一次，换我走。」"},
		],
		"choices": [
			{"text":"踏上通往星核的路（星石+500）", "gem":500, "shard":0, "next":true, "flag":"walk"},
			{"text":"拾起一块记忆碎片（碎片+45）", "gem":0, "shard":45, "next":true, "flag":"memory"},
			{"text":"拒绝，转身离开", "gem":0, "shard":0, "next":false, "flag":"refuse"},
		],
	},
	{
		"title": "终章 · 星屑的黎明",
		"scene": "harbor",
		"lines": [
			{"who":"旁白", "text":"星屑港迎来久违的黎明。海平线上，第一缕阳光穿过云层。"},
			{"who":"水无月 澪", "text":"「星核消失了。这一次，是真的消失了。」"},
			{"who":"赤羽 茜", "text":"「那我们赢了？」"},
			{"who":"水无月 澪", "text":"「我们只是做了一个不同的选择。能不能算赢，得看接下来怎么活。」"},
			{"who":"旁白", "text":"众人沉默片刻，随后不约而同地笑了。码头上，飞船的影子渐渐淡去。"},
			{"who":"全体", "text":"「走吧，回家。」"},
		],
		"choices": [
			{"text":"迎接黎明（星石+1000）", "gem":1000, "shard":0, "next":true, "flag":"dawn"},
			{"text":"珍藏这段旅程（碎片+60）", "gem":0, "shard":60, "next":true, "flag":"treasure"},
			{"text":"再看一眼港口", "gem":0, "shard":0, "next":false, "flag":"look"},
		],
	},
]

# ===== 章节关卡：固定敌人阵容 + 难度 + 奖励 =====
# 每章 5 名敌人 id（前3后2），diff 为属性倍率，奖=星石/金币/碎片/材料
# 未列出的章用通用档，保证 10 章都有对应关卡
const BATTLES := {
	1: {"enemies": ["akane", "hina", "hayato", "nagi", "shizuka"], "diff": 0.85, "gem": 300, "gold": 1500, "shard": 10, "material": 8, "name": "星屑港 · 暗影初现"},
	2: {"enemies": ["nagi", "r18", "tetsu", "r52", "shizuka"], "diff": 0.95, "gem": 350, "gold": 1800, "shard": 12, "material": 9, "name": "观星台 · 星图守卫"},
	3: {"enemies": ["hina", "r11", "r58", "r06", "r39"], "diff": 1.05, "gem": 400, "gold": 2000, "shard": 14, "material": 10, "name": "樱色中庭 · 扭曲之影"},
	4: {"enemies": ["yoru", "kage", "r17", "r25", "r38"], "diff": 1.15, "gem": 450, "gold": 2200, "shard": 16, "material": 12, "name": "裂隙 · 记忆低语"},
	5: {"enemies": ["tetsu", "r19", "r52", "r24", "r46"], "diff": 1.25, "gem": 500, "gold": 2500, "shard": 18, "material": 13, "name": "破碎王座 · 石之守卫"},
	6: {"enemies": ["shiya", "r03", "r36", "r09", "r23"], "diff": 1.35, "gem": 550, "gold": 2800, "shard": 20, "material": 14, "name": "星辉阶梯 · 光之试炼"},
	7: {"enemies": ["hayate", "r10", "r26", "r47", "r30"], "diff": 1.45, "gem": 600, "gold": 3000, "shard": 22, "material": 15, "name": "风之回廊 · 疾风试炼"},
	8: {"enemies": ["mio", "r06", "r29", "r07", "r18"], "diff": 1.55, "gem": 650, "gold": 3200, "shard": 24, "material": 16, "name": "水晶洞窟 · 潮汐回响"},
	9: {"enemies": ["akane", "r04", "r20", "r58", "r24"], "diff": 1.65, "gem": 700, "gold": 3500, "shard": 26, "material": 18, "name": "炎之祭坛 · 赤焰审判"},
	10: {"enemies": ["shiya", "yoru", "r09", "r38", "r24"], "diff": 1.8, "gem": 1000, "gold": 5000, "shard": 40, "material": 25, "name": "星核之心 · 最终决战"},
}

func battle_data(ch: int) -> Dictionary:
	if BATTLES.has(ch):
		return BATTLES[ch]
	var keys: Array = BATTLES.keys()
	keys.sort()
	var k: int = int(keys[keys.size() - 1])
	return BATTLES[k]

func chapter_name(ch: int) -> String:
	var b: Dictionary = battle_data(ch)
	return str(b.get("name", "未知关卡"))

func chapter_data(ch: int) -> Dictionary:
	var idx: int = ch - 1
	if idx < 0 or idx >= CHAPTERS.size():
		idx = (idx % CHAPTERS.size() + CHAPTERS.size()) % CHAPTERS.size()
	return CHAPTERS[idx]

func total_chapters() -> int:
	return CHAPTERS.size()
