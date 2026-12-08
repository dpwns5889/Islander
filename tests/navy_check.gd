extends SceneTree
## 대장간·등대·조선소와 전함 점검 (기획서 5.1.2, 6장)
## godot --headless --script tests/navy_check.gd


func _initialize() -> void:
	var fails: int = 0
	var f: Field = preload("res://tests/small_field.gd").make()
	f.territory_enabled = true
	root.add_child(f)
	var p: Piece = Piece.new()
	for y in 5:
		for x in 5:
			p.cells.append(Vector2i(x, y))
			p.terrain.append(Piece.PLAINS)
	p.hq_index = 12
	f.place(p, Vector2i(4, 4)) # 땅 (4~8, 4~8), 도시 (6, 6)
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	gs.gold = 5000
	gs.food = 5000
	var b: Battle = Battle.new()
	root.add_child(b)
	b.setup(f, gs)
	# 대장간 강화 연구 (기획서 5.1.2): 골드, 30초, 모든 병사 +10%, 한 번에 하나, 같은 줄은 한 곳, 레벨이 단계를 연다
	var bar: Vector2i = Vector2i(5, 5)
	var smithy: Vector2i = Vector2i(7, 5)
	var smithy2: Vector2i = Vector2i(8, 5)
	f.build(Balance.BARRACKS, bar)
	f.build(Balance.SMITHY, smithy)
	f.build(Balance.SMITHY, smithy2)
	var old: Unit = b.army()[0]
	var atk0: float = old.atk
	var hp0: float = old.hp
	fails += _check(b.start_forge(smithy, "atk") and gs.gold == 4800, "공격 강화 1단계: 200골드")
	fails += _check(not b.start_forge(smithy, "hp"), "대장간 하나는 한 번에 연구 하나")
	fails += _check(not b.start_forge(smithy2, "atk"), "같은 줄은 한 곳에서만")
	fails += _check(b.cancel_forge(smithy) and gs.gold == 5000, "취소하면 전액 환불")
	b.start_forge(smithy, "atk")
	for _i in 295:
		b.tick(0.1)
	fails += _check(gs.forge["atk"] == 0, "30초 전에는 끝나지 않는다")
	for _i in 10:
		b.tick(0.1)
	fails += _check(gs.forge["atk"] == 1 and is_equal_approx(old.atk, atk0 * 1.1) and is_equal_approx(old.hp, hp0), "1단계: 이미 있는 병사 공격 ×1.1, 체력 그대로 (%.2f)" % old.atk)
	b.start_forge(smithy, "atk")
	for _i in 305:
		b.tick(0.1)
	fails += _check(gs.forge["atk"] == 2 and is_equal_approx(old.atk, atk0 * 1.2) and not b.can_forge(smithy, "atk"), "2단계: ×1.2, 레벨 1 대장간은 2단계까지")
	f.upgrade(smithy)
	fails += _check(b.can_forge(smithy, "atk") and b.forge_cost("atk") == 700, "레벨 2: 3단계 700골드")
	var made: Unit = b._train(Balance.U_GUARD, bar)
	fails += _check(is_equal_approx(made.atk, Balance.UNITS[Balance.U_GUARD]["atk"] * 1.2), "새 병사도 공격 +20%")
	b.start_forge(smithy2, "hp")
	var g0: int = gs.gold
	f.damage(smithy2, 9999.0)
	b.tick(0.1)
	fails += _check(not b.forge_jobs.has(smithy2) and gs.gold == g0 + 200 and gs.forge["hp"] == 0, "대장간이 무너지면 연구 환불")
	# 등대: 레벨별 시야
	var light: Vector2i = Vector2i(8, 8)
	f.build(Balance.LIGHTHOUSE, light)
	fails += _check(f.lighthouses().get(light, 0.0) == 6.0, "등대 레벨 1: 시야 6칸")
	f.upgrade(light)
	f.upgrade(light)
	fails += _check(f.lighthouses().get(light, 0.0) == 10.0, "등대 레벨 3: 시야 10칸")
	# 조선소: 물 위, 전함 1척
	var yard: Vector2i = Vector2i(9, 6)
	fails += _check(f.can_build(Balance.SHIPYARD, yard) or not f.in_territory(yard), "조선소는 물 위에 짓는다")
	f.build(Balance.SHIPYARD, yard)
	fails += _check(not b.can_queue(yard, "naval"), "조선 연구 전에는 전함 불가")
	gs.researched["shipbuilding"] = true
	fails += _check(not b.can_queue(yard, "melee") and not b.can_queue(bar, "naval"), "조선소는 전함만, 병영은 병사만")
	gs.relics.append("war_drum")
	fails += _check(b.train_price("naval") == 40 and is_equal_approx(b.train_time("naval"), 30.0), "징병관의 북은 전함에 적용하지 않음")
	gs.relics.clear()
	fails += _check(b.queue_unit(yard, "naval"), "전함 대기열")
	b._queue_tick(Balance.TRAIN["naval"]["time"] + 0.1)
	fails += _check(b.warships.size() == 1 and b.warships[0].kind == Balance.U_GALLEY and f.terrain_at(f.world_to_cell(b.warships[0].position)) == Field.SEA, "갤리선 1척이 조선소 옆 바다에")
	var w: Unit = b.warships[0]
	fails += _check(b.army().has(w) and b.pop_used() == b.army().size(), "전함도 인구 1")
	# 땅을 누르면 가장 가까운 물 칸으로
	b.command_move(Vector2i(6, 6), [w])
	fails += _check(f.terrain_at(w.order) == Field.SEA and (w.order - Vector2i(6, 6)).length() <= 3.0, "땅 칸 명령 → 가까운 물 칸 %s" % w.order)
	w.order = Vector2i(-1, -1)
	# 해적선을 가라앉히면 탄 해적도 없다
	var ship: Unit = b._add_unit(Balance.U_SHIP, w.position + Vector3(1.5, 0.0, 0.0), 1.0)
	ship.crew_kinds = [Balance.U_PIRATE, Balance.U_PIRATE]
	fails += _check(is_equal_approx(ship.hp, 60.0), "해적선 체력 60")
	for _i in 200:
		b._warship_turn(w, 0.1)
		b._prune(b.ships)
	fails += _check(b.ships.is_empty() and b.pirates.is_empty(), "전함이 해적선을 가라앉히고, 탄 해적은 상륙하지 못한다")
	# 원거리 적만 전함을 쏜다
	var xbow: Unit = b._add_unit(Balance.U_CROSSBOW, w.position + Vector3(1.0, 0.0, 0.0), 1.0)
	xbow.island = -5 # 같은 섬의 병사·건물을 노리지 않게
	xbow.speed = 0.0
	var whp: float = w.hp
	b._pirate_turn(xbow, 0.1)
	fails += _check(w.hp < whp, "석궁수는 사거리 안 전함을 쏜다")
	var axe: Unit = b._add_unit(Balance.U_AXE, w.position + Vector3(0.5, 0.0, 0.0), 1.0)
	axe.island = -5
	axe.speed = 0.0
	whp = w.hp
	b._pirate_turn(axe, 0.1)
	fails += _check(is_equal_approx(w.hp, whp), "근접 적은 전함을 공격하지 못한다")
	print("해군 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
