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
	# 대장간: 같은 영역 병영 병사 +10%, 레벨 2는 +15%, 공사 중에는 없음
	var bar: Vector2i = Vector2i(5, 5)
	var smithy: Vector2i = Vector2i(7, 5)
	f.build(Balance.BARRACKS, bar)
	f.build(Balance.SMITHY, smithy)
	fails += _check(is_equal_approx(f.smithy_mult(bar), 1.1), "대장간 레벨 1: ×1.1 (%.2f)" % f.smithy_mult(bar))
	f.upgrade(smithy)
	fails += _check(is_equal_approx(f.smithy_mult(bar), 1.15), "대장간 레벨 2: ×1.15")
	var n: int = b._new_squad("melee", Balance.U_GUARD, 3, bar)
	fails += _check(is_equal_approx(b.squad_units(n)[0].atk, Balance.UNITS[Balance.U_GUARD]["atk"] * 1.15), "병영 병사 공격 +15%")
	f.start_job(smithy, "upgrade", 0, 3)
	f.jobs[smithy]["kind"] = "build" # 새로 짓는 대장간은 효과 없음
	fails += _check(is_equal_approx(f.smithy_mult(bar), 1.0), "공사 중인 대장간은 효과 없음")
	f.jobs.clear()
	# 등대: 레벨별 시야
	var light: Vector2i = Vector2i(8, 8)
	f.build(Balance.LIGHTHOUSE, light)
	fails += _check(f.lighthouses().get(light, 0.0) == 6.0, "등대 레벨 1: 시야 6칸")
	f.upgrade(light)
	f.upgrade(light)
	fails += _check(f.lighthouses().get(light, 0.0) == 10.0, "등대 레벨 3: 시야 10칸")
	# 조선소: 물 위, 전함 1척 분대
	var yard: Vector2i = Vector2i(9, 6)
	fails += _check(f.can_build(Balance.SHIPYARD, yard) or not f.in_territory(yard), "조선소는 물 위에 짓는다")
	f.build(Balance.SHIPYARD, yard)
	fails += _check(not b.can_queue(yard, "naval"), "조선 연구 전에는 전함 불가")
	gs.researched["shipbuilding"] = true
	fails += _check(not b.can_queue(yard, "melee") and not b.can_queue(bar, "naval"), "조선소는 전함만, 병영은 병사만")
	gs.relics.append("war_drum")
	fails += _check(b.squad_size("naval") == 1 and b.squad_price("naval") == Vector2i(40, 10), "징병관의 북은 전함에 적용하지 않음")
	gs.relics.clear()
	fails += _check(b.queue_squad(yard, "naval"), "전함 대기열")
	b._queue_tick(Balance.SQUAD_TIME + 0.1)
	fails += _check(b.warships.size() == 1 and b.warships[0].kind == Balance.U_GALLEY and f.terrain_at(f.world_to_cell(b.warships[0].position)) == Field.SEA, "갤리선 1척이 조선소 옆 바다에")
	var w: Unit = b.warships[0]
	var wn: int = w.squad
	fails += _check(b.squads[wn]["type"] == "naval" and b.squad_units(wn) == [w] and b.reinforce_site(wn) == Battle.NO_CELL, "전함 분대: 1척, 충원 없음")
	# 땅을 누르면 가장 가까운 물 칸으로
	b.command_move(Vector2i(6, 6), [wn])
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
	# 충각
	var atk0: float = w.atk
	gs.researched["ramming"] = true
	b.apply_tech("ramming")
	fails += _check(is_equal_approx(w.atk, atk0 * 1.25), "충각: 전함 공격 +25%")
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
