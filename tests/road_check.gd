extends SceneTree
## 길과 통과 점검: 흙길·돌길 속도와 진화, 건물·도시는 막고 길은 지나간다, 길찾기가 길을 싸게 본다,
## 해적이 건물 옆 칸에서 공격하고 갇히면 막는 건물을 부순다, 병사는 빈 칸에 나온다 (기획서 5.1 "길과 통과", 5.2.1)
## godot --headless --script tests/road_check.gd


func _initialize() -> void:
	var fails: int = 0
	# 데이터: 흙길은 레벨업 없이 건축 연구로 돌길(20골드) 진화
	fails += _check(Balance.max_level(Balance.ROAD) == 1 and Balance.evolve_to(Balance.ROAD) == Balance.STONE_ROAD and Balance.evolve_cost(Balance.STONE_ROAD) == 20 and Balance.BUILDINGS[Balance.STONE_ROAD]["tech"] == "construction" and not Balance.BUILDINGS[Balance.ROAD].has("tech"), "흙길: 처음부터, 레벨 1뿐, 건축 연구로 돌길 진화 20골드")
	var f: Field = _island(true)
	var hq: Vector2i = f.hq
	var road: Vector2i = Vector2i(9, 5)
	var house: Vector2i = Vector2i(8, 6)
	f.build(Balance.ROAD, road)
	f.build(Balance.HOUSE, house)
	fails += _check(not f.is_passable(hq) and not f.is_passable(house) and f.is_passable(road), "도시·건물은 막고 길은 지나간다")
	fails += _check(not f.targets().has(road) and f.targets().has(house) and not f.can_upgrade(road), "길은 해적이 노리지 않고 레벨업이 없다")
	fails += _check(is_equal_approx(f.speed_mult_at(f.cell_to_world(road)), 1.2), "흙길 위 이동속도 ×1.2")
	f.jobs[road] = {"kind": "build", "left": 5.0, "total": 5.0, "cost": 10, "to": 0}
	fails += _check(is_equal_approx(f.speed_mult_at(f.cell_to_world(road)), 1.0), "공사 중인 길은 빨라지지 않는다")
	f.jobs.erase(road)
	f.evolve(road, Balance.STONE_ROAD)
	fails += _check(is_equal_approx(f.speed_mult_at(f.cell_to_world(road)), 1.4) and f.is_passable(road), "돌길 위 이동속도 ×1.4")
	var nav: AStarGrid2D = f.nav(false)
	var off: Vector2i = -f.bounds.position
	fails += _check(nav.is_point_solid(house + off) and is_equal_approx(nav.get_point_weight_scale(road + off), 1.0 / 1.4), "길찾기: 건물은 막힌 칸, 길은 싼 칸")
	# 건물 벽을 돌아간다: x=8 줄을 y=4~7 집으로 막고 y=8만 비운다
	for y in [4, 5, 7]:
		f.build(Balance.HOUSE, Vector2i(8, y))
	var p: Array[Vector2i] = f.path(f.nav(false), Vector2i(7, 5), Vector2i(10, 5))
	fails += _check(not p.is_empty() and p.all(func(c: Vector2i) -> bool: return f.is_passable(c)) and p.has(Vector2i(8, 8)), "건물 벽은 지나가지 않고 빈 칸으로 돌아간다")
	var side: Array[Vector2i] = f.path(f.nav(false), Vector2i(10, 4), house)
	fails += _check(not side.is_empty() and side.back() == Vector2i(9, 6), "건물이 목표면 4방향 옆 칸까지만 간다")
	# 병사는 병영 옆 빈 칸에 나오고, 이동 명령으로 건물을 누르면 옆 빈 칸으로 간다
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	var bar: Vector2i = Vector2i(6, 8)
	f.build(Balance.BARRACKS, bar)
	var b: Battle = Battle.new()
	b.setup(f, gs)
	var made: Array[Unit] = []
	for _i in 3:
		made.append(b._train(Balance.U_GUARD, bar))
	fails += _check(made.all(func(u: Unit) -> bool: return f.is_passable(f.world_to_cell(u.position)) and f.is_passable(u.home)), "병영 병사·도시 경비병은 빈 칸에 나온다")
	b.command_move(house, made)
	fails += _check(made.all(func(u: Unit) -> bool: return u.order != house and f.is_passable(u.order)), "건물 칸 이동 명령은 옆 빈 칸으로")
	# 집 칸에 건물이 들어서면 빈 칸으로 나온다
	var g: Unit = b.army()[0] # 시작 경비병
	var gh: Vector2i = g.home
	f.build(Balance.LIBRARY, gh)
	for _i in 30:
		b.tick(0.1)
	fails += _check(g.home != gh and f.is_passable(g.home) and f.is_passable(f.world_to_cell(g.position)), "집 칸에 건물이 들어서면 빈 칸으로 옮긴다")
	b.free()
	# 갇힌 목표: 방어탑을 집 4채가 둘러싸면 해적은 막는 집부터 부순다
	var f2: Field = _island(true) # 도시가 없으면 패배로 끝나므로 도시는 두고 경비병은 없앤다
	var tower: Vector2i = Vector2i(9, 6)
	f2.build(Balance.TOWER, tower)
	var ring: Array[Vector2i] = []
	for d in Field.DIRS:
		ring.append(tower + d)
		f2.build(Balance.HOUSE, tower + d)
	var b2: Battle = Battle.new()
	b2.setup(f2, gs)
	for s in b2.soldiers:
		s.hp = 0.0
	var start: Vector2i = Vector2i(12, 6)
	var pirate: Unit = b2._add_unit(Balance.U_PIRATE, f2.cell_to_world(start), 1.0)
	pirate.island = b2.islands.get(start, -1)
	pirate.hp = 9999.0
	var always_free: bool = true
	for _i in 200:
		b2.tick(0.1)
		always_free = always_free and f2.is_passable(f2.world_to_cell(pirate.position))
	var hit: bool = ring.any(func(c: Vector2i) -> bool: return not f2.buildings.has(c) or f2.hp[c] < f2.max_hp(c))
	fails += _check(hit and always_free, "갇힌 방어탑을 노린 해적은 막는 집부터 부수고, 건물 칸에 들어가지 않는다")
	b2.free()
	# 모양: 옆 길 쪽으로 띠를 잇고, 없애면 이웃도 다시 그린다. 강에는 길만, 난간 달린 다리 (기획서 5.1)
	var f3: Field = _island(false)
	var arms: Callable = func(c: Vector2i) -> int: return (f3._nodes[c][0] as Node).get_child_count()
	f3.build(Balance.ROAD, Vector2i(9, 5))
	f3.build(Balance.ROAD, Vector2i(10, 5))
	f3.build(Balance.ROAD, Vector2i(9, 6))
	fails += _check(arms.call(Vector2i(9, 5)) == 2 and arms.call(Vector2i(10, 5)) == 1, "길은 옆 길 쪽으로 띠를 잇는다")
	f3._forget(Vector2i(10, 5))
	fails += _check(arms.call(Vector2i(9, 5)) == 1, "옆 길이 없어지면 띠도 없어진다")
	var river: Vector2i = Vector2i(11, 5)
	f3.cells[river] = Piece.RIVER
	f3.river_h[river] = true
	fails += _check(f3.can_build(Balance.ROAD, river) and not f3.can_build(Balance.HOUSE, river), "강에는 길만 놓는다")
	f3.build(Balance.ROAD, river)
	fails += _check(arms.call(river) == 2 and (f3._nodes[river][0] as MeshInstance3D).mesh.size.z == 1.0, "강 위 길은 물을 가로지르는 난간 달린 다리")
	print("길과 통과 점검 실패 %d건" % fails)
	quit(fails)


## 9x5 평원 섬, (5, 6)에 도시 (with_city가 false면 도시 없음)
func _island(with_city: bool) -> Field:
	var f: Field = preload("res://tests/small_field.gd").make()
	var p: Piece = Piece.new()
	for y in 5:
		for x in 9:
			p.cells.append(Vector2i(x, y))
			p.terrain.append(Piece.PLAINS)
	p.hq_index = 2 * 9 + 1 if with_city else -1
	f.place(p, Vector2i(4, 4))
	return f


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
