extends SceneTree
## R3 유닛 생산 로직 점검 (0.2.33 개편): 인구 상한, 시작 경비병, 병영 생산(골드만·대기열 5칸·생산 시간·병종·연구),
## 인구가 차면 대기열 멈춤, 취소·병영 붕괴 환불, 집결지, 부대 번호, 고른 유닛만 이동, 파손 병영의 약한 병사
## godot --headless --script tests/r3_check.gd


func _initialize() -> void:
	var fails: int = 0
	fails += _check(Balance.pop_cap(1) == 12 and Balance.pop_cap(3) == 24 and Balance.pop_cap(20) == 60, "인구 상한: 12 + 6 × (도시 − 1), 최대 60")
	var f: Field = _island()
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	gs.gold = 1000
	gs.food = 1000
	var b: Battle = Battle.new()
	b.setup(f, gs)
	var guards: Array[Unit] = b.army()
	fails += _check(guards.size() == Balance.HQ_GUARDS and guards[0].kind == Balance.U_GUARD and guards[0].squad == 0 and guards[0].home == f.free_cell(f.hq) and b.pop_used() == 2, "시작 경비병 2명: 부대 없음, 인구 2, 집은 도시 옆 빈 칸")
	f.hq_level[f.hq] = 3
	fails += _check(b.pop_cap() == 14, "도시 레벨 3: 인구 상한 12 + 2 (%d)" % b.pop_cap())
	f.hq_level[f.hq] = 1
	var bar: Vector2i = Vector2i(7, 6)
	fails += _check(not b.queue_unit(bar, "melee"), "병영이 없으면 생산할 수 없다")
	f.build(Balance.BARRACKS, bar)
	# 생산: 골드만, 연구
	fails += _check(b.queue_unit(bar, "melee") and gs.gold == 990 and gs.food == 1000 and b.pop_used() == 2, "근접 1명: 골드 10만 들고, 대기열은 인구에 세지 않는다")
	fails += _check(not b.queue_unit(bar, "ranged"), "궁술 전에는 원거리 불가")
	gs.researched["archery"] = true
	fails += _check(b.queue_unit(bar, "ranged") and gs.gold == 975, "원거리 1명: 골드 15")
	for _i in 3:
		b.queue_unit(bar, "melee")
	fails += _check(b.queues[bar].size() == 5 and not b.queue_unit(bar, "melee"), "병영 대기열은 5칸")
	fails += _check(b.cancel_unit(bar, 1) and gs.gold == 960 and b.queues[bar].size() == 4, "대기열 취소: 낸 골드 환불")
	while b.queues[bar].size() > 1:
		b.cancel_unit(bar, 1)
	# 10초 뒤 맨 앞 1명이 병영에서 나온다
	for _i in 95:
		b.tick(0.1)
	fails += _check(b.army().size() == 2, "10초 전에는 나오지 않는다")
	for _i in 10:
		b.tick(0.1)
	var made: Unit = b.army()[-1]
	fails += _check(b.army().size() == 3 and made.kind == Balance.U_GUARD and made.home == f.free_cell(bar) and not b.queues.has(bar), "10초 뒤 경비병 1명, 집은 병영 옆 빈 칸")
	# 인구가 차면 대기열 맨 앞이 멈춘다
	var extra: Array[Unit] = []
	while b.pop_used() < b.pop_cap():
		extra.append(b._spawn_unit(Balance.U_GUARD, f.hq))
	b.queue_unit(bar, "melee")
	for _i in 150:
		b.tick(0.1)
	fails += _check(b.queues.has(bar) and is_equal_approx(b.queues[bar][0]["left"], Balance.TRAIN["melee"]["time"]) and b.pop_used() == b.pop_cap(), "인구 %d/%d: 대기열이 멈춘다" % [b.pop_used(), b.pop_cap()])
	extra[0].hp = 0.0
	for _i in 105:
		b.tick(0.1)
	fails += _check(not b.queues.has(bar) and b.pop_used() == b.pop_cap(), "자리가 나면 이어서 만든다")
	for u in extra:
		u.hp = 0.0
	b.tick(0.1)
	# 집결지: 새 유닛이 그리로 걸어간다
	var rally: Vector2i = Vector2i(5, 5)
	fails += _check(b.set_rally(bar, rally) and not b.set_rally(f.hq, rally), "병영에만 집결지를 정한다")
	b.queue_unit(bar, "melee")
	for _i in 105:
		b.tick(0.1)
	var ral: Unit = b.army()[-1]
	fails += _check(ral.order == f.free_cell(rally) or ral.home == f.free_cell(rally), "새 유닛은 집결지로 간다 (%s)" % ral.order)
	for _i in 150:
		b.tick(0.1)
	fails += _check(ral.home == f.free_cell(rally) and ral.order.x < 0, "도착하면 집결지가 집")
	# 병종은 생산을 시작할 때의 병영 레벨
	f.upgrade(bar)
	b.queue_unit(bar, "melee")
	fails += _check(b.queues[bar][0]["kind"] == Balance.U_SPEAR, "병영 레벨 2: 창병")
	b.cancel_unit(bar, 0)
	# 부대 번호와 고른 유닛만 이동
	ral.squad = 2
	fails += _check(b.group_units(2) == [ral] and b.group_units(1).is_empty(), "부대 2번에 1명")
	var dest: Vector2i = Vector2i(6, 7)
	ral.repath = 0.4
	b.command_move(dest, [ral])
	fails += _check(ral.repath == 0.0 and ral.order == f.free_cell(dest), "이동 명령을 받으면 바로 다시 경로를 계산한다")
	fails += _check(guards.all(func(u: Unit) -> bool: return u.order.x < 0), "고른 유닛만 이동 명령을 받는다")
	for _i in 150:
		b.tick(0.1)
	fails += _check(ral.order.x < 0 and ral.home == f.free_cell(dest) and f.world_to_cell(ral.position) == f.free_cell(dest), "클릭한 칸 안까지 걸어가 도착하고 그 칸이 새 집")
	# 파손된 병영의 병사는 약하다
	f.damage(bar, f.max_hp(bar) * 0.7)
	b.queue_unit(bar, "melee")
	for _i in 105:
		b.tick(0.1)
	var worn: Unit = b.army()[-1]
	fails += _check(is_equal_approx(worn.hp, Balance.UNITS[Balance.U_SPEAR]["hp"] * 0.65), "병영 체력 30%%: 병사 체력 65%% (%.1f)" % worn.hp)
	# 병영이 무너지면 대기열을 모두 환불하고 집결지를 지운다
	b.queue_unit(bar, "ranged")
	var g0: int = gs.gold
	f.damage(bar, 9999.0)
	b.tick(0.1)
	fails += _check(not b.queues.has(bar) and gs.gold == g0 + 15 and not b.rallies.has(bar), "병영이 무너지면 대기열 환불, 집결지 삭제")
	print("R3 점검 실패 %d건" % fails)
	quit(fails)


func _island() -> Field:
	var f: Field = preload("res://tests/small_field.gd").make()
	var p: Piece = Piece.new()
	for y in 5:
		for x in 5:
			p.cells.append(Vector2i(x, y))
			p.terrain.append(Piece.PLAINS)
	p.hq_index = 12
	f.place(p, Vector2i(4, 4))
	return f


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
