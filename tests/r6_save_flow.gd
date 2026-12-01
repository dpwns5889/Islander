extends SceneTree
## R6-1 저장 흐름 점검: 판 도중 저장 → 다시 띄워 불러오기하면 판 전체(적 포함)가 같다,
## 일시정지 메뉴, 저장하지 않은 진행, 패배하면 저장 삭제, 메인 메뉴의 이어하기 (기획서 7.4)
## godot --headless --script tests/r6_save_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var sm: Node = root.get_node("SaveManager")
	sm.run_path = "user://test_run.json" # 실제 저장을 건드리지 않는다
	sm.delete_run()
	var gs: Node = root.get_node("GameState")
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false
	root.add_child(main)
	await process_frame
	var f: Field = main.field
	main.found_start(preload("res://tests/coastal_start.gd").pick(f))
	gs.gold = 1000
	gs.food = 1000
	gs.research_points = 3
	main.research("tools")
	# 건물 하나는 다 짓고, 하나는 공사 중으로 남긴다
	var built: int = 0
	for c: Vector2i in f.territory.keys():
		if built < 2 and f.can_build(Balance.HOUSE, c):
			main.set_build(Balance.HOUSE)
			main.try_build(c)
			if built == 0:
				for d: Array in f.tick_jobs(100.0):
					main._job_done(d[0], d[1])
				f.damage(c, 5.0)
			built += 1
	main.select_building(f.hq)
	main.toggle_settler()
	main.call_wave()
	for _i in 40:
		main.battle.tick(0.1)
		main.advance(0.1)
	var b: Battle = main.battle
	fails += _check(b.ships.size() + b.pirates.size() > 0 and f.jobs.size() == 1 and b.settler_jobs.size() == 1, "저장 전: 적 %d, 공사 %d, 개척자 생산 %d" % [b.ships.size() + b.pirates.size(), f.jobs.size(), b.settler_jobs.size()])
	fails += _check(main.has_unsaved(), "시간이 흘러 저장하지 않은 진행이 있다")
	var before: String = JSON.stringify(RunSave.capture(main), "", true, true)
	fails += _check(main.save_run() and sm.has_run() and not main.has_unsaved(), "저장하면 파일이 생기고 저장하지 않은 진행이 없다")
	# 일시정지 메뉴: 열면 멈추고 닫으면 원래대로
	main.open_pause_menu()
	fails += _check(main.pause_menu != null and main.paused and main._speed() == 0.0, "메뉴를 열면 멈춘다")
	main.close_pause_menu()
	fails += _check(main.pause_menu == null and not main.paused, "닫으면 원래 상태(진행 중)로")
	# 다시 띄워 불러오기
	main.queue_free()
	await process_frame
	gs.load_on_start = true
	var m2: Node = load("res://assets/scenes/main.tscn").instantiate()
	m2.edge_pan = false
	root.add_child(m2)
	await process_frame
	var after: String = JSON.stringify(RunSave.capture(m2), "", true, true)
	print("저장 내용 %d글자, 유닛 %d" % [before.length(), (JSON.parse_string(before)["units"] as Array).size()])
	fails += _check(after == before, "불러오면 판 전체가 같다 (%d / %d 글자)" % [after.length(), before.length()])
	if after != before:
		for i in mini(before.length(), after.length()):
			if before[i] != after[i]:
				print("  처음 다른 곳: ", before.substr(maxi(i - 80, 0), 160), "\n  ↔ ", after.substr(maxi(i - 80, 0), 160))
				break
	fails += _check(m2.paused and m2.battle.speed_scale == 0.0, "불러온 판은 일시정지 상태")
	fails += _check(m2.field.fog_on and m2.field.hqs.size() == 1 and m2.battle.squads.size() >= 1, "안개·도시·분대")
	m2.paused = false
	m2.battle.speed_scale = 1.0
	for _i in 30:
		m2.battle.tick(0.1)
		m2.advance(0.1)
	fails += _check(m2.has_unsaved(), "불러온 뒤 진행하면 다시 저장하지 않은 진행이 생긴다")
	m2._show_defeat()
	fails += _check(not sm.has_run(), "패배하면 저장을 지운다")
	m2.queue_free()
	await process_frame
	# 메인 메뉴: 저장이 있을 때만 이어하기
	var menu: Control = load("res://assets/scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	fails += _check(not menu.continue_button.visible, "저장이 없으면 이어하기를 숨긴다")
	menu.queue_free()
	sm._write(sm.run_path, {"format": 999})
	fails += _check(not sm.has_run(), "형식 번호가 다르면 무시한다")
	sm.delete_run()
	print("R6 저장 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
		return 1
	return 0
