extends Node3D
## 시작 위치 고르기와 실시간 진행: 10초 생산 틱, 웨이브 타이머, 일시정지·배속, 건설·연구·수리 (기획서 2장, 3장, 5장)

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var field: Field
var pixel: PixelView
var cursor: MeshInstance3D ## 건설·시작 위치 표시
var build_id: int = 0 ## 건설 모드의 건물 종류, 0이면 건설 모드 아님
var top_panel: PanelContainer
var res_bar: PanelContainer ## 왼쪽 위 자원 패널 (기획서 7.2)
var gold_label: Label
var pop_label: Label ## 인구 "n/m" (기획서 6장)
var wave_label: Label ## 웨이브 패널의 "웨이브 n/30"
var next_wave_label: Label ## 위 가운데 "다음 웨이브: m:ss"
var enemy_row: HBoxContainer ## 다음 웨이브 적 종류 아이콘 ×n
var _enemy_key: String = "" ## enemy_row를 다시 만들지 판단하는 구성 문자열
var log_box: VBoxContainer ## 오른쪽 알림 로그 (기획서 7.2)
var build_tip: PanelContainer ## 건물 버튼 위에 뜨는 설명 칸
var build_tip_label: Label
const HUD_FONT: int = 12 ## HUD 글자 크기(논리 픽셀). 도트 글꼴의 한 칸(12)이라 2배 화면에서 또렷하다 (기획서 7.2)
const HUD_FONT_BIG: int = 12 ## 자원·웨이브 숫자
const HUD_FONT_SMALL: int = 12 ## 보조 설명
const HUD_MARGIN: int = 6
const HUD_ICON: float = 16.0 ## 자원·적 아이콘 크기
const BUILD_ICON: float = 20.0
const CATEGORY_SIZE: float = 28.0 ## 카테고리 아이콘 버튼 한 변
const BUILD_BUTTON: float = 38.0 ## 건물 버튼 한 변
const SIDE_LIFT: float = 84.0 ## 도시 목록을 건설 메뉴와 펼친 줄 위로 올리는 높이
const CATEGORY_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B] ## 건설 카테고리 단축키, CATEGORIES 순서 (기획서 7.2)
const JOB_STAT: Dictionary = {"build": "건설", "upgrade": "레벨업", "evolve": "진화"} ## 공사 취소 환불을 뺄 통계 지출 항목 (기획서 7.6)
const TECH_LINE_COLORS: Array[Color] = [Color(0.45, 0.45, 0.5), Color(1.0, 0.85, 0.25), Color(0.5, 0.9, 0.5)] ## 연구 선: 못 함·할 수 있음·마침 (기획서 5.4)
const LOG_MAX: int = 3 ## 알림 로그에 남기는 개수
const LOG_LIFE: int = 6000 ## 알림이 사라지기까지(밀리초, 실제 시간)
const ENEMY_ICONS: Dictionary = {Balance.U_PIRATE: "pirate", Balance.U_CROSSBOW: "crossbow", Balance.U_AXE: "axe", Balance.U_SHIELD: "shield", Balance.U_CAPTAIN: "captain"}
var build_panel: PanelContainer
var side_panel: PanelContainer
var city_list: VBoxContainer ## 왼쪽 도시 목록: 도시마다 버튼 한 줄, 누르면 카메라가 그 도시로 (기획서 5.3)
var build_buttons: Dictionary = {}
var selected_cell: Vector2i = Vector2i(-1, -1) ## 레벨업 패널에 보이는 건물
var upgrade_panel: PanelContainer
var upgrade_title: Label
var upgrade_effect: Label
var upgrade_button: Button
var repair_button: Button ## 고른 건물·본부 수리 (기획서 5.2.2)
var repair_all_button: Button
var research_panel: PanelContainer
var research_shade: ColorRect ## 연구 창 뒤 화면 전체를 덮어 다른 UI를 누르지 못하게 한다 (기획서 5.4)
var research_buttons: Dictionary = {} ## 연구 id → 버튼
var selected_tech: String = "" ## 연구 창에서 고른 연구 (오른쪽 상세 창에 표시) (기획서 5.4)
var tech_detail: RichTextLabel
var tech_do_button: Button
const TECH_BIG: Vector2 = Vector2(32, 32) ## 핵심 노드 아이콘(마름모) 표시 크기, 그림은 128 (기획서 5.4)
const TECH_SMALL: Vector2 = Vector2(16, 16) ## 작은 노드(◦) 아이콘(네모) 표시 크기, 그림은 64
const TECH_START: Vector2 = Vector2(56, 56) ## 정착에서 깊이 1 노드까지: 가로 가지는 x, 세로 가지는 y
const TECH_STEP: Vector2 = Vector2(48, 44) ## 깊이가 1 늘 때마다 바깥으로
const TECH_SLOT: Vector2 = Vector2(38, 36) ## 나란한 노드 사이: 세로 가지는 x, 가로 가지는 y
const TECH_ZOOM: Vector2 = Vector2(0.6, 3.0) ## 연구 화면 확대 범위
var tech_xy: Dictionary = {} ## 연구 id → 트리 안 가운데 좌표 (정착이 원점)
var tech_view: Control ## 연구 트리를 끌고 확대하는 창
var _tech_drag: bool = false
const TECH_PANEL_MARGIN: Vector2 = Vector2(0.08, 0.1) ## 연구 화면 바깥 여백(화면 비율). 가로 84%·세로 80% 크기 (기획서 5.4)
var tech_lines: Control ## 연구 선행 연결선을 그리는 판
var research_toggle: Button
var status: Label
var wave_button: Button
var speed_button: Button
var category_buttons: Array[Button] = [] ## 건설 메뉴 카테고리 버튼
var dropdown_panel: PanelContainer ## 카테고리를 누르면 위로 펼쳐지는 목록
var dropdown_lists: Array[HBoxContainer] = []
var open_category: int = -1
var npc_next_time: float = -1.0 ## 교역 NPC가 다음에 올 게임 시간, 교역소가 없으면 -1 (기획서 5.6)
var npc_leave_time: float = 0.0 ## 와 있는 NPC가 떠날 게임 시간
var npc_present: bool = false ## 교역 NPC가 와 있는지 (기획서 5.6)
var npc_node: MeshInstance3D = null
var trade_sold: Dictionary = {} ## 이번 방문에서 이미 한 거래 id → true
var trade_button: Button
var trade_panel: PanelContainer
var trade_list: VBoxContainer
var trade_buttons: Dictionary = {} ## "relic" → 유물 구매 버튼 (기획서 5.6)
var relic_bar: HBoxContainer ## 자원바 아래 유물 줄 (기획서 5.7)
var wave_panel: PanelContainer
var wave_info: Label ## 다음 웨이브 적 예고
var battle_speed_index: int = 0
var paused: bool = false ## 스페이스로 일시정지 (기획서 2장)
var pause_button: Button
var game_time: float = 0.0 ## 첫 도시를 세운 뒤 흐른 게임 시간(초). 배속을 따르고 일시정지 중에는 멈춘다
var wave_timer: float = 0.0 ## 다음 웨이브까지 남은 게임 시간(초)
var prod_timer: float = 0.0 ## 다음 생산 틱까지 남은 게임 시간(초)
var last_wave_time: float = -1.0 ## 마지막(30) 웨이브가 온 게임 시간 (승리 안전장치)
var victory_shown: bool = false
var over: bool = false ## 패배해 판이 끝났는지
var repairing: Dictionary = {} ## 수리 중인 건물·도시 칸 → true (5초에 걸쳐 찬다) (기획서 5.2.2)
var layer: CanvasLayer
var battle: Battle = null ## 첫 도시를 세우면 만들어져 판 내내 돈다
var selected_units: Array[Unit] = [] ## 클릭·드래그·숫자키로 고른 아군 유닛 (기획서 6장)
var select_panel: PanelContainer ## 하단 가운데 선택 줄 (기획서 7.2)
var select_label: Label ## 고른 유닛의 병종별 인원
var train_buttons: Dictionary = {} ## "melee"/"ranged"/"naval" → 병영 패널의 생산 버튼
var queue_buttons: Array[Button] = [] ## 병영 패널의 대기열(누르면 취소)
var forge_buttons: Dictionary = {} ## "atk"/"hp" → 대장간 패널의 강화 연구 버튼 (기획서 5.1.2)
var selected_settler: Unit = null ## 좌클릭으로 고른 개척자. 유닛 선택과 둘 중 하나만 (기획서 4장)
var found_button: Button ## 고른 개척자의 "도시 세우기"
var settler_button: Button ## 도시 패널의 개척자 생산·취소
var _tap_n: int = 0 ## 숫자키 두 번 누르기 판정
var minimap_panel: PanelContainer ## 오른쪽 아래 미니맵 (기획서 7.2)
var _lighthouse_seen: Dictionary = {} ## 등대가 이미 알린 해적선 (배마다 한 번) (기획서 5.1.2)
var minimap: TextureRect
var _mini_img: Image
var _mini_terrain: Image ## 지형만 그린 미니맵 바탕 (지형은 판 중에 바뀌지 않는다)
var _explore_timer: float = 0.0
var _tap_time: float = -10.0
## 카메라는 쿼터뷰 하나다 (기획서 7.2)
var _zoom: float = Balance.ZOOM_START ## 휠 줌 배율(작을수록 확대)
var _pitch: float = Balance.COMBAT_PITCH ## 기울기(도)
var _yaw: float = Balance.COMBAT_YAW ## 좌우 회전(도)
var _pan: Vector3 = Vector3.ZERO ## 화면 중앙이 맵 중심에서 옮겨 간 거리
var _press: Vector2 = Vector2.ZERO ## 좌클릭을 누른 자리
var _pressing: bool = false
var _boxing: bool = false ## 좌클릭을 끌어 사각형으로 고르는 중 (놓아도 클릭으로 치지 않는다) (기획서 6장)
var _rotating: bool = false ## 가운데 버튼을 누른 채 끌어 카메라를 돌리는 중 (기획서 7.2)
var select_box: ReferenceRect ## 드래그 선택 사각형
var rally_marker: MeshInstance3D ## 고른 병영의 집결지 깃발
var edge_pan: bool = true ## 화면 가장자리 카메라 이동. 테스트·캡처는 끈다
var _note: String = "": ## 알림. 넣으면 오른쪽 로그에 쌓인다 (기획서 7.2)
	set(v):
		_note = v
		if v != "":
			_log(v)
var _hud_timer: float = 0.0
var _gmats: Dictionary = {}
const UNIT_PICK: float = 14.0 ## 유닛을 클릭으로 고를 때 화면에서 이 거리(논리 픽셀) 안이면 맞힌 것으로 친다
const RELIC_ROW: float = 34.0 ## 유물 줄 높이(칸 30 + 여백) (기획서 5.7)
var sim_seed: int = -1 ## 점검용: 0 이상이면 맵·적 구성 시드를 이 값으로 고정한다 (tests/balance_sim.gd, 기획서 9.2)
var map_seed: int = 0 ## 맵을 만든 시드 (저장하면 이 값으로 맵을 다시 만든다) (기획서 7.4)
var saved_time: float = 0.0 ## 마지막으로 저장한(또는 불러온) 때의 게임 시간
var pause_menu: PanelContainer = null ## Esc 일시정지 메뉴 (기획서 7.4)
var _paused_before: bool = false ## 메뉴를 열기 전의 일시정지 상태


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED # 게임 중에는 마우스가 창 밖으로 나가지 않는다 (기획서 7.2)
	get_tree().auto_accept_quit = false # 창 닫기는 _notification에서 묻는다 (기획서 7.4)
	rng.randomize()
	if sim_seed >= 0: # 밸런스 시뮬레이션: 같은 시드면 같은 맵·적 구성 (기획서 9.2)
		rng.seed = sim_seed
	GameState.reset()
	if sim_seed >= 0:
		GameState.run_seed = sim_seed
	_build_world()
	var saved: Dictionary = SaveManager.read_run() if GameState.load_on_start else {} # 메인 메뉴의 이어하기 (기획서 7.4)
	GameState.load_on_start = false
	if saved.is_empty():
		map_seed = rng.randi()
		field.generate_map(map_seed)
	else:
		RunSave.restore_map(self, saved)
	_build_ui()
	GameState.changed.connect(_refresh_hud)
	if saved.is_empty():
		_begin()
	else:
		_resume(saved)


func _build_world() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.15, 0.25)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.5
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-70, -30, 0)
	add_child(sun)
	pixel = PixelView.new() # 3D를 낮은 해상도로 그려 도트처럼 보이게 한다 (기획서 7.2)
	add_child(pixel)
	field = Field.new()
	field.territory_enabled = true
	field.relics = GameState.relics # 같은 배열을 함께 본다 (기획서 5.7)
	field.techs = GameState.researched
	add_child(field)
	cursor = MeshInstance3D.new()
	var cm: BoxMesh = BoxMesh.new()
	cm.size = Vector3(0.9, 0.1, 0.9)
	cursor.mesh = cm
	cursor.visible = false
	add_child(cursor)
	rally_marker = MeshInstance3D.new() # 집결지 깃발: 가는 막대 (기획서 6장)
	var fm: BoxMesh = BoxMesh.new()
	fm.size = Vector3(0.06, 0.6, 0.06)
	rally_marker.mesh = fm
	rally_marker.material_override = Toon.material(Color(1.0, 0.85, 0.2))
	rally_marker.visible = false
	add_child(rally_marker)
	_update_camera()


