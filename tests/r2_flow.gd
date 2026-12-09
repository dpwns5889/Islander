extends SceneTree
const Instant = preload("res://tests/instant.gd") ## 건설·강화 공사를 바로 끝낸다
## R2 화면 흐름 점검: 실시간 루프 — 10초 생산 틱, 3분 뒤 첫 웨이브와 2분 간격, 웨이브 부르기 보너스, 겹치는 웨이브,
## 일시정지·배속, 5초 수리와 적 근처 금지, 교역 NPC 시간 일정, 30웨이브 승리, 전투 중 건설
## godot --headless --script tests/r2_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false
	root.add_child(main)
	await process_frame
	var gs: Node = root.get_node("GameState")
	var f: Field = main.field
	var b: Battle = main.battle
	fails += _check(b != null and is_equal_approx(main.wave_timer, Balance.WAVE_FIRST_DELAY), "판이 시작되면 전투가 돌고 첫 웨이브까지 3분")
	var gold_start: int = gs.gold
	main.advance(10.0)
	fails += _check(is_equal_approx(main.game_time, 10.0) and is_equal_approx(main.wave_timer, Balance.WAVE_FIRST_DELAY - 10.0) and gs.gold == gold_start, "도시 전에도 시간이 흐르고 웨이브 타이머가 줄지만 생산은 없다")
	main.found_start(preload("res://tests/coastal_start.gd").pick(f))
	for t: String in ["settlement"]: # 강화 잠금 연구 (기획서 5.2)
		gs.researched[t] = true
	# 생산 틱
	var g0: int = gs.gold
	var inc: Vector2i = f.income(gs.researched)
	main.advance(9.0)
	fails += _check(gs.gold == g0, "10초 전에는 생산이 없다")
	main.advance(1.5)
	fails += _check(gs.gold == g0 + inc.x and f.hq_food[f.hq] == inc.y, "10초마다 골드 +%d, 도시 식량 누적 +%d" % [inc.x, inc.y])
	# 전투 중에도 건설
	gs.gold = 1000
	main.set_build(Balance.BARRACKS)
	var built: bool = false
	for c: Vector2i in f.territory_of[f.hq]:
		if not built and Instant.build(main, c):
			built = true
	fails += _check(built and b.soldiers.size() == Balance.HQ_GUARDS, "전투 중에도 지을 수 있다 (병영은 생산만, R3)")
	# 첫 웨이브
	main.advance(Balance.WAVE_FIRST_DELAY - main.game_time + 0.1)
	fails += _check(gs.wave == 2 and b.enemies_left() > 0 and main.wave_timer > Balance.WAVE_INTERVAL - 1.0, "3분이 지나면 1웨이브가 오고 다음은 2분 뒤 (남은 적 %d)" % b.enemies_left())
	# 웨이브 부르기: 남은 시간 1초당 골드 0.5
	main.advance(20.0)
	var left: float = main.wave_timer
	g0 = gs.gold
	fails += _check(main.call_wave() and gs.gold == g0 + floori(left * Balance.CALL_WAVE_GOLD) and gs.wave == 3, "웨이브 부르기: 골드 +%d, 2웨이브가 바로 온다" % floori(left * Balance.CALL_WAVE_GOLD))
	fails += _check(is_equal_approx(main.wave_timer, Balance.WAVE_INTERVAL), "부르면 다음 타이머는 2분부터")
	# 일시정지
	main.toggle_pause()
	fails += _check(main.paused and b.speed_scale == 0.0 and main._speed() == 0.0, "일시정지면 시간이 멈춘다")
	var t0: float = main.game_time
	main._process(1.0)
	fails += _check(main.game_time == t0, "일시정지 중에는 게임 시간이 흐르지 않는다")
	main.set_build(Balance.HOUSE)
	built = false
	for c: Vector2i in f.territory_of[f.hq]:
		if not built and Instant.build(main, c):
			built = true
	fails += _check(built, "일시정지 중에도 건설할 수 있다")
	main.toggle_pause()
	main.cycle_speed()
	fails += _check(not main.paused and b.speed_scale == 2.0, "배속 x2")
	main.cycle_speed()
	main.cycle_speed()
	# 수리: 5초에 걸쳐 차고, 3칸 안에 적이 있으면 못 한다
	b.clear_enemies()
	var house: Vector2i = Vector2i(-1, -1)
	for c: Vector2i in f.buildings:
		if f.buildings[c] == Balance.HOUSE:
			house = c
	f.damage(house, f.max_hp(house) * 0.8)
	var enemy: Unit = b._add_unit(Balance.U_PIRATE, f.cell_to_world(house), 1.0)
	fails += _check(not main.can_repair(house), "적이 3칸 안이면 수리할 수 없다")
	enemy.queue_free()
	b.pirates.erase(enemy)
	main.select_building(house)
	g0 = gs.gold
	var cost: int = f.repair_cost(house)
	fails += _check(main.repair_selected() and gs.gold == g0 - cost and f.hp_ratio(house) < 1.0, "수리 비용을 내면 바로 다 차지 않는다")
	fails += _check(not main.repair_selected(), "수리 중에는 다시 수리하지 않는다")
	main.advance(2.5)
	var mid: float = f.hp_ratio(house)
	main.advance(3.0)
	fails += _check(mid > 0.6 and mid < 1.0 and f.hp_ratio(house) >= 1.0 and not main.repairing.has(house), "5초에 걸쳐 체력이 찬다 (중간 %.2f)" % mid)
	# 교역 NPC: 지은 지 2분 뒤, 60초 머문다, 6분마다
	gs.researched["commerce"] = true
	main.set_build(Balance.TRADING_POST)
	var post: Vector2i = Vector2i(-1, -1)
	for c: Vector2i in f.territory_of[f.hq]:
		if post.x < 0 and Instant.build(main, c):
			post = c
	fails += _check(post.x >= 0 and is_equal_approx(main.npc_next_time, main.game_time + Balance.TRADE_FIRST_DELAY), "교역소를 지으면 2분 뒤 방문 예정")
	main.advance(Balance.TRADE_FIRST_DELAY + 0.1)
	fails += _check(main.npc_present, "2분 뒤 NPC 방문")
	main.advance(Balance.TRADE_STAY)
	fails += _check(not main.npc_present, "60초 뒤 떠난다")
	b.clear_enemies()
	# 공사 10초: 짓는 동안 효과 없음, 취소하면 전액 환불, 레벨업도 10초 동안 이전 레벨 (기획서 5.1.1)
	gs.gold = 1000
	main.set_build(Balance.HOUSE)
	var new_house: Vector2i = Vector2i(-1, -1)
	for c: Vector2i in f.territory_of[f.hq]:
		if new_house.x < 0 and main.try_build(c):
			new_house = c
	fails += _check(new_house.x >= 0 and f.is_building(new_house) and is_equal_approx(f.performance(new_house), 0.0), "새로 지은 집은 공사 중이고 효과가 없다")
	main.select_building(new_house)
	main._refresh_hud()
	fails += _check("공사 취소" in main.upgrade_button.text and "건설 중 10초" in main.upgrade_effect.text, "패널: 남은 시간과 공사 취소 (%s / %s)" % [main.upgrade_button.text, main.upgrade_effect.text])
	gs.gold = 0 # 골드가 없으면 강화 갈래가 버튼을 끄려 한다
	var g1: int = gs.gold
	await process_frame # 패널이 건물 위로 자리를 잡는다
	# 실제 마우스로 누른 채 HUD가 갱신돼도(0.1초마다) 클릭이 사라지지 않는다
	var at: Vector2 = root.get_final_transform() * main.upgrade_button.get_global_rect().get_center()
	var mv: InputEventMouseMotion = InputEventMouseMotion.new()
	mv.position = at
	root.push_input(mv)
	for down: bool in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		root.push_input(e)
		if down:
			main._refresh_hud()
	fails += _check(not f.buildings.has(new_house) and gs.gold == g1 + int(Balance.BUILDINGS[Balance.HOUSE]["cost"]), "공사 취소 버튼을 누르면(누르는 동안 HUD 갱신) 집이 사라지고 전액 환불")
	gs.gold = 1000
	main.set_build(Balance.HOUSE)
	main.try_build(new_house)
	var mesh_of: Callable = func(path: String) -> Mesh: return Toon.model(path)["mesh"]
	var hm: MeshInstance3D = f._nodes[new_house][0]
	fails += _check(hm.mesh == mesh_of.call(Balance.build_model_path("house", 0.0)), "공사 0%: 공사 모델 1단계")
	main.advance(Balance.BUILD_TIME * 0.5)
	fails += _check(hm.mesh == mesh_of.call(Balance.build_model_path("house", 0.5)) and hm.mesh != mesh_of.call(Balance.build_model_path("house", 0.0)), "공사 50%: 공사 모델 2단계")
	main.advance(Balance.BUILD_TIME * 0.5 - 0.5)
	fails += _check(f.is_building(new_house) and hm.mesh == mesh_of.call(Balance.build_model_path("house", 0.9)), "10초 전에는 아직 공사 중 (공사 모델 3단계)")
	main.advance(0.6)
	fails += _check(not f.is_building(new_house) and f.performance(new_house) > 0.0, "10초가 지나면 효과가 난다")
	fails += _check(hm.mesh == mesh_of.call(Balance.model_path("house", 1)), "공사가 끝나면 정상 모델")
	main.select_building(new_house)
	fails += _check(main.upgrade_selected() and f.jobs.has(new_house) and f.levels[new_house] == 1 and f.performance(new_house) > 0.0, "레벨업 공사 중에는 레벨 1 효과를 그대로 낸다")
	fails += _check(hm.mesh == mesh_of.call(Balance.upgrade_model_path("house", 2)), "레벨업 중에는 레벨 2 강화 모델")
	f.cancel_job(new_house)
	fails += _check(hm.mesh == mesh_of.call(Balance.model_path("house", 1)), "레벨업을 취소하면 원래 모델")
	main.select_building(new_house)
	main.upgrade_selected()
	main.advance(Balance.BUILD_TIME + 0.1)
	fails += _check(not f.jobs.has(new_house) and f.levels[new_house] == 2 and hm.mesh == mesh_of.call(Balance.model_path("house", 2)), "10초 뒤 레벨 2 모델")
	# 30웨이브 승리
	gs.wave = Balance.WIN_WAVE
	main.call_wave()
	fails += _check(main.last_wave_time >= 0.0 and not main.victory_shown, "30웨이브가 왔다")
	main.advance(Balance.WAVE_INTERVAL + 1.0)
	fails += _check(gs.wave == Balance.WIN_WAVE + 1 and not main.call_wave(), "30웨이브 뒤 승리 전에는 다음 웨이브가 오지 않고 부를 수도 없다")
	b.clear_enemies()
	main.advance(0.1)
	fails += _check(main.victory_shown, "30웨이브 뒤 적이 모두 사라지면 승리")
	print("R2 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
