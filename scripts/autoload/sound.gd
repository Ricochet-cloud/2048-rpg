extends Node
## 배경음·효과음. 파일은 assets/sound/<이름>.(ogg|wav|mp3). 파일이 없으면 조용히 넘어가요.

const DIR := "res://assets/sound/"
const EXT := ["ogg", "wav", "mp3"]

var bgm: AudioStreamPlayer
var bgm_name := ""
var _sfx: Array = []
var _cache := {}


func _ready() -> void:
	bgm = AudioStreamPlayer.new()
	bgm.volume_db = -8.0
	add_child(bgm)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx.append(p)


func _find(n: String) -> AudioStream:
	if not _cache.has(n):
		_cache[n] = null
		for e in EXT:
			var path: String = DIR + n + "." + e
			if ResourceLoader.exists(path):
				_cache[n] = load(path)
				break
	return _cache[n]


func play_bgm(n: String) -> void:
	if n == bgm_name:
		return
	bgm_name = n
	var s := _find(n)
	if s == null:
		bgm.stop()
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	bgm.stream = s
	bgm.play()


func sfx(n: String, vol_db := 0.0) -> void:
	var s := _find(n)
	if s == null:
		return
	for p in _sfx:
		if not p.playing:
			p.stream = s
			p.volume_db = vol_db
			p.play()
			return