func _build_ui() -> void:
	layer = CanvasLayer.new()
	add_child(layer)
	# HUD 배치는 ref/UI_ref.png를 따른다 (기획서 7.2)
	var hud_theme: Theme = Theme.new()
	hud_theme.default_font_size = HUD_FONT
	# 왼쪽 위: 자원 패널 → 웨이브 패널 → 유물 줄
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.theme = hud_theme
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(left_col)
	left_col.position = Vector2(HUD_MARGIN, HUD_MARGIN)
	var res_box: VBoxContainer = VBoxContainer.new()
	res_box.add_theme_constant_override("separation", 2)
	gold_label = _icon_row(res_box, "gold")
	pop_label = _icon_row(res_box, "pop")
	res_bar = PanelContainer.new()
	res_bar.add_child(res_box)
	res_bar.visible = false
	left_col.add_child(res_bar)
	var top: VBoxContainer = VBoxContainer.new()
	wave_label = Label.new()
	wave_label.add_theme_font_size_override("font_size", HUD_FONT_BIG)
	top.add_child(wave_label)
	var row: HBoxContainer = HBoxContainer.new()
	wave_button = Button.new()
	wave_button.tooltip_text = "다음 웨이브를 앞당겨 부르고 남은 시간만큼 골드를 받습니다"
	wave_button.pressed.connect(call_wave)
	row.add_child(wave_button)
	pause_button = Button.new()
	pause_button.tooltip_text = "일시정지 (Space)"
	pause_button.pressed.connect(toggle_pause)
	row.add_child(pause_button)
	speed_button = Button.new()
	speed_button.pressed.connect(cycle_speed)
	speed_button.text = "배속 x1"
	row.add_child(speed_button)
	top.add_child(row)
	trade_button = Button.new()
	trade_button.text = "교역 NPC 방문!"
	trade_button.modulate = Color(1.0, 0.9, 0.4)
	trade_button.visible = false
	trade_button.pressed.connect(_toggle_trade)
	top.add_child(trade_button)
	status = Label.new() # 조작 안내 (알림은 오른쪽 로그로)
	status.add_theme_font_size_override("font_size", HUD_FONT_SMALL)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(180, 0)
	top.add_child(status)
	top_panel = PanelContainer.new()
	top_panel.add_child(top)
	left_col.add_child(top_panel)
	relic_bar = HBoxContainer.new() # 유물이 없어도 자리는 비워 둔다 (기획서 5.7)
	relic_bar.add_theme_constant_override("separation", 4)
	relic_bar.custom_minimum_size = Vector2(0, RELIC_ROW - 4.0)
	left_col.add_child(relic_bar)
	# 위 가운데: 다음 웨이브 (기획서 6장, 7.2)
	var wbox: VBoxContainer = VBoxContainer.new()
	next_wave_label = Label.new()
	next_wave_label.add_theme_font_size_override("font_size", HUD_FONT_BIG)
	wbox.add_child(next_wave_label)
	enemy_row = HBoxContainer.new()
	enemy_row.add_theme_constant_override("separation", 8)
	wbox.add_child(enemy_row)
	wave_info = Label.new()
	wave_info.add_theme_font_size_override("font_size", HUD_FONT_SMALL)
	wave_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wave_info.custom_minimum_size = Vector2(220, 0)
	wave_info.visible = false # 세부 내용은 패널 툴팁으로만 (기획서 7.2)
	wbox.add_child(wave_info)
	wave_panel = PanelContainer.new()
	wave_panel.theme = hud_theme
	wave_panel.add_child(wbox)
	wave_panel.visible = false
	layer.add_child(wave_panel)
	wave_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, HUD_MARGIN)
	wave_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# 오른쪽 아래: 알림 로그 → 연구 버튼 → 미니맵 (기획서 7.2)
	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.theme = hud_theme
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_box = VBoxContainer.new()
	log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(log_box)
	research_toggle = Button.new()
	var rsb: StyleBoxFlat = StyleBoxFlat.new()
	rsb.bg_color = Color(0.3, 0.45, 0.95)
	rsb.set_content_margin_all(4)
	research_toggle.add_theme_stylebox_override("normal", rsb)
	var rsb_hover: StyleBoxFlat = rsb.duplicate()
	rsb_hover.bg_color = Color(0.4, 0.55, 1.0)
	research_toggle.add_theme_stylebox_override("hover", rsb_hover)
	research_toggle.add_theme_stylebox_override("pressed", rsb_hover)
	research_toggle.visible = false
	research_toggle.pressed.connect(_toggle_research)
	right_col.add_child(research_toggle)
	minimap = TextureRect.new()
	minimap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	minimap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap.stretch_mode = TextureRect.STRETCH_SCALE
	minimap.custom_minimum_size = Vector2.ONE * Balance.MINIMAP_SIZE
	minimap.gui_input.connect(_on_minimap_input)
	minimap_panel = PanelContainer.new()
	var frame: StyleBoxFlat = StyleBoxFlat.new() # 안개와 같은 색이라 테두리로 미니맵 자리를 구분한다
	frame.bg_color = Color(0.05, 0.05, 0.07)
	frame.set_border_width_all(2)
	frame.border_color = Color(0.75, 0.75, 0.8)
	minimap_panel.add_theme_stylebox_override("panel", frame)
	minimap_panel.add_child(minimap)
	minimap_panel.visible = false
	right_col.add_child(minimap_panel)
	layer.add_child(right_col)
	right_col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, HUD_MARGIN)
	right_col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right_col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# 왼쪽 아래: 건설 메뉴 = 건설 아이콘 + 카테고리 아이콘. 누르면 그 위 줄에 건물 버튼이 펼쳐진다 (기획서 7.2)
	var bar: HBoxContainer = HBoxContainer.new()
	var build_icon: TextureRect = _hud_icon("build", BUILD_ICON)
	build_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	build_icon.tooltip_text = "건설"
	build_icon.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_child(build_icon)
	var drop_box: HBoxContainer = HBoxContainer.new()
	for i in Balance.CATEGORIES.size():
		var cat: Dictionary = Balance.CATEGORIES[i]
		var cb: Button = Button.new()
		cb.icon = _hud_tex(cat["icon"])
		cb.expand_icon = true
		cb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cb.custom_minimum_size = Vector2.ONE * CATEGORY_SIZE
		cb.tooltip_text = "%s (%s)" % [cat["name"], OS.get_keycode_string(CATEGORY_KEYS[i])]
		cb.toggle_mode = true
		cb.pressed.connect(_toggle_category.bind(i))
		category_buttons.append(cb)
		bar.add_child(cb)
		var list: HBoxContainer = HBoxContainer.new()
		list.visible = false
		for id in cat["ids"]:
			var b: Button = Button.new()
			b.custom_minimum_size = Vector2.ONE * BUILD_BUTTON
			b.add_theme_font_size_override("font_size", HUD_FONT_SMALL)
			b.pressed.connect(_on_build_button.bind(id))
			b.mouse_entered.connect(_show_build_tip.bind(id))
			b.mouse_exited.connect(func() -> void: build_tip.visible = false)
			build_buttons[id] = b
			list.add_child(b)
		var empty: Button = Button.new() # 해금된 건물이 없을 때만 보인다. 건설 버튼과 같은 모양, 누를 수 없음. 목록의 마지막 자식 (기획서 7.2)
		empty.text = "연구 시 새로운 건물이 해금됩니다"
		empty.custom_minimum_size.y = BUILD_BUTTON
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.focus_mode = Control.FOCUS_NONE
		list.add_child(empty)
		dropdown_lists.append(list)
		drop_box.add_child(list)
	build_panel = PanelContainer.new()
	build_panel.theme = hud_theme
	build_panel.add_child(bar)
	build_panel.visible = false
	layer.add_child(build_panel)
	build_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 0)
	build_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dropdown_panel = PanelContainer.new()
	dropdown_panel.theme = hud_theme
	var dsb: StyleBoxFlat = StyleBoxFlat.new() # 건설 줄보다 어두운 띠
	dsb.bg_color = Color(0.12, 0.12, 0.14, 0.95)
	dsb.set_content_margin_all(5)
	dropdown_panel.add_theme_stylebox_override("panel", dsb)
	dropdown_panel.add_child(drop_box)
	dropdown_panel.visible = false
	layer.add_child(dropdown_panel)
	build_tip = PanelContainer.new() # 건물 버튼 위에 뜨는 설명 칸
	build_tip.theme = hud_theme
	build_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb_tip: StyleBoxFlat = StyleBoxFlat.new() # 뒤의 도시 목록이 비치지 않게 불투명
	tsb_tip.bg_color = Color(0.4, 0.4, 0.43)
	tsb_tip.set_content_margin_all(4)
	build_tip.add_theme_stylebox_override("panel", tsb_tip)
	build_tip_label = Label.new()
	build_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_tip_label.custom_minimum_size = Vector2(130, 0)
	build_tip.add_child(build_tip_label)
	build_tip.visible = false
	layer.add_child(build_tip)
	# 왼쪽, 건설 메뉴 위: 도시 목록과 전체 수리
	var side: VBoxContainer = VBoxContainer.new()
	city_list = VBoxContainer.new()
	city_list.visible = false # 도시 목록은 화면에 두지 않는다 (기획서 7.2)
	side.add_child(city_list)
	repair_all_button = Button.new()
	repair_all_button.pressed.connect(repair_everything)
	side.add_child(repair_all_button)
	side_panel = PanelContainer.new()
	var small_theme: Theme = Theme.new()
	small_theme.default_font_size = HUD_FONT_SMALL
	side_panel.theme = small_theme
	side_panel.add_child(side)
	side_panel.visible = false
	layer.add_child(side_panel)
	side_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, HUD_MARGIN)
	side_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN # 글자가 늘어도 화면 아래로 잘리지 않게 위로 자란다
	side_panel.offset_top -= SIDE_LIFT
	side_panel.offset_bottom -= SIDE_LIFT
	layer.move_child(build_tip, -1) # 설명 칸은 도시 목록 위에 그린다
	# 아래 가운데: 선택 줄. 고른 유닛의 병종별 인원과 개척자의 도시 세우기 (기획서 6장, 7.2)
	var sbar: HBoxContainer = HBoxContainer.new()
	select_label = Label.new()
	sbar.add_child(select_label)
	found_button = Button.new()
	found_button.pressed.connect(found_with_settler)
	sbar.add_child(found_button)
	select_panel = PanelContainer.new()
	select_panel.theme = hud_theme
	select_panel.add_child(sbar)
	select_panel.visible = false
	layer.add_child(select_panel)
	select_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, HUD_MARGIN)
	select_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	select_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	select_box = ReferenceRect.new()
	select_box.border_color = Color(0.6, 1.0, 0.6)
	select_box.editor_only = false
	select_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	select_box.visible = false
	layer.add_child(select_box)
	# 선택한 건물의 레벨업 패널: 위치는 _place_upgrade_panel이 정한다 (기획서 7.2)
	var up: VBoxContainer = VBoxContainer.new()
	upgrade_title = Label.new()
	up.add_child(upgrade_title)
	upgrade_effect = Label.new()
	up.add_child(upgrade_effect)
	upgrade_button = Button.new()
	upgrade_button.pressed.connect(upgrade_selected)
	up.add_child(upgrade_button)
	repair_button = Button.new()
	repair_button.pressed.connect(repair_selected)
	up.add_child(repair_button)
	settler_button = Button.new() # 도시: 개척자 생산 (기획서 4장)
	settler_button.pressed.connect(toggle_settler)
	up.add_child(settler_button)
	var prod: HBoxContainer = HBoxContainer.new() # 병영: 유닛 생산과 대기열 (기획서 6장)
	for type: String in Balance.TRAIN:
		var pb: Button = Button.new()
		pb.pressed.connect(queue_selected.bind(type))
		train_buttons[type] = pb
		prod.add_child(pb)
	up.add_child(prod)
	for i in Balance.TRAIN_QUEUE:
		var qb: Button = Button.new()
		qb.pressed.connect(cancel_queued.bind(i))
		queue_buttons.append(qb)
		up.add_child(qb)
	for line: String in Balance.FORGE_LINES: # 대장간: 공격·체력 강화 연구 (기획서 5.1.2)
		var fb: Button = Button.new()
		fb.pressed.connect(forge_selected.bind(line))
		forge_buttons[line] = fb
		up.add_child(fb)
	upgrade_panel = PanelContainer.new()
	upgrade_panel.theme = hud_theme
	var usb: StyleBoxFlat = StyleBoxFlat.new() # 필드 위에 뜨므로 뒤의 글자가 비치지 않게 불투명한 배경
	usb.bg_color = Color(0.08, 0.1, 0.16, 0.97)
	usb.set_content_margin_all(10)
	upgrade_panel.add_theme_stylebox_override("panel", usb)
	upgrade_panel.add_child(up)
	upgrade_panel.visible = false
	layer.add_child(upgrade_panel)
	# 가운데: 연구 패널 (가지식 트리) (기획서 5.4)
	var rbox: VBoxContainer = VBoxContainer.new()
	# 가지식 연구 화면: 정착에서 네 방향으로 뻗는 나무, 끌어서 움직이고 휠로 확대 (기획서 5.4)
	_layout_techs()
	var tree: Control = Control.new()
	tree.mouse_filter = Control.MOUSE_FILTER_IGNORE # 끌기·휠은 tech_view가 받는다
	tree.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # 큰 벡터풍 아이콘을 줄여 보여 준다
	for tid in Balance.TECHS:
		var tb: TextureButton = TextureButton.new() # 글자 없이 아이콘, 이름은 툴팁 (기획서 5.4)
		var img: Image = (load("res://assets/ui/tech_icons/%s.png" % tid) as Texture2D).get_image()
		tb.size = TECH_SMALL if Balance.TECHS[tid].has("bonus") else TECH_BIG
		var mask_img: Image = img.duplicate()
		mask_img.resize(int(tb.size.x), int(tb.size.y))
		var mask: BitMap = BitMap.new()
		mask.create_from_image_alpha(mask_img)
		tb.texture_click_mask = mask # 마름모 바깥 모서리는 누르지 않는다
		img.generate_mipmaps()
		tb.texture_normal = ImageTexture.create_from_image(img)
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_SCALE
		tb.position = tech_xy[tid] - tb.size / 2.0
		tb.tooltip_text = Balance.TECHS[tid]["name"]
		tb.pressed.connect(select_tech.bind(tid))
		research_buttons[tid] = tb
		tree.add_child(tb)
	tech_lines = tree
	tree.draw.connect(_draw_tech_lines)
	tech_view = Control.new()
	tech_view.clip_contents = true
	tech_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tech_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tech_view.gui_input.connect(_tech_view_input)
	tech_view.resized.connect(func() -> void: if research_panel != null and research_panel.visible: _fit_tech_view()) # 창 크기가 바뀌면 다시 맞춘다
	tech_view.add_child(tree)
	# 오른쪽: 고른 연구의 자세한 내용과 연구 버튼
	var detail: VBoxContainer = VBoxContainer.new()
	detail.custom_minimum_size = Vector2(260, 0)
	tech_detail = RichTextLabel.new()
	tech_detail.bbcode_enabled = true
	tech_detail.fit_content = false
	tech_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(tech_detail)
	tech_do_button = Button.new()
	tech_do_button.pressed.connect(func() -> void: research(selected_tech))
	detail.add_child(tech_do_button)
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	body.add_child(tech_view)
	body.add_child(detail)
	rbox.add_child(body)
	var rclose: Button = Button.new()
	rclose.text = "닫기"
	rclose.pressed.connect(_toggle_research)
	rbox.add_child(rclose)
	research_panel = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new() # 필드가 비치지 않게 불투명한 배경
	sb.bg_color = Color(0.08, 0.1, 0.16, 0.97)
	sb.set_content_margin_all(10)
	research_panel.add_theme_stylebox_override("panel", sb)
	research_panel.add_child(rbox)
	research_panel.visible = false
	research_shade = ColorRect.new()
	research_shade.color = Color(0, 0, 0, 0.4)
	research_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	research_shade.visible = false
	layer.add_child(research_shade)
	research_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	research_shade.add_child(research_panel)
	research_panel.anchor_left = TECH_PANEL_MARGIN.x # 앵커로 화면 비율을 따른다 (창 크기가 바뀌어도)
	research_panel.anchor_right = 1.0 - TECH_PANEL_MARGIN.x
	research_panel.anchor_top = TECH_PANEL_MARGIN.y
	research_panel.anchor_bottom = 1.0 - TECH_PANEL_MARGIN.y
	# 가운데: 교역 NPC 거래 창. 닫아도 NPC가 있는 동안 버튼으로 다시 열 수 있다 (기획서 5.6)
	var tbox: VBoxContainer = VBoxContainer.new()
	var ttitle: Label = Label.new()
	ttitle.text = "교역 NPC — 방문당 유물 하나를 살 수 있습니다"
	tbox.add_child(ttitle)
	trade_list = VBoxContainer.new()
	tbox.add_child(trade_list)
	var tclose: Button = Button.new()
	tclose.text = "닫기"
	tclose.pressed.connect(_toggle_trade)
	tbox.add_child(tclose)
	trade_panel = PanelContainer.new()
	trade_panel.theme = hud_theme
	var tsb: StyleBoxFlat = StyleBoxFlat.new()
	tsb.bg_color = Color(0.12, 0.09, 0.16, 0.97)
	tsb.set_content_margin_all(10)
	trade_panel.add_theme_stylebox_override("panel", tsb)
	trade_panel.add_child(tbox)
	trade_panel.visible = false
	layer.add_child(trade_panel)
	trade_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	trade_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	trade_panel.grow_vertical = Control.GROW_DIRECTION_BOTH


