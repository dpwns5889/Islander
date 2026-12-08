extends SceneTree
## R1 화면 흐름 점검: 개척자로 시작(맵 중심에 가까운 시작 섬, 경비병 2명과 함께) → 첫 도시, 카메라(가운데 버튼 드래그 회전·좌클릭 드래그는 회전 안 함·휠·가장자리), 경비병 2명·도시 공격 없음
## godot --headless --script tests/r1_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false
	root.add_child(main)
	await process_frame
	var f: Field = main.field
	var b: Battle = main.battle
	fails += _check(f.hqs.is_empty() and f.cells.size() > 1000 and b != null, "시작: 도시 없이 시간이 흐른다 (땅 %d칸)" % f.cells.size())
	var mid: Vector2 = Vector2(f.bounds.get_center())
	var near: Vector2i = f.settler_start()
	for c: Vector2i in f.start_cells():
		if Vector2(c).distance_squared_to(mid) < Vector2(near).distance_squared_to(mid):
			near = Vector2i(-1, -1)
	fails += _check(near.x >= 0 and f.start_cells().has(near), "시작 칸은 시작 섬 평원 중 맵 중심에 가장 가까운 칸 (%s)" % near)
	var setl: Array[Unit] = b.settlers()
	fails += _check(setl.size() == 1 and f.world_to_cell(setl[0].position) == near and main.selected_settler == setl[0], "시작 개척자 1명이 그 칸에 있고 골라져 있다")
	fails += _check(b.army().size() == Balance.HQ_GUARDS and f.world_to_cell(b.army()[0].position) == near and b.army()[0].squad == 0, "경비병 %d명(부대 없음)이 개척자와 함께 시작한다" % Balance.HQ_GUARDS)
	fails += _check(main._pan.distance_to(f.cell_to_world(near) - f.center_world()) < 0.01 and is_equal_approx(main._zoom, 1.0), "카메라가 배율 1로 개척자를 비춘다")
	fails += _check(main.res_bar.visible and main.build_panel.visible and main.wave_button.visible and is_equal_approx(main.wave_timer, Balance.WAVE_FIRST_DELAY), "처음부터 자원·건설·웨이브가 보이고 첫 웨이브까지 3분")
	fails += _check(main.status.text.contains("첫 도시"), "첫 도시 안내 문구")
	fails += _check(not main.found_start(Vector2i(0, 0)), "바다에는 세울 수 없다")
	var start: Vector2i = f.start_cells().keys()[0]
	fails += _check(main.found_start(start) and f.hqs.has(start) and b.settlers().is_empty(), "개척자로 첫 도시를 세운다")
	fails += _check(not main.found_start(f.start_cells().keys()[-1]), "두 번째 시작 자리는 고를 수 없다")
	fails += _check(main._pan.distance_to(f.cell_to_world(start) - f.center_world()) < 0.01 and is_equal_approx(main._zoom, 1.0), "카메라가 첫 도시를 비춘다")
	# 카메라: 좌클릭 드래그는 사각형 선택이라 회전하지 않고, 가운데 버튼 드래그가 회전한다 (기획서 7.2)
	var yaw0: float = main._yaw
	_mouse(main, true, Vector2(300, 300))
	_motion(main, Vector2(380, 300), Vector2(80, 0))
	_mouse(main, false, Vector2(380, 300))
	fails += _check(is_equal_approx(main._yaw, yaw0) and not main.select_box.visible, "좌클릭 드래그는 회전하지 않고 놓으면 사각형이 사라진다")
	_mouse(main, true, Vector2(300, 300), MOUSE_BUTTON_MIDDLE)
	_motion(main, Vector2(340, 300), Vector2(40, 0))
	_motion(main, Vector2(380, 300), Vector2(40, 0))
	_mouse(main, false, Vector2(380, 300), MOUSE_BUTTON_MIDDLE)
	fails += _check(not is_equal_approx(main._yaw, yaw0), "가운데 버튼 드래그는 회전한다 (%.1f → %.1f)" % [yaw0, main._yaw])
	for i in 30:
		main._wheel_zoom(1.0 / Balance.ZOOM_STEP)
	fails += _check(is_equal_approx(main._zoom, Balance.ZOOM_MAX), "휠 축소는 %.1f배까지" % Balance.ZOOM_MAX)
	var pan0: Vector3 = main._pan
	main._pan_camera(Vector2(-50, 0))
	fails += _check(main._pan != pan0, "카메라 이동")
	# 경비병 2명, 도시는 공격하지 않는다, 우클릭 이동
	fails += _check(b.soldiers.size() == Balance.HQ_GUARDS, "도시를 세운 뒤에는 경비병 %d명만 남는다" % Balance.HQ_GUARDS)
	var pirate: Unit = b._add_unit(Balance.U_PIRATE, f.cell_to_world(start) + Vector3(1.0, 0.0, 0.0), 1.0)
	var hp0: float = pirate.hp
	b._towers_turn(1.0)
	fails += _check(is_equal_approx(pirate.hp, hp0), "도시는 해적을 쏘지 않는다")
	var right: InputEventMouseButton = InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	var walk: Vector2i = start
	for c: Vector2i in f.territory_of[start]:
		if f.is_walkable(c) and c != start:
			walk = c
	main.select_units(b.army())
	fails += _check(main.command_move(walk) and b.army()[0].order == walk, "경비병을 고르고 이동 명령")
	print("R1 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _mouse(main: Node, pressed: bool, pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	main._unhandled_input(e)


func _motion(main: Node, pos: Vector2, rel: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	main._unhandled_input(e)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
