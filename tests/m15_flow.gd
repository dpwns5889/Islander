extends SceneTree
const Instant = preload("res://tests/instant.gd") ## 건설·강화 공사를 바로 끝낸다
## 교역 NPC·건설 메뉴 화면 흐름 점검: godot --headless --script tests/m15_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false # 마우스 위치로 카메라가 움직이지 않게
	root.add_child(main)
	await process_frame
	var gs: Node = root.get_node("GameState")
	main.found_start(preload("res://tests/coastal_start.gd").pick(main.field))
	gs.gold = 1000
	gs.researched["measures"] = true
	gs.researched["commerce"] = true
	gs.researched["banking"] = true
	# 1. 건설 메뉴: 카테고리를 누르면 목록이 열리고, 건물을 고르면 닫힌다
	fails += _check(main.category_buttons.size() == 5 and not main.dropdown_panel.visible, "카테고리 버튼 5개, 목록은 닫혀 있다")
	main._toggle_category(0) # 상업
	fails += _check(main.open_category == 0 and main.dropdown_panel.visible and main.dropdown_lists[0].visible and not main.dropdown_lists[1].visible and main.category_buttons[0].button_pressed, "상업 목록이 열리고 버튼이 눌린 모양")
	fails += _check("교역소" in main.build_buttons[Balance.TRADING_POST].text and "시장" in main.build_buttons[Balance.MARKET].text and main.build_buttons[Balance.HOUSE].get_parent() == main.dropdown_lists[0], "상업 목록에 집·시장·교역소")
	main._toggle_category(0)
	fails += _check(main.open_category == -1 and not main.dropdown_panel.visible and not main.category_buttons[0].button_pressed, "다시 누르면 닫힌다")
	for k in [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B]: # 단축키 Z X C V B = 상업·생산·군사·해상·과학
		_key(main, k)
		fails += _check(main.open_category == main.CATEGORY_KEYS.find(k), "단축키 %s로 카테고리 %d" % [OS.get_keycode_string(k), main.CATEGORY_KEYS.find(k)])
	_key(main, KEY_B)
	fails += _check(main.open_category == -1, "같은 단축키를 다시 누르면 닫힌다")
	main._toggle_category(0)
	main._toggle_category(1)
	fails += _check(main.open_category == 1 and not main.dropdown_lists[0].visible, "다른 카테고리로 바꿀 수 있다")
	main._toggle_category(0)
	main._on_build_button(Balance.TRADING_POST)
	fails += _check(main.build_id == Balance.TRADING_POST and main.open_category == -1 and not main.dropdown_panel.visible, "건물을 고르면 설치 모드, 목록은 닫힌다")
	var post: Vector2i = Vector2i(-1, -1)
	var bb: Rect2i = main.field.bounds # 교역소는 물 위에 짓는다
	for y in range(bb.position.y, bb.end.y):
		for x in range(bb.position.x, bb.end.x):
			if post.x < 0 and Instant.build(main, Vector2i(x, y)):
				post = Vector2i(x, y)
	fails += _check(post.x >= 0 and main.field.trading_post() == post and main.build_id == 0, "교역소 설치, 설치 모드 종료")
	main.set_build(Balance.TRADING_POST)
	fails += _check(not main._build_ok(Vector2i(post.x + 1, post.y)), "교역소는 두 번째를 지을 수 없다")
	main.set_build(0)
	# 2. 교역소를 지은 지 2분 뒤 첫 방문, 그 뒤 6분마다 (기획서 5.6)
	fails += _check(not main.npc_present and not main.trade_button.visible and is_equal_approx(main.npc_next_time, main.game_time + Balance.TRADE_FIRST_DELAY), "처음에는 NPC가 없고 2분 뒤 올 예정")
	main.advance(Balance.TRADE_FIRST_DELAY + 0.1)
	main._refresh_hud()
	fails += _check(main.npc_present and main.trade_button.visible and main.npc_node != null, "2분 뒤 NPC 방문, 버튼 표시")
	fails += _check(main.trade_buttons.keys() == ["relic"], "거래는 유물 구매 하나")
	fails += _check(is_equal_approx(main.npc_next_time - main.game_time, Balance.TRADE_INTERVAL - 0.1), "다음 방문은 6분 뒤")
	# 3. 거래 창을 닫아도 버튼으로 다시 열 수 있다
	main._toggle_trade()
	fails += _check(main.trade_panel.visible, "거래 창이 열린다")
	main._toggle_trade()
	fails += _check(not main.trade_panel.visible and main.trade_button.visible and main.npc_present, "닫아도 버튼과 NPC는 남는다")
	main._toggle_trade()
	fails += _check(main.trade_panel.visible, "다시 열 수 있다")
	# 4. 유물 구매: 500골드, 방문당 한 번 (기획서 5.6)
	gs.gold = 499
	main._refresh_hud()
	fails += _check(main.trade_buttons["relic"].disabled and not main.do_trade("relic"), "골드가 모자라면 못 산다")
	gs.gold = 1000
	fails += _check(main.do_trade("relic") and gs.gold == 500 and gs.relics.size() == 1, "500골드로 유물 하나")
	fails += _check(not main.do_trade("relic") and gs.relics.size() == 1, "방문당 한 번뿐")
	# 5. 60초 머물고 떠난다
	main.advance(Balance.TRADE_STAY)
	main._refresh_hud()
	fails += _check(not main.npc_present and not main.trade_button.visible and not main.trade_panel.visible and main.npc_node == null, "60초 뒤 NPC가 떠난다")
	# 6. 6분 뒤 다시 방문하면 또 살 수 있다
	gs.gold = 1000
	main.select_building(post)
	fails += _check(Instant.upgrade(main) and main.field.levels[post] == 2, "교역소 레벨 2")
	main.advance(main.npc_next_time - main.game_time + 0.1)
	gs.gold = 1000
	fails += _check(main.npc_present and main.do_trade("relic") and gs.relics.size() == 2 and gs.relics[0] != gs.relics[1], "6분 뒤 다시 방문, 다른 유물을 또 산다")
	# 7. 교역소가 없으면 방문하지 않는다
	main.field.damage(post, 9999.0)
	fails += _check(main.field.trading_post() == Vector2i(-1, -1), "교역소 파괴")
	main.advance(Balance.TRADE_INTERVAL + 1.0)
	fails += _check(not main.npc_present and main.npc_next_time == -1.0, "교역소가 없으면 NPC가 떠나고 다시 오지 않는다")
	print("교역 NPC 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1


func _key(main: Node, k: Key) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = k
	e.pressed = true
	main._unhandled_input(e)
