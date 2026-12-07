extends Node

# ===== 音效管理：本地 WAV，无联网依赖 =====
const SFX := {
	"click": "res://assets/audio/ui_click.wav",
	"confirm": "res://assets/audio/ui_confirm.wav",
	"deny": "res://assets/audio/ui_deny.wav",
	"attack": "res://assets/audio/battle_attack.wav",
	"crit": "res://assets/audio/battle_crit.wav",
	"ub": "res://assets/audio/battle_ub.wav",
	"heal": "res://assets/audio/battle_heal.wav",
	"win": "res://assets/audio/battle_win.wav",
	"lose": "res://assets/audio/battle_lose.wav",
	"pull": "res://assets/audio/gacha_pull.wav",
	"rare": "res://assets/audio/gacha_rare.wav",
}

var players := {}
var bgm: AudioStreamPlayer
var muted := false
var current_bgm := ""
var _last_play := {}
var bgm_vol := 8
var sfx_vol := 8

func _ready():
	for k in SFX.keys():
		var p := AudioStreamPlayer.new()
		var s: AudioStream = load(SFX[k])
		if s == null:
			continue
		p.stream = s
		p.volume_db = -6.0
		add_child(p)
		players[k] = p
	bgm = AudioStreamPlayer.new()
	bgm.volume_db = -13.0
	add_child(bgm)
	if SaveManager.data.get("mute", false):
		muted = true
	bgm_vol = clampi(int(SaveManager.data.get("bgm_vol", 8)), 0, 10)
	sfx_vol = clampi(int(SaveManager.data.get("sfx_vol", 8)), 0, 10)
	_apply_bgm_vol()

func play(name: String, vol: float = 1.0):
	if muted or not players.has(name):
		return
	if sfx_vol <= 0:
		return
	var now := Time.get_ticks_msec()
	if _last_play.has(name) and now - int(_last_play[name]) < 60:
		return
	_last_play[name] = now
	var p = players[name]
	if p == null:
		return
	if p.playing:
		p.stop()
	p.volume_db = linear_to_db(clampf(vol, 0.01, 1.0)) - 6.0 + _vol_db(sfx_vol)
	p.play()

func play_bgm(name: String):
	if muted:
		return
	var path := "res://assets/audio/bgm_%s.wav" % name
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream == null:
		return
	if bgm.stream == stream and bgm.playing:
		return
	bgm.stream = stream
	bgm.play()
	current_bgm = name

func stop_bgm():
	if bgm:
		bgm.stop()

# 音量 0-10 映射为 dB 偏移：10=0dB，每降 1 档约 -4dB，0 档直接静音
func _vol_db(v: int) -> float:
	if v <= 0:
		return -80.0
	return float(v - 10) * 4.0

func _apply_bgm_vol():
	if bgm:
		bgm.volume_db = -13.0 + _vol_db(bgm_vol)

func set_bgm_vol(v: int):
	bgm_vol = clampi(v, 0, 10)
	SaveManager.data["bgm_vol"] = bgm_vol
	SaveManager.save_game()
	_apply_bgm_vol()

func set_sfx_vol(v: int):
	sfx_vol = clampi(v, 0, 10)
	SaveManager.data["sfx_vol"] = sfx_vol
	SaveManager.save_game()

func set_mute(v: bool):
	muted = v
	SaveManager.data["mute"] = v
	SaveManager.save_game()
	if muted:
		stop_bgm()
		for p in players.values():
			if p:
				p.stop()
	elif current_bgm != "":
		play_bgm(current_bgm)
