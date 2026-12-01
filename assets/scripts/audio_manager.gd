extends Node
## 오토로드: 효과음·배경음 재생. 효과음은 assets/audio/sfx/<이름>.wav를 SFX 버스로, 배경음은 assets/audio/bgm/<이름>.ogg를 BGM 버스로 (기획서 7.4, 7.5)

const BUSES: Array[String] = ["BGM", "SFX"]
var _bgm: AudioStreamPlayer

var _players: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _last: Dictionary = {} ## 효과음 이름 → 마지막 재생 시각(ms). 같은 소리가 겹쳐 시끄럽지 않게 한다
const MIN_GAP_MS: int = 80


func _ready() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	_bgm = AudioStreamPlayer.new()
	_bgm.bus = "BGM"
	add_child(_bgm)


## 버스 볼륨(0~1)을 바꾼다 (기획서 7.4)
func set_volume(bus: String, v: float) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.0)


## 배경음을 반복 재생한다. 파일이 없으면 false (배경음은 아직 자리만 있다)
func play_bgm(bgm_name: String) -> bool:
	var path: String = "res://assets/audio/bgm/%s.ogg" % bgm_name
	if not ResourceLoader.exists(path):
		return false
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_bgm.stream = stream
	_bgm.play()
	return true


## 재생을 시작했으면 true, 파일이 없으면 false
func play(sfx_name: String) -> bool:
	var path: String = "res://assets/audio/sfx/%s.wav" % sfx_name
	if not _cache.has(sfx_name):
		_cache[sfx_name] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _cache[sfx_name]
	if stream == null:
		return false
	var now: int = Time.get_ticks_msec()
	if now - int(_last.get(sfx_name, -MIN_GAP_MS)) < MIN_GAP_MS:
		return true
	_last[sfx_name] = now
	var player: AudioStreamPlayer = _free_player()
	player.stream = stream
	player.play()
	return true


func _free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	var np: AudioStreamPlayer = AudioStreamPlayer.new()
	np.bus = "SFX"
	add_child(np)
	_players.append(np)
	return np