## 아이콘 + 글자 한 줄을 box에 넣고 글자 Label을 돌려준다 (기획서 7.2)
func _icon_row(box: Container, icon: String) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_hud_icon(icon, HUD_ICON))
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", HUD_FONT_BIG)
	row.add_child(l)
	box.add_child(row)
	return l


func _hud_tex(icon: String) -> Texture2D:
	return load("res://assets/ui/hud_icons/%s.png" % icon)


func _hud_icon(icon: String, size: float) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = _hud_tex(icon)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2.ONE * size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## 알림을 오른쪽 로그 맨 아래에 쌓는다. 앞 알림에 말을 덧붙인 것이면 그 칸을 바꾼다 (기획서 7.2)
func _log(text: String) -> void:
	if log_box == null:
		return
	var n: int = log_box.get_child_count()
	if n > 0:
		var last: Label = log_box.get_child(n - 1).get_child(0)
		if text.ends_with(last.text):
			last.text = text
			return
	var pc: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.35, 0.35, 0.38, 0.9)
	sb.set_content_margin_all(5)
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.set_meta("t", Time.get_ticks_msec())
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pc.add_child(l)
	log_box.add_child(pc)
	_prune_log()


func _prune_log() -> void:
	var now: int = Time.get_ticks_msec()
	var kids: Array[Node] = log_box.get_children()
	for i in kids.size():
		if kids.size() - i > LOG_MAX or now - int(kids[i].get_meta("t")) > LOG_LIFE:
			log_box.remove_child(kids[i])
			kids[i].queue_free()


## 건물 버튼에 마우스를 올리면 펼친 줄 위에 설명 칸을 띄운다 (기획서 7.2)
func _show_build_tip(id: int) -> void:
	var b: Dictionary = Balance.BUILDINGS[id]
	build_tip_label.text = "%s %dG\n%s" % [b["name"], _cost_of(id), Balance.effect_text(id, 1)]
	if GameState.gold < _cost_of(id):
		build_tip_label.text += "\n골드가 부족합니다"
	build_tip.reset_size()
	var btn: Button = build_buttons[id]
	build_tip.position = Vector2(btn.global_position.x, dropdown_panel.global_position.y - build_tip.size.y - 4.0)
	build_tip.visible = true


func _over_ui() -> bool:
	var mp: Vector2 = get_viewport().get_mouse_position()
	for c: Control in [top_panel, res_bar, wave_panel, build_panel, minimap_panel, research_toggle, side_panel, upgrade_panel, research_panel, dropdown_panel, trade_panel, select_panel]:
		if c.visible and c.get_global_rect().has_point(mp):
			return true
	return false


func _on_build_button(id: int) -> void:
	set_build(0 if build_id == id else id)


func set_build(id: int) -> void:
	build_id = id
	open_category = -1 # 건물을 고르거나 설치 모드가 끝나면 목록을 닫는다
	_update_dropdown()
	_note = ""
	_refresh_hud()


## 건설 메뉴 카테고리를 열고 닫는다 (기획서 7.2)
func _toggle_category(i: int) -> void:
	open_category = -1 if open_category == i else i
	_update_dropdown()


func _update_dropdown() -> void:
	dropdown_panel.visible = open_category >= 0
	build_tip.visible = false
	for j in dropdown_lists.size():
		dropdown_lists[j].visible = j == open_category
		category_buttons[j].set_pressed_no_signal(j == open_category)
	if dropdown_panel.visible:
		_refresh_hud()
		_place_dropdown()


## 펼친 줄을 건설 메뉴 바로 위, 왼쪽 끝에 붙인다 (기획서 7.2)
func _place_dropdown() -> void:
	dropdown_panel.custom_minimum_size.x = build_panel.size.x
	dropdown_panel.reset_size()
	await get_tree().process_frame
	if open_category < 0:
		return
	dropdown_panel.position = Vector2(build_panel.global_position.x, build_panel.global_position.y - dropdown_panel.size.y)


## 교역 NPC: 교역소를 지은 지 2분 뒤 처음, 그 뒤 6분마다 와서 60초 머문다 (기획서 5.6)
func _npc_tick() -> void:
	var post: Vector2i = field.trading_post()
	if post.x < 0:
		npc_next_time = -1.0
		if npc_present:
			_npc_leave()
		return
	if npc_present and game_time >= npc_leave_time:
		_npc_leave()
	if npc_next_time >= 0.0 and game_time >= npc_next_time:
		spawn_npc(post)
		npc_next_time += Balance.TRADE_INTERVAL


func spawn_npc(post: Vector2i) -> void:
	npc_present = true
	trade_sold.clear()
	for ch in trade_list.get_children():
		ch.queue_free()
	trade_buttons.clear()
	var tb: Button = Button.new() # 유물 구매 하나뿐 (기획서 5.6)
	tb.custom_minimum_size.x = 280
	tb.pressed.connect(do_trade.bind("relic"))
	trade_buttons["relic"] = tb
	trade_list.add_child(tb)
	if npc_node != null:
		npc_node.queue_free()
	npc_node = MeshInstance3D.new()
	var cm: CapsuleMesh = CapsuleMesh.new()
	cm.radius = 0.14
	cm.height = 0.5
	npc_node.mesh = cm
	npc_node.material_override = Toon.material(Color(0.85, 0.5, 0.95))
	npc_node.position = field.cell_to_world(post) + Vector3(0.4, Field.BLOCK_H + 0.25, 0.35)
	add_child(npc_node)
	AudioManager.play("npc_visit") # 방문 효과음
	var stay: float = Balance.TRADE_STAY + (Balance.NAVIGATION_TRADE_STAY if GameState.has_tech("navigation") else 0.0) # 항해술 (기획서 5.4)
	npc_leave_time = game_time + stay
	_note = "교역 NPC가 방문했습니다! (%d초 머뭅니다)" % roundi(stay)


func _npc_leave() -> void:
	npc_present = false
	trade_panel.visible = false
	if npc_node != null:
		npc_node.queue_free()
		npc_node = null


func _toggle_trade() -> void:
	trade_panel.visible = npc_present and not trade_panel.visible
	_refresh_hud()


func _trade_ok(id: String) -> bool:
	return id == "relic" and npc_present and not trade_sold.has(id) and GameState.gold >= Balance.RELIC_PRICE 		and GameState.relics.size() < Balance.RELICS.size()


## NPC에게 500골드로 유물 하나를 산다. 방문당 한 번 (기획서 5.6)
func do_trade(id: String) -> bool:
	if not _trade_ok(id) or not trade_buttons.has(id):
		return false
	GameState.spend(Balance.RELIC_PRICE, 0, "유물")
	trade_sold[id] = true
	gain_relic(GameState.random_new_relic(rng))
	_refresh_hud()
	return true


## 유물을 얻는다: 이미 있는 병사·건물·보트에도 바로 적용한다 (기획서 5.7)
func gain_relic(id: String) -> bool:
	if id == "" or GameState.has_relic(id):
		return false
	GameState.relics.append(id)
	if id == "wall_stone":
		field.scale_hp(Balance.RELIC_BUILDING_HP_MULT)
	if battle != null:
		battle.apply_relic(id)
	_note = "유물 획득: [%s] %s (%s)" % [Balance.RELIC_GRADE_NAMES[Balance.RELICS[id]["grade"]], Balance.RELICS[id]["name"], Balance.RELICS[id]["desc"]]
	_refresh_relics()
	GameState.changed.emit()
	return true


## 유물 줄: 얻은 순서대로 색 칸(아이콘이 없어 이름 첫 글자), 마우스를 올리면 이름·설명 (기획서 5.7)
func _refresh_relics() -> void:
	for ch in relic_bar.get_children():
		ch.queue_free()
	for id: String in GameState.relics:
		var r: Dictionary = Balance.RELICS[id]
		var icon: Control
		var tex_path: String = "res://assets/ui/relics/%s.png" % id
		if ResourceLoader.exists(tex_path):
			var tr: TextureRect = TextureRect.new()
			tr.texture = load(tex_path)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon = tr
		else:
			var cr: ColorRect = ColorRect.new()
			cr.color = r["color"]
			var l: Label = Label.new()
			l.text = (r["name"] as String).left(1)
			l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cr.add_child(l)
			icon = cr
		icon.custom_minimum_size = Vector2(30, 30)
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.tooltip_text = "%s
[%s] %s" % [r["name"], Balance.RELIC_GRADE_NAMES[r["grade"]], r["desc"]]
		relic_bar.add_child(icon)


## 판 시작: 안개를 덮고 맵 중심에 가까운 시작 섬에 개척자와 경비병 2명을 둔다. 시간은 처음부터 흐른다 (기획서 2장, 3장)
func _begin() -> void:
	var c: Vector2i = field.settler_start()
	start_battle()
	battle.add_guards(c)
	var s: Unit = battle.add_settler(c)
	field.enable_fog()
	var near: Dictionary = {} # 시작 칸 주변 4칸에는 유적지를 두지 않는다 (기획서 3장)
	for y in range(c.y - 4, c.y + 5):
		for x in range(c.x - 4, c.x + 5):
			if Vector2(x - c.x, y - c.y).length() <= Balance.VISION_RANGE:
				near[Vector2i(x, y)] = true
	field.place_ruins(rng, near)
	_show_play_ui()
	wave_timer = Balance.WAVE_FIRST_DELAY # 첫 웨이브 3분은 게임 시작부터 센다 (기획서 2장)
	prod_timer = Balance.PRODUCTION_TICK
	_zoom = 1.0 # 시작 개척자를 비춘다
	_pan = field.cell_to_world(c) - field.center_world()
	_update_camera()
	select_settler(s)


