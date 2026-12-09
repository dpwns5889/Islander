extends SceneTree
const Instant = preload("res://tests/instant.gd") ## 건설·강화 공사를 바로 끝낸다
## R3 화면 흐름 점검 (0.3.01 유닛 생산): 선택 줄, 드래그 사각형 선택, Ctrl+숫자 부대 지정·숫자 부르기·두 번 눌러 카메라,
## 고른 유닛만 우클릭 이동(없으면 무시), 병영 패널의 유닛 생산·대기열 취소, 인구 표시·상한 툴팁, 집결지, 사격장 숨김
## godot --headless --script tests/r3_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false
	root.add_child(main)
	await process_frame
	var gs: Node = root.get_node("GameState")
	var f: Field = main.field
	main.found_start(preload("res://tests/coastal_start.gd").pick(f))
	var b: Battle = main.battle
	gs.gold = 1000
	gs.food = 1000
	main._refresh_hud()
	fails += _check(main.pop_label.text == "2/12", "왼쪽 위에 인구 2/12 (%s)" % main.pop_label.text)
	fails += _check(not main.build_buttons.has(Balance.SHOOTING_RANGE), "사격장은 건설 목록에 없다")
	# 고른 유닛이 없으면 우클릭은 아무 일도 없다
	var walk: Vector2i = f.hq
	for c: Vector2i in f.territory_of[f.hq]:
		if f.is_walkable(c) and c != f.hq:
			walk = c
	main.select_units([])
	fails += _check(main.selected_units.is_empty() and not main.command_move(walk) and b.soldiers.all(func(u: Unit) -> bool: return u.order.x < 0), "고른 유닛이 없으면 이동 명령 없음")
	# 드래그 사각형으로 경비병을 고른다
	var at: Vector2 = main.pixel.unproject(b.army()[0].position)
	_drag(main, at - Vector2(40, 40), at + Vector2(40, 40))
	main._refresh_hud()
	fails += _check(main.selected_units.size() == Balance.HQ_GUARDS and main.select_label.visible and main.select_label.text.begins_with("경비병 2"), "드래그로 경비병 2명을 고르고 선택 줄에 보인다 (%s)" % main.select_label.text)
	fails += _check(main.selected_units.all(func(u: Unit) -> bool: return u.ring != null and u.ring.visible), "고른 유닛 발밑에 고리")
	fails += _check(main.command_move(walk) and b.army().all(func(u: Unit) -> bool: return u.order == walk), "고른 유닛이 우클릭한 곳으로 간다")
	# Ctrl+1로 부대 지정, 빈 곳 클릭으로 해제, 1로 다시 부르기
	_key(main, KEY_1, false, true)
	main._refresh_hud()
	fails += _check(b.group_units(1).size() == Balance.HQ_GUARDS and "[부대 1]" in main.select_label.text, "Ctrl+1: 1번 부대 (%s)" % main.select_label.text)
	main.select_units([])
	_key(main, KEY_1, false, false)
	fails += _check(main.selected_units.size() == Balance.HQ_GUARDS, "숫자키 1: 1번 부대를 고른다")
	_key(main, KEY_5, false, false)
	fails += _check(main.selected_units.size() == Balance.HQ_GUARDS, "없는 부대 번호는 무시")
	# 병영: 유닛 생산 버튼과 대기열
	main.set_build(Balance.BARRACKS)
	var bar: Vector2i = Vector2i(-1, -1)
	for c: Vector2i in f.territory_of[f.hq]:
		if bar.x < 0 and Instant.build(main, c):
			bar = c
	fails += _check(bar.x >= 0 and b.army().size() == Balance.HQ_GUARDS, "병영을 지어도 병사가 공짜로 나오지 않는다")
	main.select_units([])
	main.select_building(bar)
	main._refresh_hud()
	var melee: Button = main.train_buttons["melee"]
	var ranged: Button = main.train_buttons["ranged"]
	fails += _check(melee.visible and not melee.disabled and melee.text == "경비병 10G (10초)" and ranged.disabled and "궁술" in ranged.tooltip_text, "병영 패널: 근접 가능, 원거리는 궁술 필요 (%s)" % melee.text)
	fails += _check(main.queue_selected("melee") and main.queue_buttons[0].visible and "10초" in main.queue_buttons[0].text, "근접 1명 생산: 대기열에 10초")
	main.queue_selected("melee")
	var g0: int = gs.gold
	fails += _check(main.cancel_queued(1) and gs.gold == g0 + 10 and not main.queue_buttons[1].visible, "대기열을 누르면 취소·환불")
	# 병영을 고른 채 우클릭: 집결지 깃발
	var rally: Vector2i = walk
	main._unhandled_input(_right_click(main, rally))
	main._refresh_hud()
	fails += _check(b.rallies.get(bar, Battle.NO_CELL) == main._hover_cell() and main.rally_marker.visible, "병영을 고르고 우클릭하면 집결지와 깃발")
	for _i in 105:
		b.tick(0.1)
	main._refresh_hud()
	fails += _check(b.army().size() == 3 and main.pop_label.text == "3/12", "생산이 끝나면 인구 3/12")
	# 인구가 차면 버튼에 이유
	while b.pop_used() < b.pop_cap():
		b._spawn_unit(Balance.U_GUARD, f.hq)
	main._refresh_hud()
	fails += _check("인구 상한" in melee.tooltip_text, "인구가 차면 대기열이 멈춘다는 툴팁 (%s)" % melee.tooltip_text)
	# Shift+숫자로 더하고, 두 번 누르면 카메라가 부대로 간다
	var newbie: Unit = b.army()[2]
	main.select_units([newbie])
	_key(main, KEY_2, false, true)
	_key(main, KEY_1, true, false)
	fails += _check(main.selected_units.size() == Balance.HQ_GUARDS + 1, "Shift+1: 1번 부대를 더한다")
	main._pan = Vector3(30, 0, 30)
	_key(main, KEY_2, false, false)
	_key(main, KEY_2, false, false)
	var pos: Vector3 = newbie.position - f.center_world()
	fails += _check(main.selected_units == [newbie] and Vector2(main._pan.x - pos.x, main._pan.z - pos.z).length() < 1.0, "숫자키를 두 번 빠르게 누르면 카메라가 그 부대로 간다")
	print("R3 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _drag(main: Node, from: Vector2, to: Vector2) -> void:
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	main._unhandled_input(down)
	var mv: InputEventMouseMotion = InputEventMouseMotion.new()
	mv.position = to
	main._unhandled_input(mv)
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to
	main._unhandled_input(up)


## 우클릭 이벤트: 실제 마우스 위치는 옮길 수 없어 _hover_cell 값을 그대로 쓴다
func _right_click(_main: Node, _c: Vector2i) -> InputEventMouseButton:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = true
	return e


func _key(main: Node, code: Key, shift: bool, ctrl: bool) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.shift_pressed = shift
	e.ctrl_pressed = ctrl
	main._unhandled_input(e)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
