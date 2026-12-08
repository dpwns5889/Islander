extends Node
## 오토로드: 최고 웨이브 기록(save.json), 판 1칸 저장(run.json), 설정(settings.json) (기획서 7.4, 7.5)

const PATH: String = "user://save.json"
const RUN_PATH: String = "user://run.json"
const SETTINGS_PATH: String = "user://settings.json"
const RUN_FORMAT: int = 2 ## 판 저장 형식 번호. 다르면 무시한다 (2: 0.2.33 분대 삭제)
const WINDOW_SIZE: Vector2i = Vector2i(1600, 900) ## 전체화면을 끌 때의 창 크기
var best_wave: int = 0
var run_path: String = RUN_PATH ## 점검 스크립트는 다른 파일로 바꿔 실제 저장을 건드리지 않는다
var settings: Dictionary = {"bgm": 1.0, "sfx": 1.0, "fullscreen": true}


func _ready() -> void:
	var d: Variant = _read(PATH)
	if d is Dictionary:
		best_wave = int(d.get("best_wave", 0))
	var st: Variant = _read(SETTINGS_PATH)
	if st is Dictionary:
		for k in settings:
			if st.has(k):
				settings[k] = st[k]
	apply_settings()


## 더 높은 웨이브면 갱신하고 저장한다. 갱신했으면 true
func record(wave: int) -> bool:
	if wave <= best_wave:
		return false
	best_wave = wave
	_write(PATH, {"best_wave": best_wave})
	return true


## ---- 설정 (기획서 7.4) ----
func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	_write(SETTINGS_PATH, settings)
	apply_settings()


func apply_settings() -> void:
	AudioManager.set_volume("BGM", float(settings["bgm"]))
	AudioManager.set_volume("SFX", float(settings["sfx"]))
	if DisplayServer.get_name() == "headless":
		return
	var full: bool = bool(settings["fullscreen"])
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if full and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not full and mode != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(WINDOW_SIZE)
		var screen: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		DisplayServer.window_set_position(screen.position + (screen.size - WINDOW_SIZE) / 2)


## ---- 판 1칸 저장 (기획서 7.4) ----
## 불러올 수 있는 저장이 있는지 (형식 번호까지 맞아야 한다)
func has_run() -> bool:
	return not read_run().is_empty()


## 형식이 맞는 저장 내용, 없거나 깨졌으면 빈 사전
func read_run() -> Dictionary:
	var d: Variant = _read(run_path)
	if d is Dictionary and int(d.get("format", -1)) == RUN_FORMAT:
		return d
	return {}


func write_run(d: Dictionary) -> bool:
	d["format"] = RUN_FORMAT
	return _write(run_path, d)


func delete_run() -> void:
	if FileAccess.file_exists(run_path):
		DirAccess.remove_absolute(run_path)


func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _write(path: String, d: Dictionary) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "", true, true)) # 소수를 잘라 먹지 않게 full_precision
	return true
