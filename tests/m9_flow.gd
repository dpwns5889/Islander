extends SceneTree
const Instant = preload("res://tests/instant.gd") ## 건설·강화 공사를 바로 끝낸다
## M9 화면 흐름 점검: godot --headless --script tests/m9_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false # 마우스 위치로 카메라가 움직이지 않게
	root.add_child(main)
	await process_frame
	var gs: Node = root.get_node("GameState")
	main.found_start(preload("res://tests/coastal_start.gd").pick(main.field))
	gs.gold = 1000
	# 항구는 연구 없이 처음부터 짓는다
	main.set_build(Balance.PORT)
	var built: bool = false
	for c in main.field.cells:
		if Instant.build(main, c):
			built = true
			break
	fails += _check(built and main.field.buildings.values().has(Balance.PORT), "항구는 연구 없이 지을 수 있다")
	gs.research_points = 40
	fails += _check(not main.research("mining") and main.research("settlement") and main.research("toolmaking") and main.research("mining") and gs.research_points == 37, "정착 → 도구 → 채광 연구")
	# 병영 레벨 2는 청동 주조, 레벨 3은 철기 제작 (기획서 5.2)
	main.set_build(Balance.BARRACKS)
	var barracks: Vector2i = Vector2i(-1, -1)
	for c in main.field.cells:
		if Instant.build(main, c):
			barracks = c
			break
	main.set_build(0)
	gs.gold = 1000
	fails += _check(main.select_building(barracks) and not Instant.upgrade(main), "청동 주조 전에는 레벨 2 강화 불가")
	main._refresh_hud()
	fails += _check(main.upgrade_button.disabled and "청동 주조" in main.upgrade_button.tooltip_text, "레벨업 버튼 툴팁에 필요 연구: " + main.upgrade_button.tooltip_text)
	fails += _check(main.research("bronze") and Instant.upgrade(main), "청동 주조 뒤 병영 레벨 2 강화")
	fails += _check(not Instant.upgrade(main), "철기 제작 전에는 레벨 3 강화 불가")
	fails += _check(main.research("ironwork") and Instant.upgrade(main) and main.field.levels[barracks] == 3, "철기 제작 뒤에는 레벨 3 강화")
	# 공학: 레벨업 비용 할인, 건설비는 그대로
	var path: Array[String] = ["archery", "fortification", "engineering"] # 전투 가지: 채광 → 궁술 → 축성 → 공학 (기획서 5.4)
	var all_ok: bool = true
	for id: String in path:
		all_ok = main.research(id) and all_ok
	fails += _check(all_ok, "공학까지 연구")
	fails += _check(main._cost_of(Balance.HOUSE) == 20 and gs.upgrade_discounted(20) == 16, "공학: 건설 20, 레벨업 20 → 16골드")
	fails += _check(main.research("math") and main.research("measures") and main.research("commerce") and main.research("currency"), "수학·도량형·상업·화폐 연구")
	main.set_build(0)
	main._toggle_research()
	fails += _check(main.research_panel.visible, "연구 패널이 열린다")
	fails += _check(main._speed() == 0.0, "연구 패널이 열려 있으면 게임 시간이 멈춘다")
	var shade: ColorRect = main.research_shade
	fails += _check(shade.visible and shade.mouse_filter == Control.MOUSE_FILTER_STOP and shade.get_index() == main.layer.get_child_count() - 1 and shade.get_global_rect().encloses(main.build_panel.get_global_rect()) and shade.get_global_rect().encloses(main.dropdown_panel.get_global_rect()), "연구 창 뒤 막이 화면 전체를 덮어 아래 UI를 누를 수 없다")
	var zoom_before: float = main._zoom
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	main._unhandled_input(wheel)
	fails += _check(main._zoom == zoom_before, "연구 패널이 열려 있으면 휠로 줌이 바뀌지 않는다")
	main.select_tech("tools")
	fails += _check(main.selected_tech == "tools" and Balance.TECHS["tools"]["desc"] in main.tech_detail.text and main.research_buttons["tools"] is TextureButton and main.research_buttons["tools"].tooltip_text == Balance.TECHS["tools"]["name"], "연구를 고르면 상세 창에 효과, 트리는 아이콘 버튼에 이름 툴팁")
	main._toggle_research()
	fails += _check(not main.research_panel.visible and not main.research_shade.visible, "연구 패널이 닫힌다(막도 사라진다)")
	fails += _check(main._speed() > 0.0, "연구 패널을 닫으면 시간이 다시 흐른다")
	# 전투를 돌리면 연구 효과(단련, 상업)가 적용된 채로 끝난다
	main.research("archery") # 이미 했으므로 무시되어야 한다
	main.call_wave()
	for _i in 6000: # 넓은 맵이라 먼 곳에 내린 해적까지 잡는 데 오래 걸릴 수 있다
		if main.battle.enemies_left() == 0 or main.over: # 실시간이라 웨이브를 다 막아도 전투는 이어진다 (기획서 2장)
			break
		main.battle.tick(0.1)
	fails += _check(main.battle.enemies_left() == 0 and gs.wave == 2, "연구를 한 상태로 웨이브 승리")
	print("M9 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
