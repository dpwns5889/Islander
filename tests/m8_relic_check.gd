extends SceneTree
## M8 유물 점검: 10종 효과, 얻는 순간 이미 있는 것에도 적용, 중복 없음 (기획서 5.7)
## godot --headless --script tests/m8_relic_check.gd


func _initialize() -> void:
	var fails: int = 0
	var f: Field = preload("res://tests/small_field.gd").make()
	root.add_child(f)
	var p: Piece = Piece.new()
	for y in 3:
		for x in 16:
			p.cells.append(Vector2i(x, y))
			p.terrain.append(Piece.PLAINS)
	p.hq_index = 16 + 1 # (1, 1)
	f.place(p, Vector2i(0, 4))
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	f.relics = gs.relics
	var b: Battle = Battle.new()
	root.add_child(b)
	b.setup(f, gs)
	var house: Vector2i = Vector2i(5, 5)
	f.build(Balance.HOUSE, house)
	f.build(Balance.LIBRARY, Vector2i(6, 5))
	f.build(Balance.FARM, Vector2i(8, 5), 3) # 식량 12
	var hp0: float = f.max_hp(house)
	var hq0: float = f.hq_max(f.hq)
	f.damage(house, hp0 * 0.5)
	var inc0: Vector2i = f.income()
	var rp0: int = f.research_income()
	var cost0: int = f.repair_cost(house)
	var guard: Unit = b.soldiers[0]
	var atk0: float = guard.atk
	var ghp0: float = guard.hp
	var spd0: float = guard.speed
	# 중복 없음, 다 모으면 ""
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var seen: Dictionary = {}
	var tmp: Node = load("res://assets/scripts/game_state.gd").new()
	for _i in Balance.RELICS.size():
		var id: String = tmp.random_new_relic(rng)
		seen[id] = true
		tmp.relics.append(id)
	fails += _check(seen.size() == Balance.RELICS.size() and tmp.random_new_relic(rng) == "", "12번 뽑으면 12종이 다 나오고 그 뒤엔 없다")
	# 등급 비율: 비어 있을 때 첫 뽑기 2000번 → 일반 60·희귀 30·전설 10%, 유적지(희귀까지)는 전설 0
	var cnt: Array[int] = [0, 0, 0]
	var ruin_legend: int = 0
	tmp.relics.clear()
	for _i in 2000:
		cnt[Balance.RELICS[tmp.random_new_relic(rng)]["grade"]] += 1
		ruin_legend += 1 if Balance.RELICS[tmp.random_new_relic(rng, Balance.RUIN_RELIC_MAX_GRADE)]["grade"] == 2 else 0
	fails += _check(absf(cnt[0] / 2000.0 - 0.6) < 0.04 and absf(cnt[1] / 2000.0 - 0.3) < 0.04 and absf(cnt[2] / 2000.0 - 0.1) < 0.03 and ruin_legend == 0, "등급 비율 %s, 유적지 전설 %d" % [cnt, ruin_legend])
	tmp.relics.clear() # 일반만 남으면 일반이 나온다(빈 등급은 건너뜀)
	for id: String in Balance.RELICS:
		if Balance.RELICS[id]["grade"] > 0:
			tmp.relics.append(id)
	fails += _check(Balance.RELICS[tmp.random_new_relic(rng)]["grade"] == 0, "남은 등급에서만 뽑는다")
	# 징병관의 북: 비용 ×1.5 올림, 생산 시간 −30%, 취소하면 낸 만큼 환불
	var bar: Vector2i = Vector2i(12, 5)
	f.build(Balance.BARRACKS, bar)
	f.jobs.erase(bar)
	gs.add(1000, 1000)
	var p0: int = b.train_price("melee")
	gs.relics.append("war_drum")
	var p1: int = b.train_price("melee")
	fails += _check(p1 == ceili(p0 * 1.5) and is_equal_approx(b.train_time("melee"), Balance.TRAIN["melee"]["time"] * 0.7), "징병관의 북: 비용 %d → %d, 생산 시간 −30%%" % [p0, p1])
	var g0: int = gs.gold
	fails += _check(b.queue_unit(bar, "melee") and gs.gold == g0 - p1, "북: 오른 비용을 낸다")
	gs.relics.erase("war_drum")
	b.cancel_unit(bar, 0)
	fails += _check(gs.gold == g0, "북을 잃어도 낸 비용 그대로 환불")
	gs.relics.append("war_drum")
	b.queue_unit(bar, "melee")
	var before: int = b.soldiers.size()
	b._queue_tick(Balance.TRAIN["melee"]["time"] * 0.7 + 0.1)
	fails += _check(b.soldiers.size() - before == 1, "북: 줄어든 시간에 1명이 나온다 (%d)" % (b.soldiers.size() - before))
	gs.relics.erase("war_drum")
	# 해적의 현상금: 예산 ×1.2 반올림, 골드 ×1.4
	fails += _check(Balance.wave_power(20, 3, true) - Balance.wave_power(20, 3) == roundi(Balance.wave_budget(20) * 1.2) - Balance.wave_budget(20), "현상금: 20웨이브 예산 ×1.2")
	var gold_b0: int = f.income().x
	gs.relics.append("bounty")
	var gold_b1: int = f.income().x
	gs.relics.erase("bounty")
	fails += _check(gold_b1 >= floori(gold_b0 * 1.4) and gold_b1 <= ceili((gold_b0 + 1) * 1.4), "현상금: 골드 ×1.4 (%d → %d)" % [gold_b0, gold_b1])
	# 모든 유물을 얻는다 (main.gain_relic과 같은 순서: 목록에 넣고 → 성벽 체력 → 병사 적용)
	for id: String in Balance.RELICS:
		if Balance.RELICS[id]["grade"] == 2:
			continue # 전설은 아래에서 따로 본다
		gs.relics.append(id)
		if id == "wall_stone":
			f.scale_hp(Balance.RELIC_BUILDING_HP_MULT)
		b.apply_relic(id)
	var inc1: Vector2i = f.income()
	var raw_gold: float = Balance.HOUSE_GOLD_LV[0] * Balance.DMG_PERF[1] + Balance.HQ_BASE_GOLD # 반쯤 부서진 집(성능 75%) + 도시 기본 골드, 내림 전
	fails += _check(inc0.x == floori(raw_gold) and inc1.x == floori(raw_gold * 1.1) and inc0.y == 12 and inc1.y == 13, "금화 주머니·풍요의 뿔: 골드·식량 ×1.1 (%s → %s)" % [inc0, inc1])
	fails += _check(f.research_income() == rp0 + 1, "고대 두루마리: 연구수치 +1")
	fails += _check(is_equal_approx(f.max_hp(house), hp0 * 1.15) and is_equal_approx(f.hp_ratio(house), 0.5) and is_equal_approx(f.hq_max(f.hq), hq0 * 1.15), "성벽의 돌: 최대 체력 +15%, 체력 비율 유지")
	fails += _check(f.repair_cost(house) == Balance.repair_price(Balance.invested(Balance.HOUSE, 1) * Balance.REPAIR_RATE * 0.7, 0.5) and f.repair_cost(house) < cost0, "수리공의 도구: 수리비 ×0.7 (%d → %d)" % [cost0, f.repair_cost(house)])
	f.start_job(Vector2i(7, 5), "build", 0)
	fails += _check(is_equal_approx(f.jobs[Vector2i(7, 5)]["left"], Balance.BUILD_TIME * 0.8), "장인의 망치: 새 공사 8초")
	fails += _check(is_equal_approx(guard.atk, atk0 * 1.1) and is_equal_approx(guard.hp, ghp0 * 1.1) and is_equal_approx(guard.speed, spd0 * 1.1), "깃발·부적·나침반: 이미 있는 병사에 바로")
	var fresh: Unit = b._spawn_unit(Balance.U_GUARD, Vector2i(3, 5))
	fails += _check(is_equal_approx(fresh.atk, Balance.UNITS[Balance.U_GUARD]["atk"] * 1.1) and is_equal_approx(fresh.speed, Balance.UNITS[Balance.U_GUARD]["speed"] * 1.1), "새 병사도 +10%")
	# 매의 눈: 레벨 1 사거리 3 + 0.5 = 3.5칸. 3.3칸 떨어진 해적을 쏜다
	var tower: Vector2i = Vector2i(10, 5)
	f.build(Balance.TOWER, tower)
	var e: Unit = b._add_unit(Balance.U_PIRATE, f.cell_to_world(tower) + Vector3(3.3, 0, 0), 1.0)
	e.speed = 0.0
	var ehp: float = e.hp
	b._towers_turn(0.1)
	fails += _check(e.hp < ehp, "매의 눈: 사거리 3.5칸 안 해적을 쏜다")
	gs.relics.erase("hawk_eye")
	e.hp = ehp
	b._tower_cd.clear()
	b._towers_turn(0.1)
	fails += _check(is_equal_approx(e.hp, ehp), "매의 눈이 없으면 3.3칸은 사거리 밖")
	print("M8 유물 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
		return 1
	return 0
