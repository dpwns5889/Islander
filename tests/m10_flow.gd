extends SceneTree
## 전투 개선 화면 흐름 점검: godot --headless --script tests/m10_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false # 마우스 위치로 카메라가 움직이지 않게
	root.add_child(main)
	await process_frame
	fails += _check(main.command_move(main.field.start_cells().keys()[0]) and main.selected_settler != null, "첫 도시 전에는 골라져 있는 시작 개척자가 움직인다 (기획서 2장)")
	main.found_start(preload("res://tests/coastal_start.gd").pick(main.field))
	var land: Vector2i = main.field.hq
	fails += _check(not main.build_buttons.has(99), "집결지 버튼은 없다")
	fails += _check(main.speed_button.visible and main.battle.speed_scale == 1.0 and main.speed_button.text == "배속 x1", "도시를 세우면 배속 x1 버튼")
	main.cycle_speed()
	fails += _check(main.battle.speed_scale == 2.0 and main.speed_button.text == "배속 x2", "배속 x2")
	main.cycle_speed()
	fails += _check(main.battle.speed_scale == 4.0 and main.speed_button.text == "배속 x4", "배속 x4")
	main.cycle_speed()
	fails += _check(main.battle.speed_scale == 1.0, "다시 x1")
	fails += _check(not main.command_move(Vector2i(0, 0)), "바다 칸은 이동 목표가 될 수 없다")
	main.select_units(main.battle.army())
	fails += _check(main.command_move(land) and main.battle.army()[0].order == main.field.free_cell(land), "유닛을 고르고 도시 칸을 클릭하면 가장 가까운 빈 칸으로 이동")
	# 바다를 우클릭하면 고른 전함만 간다 (기획서 6장)
	var sea: Vector2i = main.field.bounds.position + Vector2i(2, 2)
	var gal: Unit = main.battle._add_unit(Balance.U_GALLEY, main.field.cell_to_world(sea + Vector2i(1, 0)), 1.0)
	var foot: Unit = main.battle.army()[0]
	var foot_order: Vector2i = foot.order
	main.select_units([foot, gal])
	fails += _check(main.command_move(sea) and gal.order == sea and foot.order == foot_order, "바다 우클릭은 전함만 그 칸으로 (%s)" % gal.order)
	main.battle.warships.erase(gal)
	gal.queue_free()
	main.call_wave()
	for _i in 6000: # 넓은 맵이라 먼 곳에 내린 해적까지 잡는 데 오래 걸릴 수 있다
		if main.battle.enemies_left() == 0 or main.over:
			break
		main.battle.tick(0.1)
	main._refresh_hud()
	fails += _check(main.battle.enemies_left() == 0 and main.speed_button.visible, "웨이브를 막아도 전투와 배속 버튼은 이어진다 (실시간, 기획서 2장)")
	print("전투 개선 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