## 전투 시뮬레이션을 만든다: 판 시작과 불러오기 때 한 번
func start_battle() -> Battle:
	battle = Battle.new()
	add_child(battle)
	battle.setup(field, GameState)
	battle.finished.connect(_on_battle_finished)
	battle.speed_scale = _speed()
	return battle


func _show_play_ui() -> void:
	_explore()
	_build_minimap()
	for p: Control in [minimap_panel, research_toggle, res_bar, build_panel, side_panel, select_panel, wave_panel, wave_button, pause_button, speed_button]:
		p.visible = true
	_refresh_relics()


## 저장한 판을 이어 한다: 일시정지 상태로 시작한다 (기획서 7.4)
func _resume(saved: Dictionary) -> void:
	RunSave.restore_state(self, saved)
	paused = true
	battle.speed_scale = _speed()
	speed_button.text = "배속 x%d" % Balance.BATTLE_SPEEDS[battle_speed_index]
	_show_play_ui()
	_update_camera()
	saved_time = game_time
	_note = "저장한 판을 불러왔습니다 (일시정지)"
	_refresh_hud()


## ---- 저장과 일시정지 메뉴 (기획서 7.4) ----
func save_run() -> bool:
	if battle == null or over:
		return false
	if not SaveManager.write_run(RunSave.capture(self)):
		return false
	saved_time = game_time
	_note = "저장했습니다"
	return true


## 저장한 판을 불러온다: 게임 화면을 다시 띄워 이어 한다
func load_run() -> bool:
	if not SaveManager.has_run():
		return false
	GameState.load_on_start = true
	get_tree().reload_current_scene()
	return true


## 마지막 저장 뒤 게임 시간이 흘렀는지
func has_unsaved() -> bool:
	return not over and game_time > saved_time + 0.001


func open_pause_menu() -> void:
	if pause_menu != null:
		return
	_paused_before = paused
	paused = true
	if battle != null:
		battle.speed_scale = _speed()
	pause_menu = _menu_panel("일시정지", [
		["계속", close_pause_menu, true],
		["저장", _on_save_pressed, battle != null and not over],
		["불러오기", _on_load_pressed, SaveManager.has_run()],
		["설정", open_settings, true],
		["메인 메뉴로", _leave.bind(_to_menu), true],
		["종료", _leave.bind(get_tree().quit), true],
	])
	_refresh_hud()


func close_pause_menu() -> void:
	if pause_menu == null:
		return
	pause_menu.queue_free()
	pause_menu = null
	paused = _paused_before
	if battle != null:
		battle.speed_scale = _speed()
	_refresh_hud()


func _on_save_pressed() -> void:
	var ok: bool = save_run()
	_reopen_menu("저장했습니다" if ok else "저장하지 못했습니다")


func _on_load_pressed() -> void:
	_confirm("지금 진행 중인 판은 저장하지 않으면 사라집니다. 불러올까요?", [["불러오기", load_run], ["취소", _reopen_menu.bind("")]])


## 메인 메뉴로·종료: 판이 진행 중이면 통계를 기록할지 묻고, 저장하지 않은 진행이 있으면 저장할지 묻는다 (기획서 7.4, 7.6)
func _leave(go: Callable) -> void:
	if battle == null or over:
		_leave_save(go)
		return
	_confirm("이 판의 플레이 통계를 기록할까요?", [
		["기록", func() -> void:
			write_stats("중단")
			_leave_save(go)],
		["기록 안 함", _leave_save.bind(go)],
		["취소", _reopen_menu.bind("")],
	])


func _leave_save(go: Callable) -> void:
	if not has_unsaved():
		go.call()
		return
	_confirm("저장하지 않은 진행이 있습니다", [
		["저장하고 나가기", func() -> void:
			save_run()
			go.call()],
		["저장 안 하고 나가기", go],
		["취소", _reopen_menu.bind("")],
	])


func open_settings() -> SettingsPanel:
	pause_menu.visible = false
	var p: SettingsPanel = SettingsPanel.new()
	layer.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.closed.connect(func() -> void:
		if pause_menu != null:
			pause_menu.visible = true)
	return p


## 메뉴 대신 확인 창을 띄운다
func _confirm(text: String, buttons: Array) -> void:
	pause_menu.queue_free()
	var rows: Array = []
	for bd: Array in buttons:
		rows.append([bd[0], bd[1], true])
	pause_menu = _menu_panel(text, rows)


## 확인 창·메뉴를 일시정지 메뉴로 되돌린다. note가 있으면 맨 위에 보여 준다
func _reopen_menu(note: String) -> void:
	var before: bool = _paused_before
	if pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null
	open_pause_menu()
	_paused_before = before
	if note != "":
		((pause_menu.get_child(0) as VBoxContainer).get_child(0) as Label).text = note


## 제목과 버튼 [글자, 동작, 켜짐] 목록으로 가운데 창을 만든다
func _menu_panel(title: String, buttons: Array) -> PanelContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var l: Label = Label.new()
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	for bd: Array in buttons:
		var b: Button = Button.new()
		b.text = bd[0]
		b.custom_minimum_size = Vector2(180, 30)
		b.disabled = not bool(bd[2])
		b.pressed.connect(bd[1])
		box.add_child(b)
	var pc: PanelContainer = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", SettingsPanel.solid_style())
	pc.add_child(box)
	layer.add_child(pc)
	pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	return pc


## 점검·캡처용 지름길: 시작 개척자를 c로 옮겨 바로 첫 도시를 세운다. 첫 도시가 이미 있거나 시작 섬의 평원이 아니면 false
func found_start(c: Vector2i) -> bool:
	if not field.can_start(c) or battle.settlers().is_empty():
		return false
	var s: Unit = battle.settlers()[0]
	for u: Unit in [s] + battle.army(): # 개척자와 시작 경비병이 c에서 시작한 것처럼 옮긴다
		u.position = Vector3(field.cell_to_world(c).x, u.position.y, field.cell_to_world(c).z)
		u.home = c
		u.order = Vector2i(-1, -1)
		u.path.clear()
		u.island = battle.islands.get(c, -1)
	select_settler(s)
	if not found_with_settler():
		return false
	_pan = field.cell_to_world(c) - field.center_world()
	_update_camera()
	_note = ""
	_refresh_hud()
	return true


func try_build(c: Vector2i) -> bool:
	if not _build_ok(c):
		return false
	var cost: int = _cost_at(c)
	GameState.spend(cost, 0, "건설")
	field.build(build_id, c)
	field.start_job(c, "build", cost) # 10초 공사 뒤에 효과가 난다 (기획서 5.1.1)
	set_build(0) # 건물을 하나 지으면 설치 모드가 끝난다
	return true


## 건물·도시를 골라 패널을 연다. 둘 다 아니면 선택을 푼다 (기획서 5.2)
func select_building(c: Vector2i) -> bool:
	selected_cell = c if field.buildings.has(c) or field.hqs.has(c) else Vector2i(-1, -1)
	_refresh_hud()
	return selected_cell.x >= 0


func _toggle_research() -> void:
	research_panel.visible = not research_panel.visible
	research_shade.visible = research_panel.visible
	if research_shade.visible:
		research_shade.move_to_front() # 나중에 만든 패널보다 위에 그린다
		_fit_tech_view()
	if battle != null:
		battle.speed_scale = _speed() # 연구 화면이 열려 있으면 시간이 멈춘다 (기획서 5.4)
	_refresh_hud()


## 연구 창에서 연구를 고른다. 연구는 오른쪽 상세 창의 버튼으로 한다 (기획서 5.4)
func select_tech(id: String) -> void:
	selected_tech = id
	_refresh_hud()


## 연구포인트로 연구한다 (기획서 5.4)
func research(id: String) -> bool:
	if not GameState.research(id):
		return false
	_note = "연구 완료: " + Balance.TECHS[id]["name"]
	if id == "masonry":
		field.scale_hp(Balance.MASONRY_HP_MULT) # 석공: 지금 체력도 같은 비율로 (기획서 5.4)
	if battle != null:
		battle.apply_tech(id)
	_refresh_hud()
	return true


func _unlocked(id: int) -> bool:
	var tech: String = Balance.BUILDINGS[id].get("tech", "")
	return (tech == "" or GameState.has_tech(tech))


## 다음 레벨을 여는 연구, 없거나 마쳤으면 "" (기획서 5.2)
func _upgrade_need(c: Vector2i) -> String:
	var t: String = Balance.level_tech(field.buildings[c], field.levels[c] + 1)
	return "" if t == "" or GameState.has_tech(t) else t


func _upgrade_locked(c: Vector2i) -> bool:
	return _upgrade_need(c) != ""


## 최고 레벨(길은 1, 나머지는 3) 기본 건물이 진화할 수 있는지: 진화 건물이 있고 해금 연구를 마쳤는지 (기획서 5.2.1)
func _can_evolve(c: Vector2i) -> bool:
	var to: int = Balance.evolve_to(field.buildings[c])
	return to > 0 and field.levels[c] >= Balance.max_level(field.buildings[c]) and GameState.has_tech(Balance.BUILDINGS[to].get("tech", ""))


## 수리할 수 있는지: 파손됐고, 이미 수리 중이 아니고, 3칸 안에 적이 없다 (기획서 5.2.2)
func can_repair(c: Vector2i) -> bool:
	return field.repair_cost(c) > 0 and not repairing.has(c) and not (battle != null and battle.enemy_near(c, Balance.REPAIR_ENEMY_RANGE))


## 고른 건물·도시를 골드로 고친다: 비용을 내면 5초에 걸쳐 체력이 찬다 (기획서 5.2.2)
func repair_selected() -> bool:
	return _start_repair(selected_cell)


func _start_repair(c: Vector2i) -> bool:
	if not can_repair(c) or not GameState.spend(field.repair_cost(c), 0, "수리"):
		return false
	repairing[c] = true
	_refresh_hud()
	return true


## 고칠 수 있는 건물·도시를 한 번에 고친다 (기획서 5.2.2)
func repair_everything() -> bool:
	var cost: int = _repair_all_cost()
	if cost <= 0 or GameState.gold < cost:
		return false
	for c in field.targets():
		_start_repair(c)
	return true


func _repair_all_cost() -> int:
	var total: int = 0
	for c in field.targets():
		if can_repair(c):
			total += field.repair_cost(c)
	return total


## 수리 중인 칸의 체력을 채운다. 다 차거나 건물이 없어지면 끝난다
func _repair_tick(dt: float) -> void:
	for c: Vector2i in repairing.keys():
		if not field.targets().has(c) or field.heal(c, dt / Balance.REPAIR_TIME):
			repairing.erase(c)


## 건물 패널의 버튼: 공사 중이면 취소(전액 환불), 아니면 진화·레벨업 공사를 시작한다 (기획서 5.1.1, 5.2)
func upgrade_selected() -> bool:
	if field.jobs.has(selected_cell):
		var why: String = JOB_STAT[field.jobs[selected_cell]["kind"]]
		GameState.refund(field.cancel_job(selected_cell), 0, why)
		_note = "공사를 취소했습니다 (전액 환불)"
		_refresh_hud()
		return true
	if not field.buildings.has(selected_cell) or field.hp_ratio(selected_cell) < 1.0: # 파손되면 먼저 수리한다 (기획서 5.2.2)
		return false
	if selected_cell.x >= 0 and _can_evolve(selected_cell):
		var to: int = Balance.evolve_to(field.buildings[selected_cell])
		var ecost: int = GameState.upgrade_discounted(Balance.evolve_cost(to))
		if not GameState.spend(ecost, 0, "진화"):
			return false
		field.start_job(selected_cell, "evolve", ecost, to)
		_note = ""
		_refresh_hud()
		return true
	if selected_cell.x < 0 or not field.can_upgrade(selected_cell) or _upgrade_locked(selected_cell):
		return false
	var cost: int = GameState.upgrade_discounted(Balance.upgrade_cost(field.buildings[selected_cell], field.levels[selected_cell] + 1))
	if not GameState.spend(cost, 0, "레벨업"):
		return false
	field.start_job(selected_cell, "upgrade", cost)
	_note = ""
	_refresh_hud()
	return true


## 건설비. 길드는 -15% (반올림) (기획서 5.4)
func _cost_of(id: int) -> int:
	return roundi(Balance.BUILDINGS[id]["cost"] * (1.0 - (Balance.GUILD_BUILD_DISCOUNT if GameState.has_tech("guilds") else 0.0) - Balance.tech_bonus(GameState.researched, "build_cost")))


## c에 지금 고른 건물을 지을 때의 건설비. 강 위 길(다리)은 2배 (기획서 5.1)
func _cost_at(c: Vector2i) -> int:
	return _cost_of(build_id) * (Balance.RIVER_ROAD_COST_MULT if field.is_river(c) else 1)


func _build_ok(c: Vector2i) -> bool:
	if build_id == 0 or not _unlocked(build_id) or GameState.gold < _cost_at(c):
		return false
	return field.can_build(build_id, c)


## 지금 배속. 일시정지면 0 (기획서 2장)
func _speed() -> float:
	return 0.0 if paused or over or research_panel.visible else float(Balance.BATTLE_SPEEDS[battle_speed_index])


## 웨이브 부르기: 다음 웨이브를 바로 부르고 남은 시간만큼 골드를 받는다 (기획서 2장)
func call_wave() -> bool:
	if over or _waves_held():
		return false
	var bonus: int = floori(wave_timer * Balance.CALL_WAVE_GOLD)
	GameState.add(bonus, 0, "웨이브 부르기")
	_launch_wave()
	_note = "웨이브를 앞당겨 불렀습니다: 골드 +%d" % bonus
	_refresh_hud()
	return true


