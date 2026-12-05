extends SceneTree
## 연구 확장 점검: 38개 트리 구조, 강화 잠금, 새 연구 효과 (기획서 5.2, 5.4)
## godot --headless --script tests/research_check.gd


func _initialize() -> void:
	var fails: int = 0
	# 트리: 정착만 뿌리, 진화 연구는 그 기본 건물 레벨 3 연구보다 뒤
	var roots: Array[String] = []
	for id: String in Balance.TECHS:
		if Balance.tech_prereqs(id).is_empty():
			roots.append(id)
	fails += _check(roots == ["settlement"], "뿌리 연구는 정착 하나 (%s)" % [roots])
	for base: int in Balance.LEVEL_TECHS:
		var to: int = Balance.evolve_to(base)
		if to > 0:
			var lv3: String = Balance.level_tech(base, 3)
			fails += _check(_ancestors(Balance.BUILDINGS[to]["tech"]).has(lv3), "%s 진화 연구는 레벨 3 연구 %s 뒤" % [Balance.BUILDINGS[to]["name"], lv3])
		fails += _check(Balance.level_tech(base, 2) != Balance.level_tech(base, 3), "%s 레벨 2·3은 다른 연구" % Balance.BUILDINGS[base]["name"])
	fails += _check(Balance.level_tech(Balance.HOUSE, 2) == "settlement" and Balance.level_tech(Balance.MANSION, 2) == "", "집 레벨 2는 정착, 진화 건물은 잠금 없음")
	# 같은 칸(열·줄)에 두 연구가 겹치지 않는다
	var spots: Dictionary = {}
	for id: String in Balance.TECHS:
		var k: Vector2i = Vector2i(Balance.TECHS[id]["col"], Balance.TECHS[id]["row"])
		fails += _check(not spots.has(k), "%s 자리 겹침 %s" % [id, k])
		spots[k] = id
	# 수입 효과
	var f: Field = _island()
	f.build(Balance.HOUSE, Vector2i(5, 5))
	f.build(Balance.LIBRARY, Vector2i(6, 5))
	var g0: int = f.income().x
	fails += _check(f.income({"currency": true, "banking": true}).x == floori(g0 * 1.35), "화폐+은행: 골드 +35%")
	var r0: int = f.research_income()
	fails += _check(f.research_income({"philosophy": true}) == r0 + f.hqs.size(), "철학: 도시마다 +1")
	fails += _check(f.research_income({"printing": true}) == floori(f.hqs.size() + Balance.LIBRARY_RESEARCH_LV[0] * 1.3), "인쇄술: 과학 건물 +30%")
	# 석공·건축·아치 구조: field.techs
	var hp0: float = f.max_hp(Vector2i(5, 5))
	f.damage(Vector2i(5, 5), hp0 * 0.5)
	var fix0: int = f.repair_cost(Vector2i(5, 5))
	f.techs["masonry"] = true
	f.techs["arch"] = true
	f.techs["construction"] = true
	fails += _check(is_equal_approx(f.max_hp(Vector2i(5, 5)), hp0 * 1.1), "석공: 최대 체력 +10%")
	f.scale_hp(Balance.MASONRY_HP_MULT)
	fails += _check(is_equal_approx(f.hp_ratio(Vector2i(5, 5)), 0.5), "석공: 체력 비율 유지")
	fails += _check(f.repair_cost(Vector2i(5, 5)) == Balance.repair_price(Balance.invested(Balance.HOUSE, 1) * Balance.REPAIR_RATE * 0.7, 0.5), "아치 구조: 수리비 ×0.7 (%d → %d)" % [fix0, f.repair_cost(Vector2i(5, 5))])
	f.start_job(Vector2i(7, 5), "build", 0)
	fails += _check(is_equal_approx(f.jobs[Vector2i(7, 5)]["left"], Balance.BUILD_TIME * 0.8), "건축: 공사 8초")
	# 전투: 군사 훈련·의학·항해술·공성 기계
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	var f2: Field = _island()
	var b: Battle = Battle.new()
	root.add_child(b)
	b.setup(f2, gs)
	var cap0: int = b.squad_cap()
	gs.researched["drill"] = true
	fails += _check(b.squad_cap() == cap0 + 1, "군사 훈련: 분대 상한 +1")
	var n: int = b._new_squad("melee", Balance.U_GUARD, 3, f2.hq)
	b.squad_units(n)[0].hp = 0.0
	b._prune(b.soldiers)
	var rc0: Vector2i = b.reinforce_cost(n)
	gs.researched["medicine"] = true
	fails += _check(b.reinforce_cost(n) == Vector2i(ceili(rc0.x * 0.7), ceili(rc0.y * 0.7)), "의학: 충원비 ×0.7 (%s → %s)" % [rc0, b.reinforce_cost(n)])
	var guard: Unit = b.squad_units(n)[0]
	var hp1: float = guard.hp
	gs.researched["armor"] = true
	b.apply_tech("armor")
	fails += _check(is_equal_approx(guard.hp, hp1 * 1.2), "갑옷 제작: 이미 있는 병사에도")
	var tower: Vector2i = Vector2i(5, 6)
	f2.build(Balance.TOWER, tower)
	var e: Unit = b._add_unit(Balance.U_PIRATE, f2.cell_to_world(tower) + Vector3(1.0, 0, 0), 1.0)
	e.speed = 0.0
	gs.researched["siege"] = true
	var ehp: float = e.hp
	b._towers_turn(0.1)
	fails += _check(is_equal_approx(ehp - e.hp, Balance.TOWER_ATK_LV[0] * 1.25), "공성 기계: 방어탑 공격 ×1.25 (%.2f)" % (ehp - e.hp))
	print("연구 확장 점검 실패 %d건" % fails)
	quit(fails)


func _ancestors(id: String) -> Dictionary:
	var out: Dictionary = {}
	var todo: Array = [id]
	while not todo.is_empty():
		for p: String in Balance.tech_prereqs(todo.pop_back()):
			if not out.has(p):
				out[p] = true
				todo.append(p)
	return out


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
