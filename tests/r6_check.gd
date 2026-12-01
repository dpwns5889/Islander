extends SceneTree
## 자동 공격 범위 점검: 명령 없는 병사는 자기 주변 5칸 안의 적만 상대하고, 멀리 있는 적은 쫓지 않는다.
## 이동 명령은 클릭한 칸 가운데까지 간다 (기획서 6장)
## godot --headless --script tests/r6_check.gd


func _initialize() -> void:
	var fails: int = 0
	var f: Field = preload("res://tests/small_field.gd").make()
	var p: Piece = Piece.new()
	for y in 3:
		for x in 16:
			p.cells.append(Vector2i(x, y))
			p.terrain.append(Piece.PLAINS)
	p.hq_index = 16 + 1 # (1, 1)
	f.place(p, Vector2i(0, 4))
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	var b: Battle = Battle.new()
	b.setup(f, gs)
	var home: Vector2i = Vector2i(2, 5)
	var guard: Unit = b._spawn_unit(Balance.U_GUARD, home)
	var start: Vector3 = guard.position
	# 7칸 떨어진 해적: 쫓지 않는다
	var far: Unit = b._spawn_unit(Balance.U_PIRATE, home + Vector2i(7, 0))
	far.speed = 0.0
	far.atk = 0.0
	var hp0: float = far.hp
	for _i in 30:
		b.tick(0.1)
	fails += _check(guard.position.distance_to(start) < 0.05 and is_equal_approx(far.hp, hp0), "7칸 밖의 적은 쫓지 않는다 (움직인 거리 %.2f)" % guard.position.distance_to(start))
	# 4칸 안의 해적: 가서 싸운다
	far.position = f.cell_to_world(home + Vector2i(4, 0)) + Vector3(0, far.base_y, 0)
	for _i in 60:
		b.tick(0.1)
	fails += _check(far.hp < hp0, "5칸 안의 적은 자동 공격한다")
	# 적이 없어지면 집으로 돌아간다
	far.hp = 0.0
	for _i in 60:
		b.tick(0.1)
	fails += _check(f.world_to_cell(guard.position) == home, "적이 없으면 집으로 돌아간다")
	# 이동 명령: 클릭한 칸 가운데까지
	var dest: Vector2i = Vector2i(12, 6)
	guard.order = dest
	for _i in 120:
		b.tick(0.1)
	fails += _check(guard.order.x < 0 and guard.home == dest and b._dist(guard.position, f.cell_to_world(dest)) < 0.05, "클릭한 칸 가운데에 도착 (%.2f칸)" % b._dist(guard.position, f.cell_to_world(dest)))
	# 새로 짓는 방어탑은 공사가 끝나야 쏜다 (기획서 5.1.1)
	var tower: Vector2i = Vector2i(14, 4)
	f.build(Balance.TOWER, tower)
	f.start_job(tower, "build", 0)
	var target: Unit = b._spawn_unit(Balance.U_PIRATE, Vector2i(14, 6))
	target.speed = 0.0
	target.atk = 0.0
	var thp: float = target.hp
	for _i in 20:
		b._towers_turn(0.1)
	fails += _check(is_equal_approx(target.hp, thp) and float(b._tower_cd.get(tower, 0.0)) == 0.0, "공사 중인 방어탑은 쏘지 않는다(발사 효과·소리도 없음)")
	f.tick_jobs(Balance.BUILD_TIME)
	for _i in 20:
		b._towers_turn(0.1)
	fails += _check(target.hp < thp, "공사가 끝난 방어탑은 공격한다")
	print("R6 이동·자동 공격 점검 실패 %d건" % fails)
	quit()


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
		return 1
	return 0
