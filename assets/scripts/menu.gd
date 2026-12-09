extends Control
## 메인 메뉴: 이어하기(저장이 있을 때) / 시작 / 설정 / 최고 웨이브 / 종료 (기획서 7.4, 9.1)

var continue_button: Button
var settings_button: Button
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	var title: Label = Label.new()
	title.text = "BiomeDefender"
	title.add_theme_font_size_override("font_size", 24) # 도트 글꼴 한 칸(12)의 배수
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(title)
	var best: Label = Label.new()
	best.text = "최고 웨이브: %s" % (str(SaveManager.best_wave) if SaveManager.best_wave > 0 else "-")
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(best)
	continue_button = _button("이어하기", continue_run)
	continue_button.visible = SaveManager.has_run()
	_button("시작", func() -> void: get_tree().change_scene_to_file("res://assets/scenes/main.tscn"))
	settings_button = _button("설정", open_settings)
	_button("종료", get_tree().quit)
	add_child(_box)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _button(text: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 32)
	b.pressed.connect(cb)
	_box.add_child(b)
	return b


## 저장한 판을 불러온다: main이 GameState.load_on_start를 보고 이어서 시작한다 (기획서 7.4)
func continue_run() -> void:
	GameState.load_on_start = true
	get_tree().change_scene_to_file("res://assets/scenes/main.tscn")


func open_settings() -> SettingsPanel:
	_box.visible = false
	var p: SettingsPanel = SettingsPanel.new()
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.closed.connect(func() -> void: _box.visible = true)
	return p