## 30웨이브가 온 뒤 승리할 때까지는 다음 웨이브를 부르지 않는다 (기획서 6장)
func _waves_held() -> bool:
	return GameState.wave > Balance.WIN_WAVE and not victory_shown


## 다음 웨이브가 온다. 앞 웨이브의 적이 남아 있어도 된다 (기획서 2장, 6장)
func _launch_wave() -> void:
	_stats_row()
	battle.launch_wave(GameState.wave)
	if GameState.wave == Balance.WIN_WAVE:
		last_wave_time = game_time
	GameState.next_wave()
	wave_timer = Balance.WAVE_INTERVAL


## 10초마다: 골드·식량·연구수치를 받고 도시 레벨을 올린다 (기획서 2장, 5.3, 5.4)
func _production() -> void:
	var inc: Vector2i = field.income(GameState.researched)
	GameState.add(inc.x, inc.y, "생산")
	var ups: Dictionary = field.settle_levels(GameState.researched)
	var rp_gain: int = GameState.add_research_progress(field.research_income(GameState.researched))
	var parts: Array[String] = []
	for h in ups:
		parts.append("도시 %s 레벨 %d!" % [_hq_name(h), field.hq_level[h]])
	if rp_gain > 0:
		parts.append("연구포인트 +%d" % rp_gain)
	if not parts.is_empty():
		_note = " · ".join(parts)


## 게임 시간을 dt만큼 흘린다: 생산 틱, 웨이브, 교역 NPC, 수리, 승리 (기획서 2장)
func advance(dt: float) -> void:
	if over or dt <= 0.0:
		return
	game_time += dt
	prod_timer -= dt
	while prod_timer <= 0.0:
		prod_timer += Balance.PRODUCTION_TICK
		_production()
	if not _waves_held():
		wave_timer -= dt
		if wave_timer <= 0.0:
			_launch_wave()
	_npc_tick()
	_repair_tick(dt)
	for done: Array in field.tick_jobs(dt):
		_job_done(done[0], done[1])
	_take_ruins()
	_explore_timer -= dt
	if _explore_timer <= 0.0: # 밝히기는 0.2초마다면 충분하다
		_explore_timer = 0.2
		_explore()
	_check_victory()


## 30웨이브가 온 뒤 적이 모두 사라지면 승리. 막혀 남은 적은 300초 뒤 정리한다 (기획서 6장, 9.1)
func _check_victory() -> void:
	if victory_shown or GameState.wave <= Balance.WIN_WAVE:
		return
	if battle.enemies_left() > 0 and game_time - last_wave_time < Balance.VICTORY_SAFETY:
		return
	battle.clear_enemies()
	victory_shown = true
	SaveManager.record(Balance.WIN_WAVE)
	write_stats("승리")
	_show_victory()


## 배속 버튼: x1 → x2 → x4 → x1 (기획서 2장)
func cycle_speed() -> void:
	battle_speed_index = (battle_speed_index + 1) % Balance.BATTLE_SPEEDS.size()
	speed_button.text = "배속 x%d" % Balance.BATTLE_SPEEDS[battle_speed_index]
	if battle != null:
		battle.speed_scale = _speed()


## 일시정지: 일시정지 중에도 건설·연구·명령은 할 수 있다 (기획서 2장)
func toggle_pause() -> void:
	paused = not paused
	if battle != null:
		battle.speed_scale = _speed()
	_refresh_hud()


## 고른 유닛(또는 개척자)을 클릭한 칸으로 보낸다. 고른 것이 없으면 아무 일도 없다 (기획서 6장)
func command_move(c: Vector2i) -> bool:
	if battle == null:
		return false
	if field.terrain_at(c) == Field.SEA and not field.buildings.has(c): # 바다를 누르면 고른 전함만 간다 (기획서 6장)
		var ships: Array = selected_units.filter(func(u: Unit) -> bool: return battle.warships.has(u))
		if ships.is_empty():
			return false
		battle.command_move(c, ships)
		_ping(c)
		return true
	if not field.is_walkable(c):
		return false
	c = field.free_cell(c) # 건물·도시 칸을 누르면 가장 가까운 빈 칸으로 간다 (기획서 5.1)
	if _settler_alive():
		selected_settler.order = c
	elif selected_units.is_empty():
		return false
	else:
		battle.command_move(c, selected_units)
	_ping(c)
	return true


## 개척자를 고른다. 유닛 선택은 풀린다 (기획서 4장)
func select_settler(u: Unit) -> void:
	selected_settler = u
	select_units([])
	_refresh_hud()


func _settler_alive() -> bool:
	return selected_settler != null and is_instance_valid(selected_settler) and battle.settlers().has(selected_settler)


## c 칸에 서 있는 개척자 (없으면 null)
func _settler_at(c: Vector2i) -> Unit:
	if battle == null:
		return null
	for u in battle.settlers():
		if field.world_to_cell(u.position) == c:
			return u
	return null


## 고른 개척자가 서 있는 칸에 도시를 세운다. 개척자는 사라진다 (기획서 4장)
func found_with_settler() -> bool:
	if not _settler_alive():
		return false
	var c: Vector2i = selected_settler.home # 도착 판정이 0.6칸이라 위치 대신 도착한 칸(집)에 세운다
	if field.found_block(c) != "":
		return false
	field.found_city(c)
	RunStats.city_no(GameState.stats, c) # 도시 번호는 세운 순서 (기획서 7.6)
	_explore() # 새 도시 영역을 바로 밝힌다 (기획서 3장)
	battle.soldiers.erase(selected_settler)
	selected_settler.queue_free()
	selected_settler = null
	_note = "도시 %s를 세웠습니다! 인구 상한 %d" % [_hq_name(c), battle.pop_cap()]
	_refresh_hud()
	return true


## 고른 도시의 개척자 생산을 넣거나, 생산 중이면 취소한다 (기획서 4장)
func toggle_settler() -> bool:
	if battle == null or not field.hqs.has(selected_cell):
		return false
	var ok: bool = battle.cancel_settler(selected_cell) or battle.queue_settler(selected_cell)
	_refresh_hud()
	return ok


func _on_city_button(i: int) -> void:
	if i < _sorted_hqs().size():
		focus_city(_sorted_hqs()[i])


## 도시 목록을 누르면 카메라가 그 도시로 간다 (기획서 5.3)
func focus_city(h: Vector2i) -> void:
	_pan = field.cell_to_world(h) - field.center_world()
	_update_camera()


## 유닛을 고른다. add면 지금 선택에 더한다. 개척자 선택은 풀린다 (기획서 6장)
func select_units(units: Array, add: bool = false) -> void:
	for u in selected_units:
		if is_instance_valid(u):
			u.set_selected(false)
	var next: Array[Unit] = []
	if add:
		next.append_array(selected_units)
	for u: Unit in units:
		if not next.has(u):
			next.append(u)
	selected_units = next
	for u in selected_units:
		u.set_selected(true)
	if not selected_units.is_empty():
		selected_settler = null
	_refresh_hud()


## 고른 유닛을 부대 n으로 정한다. 그 번호의 이전 유닛은 빠진다 (기획서 6장)
func assign_group(n: int) -> bool:
	if battle == null or selected_units.is_empty():
		return false
	for u in battle.group_units(n):
		u.squad = 0
	for u in selected_units:
		u.squad = n
	_refresh_hud()
	return true


## 부대 n을 고른다. add면 더한다. 0.4초 안에 같은 부대를 다시 고르면 카메라가 그 부대로 간다 (기획서 6장)
func select_group(n: int, add: bool = false) -> bool:
	if battle == null or battle.group_units(n).is_empty():
		return false
	var now: float = Time.get_ticks_msec() / 1000.0
	if n == _tap_n and now - _tap_time <= Balance.GROUP_DOUBLE_TAP:
		focus_group(n)
	_tap_n = n
	_tap_time = now
	select_units(battle.group_units(n), add)
	return true


## 카메라를 부대 유닛들의 가운데로 옮긴다
func focus_group(n: int) -> void:
	var units: Array[Unit] = battle.group_units(n)
	if units.is_empty():
		return
	var at: Vector3 = Vector3.ZERO
	for u in units:
		at += u.position
	at /= units.size()
	_pan = Vector3(at.x, 0.0, at.z) - field.center_world()
	_update_camera()


## 화면 사각형 rect 안에 보이는 아군 유닛(개척자 제외) (기획서 6장)
func units_in_rect(rect: Rect2) -> Array[Unit]:
	var out: Array[Unit] = []
	if battle == null:
		return out
	for u in battle.soldiers + battle.warships:
		if u.kind != Balance.U_SETTLER and rect.has_point(pixel.unproject(u.position)):
			out.append(u)
	return out


## 화면 위치 at에서 가장 가까운 아군 유닛(개척자 제외, UNIT_PICK 픽셀 안), 없으면 null
func _unit_at(at: Vector2) -> Unit:
	var best: Unit = null
	var best_d: float = UNIT_PICK
	for u in units_in_rect(Rect2(at - Vector2(UNIT_PICK, UNIT_PICK), Vector2(UNIT_PICK, UNIT_PICK) * 2.0)):
		var d: float = pixel.unproject(u.position).distance_to(at)
		if d < best_d:
			best_d = d
			best = u
	return best


## 고른 병영·조선소의 집결지를 c로 정한다 (기획서 6장)
func set_rally(c: Vector2i) -> bool:
	if battle == null or not battle.set_rally(selected_cell, c):
		return false
	_ping(c)
	_refresh_hud()
	return true


## 고른 병영에 유닛 1명 생산을 넣는다 (기획서 6장)
func queue_selected(type: String) -> bool:
	if battle == null or not battle.queue_unit(selected_cell, type):
		return false
	_refresh_hud()
	return true


## 고른 대장간에서 강화 연구를 시작하거나, 이 대장간이 그 줄을 연구 중이면 취소한다 (기획서 5.1.2)
func forge_selected(line: String) -> bool:
	if battle == null:
		return false
	var job: Dictionary = battle.forge_jobs.get(selected_cell, {})
	var ok: bool = battle.cancel_forge(selected_cell) if job.get("line", "") == line else battle.start_forge(selected_cell, line)
	_refresh_hud()
	return ok


## 고른 병영의 대기열 i번째를 취소한다(비용 환불)
func cancel_queued(i: int) -> bool:
	if battle == null or not battle.cancel_unit(selected_cell, i):
		return false
	_refresh_hud()
	return true


## 클릭한 자리에 잠깐 퍼지는 표시
func _ping(c: Vector2i) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.4
	cm.bottom_radius = 0.4
	cm.height = 0.03
	m.mesh = cm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.9, 0.2, 0.85)
	m.material_override = mat
	m.position = field.cell_to_world(c) + Vector3(0, Field.BLOCK_H + 0.05, 0)
	add_child(m)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(1.8, 1.0, 1.8), 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(m.queue_free)


## 모든 도시가 무너지면 패배 (기획서 1장)
func _on_battle_finished(victory: bool) -> void:
	if victory:
		return
	over = true
	SaveManager.record(GameState.wave - 1) # 졌어도 온 웨이브는 기록한다
	write_stats("패배")
	_show_defeat()


func _show_defeat() -> void:
	SaveManager.delete_run() # 패배하면 저장을 지운다 (기획서 7.4)
	_result_panel("패배 — 웨이브 %d에서 도시가 모두 무너졌습니다" % (GameState.wave - 1), [["다시 시작", get_tree().reload_current_scene], ["처음으로", _to_menu]])
	status.text = ""


## 30웨이브 승리: 결과를 보여 주고 무한 모드로 계속하거나 처음으로 (기획서 9.1)
func _show_victory() -> void:
	var pc: PanelContainer = _result_panel("승리! %d웨이브를 지켜 냈습니다\n도시 %d개 · 최고 웨이브 %d" % [Balance.WIN_WAVE, field.hqs.size(), SaveManager.best_wave], [["계속하기 (무한 모드)", Callable()], ["처음으로", _to_menu]])
	(pc.get_child(0).get_child(1) as Button).pressed.connect(pc.queue_free)


## 메뉴로 나가거나 게임 화면이 사라지면 마우스 가두기를 푼다 (기획서 7.2)
func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().auto_accept_quit = true


## 창 닫기 버튼도 종료처럼 통계·저장을 묻는다 (기획서 7.4)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and not get_tree().auto_accept_quit:
		open_pause_menu()
		_leave(get_tree().quit)


## 지금까지의 웨이브 구간을 통계에 한 줄 남긴다 (기획서 7.6)
func _stats_row() -> void:
	if battle != null:
		RunStats.wave_row(GameState.stats, field, GameState.wave - 1, game_time, GameState.gold, battle.pop_used())


## 판 통계를 user://stats에 쓴다. 쓴 경로, 못 쓰면 "" (기획서 7.6)
func write_stats(result: String) -> String:
	_stats_row()
	var path: String = RunStats.write(RunStats.report(GameState.stats, field, result, GameState.wave - 1, game_time, GameState.run_seed))
	_log("플레이 통계를 기록했습니다" if path != "" else "플레이 통계를 기록하지 못했습니다")
	return path


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://assets/scenes/menu.tscn")


func _result_panel(text: String, buttons: Array) -> PanelContainer:
	var box: VBoxContainer = VBoxContainer.new()
	var l: Label = Label.new()
	l.text = text
	box.add_child(l)
	for bd in buttons:
		var b: Button = Button.new()
		b.text = bd[0]
		if not (bd[1] as Callable).is_null():
			b.pressed.connect(bd[1])
		box.add_child(b)
	var pc: PanelContainer = PanelContainer.new()
	pc.add_child(box)
	layer.add_child(pc)
	pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	return pc


