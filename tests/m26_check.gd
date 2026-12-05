extends SceneTree
## M26 점검: 명령 없는 병사는 자기 주변 5칸(GUARD_RANGE) 안의 적만 상대하고, 적이 없으면 집으로 돌아간다 (기획서 6장)
## godot --headless --script tests/m26_check.gd


func _initialize() -> void:
	var fails: int = 0
	# 가로로 긴 섬 (본부는 왼쪽 끝 근처)
	var f: Field = preload("res://tests/small_field.gd").make()
	var a: Piece = Piece.new()
	for y in 3:
		for x in 16:
			a.cells.append(Vector2i(x, y))
			a.terrain.append(Piece.PLAINS)
	a.hq_index = 1 * 16 + 1
	f.place(a, Vector2i(2, 5))
	var hq: Vector2i = f.hq
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	var bt: Battle = Battle.new()
	bt.setup(f, gs)
	bt.launch_wave(3)
	for s in bt.ships:
		s.hp = 0.0
	bt._prune(bt.ships)
	bt._ships_left = 1 # 해적선이 남아 있는 동안은 범위 밖 적에게 가지 않는다
	bt._ship_timer = 99999.0
	var guard: Unit = bt.soldiers[0]
	fails += _check(guard.home == f.free_cell(hq) and guard.home != hq, "본부 수비병의 집은 본부 옆 빈 칸 (도시 칸은 막힘)")
	# 1. 멀리 있는 적: 가만히 있는다
	var far: Unit = bt._add_unit(Balance.U_PIRATE, f.cell_to_world(hq + Vector2i(11, 0)), 1.0)
	far.island = guard.island
	far.speed = 0.0
	far.hp = 99999.0
	var start: Vector3 = guard.position
	for _i in 40:
		bt.tick(0.1)
	fails += _check(absf(guard.position.x - start.x) < 2.0, "11칸 밖의 적은 쫓지 않는다 (이동 %.1f칸)" % absf(guard.position.x - start.x))
	# 2. 6칸 떨어진 적도 쫓지 않고(0.2.17 전에는 지원 범위라 갔다), 4칸 안이면 간다
	far.position = f.cell_to_world(hq + Vector2i(6, 0))
	for _i in 40:
		bt.tick(0.1)
	fails += _check(absf(guard.position.x - start.x) < 0.5, "6칸 떨어진 적은 쫓지 않는다 (이동 %.1f칸)" % absf(guard.position.x - start.x))
	far.position = f.cell_to_world(hq + Vector2i(4, 0))
	for _i in 60:
		bt.tick(0.1)
	fails += _check(guard.position.x - start.x > 2.0, "5칸 안의 적에게는 간다 (이동 %.1f칸)" % (guard.position.x - start.x))
	var decoy: Unit = bt._add_unit(Balance.U_PIRATE, f.cell_to_world(hq + Vector2i(15, 0)), 1.0) # 범위 밖의 적이 하나 남아 전투는 계속된다
	decoy.island = guard.island
	decoy.speed = 0.0
	decoy.hp = 99999.0
	# 3. 적이 없어지면 집으로 돌아온다
	far.hp = 0.0
	for _i in 200:
		bt.tick(0.1)
	fails += _check(not bt.done and Vector2(guard.position.x - f.cell_to_world(hq).x, guard.position.z - f.cell_to_world(hq).z).length() < 1.5, "수비 범위 안에 적이 없으면 집으로 돌아간다")
	# 4. 이동 명령 도착점이 새 집이 된다
	var dest: Vector2i = hq + Vector2i(5, 0)
	bt.command_move(dest)
	for _i in 200:
		bt.tick(0.1)
	fails += _check(guard.home == dest and guard.order.x < 0, "이동 명령 도착점이 새 집")
	# 5. 남은 해적선이 없어도 범위 밖의 적은 쫓지 않는다 (0.2.17 전에는 쫓았다)
	bt._ships_left = 0
	guard.order = Vector2i(-1, -1)
	guard.home = hq
	guard.position = f.cell_to_world(hq)
	decoy.position = f.cell_to_world(hq + Vector2i(11, 0)) # 자동 공격 범위(5칸) 밖
	var before: float = _d(guard, decoy)
	for _i in 40:
		bt.tick(0.1)
	fails += _check(absf(_d(guard, decoy) - before) < 0.5, "남은 해적선이 없어도 범위 밖의 적은 쫓지 않는다")
	# 같은 칸 안에서 사거리 밖으로 떨어진 병사와 해적도 서로 다가가 싸운다 (경로가 비어 멈추던 문제)
	var bt2: Battle = Battle.new()
	bt2.setup(f, gs)
	var spot: Vector2i = hq + Vector2i(5, 0)
	var g2: Unit = bt2.soldiers[0]
	g2.home = spot
	g2.position = f.cell_to_world(spot) + Vector3(-0.45, 0.0, -0.45)
	var p2: Unit = bt2._add_unit(Balance.U_PIRATE, f.cell_to_world(spot) + Vector3(0.45, 0.0, 0.45), 1.0)
	var p2_hp: float = p2.hp
	for _i in 20:
		bt2.tick(0.1)
	fails += _check(p2.hp < p2_hp or g2.hp < Balance.UNITS[Balance.U_GUARD]["hp"], "같은 칸에서 떨어져 있어도 싸운다 (해적 체력 %.1f)" % p2.hp)
	print("M26 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1


func _d(a: Unit, b: Unit) -> float:
	return Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length()
