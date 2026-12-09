extends SceneTree
## 건물 확장 점검: 화살표 칸, 하나의 건물(체력 합침·같이 무너짐·같이 레벨업·진화), 이어짐 보너스, 비용, 저장 (기획서 5.2.3)
## godot --headless --script tests/expand_check.gd


func _initialize() -> void:
	var fails: int = 0
	var f: Field = _island() # 도시 (6,6), 영역 (5~7, 5~7)
	var a: Vector2i = Vector2i(5, 5)
	f.build(Balance.FARM, a)
	var t: Array[Vector2i] = f.expand_targets(a)
	fails += _check(t.has(Vector2i(6, 5)) and t.has(Vector2i(5, 6)) and not t.has(Vector2i(4, 5)), "화살표: 같은 도시 영역의 빈 이웃만 %s" % [t])
	fails += _check(f.expand_targets(f.hq).is_empty() and Balance.expandable(Balance.HOUSE) and not Balance.expandable(Balance.LIBRARY), "밭·집만 넓힌다")
	var food1: int = f.income().y
	f.expand(a, Vector2i(6, 5))
	f.start_job(Vector2i(6, 5), "build", 0)
	fails += _check(f.members(a).size() == 2 and f.anchor(Vector2i(6, 5)) == a and f.levels[Vector2i(6, 5)] == 1, "넓히면 한 건물(처음 칸이 대표)")
	fails += _check(f.income().y == food1 and f.group_bonus(a) == 0.0, "새 칸은 공사가 끝나야 생산·보너스 (%d)" % f.income().y)
	fails += _check(f.expand_targets(a).is_empty(), "공사 중에는 더 넓히지 못한다")
	f.tick_jobs(100.0)
	var per: float = Balance.FARM_FOOD_LV[0]
	fails += _check(f.income().y == floori(per * 1.05 * 2.0) and is_equal_approx(f.group_bonus(a), 0.05), "2칸: 칸마다 +5%% (식량 %d)" % f.income().y)
	f.expand(a, Vector2i(7, 5))
	f.expand(a, Vector2i(5, 6))
	fails += _check(f.members(a).size() == 4 and f.expand_targets(a).is_empty() and is_equal_approx(f.group_bonus(a), 0.15), "최대 4칸, 보너스 +15%")
	f.relics = ["guild_seal"]
	fails += _check(is_equal_approx(f.group_bonus(a), 0.3), "장인 조합 인장: 4칸 +30%")
	f.relics = []
	# 공유 체력
	var total: float = f.group_hp(a).y
	f.damage(Vector2i(7, 5), total * 0.5)
	fails += _check(is_equal_approx(f.hp_ratio(a), 0.5) and is_equal_approx(f.hp_ratio(Vector2i(5, 6)), 0.5) and is_equal_approx(f.group_hp(a).x, total * 0.5), "어느 칸을 맞아도 모든 칸이 같은 비율로")
	fails += _check(f.repair_cost(a) == 4 * f._cell_repair_cost(a), "수리비는 칸마다의 합")
	f.repair(Vector2i(5, 6))
	fails += _check(is_equal_approx(f.hp_ratio(a), 1.0), "수리는 건물 전체")
	# 같이 레벨업
	f.upgrade(a)
	fails += _check(f.levels[Vector2i(7, 5)] == 2 and f.levels[a] == 2 and is_equal_approx(f.hp_ratio(Vector2i(6, 5)), 1.0), "레벨업은 모든 칸")
	# 같이 무너짐
	f.buildings_lost.clear()
	f.damage(Vector2i(6, 5), f.group_hp(a).y + 1.0)
	fails += _check(f.buildings.is_empty() and f.groups.is_empty() and f.buildings_lost.get(Balance.FARM, 0) == 1, "0이 되면 모든 칸이 같이 무너지고 1개로 센다")
	# 취소하면 새 칸만 사라진다
	f.build(Balance.HOUSE, a)
	f.expand(a, Vector2i(6, 5))
	f.start_job(Vector2i(6, 5), "build", 20)
	fails += _check(f.cancel_job(Vector2i(6, 5)) == 20 and f.buildings.size() == 1 and f.groups.is_empty(), "넓히기 취소: 새 칸만 사라지고 1칸 건물로")
	# 진화해도 묶음 유지
	f.expand(a, Vector2i(6, 5))
	f.levels[a] = 3
	f.levels[Vector2i(6, 5)] = 3
	f.evolve(a, Balance.MANSION)
	fails += _check(f.buildings[Vector2i(6, 5)] == Balance.MANSION and f.members(a).size() == 2 and f._links.has(a), "진화는 모든 칸, 묶음·연결 조각 유지")
	# 비용
	fails += _check(Balance.expand_cost(Balance.FARM, 2) == Balance.invested(Balance.FARM, 2), "밭 레벨 2 넓히기 = 1칸 투자 골드")
	fails += _check(Balance.expand_cost(Balance.MANSION, 1) == Balance.invested(Balance.HOUSE, 3) + Balance.evolve_cost(Balance.MANSION), "저택 = 집 레벨 3 투자 + 진화비")
	# 저장
	var gs: Array = RunSave._groups(f)
	fails += _check(gs.size() == 1 and (gs[0] as Array).size() == 2, "판 저장에 건물마다 칸 묶음")
	print("확장 점검 실패 %d건" % fails)
	quit()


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