## 쿼터뷰 카메라를 놓는다 (기획서 7.2)
func _update_camera() -> void:
	var r: float = deg_to_rad(_pitch)
	# 직교 카메라라 거리는 화면 크기와 무관하다. 낮게 기울여도 땅이 잘리지 않게 멀리 둔다
	var offset: Vector3 = Vector3(0, sin(r), cos(r)).rotated(Vector3.UP, deg_to_rad(_yaw)) * 100.0
	pixel.aim(field.center_world() + _pan + offset, _pitch, _view_size(), _yaw)


## 카메라에 세로로 담기는 크기
func _view_size() -> float:
	return Balance.COMBAT_CAM_SIZE * _zoom


func _wheel_zoom(f: float) -> void:
	_zoom = clampf(_zoom * f, Balance.ZOOM_MIN, Balance.ZOOM_MAX)
	_update_camera()


## 화면 기준 motion(논리 픽셀)만큼 땅을 옮긴다. 화면 중앙은 맵 안에 둔다 (기획서 7.2)
func _pan_camera(motion: Vector2) -> void:
	var per_pixel: float = _view_size() / get_viewport().get_visible_rect().size.y
	var ground: Vector3 = Vector3(-motion.x, 0.0, -motion.y / sin(deg_to_rad(_pitch))) * per_pixel
	_pan += ground.rotated(Vector3.UP, deg_to_rad(_yaw))
	var half: Vector2 = Vector2(field.bounds.size) / 2.0
	_pan.x = clampf(_pan.x, -half.x, half.x)
	_pan.z = clampf(_pan.z, -half.y, half.y)
	_update_camera()


## 마우스가 화면 가장자리에 있으면 그 방향으로 카메라를 옮긴다 (기획서 7.2)
func _edge_pan(delta: float) -> void:
	if not edge_pan or research_panel.visible or not get_window().has_focus():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var mp: Vector2 = get_viewport().get_mouse_position()
	if not Rect2(Vector2.ZERO, view).has_point(mp):
		return
	var dir: Vector2 = Vector2.ZERO
	var m: float = Balance.EDGE_PAN_MARGIN
	dir.x = -1.0 if mp.x < m else (1.0 if mp.x > view.x - m else 0.0)
	dir.y = -1.0 if mp.y < m else (1.0 if mp.y > view.y - m else 0.0)
	if dir != Vector2.ZERO:
		_pan_camera(-dir.normalized() * view.y * Balance.EDGE_PAN_SPEED * delta)


## 가운데 버튼 드래그: 가로는 좌우 회전, 세로는 기울기 (기획서 7.2)
func _drag_camera(motion: Vector2) -> void:
	_yaw = wrapf(_yaw - motion.x * Balance.CAM_ROTATE_SENS, -180.0, 180.0)
	_pitch = clampf(_pitch + motion.y * Balance.CAM_ROTATE_SENS, Balance.CAM_PITCH_MIN, Balance.CAM_PITCH_MAX)
	_update_camera()


func _ghost_mat(ok: bool) -> StandardMaterial3D:
	var key: int = int(ok)
	if not _gmats.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		var c: Color = Color(0.1, 0.85, 1.0) if ok else Color(0.9, 0.2, 0.2)
		c.a = 0.75
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_gmats[key] = m
	return _gmats[key]


## 건설 위치 표시: 평원(초록)과 구분되도록 하늘색 / 불가는 빨강
func _cursor_mat(ok: bool) -> StandardMaterial3D:
	return _ghost_mat(ok)


func _hover_cell() -> Vector2i:
	var mp: Vector2 = get_viewport().get_mouse_position()
	var ray: Array[Vector3] = pixel.ray(mp)
	var hit: Variant = Plane(Vector3.UP, Field.BLOCK_H).intersects_ray(ray[0], ray[1])
	if hit == null:
		return Vector2i(-100, -100)
	return field.world_to_cell(hit as Vector3)


## 건물 패널을 고른 건물 바로 위에 붙인다. 위에 자리가 없으면 아래, 화면 밖으로는 나가지 않는다 (기획서 7.2)
func _place_upgrade_panel() -> void:
	upgrade_panel.reset_size() # 글자가 줄면 패널도 줄인다
	var view: Vector2 = get_viewport().get_visible_rect().size
	var at: Vector2 = pixel.unproject(field.cell_to_world(selected_cell) + Vector3(0, Field.BLOCK_H, 0))
	var gap: float = 0.5 * view.y / _view_size() + 4.0 # 칸 절반(화면 크기) + 여백
	var size: Vector2 = upgrade_panel.size
	var top: float = 0.0
	var y: float = at.y - gap - size.y
	if y < top:
		y = at.y + gap
	upgrade_panel.position = Vector2(clampf(at.x - size.x / 2.0, 0.0, view.x - size.x), clampf(y, top, view.y - size.y))


func _process(delta: float) -> void:
	_edge_pan(delta)
	advance(delta * _speed())
	if battle != null: # 밝히지 않은 곳의 적은 숨긴다: 새로 나온 배가 한 프레임도 보이지 않게 매 프레임 (기획서 3장)
		for u: Unit in battle.pirates + battle.ships:
			u.visible = field.is_explored(field.world_to_cell(u.position))
	if upgrade_panel.visible:
		_place_upgrade_panel() # 줌·창 크기가 바뀌어도 건물을 따라간다
	cursor.visible = false
	_hud_timer -= delta
	if _hud_timer <= 0.0: # 맵이 넓어 생산 계산이 무거워 0.1초마다만 갱신한다
		_hud_timer = 0.1
		_refresh_hud()
	if build_id == 0 or _over_ui():
		return
	if build_id != 0:
		var c: Vector2i = _hover_cell()
		cursor.visible = true
		cursor.position = field.cell_to_world(c) + Vector3(0, (0.05 if Balance.BUILDINGS.get(build_id, {}).get("on_water", false) else Field.BLOCK_H + 0.05), 0)
		cursor.material_override = _cursor_mat(_build_ok(c))


## 건물 패널이 열린 채로 다른 UI를 누르면 건물 선택을 푼다 (기획서 5.2)
func _input(event: InputEvent) -> void:
	if selected_cell.x < 0 or not (event is InputEventMouseButton and event.pressed):
		return
	var h: Control = get_viewport().gui_get_hovered_control()
	if h != null and h != upgrade_panel and not upgrade_panel.is_ancestor_of(h):
		selected_cell = Vector2i(-1, -1)
		_refresh_hud()


## 좌클릭은 놓을 때 클릭으로 친다: 누른 채 CAM_DRAG_THRESHOLD 넘게 끌면 사각형 선택이다 (기획서 6장, 7.2)
func _unhandled_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var key: int = (event as InputEventKey).keycode if event is InputEventKey and event.pressed else 0
	if pause_menu != null: # 메뉴가 열려 있으면 게임 화면 입력을 막는다. Esc는 메뉴를 닫는다 (기획서 7.4)
		if key == KEY_ESCAPE and pause_menu.visible and not event.is_echo():
			close_pause_menu()
		return
	if research_panel.visible: # 연구 화면이 열려 있으면 카메라·맵 입력을 막는다. Esc는 닫는다 (기획서 5.4)
		if key == KEY_ESCAPE and not event.is_echo():
			_toggle_research()
		_pressing = false
		return
	if key == KEY_P and not event.is_echo(): # 도트 화면 켜고 끄기 (기획서 7.2)
		pixel.set_enabled(not pixel.enabled)
		return
	if key == KEY_SPACE and not event.is_echo(): # 일시정지 (기획서 2장)
		toggle_pause()
		return
	if CATEGORY_KEYS.has(key) and not event.is_echo() and build_panel.visible: # Z X C V B: 건설 카테고리 열고 닫기 (기획서 7.2)
		_toggle_category(CATEGORY_KEYS.find(key))
		return
	if key >= KEY_1 and key <= KEY_9 and not event.is_echo(): # Ctrl+숫자: 부대 지정, 숫자: 부대 고르기, Shift면 더하기 (기획서 6장)
		var ke: InputEventKey = event as InputEventKey
		if ke.ctrl_pressed:
			assign_group(key - KEY_0)
		else:
			select_group(key - KEY_0, ke.shift_pressed)
		return
	if mb != null and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_wheel_zoom(Balance.ZOOM_STEP if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / Balance.ZOOM_STEP)
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_MIDDLE: # 가운데 버튼 드래그: 카메라 회전 (기획서 7.2)
		_rotating = mb.pressed
		return
	if event is InputEventMouseMotion and _rotating:
		_drag_camera((event as InputEventMouseMotion).relative)
		return
	if event is InputEventMouseMotion and _pressing:
		var at: Vector2 = (event as InputEventMouseMotion).position
		if not _boxing and at.distance_to(_press) > Balance.CAM_DRAG_THRESHOLD and build_id == 0:
			_boxing = true
		if _boxing:
			var box: Rect2 = Rect2(_press, Vector2.ZERO).expand(at)
			select_box.position = box.position
			select_box.size = box.size
			select_box.visible = true
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_pressing = true
			_boxing = false
			_press = mb.position
			return
		var was_box: bool = _boxing
		_pressing = false
		_boxing = false
		select_box.visible = false
		if was_box: # 드래그: 사각형 안의 아군 유닛을 고른다 (기획서 6장)
			select_units(units_in_rect(Rect2(_press, Vector2.ZERO).expand(mb.position)), Input.is_key_pressed(KEY_SHIFT))
		else:
			click()
		return
	var right: bool = mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT
	if open_category >= 0 and (right or key == KEY_ESCAPE): # 목록 바깥을 누르면 닫는다
		open_category = -1
		_update_dropdown()
		return
	if build_id != 0 and (right or key == KEY_ESCAPE):
		set_build(0)
	elif battle != null and right and build_id == 0 and (not selected_units.is_empty() or _settler_alive()): # 우클릭: 고른 유닛·개척자 이동 (기획서 4장, 6장)
		command_move(_hover_cell())
	elif battle != null and right and battle.set_rally(selected_cell, _hover_cell()): # 병영을 고른 채 우클릭: 집결지 (기획서 6장)
		_ping(_hover_cell())
		_refresh_hud()
	elif key == KEY_ESCAPE and selected_cell.x < 0 and not event.is_echo():
		open_pause_menu()
	elif right or key == KEY_ESCAPE:
		select_building(Vector2i(-1, -1))


## 좌클릭 한 번: 시작 위치 고르기, 건설, 건물 고르기 순 (기획서 2장, 5장)
func click() -> void:
	if open_category >= 0: # 목록 바깥을 누르면 닫는다
		open_category = -1
		_update_dropdown()
		return
	var hc: Vector2i = _hover_cell()
	if build_id != 0:
		try_build(hc)
	elif _settler_at(hc) != null: # 개척자를 누르면 고른다 (기획서 4장)
		select_settler(_settler_at(hc))
	elif _unit_at(get_viewport().get_mouse_position()) != null: # 아군 유닛을 누르면 그 유닛만 (Shift면 더하기) (기획서 6장)
		select_units([_unit_at(get_viewport().get_mouse_position())], Input.is_key_pressed(KEY_SHIFT))
	else:
		select_units([])
		select_building(hc)


## 본부를 위치 순서로 정렬한 목록 (왼쪽 패널 표시용)
func _sorted_hqs() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for h in field.hqs: # 세운 순서 (딕셔너리는 넣은 순서를 지킨다)
		if field.hq_level.has(h):
			out.append(h)
	return out


## 도시 이름: 세운 순서대로 1, 2, 3 …
func _hq_name(h: Vector2i) -> String:
	return str(_sorted_hqs().find(h) + 1)


## 건물 패널의 체력·파손 설명 (기획서 5.2.2)
func _damage_text(c: Vector2i) -> String:
	var text: String = "체력 %d / %d" % [ceili(field.hp[c]), ceili(field.max_hp(c))]
	var stage: int = Balance.damage_stage(field.hp_ratio(c))
	if stage > 0:
		text += " · 파손 %d단계" % stage
	if field.buildings[c] == Balance.BARRACKS:
		text += " · 병사 체력·공격 %d%%" % roundi(Balance.soldier_damage_mult(field.hp_ratio(c)) * 100.0)
	elif stage > 0 and field.buildings[c] != Balance.TRADING_POST:
		text += " · 성능 %d%%" % roundi(field.performance(c) * 100.0)
	return text


## 부모에서 자식으로 직선을 긋는다. 자식이 마친 연구면 초록, 지금 연구할 수 있으면 노랑, 아니면 회색. 밝은 선을 위에 그린다 (기획서 5.4)
func _draw_tech_lines() -> void:
	for step: int in 3:
		for id in Balance.TECHS:
			var st: int = 2 if GameState.has_tech(id) else (1 if GameState.can_research(id) else 0)
			if st != step:
				continue
			for pre: String in Balance.tech_prereqs(id):
				tech_lines.draw_line(tech_xy[pre], tech_xy[id], TECH_LINE_COLORS[st], 2.0)
	# 아이콘 뒤 테두리: 마친 연구 초록, 고른 연구 흰색 (기획서 5.4)
	for id: String in Balance.TECHS:
		var done: bool = GameState.has_tech(id)
		if not done and id != selected_tech:
			continue
		var c: Vector2 = tech_xy[id]
		var r: float = (TECH_SMALL.x if Balance.TECHS[id].has("bonus") else TECH_BIG.x) / 2.0 + 3.0
		var pts: PackedVector2Array
		if Balance.TECHS[id].has("bonus"):
			pts = [c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r), c + Vector2(-r, r), c + Vector2(-r, -r)]
		else:
			pts = [c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)]
		tech_lines.draw_polyline(pts, Color.WHITE if id == selected_tech else Color(0.4, 1.0, 0.4), 2.0)


