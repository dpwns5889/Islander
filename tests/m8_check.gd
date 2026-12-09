extends SceneTree
## M8 점검: godot --headless --script tests/m8_check.gd


func _initialize() -> void:
	var fails: int = 0
	var t: Array[int] = Balance.HQ_LEVEL_FOOD
	fails += _check(t == [5, 12, 22, 35, 50, 70, 95, 125, 160, 200, 245, 295, 350, 410, 475, 545, 620, 700, 785], "레벨 2~20 기준: 5/12/22/35/50/70/95/125/160/200/…/785")
	fails += _check(Balance.hq_level_food(19) == 785 and Balance.hq_level_food(20) == 875 and Balance.hq_level_food(21) == 970 and Balance.hq_level_food(22) == 1070, "레벨 20 이후도 이어서 오른다 (875/970/1070)")
	var gs: Node = load("res://assets/scripts/game_state.gd").new()
	fails += _check(gs.research_points == 0, "시작: 연구포인트 0")
	# 연구수치: 기준(15에서 포인트마다 +0.15, 내림)마다 연구포인트 +1, 남는 수치는 이월 (기획서 5.4)
	gs.reset()
	fails += _check(gs.add_research_progress(4) == 0 and gs.research_progress == 4, "연구수치 4: 연구포인트 없음")
	fails += _check(gs.add_research_progress(12) == 1 and gs.research_progress == 1 and gs.research_points == 1, "누적 16: 첫 포인트(기준 15), 1 이월")
	fails += _check(gs.add_research_progress(46) == 3 and gs.research_progress == 2 and gs.research_points == 4, "기준 15를 세 번 넘어 +3, 2 이월")
	fails += _check(Balance.research_threshold(6) == 15 and Balance.research_threshold(7) == 16 and Balance.research_threshold(20) == 18, "기준은 0.15씩 늘고 내림 (15, …, 16, …, 18)")
	var rf: Field = preload("res://tests/small_field.gd").make()
	var rp: Piece = Piece.new()
	for i in 4:
		rp.cells.append(Vector2i(i, 0))
		rp.terrain.append(Piece.PLAINS)
	rf.place(rp, Vector2i(2, 2))
	rf.build(Balance.LIBRARY, Vector2i(2, 2))
	rf.build(Balance.LAB, Vector2i(3, 2))
	fails += _check(rf.research_income() == 9 + rf.hqs.size(), "본부 수 + 도서관 Lv1(3) + 연구소 Lv1(6)")
	rf.upgrade(Vector2i(3, 2))
	fails += _check(rf.research_income() == 10 + rf.hqs.size(), "대학 Lv2(7) → 10 + 본부 수")
	fails += _check(rf.research_income({"astronomy": true}) == 10 + rf.hqs.size(), "천문학은 연구수치를 더하지 않는다")
	fails += _check(Balance.OBSERVATORY_RESEARCH_LV == [4, 6, 8] and Balance.BUILDINGS[Balance.OBSERVATORY]["mountain_only"], "천문대: 산 전용, 연구수치 4/6/8")
	# 시장: 4방향으로 붙은 집의 정산 골드 +25%
	rf.build(Balance.HOUSE, Vector2i(4, 2))
	rf.upgrade(Vector2i(4, 2))
	rf.upgrade(Vector2i(4, 2)) # 레벨 1(3골드)은 +25%가 내림으로 사라져 레벨 3(7골드)로 본다
	var g0: int = rf.income().x
	rf.build(Balance.MARKET, Vector2i(5, 2))
	var g1: int = rf.income().x
	fails += _check(g0 == 7 and g1 == 8, "집 7골드 → 시장 옆 8골드 (%d → %d)" % [g0, g1])
	gs.reset()
	fails += _check(gs.research_points == 0, "재시작하면 초기화")
	print("M8 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
