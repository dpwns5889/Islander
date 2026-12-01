class_name SettingsPanel
extends PanelContainer
## 설정 창: 배경음·효과음 볼륨, 전체화면. 메인 메뉴와 일시정지 메뉴가 같이 쓴다 (기획서 7.4)

signal closed

var bgm_slider: HSlider
var sfx_slider: HSlider
var fullscreen_check: CheckButton


## 지도 위에 뜨는 창의 불투명한 배경 (건물 패널과 같은 색) (기획서 7.2)
static func solid_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.16, 0.97)
	sb.set_content_margin_all(16)
	return sb


func _ready() -> void:
	add_theme_stylebox_override("panel", solid_style())
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title: Label = Label.new()
	title.text = "설정"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	bgm_slider = _slider(box, "배경음", "bgm")
	sfx_slider = _slider(box, "효과음", "sfx")
	fullscreen_check = CheckButton.new()
	fullscreen_check.text = "전체화면"
	fullscreen_check.button_pressed = bool(SaveManager.settings["fullscreen"])
	fullscreen_check.toggled.connect(func(on: bool) -> void: SaveManager.set_setting("fullscreen", on))
	box.add_child(fullscreen_check)
	var back: Button = Button.new()
	back.text = "닫기"
	back.custom_minimum_size = Vector2(220, 40)
	back.pressed.connect(close)
	box.add_child(back)


func close() -> void:
	closed.emit()
	queue_free()


func _slider(box: VBoxContainer, label: String, key: String) -> HSlider:
	var row: HBoxContainer = HBoxContainer.new()
	var l: Label = Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(80, 0)
	row.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = float(SaveManager.settings[key]) * 100.0
	s.custom_minimum_size = Vector2(220, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct: Label = Label.new()
	pct.text = "%d%%" % int(s.value)
	pct.custom_minimum_size = Vector2(56, 0)
	s.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % int(v)
		SaveManager.set_setting(key, v / 100.0))
	row.add_child(s)
	row.add_child(pct)
	box.add_child(row)
	return s