## 가지마다 바깥으로 자라는 나무 모양 자리: 잎 노드를 나란히 한 칸씩, 부모는 자식들의 가운데 (기획서 5.4)
func _layout_techs() -> void:
	var kids: Dictionary = {}
	for id: String in Balance.TECHS:
		for pre: String in Balance.tech_prereqs(id):
			if not kids.has(pre):
				kids[pre] = []
			kids[pre].append(id)
	tech_xy = {"settlement": Vector2.ZERO}
	for root: String in kids["settlement"]:
		var dir: Vector2 = Balance.TECH_BRANCHES[Balance.TECHS[root]["branch"]]
		var raw: Dictionary = {} # id → (깊이, 나란한 순서)
		var root_lat: float = _place_tech(root, 1, kids, [0.0], raw)
		for id: String in raw:
			var d: float = raw[id].x - 1.0
			var lat: float = raw[id].y - root_lat
			if dir.x != 0.0:
				tech_xy[id] = Vector2(dir.x * (TECH_START.x + d * TECH_STEP.x), lat * TECH_SLOT.y)
			else:
				tech_xy[id] = Vector2(lat * TECH_SLOT.x, dir.y * (TECH_START.y + d * TECH_STEP.y))


func _place_tech(id: String, depth: int, kids: Dictionary, cursor: Array, raw: Dictionary) -> float:
	var lat: float = cursor[0]
	if kids.has(id):
		var lats: Array[float] = []
		for k: String in kids[id]:
			lats.append(_place_tech(k, depth + 1, kids, cursor, raw))
		lat = (lats[0] + lats[-1]) / 2.0
	else:
		cursor[0] += 1.0
	raw[id] = Vector2(depth, lat)
	return lat


## 연구 화면을 열 때: 정착을 가운데에 두고 트리 전체가 들어오게 맞춘다 (기획서 5.4)
func _fit_tech_view() -> void:
	await get_tree().process_frame # 패널 배치가 끝나 창 크기가 정해진 뒤
	var ext: Vector2 = Vector2.ONE
	for id: String in tech_xy:
		ext = ext.max(tech_xy[id].abs() + TECH_BIG / 2.0)
	var z: float = clampf(minf(tech_view.size.x / (2.0 * ext.x), tech_view.size.y / (2.0 * ext.y)), TECH_ZOOM.x, TECH_ZOOM.y)
	tech_lines.scale = Vector2(z, z)
	tech_lines.position = tech_view.size / 2.0


## 연구 트리 끌기(왼쪽 버튼)와 휠 확대 (기획서 5.4)
func _tech_view_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb: InputEventMouseButton = e
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_tech_drag = mb.pressed
		elif mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var old: float = tech_lines.scale.x
			var z: float = clampf(old * (1.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1), TECH_ZOOM.x, TECH_ZOOM.y)
			tech_lines.position = mb.position - (mb.position - tech_lines.position) * (z / old) # 마우스 아래 점을 고정
			tech_lines.scale = Vector2(z, z)
		tech_view.accept_event()
	elif e is InputEventMouseMotion and _tech_drag:
		tech_lines.position += (e as InputEventMouseMotion).relative
		tech_view.accept_event()


func _refresh_research() -> void:
	tech_lines.queue_redraw()
	for id in research_buttons:
		var b: TextureButton = research_buttons[id]
		b.modulate = Color.WHITE if GameState.has_tech(id) or GameState.can_research(id) else Color(0.45, 0.45, 0.5) # 마침·고름은 테두리로 (기획서 5.4)
	if selected_tech == "":
		tech_detail.text = "왼쪽에서 연구를 고르세요."
		tech_do_button.visible = false
		return
	var t: Dictionary = Balance.TECHS[selected_tech]
	var pres: Array[String] = []
	for pre: String in Balance.tech_prereqs(selected_tech):
		pres.append("[color=%s]%s[/color]" % ["#66e066" if GameState.has_tech(pre) else "#ff5555", Balance.TECHS[pre]["name"]])
	var cost: int = Balance.tech_cost(selected_tech)
	var pre_line: String = "" if pres.is_empty() else "\n선행: " + ", ".join(pres) # 선행이 없으면 줄 자체를 숨김
	tech_detail.text = "%s\n\n효과: %s\n비용: 연구포인트 %d점 (보유 %d점)%s" % [str(t["name"]).replace("[", "[lb]"), str(t["desc"]).replace("[", "[lb]"), cost, GameState.research_points, pre_line]
	tech_do_button.visible = true
	var can: bool = GameState.can_research(selected_tech)
	if GameState.has_tech(selected_tech):
		tech_do_button.text = "연구 완료"
	elif not can:
		tech_do_button.text = "선행·포인트 부족"
	else:
		tech_do_button.text = "연구하기 (%d점)" % cost
	tech_do_button.disabled = GameState.has_tech(selected_tech) or not can


## 선택 줄과 병영 패널의 생산·대기열·집결지 (기획서 6장, 7.2)
func _refresh_units() -> void:
	if battle == null:
		return
	var alive: Array[Unit] = battle.army()
	var kept: Array[Unit] = []
	for u in selected_units:
		if is_instance_valid(u) and alive.has(u):
			kept.append(u)
	selected_units = kept
	var counts: Dictionary = {}
	var groups: Dictionary = {}
	for u in selected_units:
		counts[u.kind] = counts.get(u.kind, 0) + 1
		if u.squad > 0:
			groups[u.squad] = true
	var parts: Array[String] = []
	for k: int in counts:
		parts.append("%s %d" % [Balance.UNITS[k]["name"], counts[k]])
	var gnums: Array = groups.keys()
	gnums.sort()
	select_label.text = " · ".join(parts) + ("  [부대 %s]" % ", ".join(gnums.map(func(n: int) -> String: return str(n))) if not gnums.is_empty() else "")
	select_label.visible = not parts.is_empty()
	if selected_settler != null and not _settler_alive():
		selected_settler = null
	found_button.visible = selected_settler != null
	if selected_settler != null:
		var why: String = field.found_block(selected_settler.home)
		found_button.text = "개척자: 도시 세우기"
		found_button.disabled = why != ""
		found_button.tooltip_text = why
	var city: bool = upgrade_panel.visible and field.hqs.has(selected_cell)
	settler_button.visible = city
	if city:
		var cost: Vector2i = Balance.settler_cost(field.hqs.size())
		if battle.settler_jobs.has(selected_cell):
			settler_button.text = "개척자 생산 중 %d초 · 생산 정지 (누르면 취소)" % ceili(battle.settler_jobs[selected_cell]["left"])
			settler_button.disabled = false
		else:
			settler_button.text = "개척자 생산 %dG · 식량 %d (%d초)" % [cost.x, cost.y, int(Balance.SETTLER_TIME)]
			settler_button.disabled = not battle.can_settler(selected_cell)
	var prod_bid: int = field.buildings.get(selected_cell, 0) if upgrade_panel.visible else 0 # 병영·조선소 (기획서 5.1.2, 6장)
	var barracks: bool = prod_bid == Balance.BARRACKS or prod_bid == Balance.SHIPYARD
	for type: String in train_buttons:
		var pb: Button = train_buttons[type]
		var t: Dictionary = Balance.TRAIN[type]
		pb.visible = prod_bid == t.get("building", Balance.BARRACKS)
		if not pb.visible:
			continue
		var kind: int = t["units"][field.levels[selected_cell] - 1]
		pb.text = "%s %dG (%d초)" % [Balance.UNITS[kind]["name"], battle.train_price(type), ceili(battle.train_time(type))]
		pb.disabled = not battle.can_queue(selected_cell, type)
		pb.tooltip_text = ""
		if t.has("tech") and not GameState.has_tech(t["tech"]):
			pb.tooltip_text = "필요 연구: " + Balance.TECHS[t["tech"]]["name"]
		elif battle.pop_used() >= battle.pop_cap():
			pb.tooltip_text = "인구 상한 %d: 자리가 날 때까지 대기열이 멈춘다" % battle.pop_cap()
	var q: Array = battle.queues.get(selected_cell, []) if barracks else []
	for i in queue_buttons.size():
		var qb: Button = queue_buttons[i]
		qb.visible = i < q.size()
		if qb.visible:
			qb.text = "✕ %s %s" % [Balance.UNITS[q[i]["kind"]]["name"], ("%d초" % ceili(q[i]["left"])) if i == 0 else "대기"]
	var smithy: bool = prod_bid == Balance.SMITHY and not field.is_building(selected_cell)
	for line: String in forge_buttons:
		var fb: Button = forge_buttons[line]
		fb.visible = smithy
		if not smithy:
			continue
		var lv: int = GameState.forge[line]
		var job: Dictionary = battle.forge_jobs.get(selected_cell, {})
		var cap: int = Balance.FORGE_MAX_BY_LEVEL[field.levels[selected_cell] - 1]
		fb.tooltip_text = ""
		if job.get("line", "") == line:
			fb.text = "✕ %s %d단계 연구 중 %d초 (누르면 취소)" % [Balance.FORGE_LINES[line], lv + 1, ceili(job["left"])]
			fb.disabled = false
		elif battle.forge_cost(line) == 0:
			fb.text = "%s %d/%d 완료" % [Balance.FORGE_LINES[line], lv, Balance.FORGE_COST.size()]
			fb.disabled = true
		else:
			fb.text = "%s %d→%d단계 %dG (%d초)" % [Balance.FORGE_LINES[line], lv, lv + 1, battle.forge_cost(line), int(Balance.FORGE_TIME)]
			fb.disabled = not battle.can_forge(selected_cell, line)
			if lv >= cap:
				fb.tooltip_text = "대장간 레벨을 올리면 %d단계까지 연구할 수 있다" % Balance.FORGE_MAX_BY_LEVEL[mini(field.levels[selected_cell], 2)]
	rally_marker.visible = barracks and battle.rallies.has(selected_cell)
	if rally_marker.visible:
		rally_marker.position = field.cell_to_world(battle.rallies[selected_cell]) + Vector3(0, Field.BLOCK_H + 0.3, 0)


## 다음 웨이브 적 종류마다 아이콘 ×n. 구성이 바뀔 때만 다시 만든다 (기획서 7.2)
func _refresh_enemy_row(comp: Dictionary) -> void:
	var key: String = str(comp)
	if key == _enemy_key:
		return
	_enemy_key = key
	for ch in enemy_row.get_children():
		ch.queue_free()
	for kind: int in comp:
		var row: HBoxContainer = HBoxContainer.new()
		row.tooltip_text = Balance.UNITS[kind]["name"]
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		if ENEMY_ICONS.has(kind):
			row.add_child(_hud_icon(ENEMY_ICONS[kind], HUD_ICON))
		var l: Label = Label.new()
		l.add_theme_font_size_override("font_size", HUD_FONT_BIG)
		l.text = ("×%d" if ENEMY_ICONS.has(kind) else Balance.UNITS[kind]["name"] + " ×%d") % comp[kind]
		row.add_child(l)
		enemy_row.add_child(row)


func _refresh_hud() -> void:
	var per_min: float = 60.0 / Balance.PRODUCTION_TICK # 생산 틱 수치를 분당으로 보여 준다 (기획서 2장, 7.2)
	var inc: Vector2i = field.income(GameState.researched)
	gold_label.text = "%d (+%d/분)" % [GameState.gold, roundi(inc.x * per_min)]
	pop_label.text = "%d/%d" % [battle.pop_used(), battle.pop_cap()] if battle != null else "-" # 인구 (기획서 6장)
	research_toggle.text = "연구 포인트 %d (%d/%d, +%d/분)" % [GameState.research_points, GameState.research_progress, Balance.research_threshold(GameState.research_gained), roundi(field.research_income(GameState.researched) * per_min)]
	_prune_log()
	for id in build_buttons:
		var bb: Button = build_buttons[id]
		bb.text = "%s\n%dG" % [Balance.BUILDINGS[id]["name"], _cost_of(id)]
		bb.visible = _unlocked(id) # 해금되지 않은 건물은 목록에 보이지 않는다 (기획서 7.2)
		bb.disabled = GameState.gold < _cost_of(id)
	for list: HBoxContainer in dropdown_lists:
		var empty: Button = list.get_child(list.get_child_count() - 1) as Button
		empty.visible = not list.get_children().any(func(n: Node) -> bool: return n != empty and (n as Button).visible)
	trade_button.visible = npc_present
	trade_button.text = "교역 NPC 방문! (남은 %d초)" % ceili(maxf(npc_leave_time - game_time, 0.0))
	for tid in trade_buttons:
		var tbtn: Button = trade_buttons[tid]
		if GameState.relics.size() >= Balance.RELICS.size():
			tbtn.text = "유물을 모두 모았습니다"
		elif trade_sold.has(tid):
			tbtn.text = "✓ 이번 방문에서 샀습니다"
		else:
			tbtn.text = "유물 구매 %d골드 · 무엇이 나올지 모릅니다" % Balance.RELIC_PRICE
		tbtn.disabled = not _trade_ok(tid)
	# 이번 웨이브의 적을 미리 알려 준다. 해적의 세기는 도시 수에 따라 바뀐다 (기획서 6장)
	var comp: Dictionary = Balance.enemy_composition(GameState.wave, GameState.run_seed, GameState.has_relic("bounty"))
	var comp_parts: Array[String] = []
	for kind in comp:
		comp_parts.append("%s %d명" % [Balance.UNITS[kind]["name"], comp[kind]])
	_refresh_enemy_row(comp)
	wave_info.text = "웨이브 %d 예고: %s (전투력 %d · 해적선 %d척) · 체력·공격 ×%.2f" % [GameState.wave, " · ".join(comp_parts), Balance.wave_power(GameState.wave, GameState.run_seed, GameState.has_relic("bounty")), Balance.ship_count(GameState.wave, GameState.run_seed, GameState.has_relic("bounty")), Balance.enemy_mult(field.hqs.size())]
	if field.sea_blocked():
		wave_info.text += "\n바닷길이 막혀 해적이 걸어서 바다를 건넙니다"
	for nk in Balance.new_enemy_kinds(GameState.wave): # 새 종류가 처음 나오는 웨이브 안내
		var info: Dictionary = Balance.UNITS[nk]
		wave_info.text += "\n새 적: %s (체력 %d · 공격 %d%s)" % [info["name"], info["hp"], info["atk"], (" · 사거리 %.1f칸" % info["reach"]) if info.get("ranged", false) else ""]
	wave_button.disabled = over
	wave_label.text = "웨이브 %d/%d" % [GameState.wave - 1, Balance.WIN_WAVE]
	next_wave_label.text = "다음 웨이브: %d:%02d" % [int(wave_timer) / 60, int(wave_timer) % 60]
	wave_button.text = "부르기 +%dG" % floori(wave_timer * Balance.CALL_WAVE_GOLD)
	pause_button.text = "▶ 계속" if paused else "❚❚ 일시정지"
	if research_panel.visible:
		_refresh_research()
	var cities: Array[Vector2i] = _sorted_hqs()
	while city_list.get_child_count() < cities.size():
		var cb: Button = Button.new()
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx: int = city_list.get_child_count()
		cb.pressed.connect(_on_city_button.bind(idx))
		city_list.add_child(cb)
	for i in city_list.get_child_count():
		var cb: Button = city_list.get_child(i)
		cb.visible = i < cities.size()
		if not cb.visible:
			continue
		var h: Vector2i = cities[i]
		cb.text = "도시 %s Lv %d · 영역 %d칸 · 식량 %d/%d" % [_hq_name(h), field.hq_level[h], field.territory_of[h].size(), field.hq_food[h], field.next_level_food(h)]
		if field.hp_ratio(h) < 1.0:
			cb.text += " · 체력 %d/%d" % [ceili(field.hqs[h]), field.hq_max(h)]
		if battle != null and battle.settler_jobs.has(h):
			cb.text += " · 개척자 %d초 · 생산 정지" % ceili(battle.settler_jobs[h]["left"])
	var all_cost: int = _repair_all_cost()
	repair_all_button.visible = all_cost > 0
	repair_all_button.text = "전체 수리 %dG" % all_cost
	repair_all_button.disabled = GameState.gold < all_cost
	side_panel.visible = repair_all_button.visible and res_bar.visible # 도시 목록이 없어 수리할 때만
	wave_panel.tooltip_text = wave_info.text
	field.refresh_hq_bars() # 도시 옆 레벨업 바 (기획서 5.3)
	_refresh_minimap()
	if selected_cell.x >= 0 and not field.buildings.has(selected_cell) and not field.hqs.has(selected_cell):
		selected_cell = Vector2i(-1, -1)
	upgrade_panel.visible = selected_cell.x >= 0
	var fix: int = field.repair_cost(selected_cell)
	repair_button.visible = fix > 0
	repair_button.text = "수리 중…" if repairing.has(selected_cell) else "수리 %dG" % fix
	repair_button.disabled = GameState.gold < fix or not can_repair(selected_cell)
	repair_button.tooltip_text = "3칸 안에 적이 있으면 수리할 수 없습니다" if fix > 0 and not repairing.has(selected_cell) and not can_repair(selected_cell) else ""
	upgrade_button.visible = not field.hqs.has(selected_cell)
	if upgrade_panel.visible and field.hqs.has(selected_cell): # 본부는 강화하지 않고 수리만 한다 (기획서 5.3)
		upgrade_title.text = "도시 %s Lv %d" % [_hq_name(selected_cell), field.hq_level[selected_cell]]
		upgrade_effect.text = "체력 %d / %d" % [ceili(field.hqs[selected_cell]), field.hq_max(selected_cell)]
	elif upgrade_panel.visible:
		var bid: int = field.buildings[selected_cell]
		var lv: int = field.levels[selected_cell]
		upgrade_title.text = "%s Lv %d" % [Balance.BUILDINGS[bid]["name"], lv]
		upgrade_effect.text = Balance.effect_text(bid, lv)
		if bid == Balance.TRADING_POST and not field.is_post_open(selected_cell):
			upgrade_effect.text += "\n⚠ 물가가 막혀 NPC가 오지 못합니다"
		if bid == Balance.FISHERY or bid == Balance.FISH_VILLAGE: # 이 낚시터의 실제 생산량
			upgrade_effect.text = "식량 +%d (이어진 물가 %d칸)" % [field.fishing_food(selected_cell), field.fishing_cells(selected_cell)]
		var off: bool # 버튼 끄기는 끝에서 한 번만 정한다: 갱신 중 잠깐이라도 껐다 켜면 누르고 있던 클릭이 사라진다
		if field.can_upgrade(selected_cell):
			var cost: int = GameState.upgrade_discounted(Balance.upgrade_cost(bid, lv + 1))
			upgrade_button.text = "레벨 %d로 강화 %dG" % [lv + 1, cost]
			upgrade_button.tooltip_text = "다음 레벨: " + Balance.effect_text(bid, lv + 1)
			off = GameState.gold < cost or _upgrade_locked(selected_cell)
			if _upgrade_locked(selected_cell):
				upgrade_button.tooltip_text = "필요 연구: " + Balance.TECHS[_upgrade_need(selected_cell)]["name"]
		elif Balance.evolve_to(bid) > 0: # 레벨 3 기본 건물: 진화 (기획서 5.2.1)
			var to: int = Balance.evolve_to(bid)
			var ecost: int = GameState.upgrade_discounted(Balance.evolve_cost(to))
			upgrade_button.text = "진화: %s %dG" % [Balance.BUILDINGS[to]["name"], ecost]
			upgrade_button.tooltip_text = "진화 후 레벨 1: " + Balance.effect_text(to, 1)
			off = GameState.gold < ecost or not _can_evolve(selected_cell)
			if not _can_evolve(selected_cell):
				upgrade_button.tooltip_text = "필요 연구: " + Balance.TECHS[Balance.BUILDINGS[to]["tech"]]["name"]
		else:
			upgrade_button.text = "최고 레벨"
			off = true
		if field.hp_ratio(selected_cell) < 1.0:
			upgrade_effect.text += "\n" + _damage_text(selected_cell)
			off = true
			upgrade_button.tooltip_text = "수리해야 강화·진화할 수 있습니다"
		if field.jobs.has(selected_cell): # 공사 중: 남은 시간과 취소 (기획서 5.1.1)
			var job: Dictionary = field.jobs[selected_cell]
			upgrade_effect.text += "\n%s 중 %d초" % [Field.JOB_NAMES[job["kind"]], ceili(job["left"])]
			upgrade_button.text = "공사 취소 (%dG 환불)" % job["cost"]
			off = false
			upgrade_button.tooltip_text = ""
		upgrade_button.disabled = off
	_refresh_units()
	var s: String
	if field.hqs.is_empty() and build_id == 0: # 첫 도시 전 안내 (기획서 2장)
		s = "개척자를 우클릭으로 옮기고 '도시 세우기'로 첫 도시를 세우세요"
	elif build_id != 0:
		s = "%s 건설: 좌클릭 배치 · 우클릭/Esc 취소" % Balance.BUILDINGS[build_id]["name"]
	else:
		s = "" # 전투 요약·조작 안내는 보여 주지 않는다 (기획서 7.2)
	status.text = s # 알림(_note)은 오른쪽 로그로 (기획서 7.2)
	status.visible = s != ""


## 도시 영역과 유닛(병사·개척자)·등대 주변을 밝힌다. 등대 범위에 처음 들어온 해적선은 알린다 (기획서 3장, 5.1.2)
func _explore() -> void:
	for h in field.territory_of:
		field.reveal_cells(field.territory_of[h])
	var lights: Dictionary = field.lighthouses()
	for c: Vector2i in lights:
		field.reveal(c, lights[c])
	if battle == null:
		return
	for k: Variant in _lighthouse_seen.keys(): # 가라앉거나 떠난 배는 지운다
		if not is_instance_valid(k):
			_lighthouse_seen.erase(k)
	for s: Unit in battle.ships:
		if _lighthouse_seen.has(s):
			continue
		for c: Vector2i in lights:
			if Vector2(field.world_to_cell(s.position) - c).length() <= lights[c]:
				_lighthouse_seen[s] = true
				_note = "등대: 해적선 접근"
				break
	for u in battle.soldiers + battle.warships:
		field.reveal(field.world_to_cell(u.position), Balance.VISION_RANGE + (Balance.CARTOGRAPHY_VISION if GameState.has_tech("cartography") else 0.0)) # 지도 제작 (기획서 5.4)


## 유닛이 유적지 칸에 들어가면 보상: 골드 60~100, 30% 확률로 대신 연구포인트 +1 (기획서 3장)
func _take_ruins() -> void:
	for u in battle.soldiers:
		if not field.take_ruin(field.world_to_cell(u.position)):
			continue
		var roll: float = rng.randf() # 유물 10% · 연구포인트 30% · 골드 60% (기획서 3장)
		if roll < Balance.RUIN_RELIC_CHANCE and gain_relic(GameState.random_new_relic(rng, Balance.RUIN_RELIC_MAX_GRADE)):
			_note = "유적지 발견! " + _note
		elif roll >= Balance.RUIN_RELIC_CHANCE and roll < Balance.RUIN_RELIC_CHANCE + Balance.RUIN_RP_CHANCE:
			GameState.add_research(1)
			_note = "유적지 발견: 연구포인트 +1"
		else:
			var g: int = rng.randi_range(Balance.RUIN_GOLD.x, Balance.RUIN_GOLD.y)
			GameState.add(g, 0, "유적지")
			_note = "유적지 발견: 골드 +%d" % g


## 미니맵 바탕(지형)을 한 번 그린다 (기획서 7.2)
func _build_minimap() -> void:
	var sz: Vector2i = field.bounds.size # 한 칸 = 한 도트, 왼쪽 위가 bounds.position (안개 텍스처와 같다)
	_mini_terrain = Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	_mini_terrain.fill(Field.SEA_COLOR)
	for y in range(field.bounds.position.y, field.bounds.end.y):
		for x in range(field.bounds.position.x, field.bounds.end.x):
			var c: Vector2i = Vector2i(x, y)
			if field.cells.has(c) or field.is_coast(c): # 해안·강은 연한 물색 (기획서 3장)
				_mini_terrain.set_pixelv(c - field.bounds.position, Field.color_of(field.terrain_at(c)))
	_mini_img = Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	minimap.texture = ImageTexture.create_from_image(_mini_img)
	_refresh_minimap()


## 지형 위에 안개를 덮고 도시(흰색)·분대(하늘색)·보이는 해적(빨강)을 찍는다 (기획서 7.2)
func _refresh_minimap() -> void:
	if _mini_img == null:
		return
	_mini_img.copy_from(_mini_terrain)
	_mini_img.blend_rect(field._fog_img, Rect2i(Vector2i.ZERO, field.bounds.size), Vector2i.ZERO)
	for h in field.hqs:
		_mini_img.fill_rect(Rect2i(h - field.bounds.position - Vector2i.ONE, Vector2i(3, 3)), Color.WHITE)
	if GameState.has_tech("cartography"): # 지도 제작: 안개 속 유적지도 (기획서 5.4)
		for r: Vector2i in field.ruins:
			_mini_img.set_pixelv(r - field.bounds.position, Color(1.0, 0.9, 0.3))
	if battle != null:
		for u in battle.soldiers + battle.warships:
			_mini_dot(u, Color(0.3, 0.95, 1.0))
		for u in battle.pirates + battle.ships:
			if u.visible:
				_mini_dot(u, Color(1.0, 0.15, 0.15))
	(minimap.texture as ImageTexture).update(_mini_img)


func _mini_dot(u: Unit, col: Color) -> void:
	var c: Vector2i = field.world_to_cell(u.position)
	if field.bounds.has_point(c):
		_mini_img.set_pixelv(c - field.bounds.position, col)


## 미니맵을 누르면 그곳으로 카메라를 옮긴다 (기획서 7.2)
func _on_minimap_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	focus_minimap(mb.position / minimap.size)


## 미니맵 위의 비율 위치(0~1)로 카메라를 옮긴다
func focus_minimap(at: Vector2) -> void:
	var c: Vector2i = (field.bounds.position + Vector2i((at * Vector2(field.bounds.size)).floor())).clamp(field.bounds.position, field.bounds.end - Vector2i.ONE)
	focus_city(c)


## 공사가 끝났다: 새 항구는 보트를 띄우고, 새 교역소는 NPC 일정을 시작한다 (기획서 5.1.1, 5.6)
func _job_done(c: Vector2i, kind: String) -> void:
	if kind != "build":
		return
	if field.buildings.has(c) and field.owner_of(c).x != -999: # 완공한 건물을 그 도시 통계에 (기획서 7.6)
		RunStats.built(GameState.stats, field.owner_of(c), Balance.BUILDINGS[field.buildings[c]]["name"])
	if field.buildings.get(c, 0) == Balance.TRADING_POST:
		npc_next_time = game_time + Balance.TRADE_FIRST_DELAY
	elif field.buildings.get(c, 0) == Balance.PORT and battle != null:
		battle.add_port(c)
