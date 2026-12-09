extends SceneTree
## 지형 개편 점검: 사막 지대·강·해안, 모래 체력 절반, 숲 공사 2배, 강 건설 불가·속도 (기획서 3장)


func _initialize() -> void:
	var fails: int = 0
	var f: Field = Field.new()
	root.add_child(f)
	f.generate_map(12345)
	# 강: 산에서 시작해 곧게 물까지, 4~20칸, 서로 붙지 않는다
	var rivers: Array = f._components(func(c: Vector2i) -> bool: return f.cells.get(c, -1) == Piece.RIVER)
	fails += _check(rivers.size() >= 1 and rivers.size() <= Balance.MAP_RIVER_COUNT, "강 1~%d개 (%d개)" % [Balance.MAP_RIVER_COUNT, rivers.size()])
	var shape_ok: bool = true
	for r: Array in rivers:
		var xs: Dictionary = {}
		var ys: Dictionary = {}
		var to_sea: bool = false
		var from_mtn: bool = false
		for c: Vector2i in r:
			xs[c.x] = true
			ys[c.y] = true
			for d in Field.DIRS:
				if not f.cells.has(c + d):
					to_sea = true
				if f.cells.get(c + d, -1) == Piece.MOUNTAIN:
					from_mtn = true
		if (xs.size() != 1 and ys.size() != 1) or r.size() < Balance.MAP_RIVER_MIN or r.size() > Balance.MAP_RIVER_MAX or not to_sea or not from_mtn:
			shape_ok = false
	fails += _check(shape_ok, "강은 산 옆에서 물까지 이어진 4~20칸 직선")
	var rc: Vector2i = rivers[0][0]
	fails += _check(f.is_walkable(rc) and not f.can_build(Balance.HOUSE, rc) and not f.can_build(Balance.TOWER, rc), "강은 걸을 수 있고 건설 불가")
	fails += _check(is_equal_approx(f.speed_mult_at(f.cell_to_world(rc)), Balance.RIVER_SPEED), "강 위 속도 ×0.4")
	# 사막 지대: 산이 아니면 모래(강 제외)
	var desert_ok: bool = not f.desert.is_empty()
	for c: Vector2i in f.desert:
		if not [Piece.SAND, Piece.MOUNTAIN, Piece.RIVER].has(f.cells[c]):
			desert_ok = false
	fails += _check(desert_ok, "사막 지대는 모래·산·강뿐 (%d칸)" % f.desert.size())
	# 해안: 땅과 닿은 물
	var coast: Vector2i = Vector2i(-1, -1)
	for c: Vector2i in f.cells:
		for d in Field.DIRS:
			if not f.cells.has(c + d):
				coast = c + d
	fails += _check(f.is_coast(coast) and not f.is_coast(Vector2i(0, 0)) and not f.is_coast(rc), "해안은 땅과 닿은 물, 맵 끝은 바다")
	# 유적지: 평원과 사막 모래에만
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	f.place_ruins(rng, {})
	var ruin_ok: bool = true
	for c: Vector2i in f.ruins:
		if not (f.cells[c] == Piece.PLAINS or (f.cells[c] == Piece.SAND and f.desert.has(c))):
			ruin_ok = false
	fails += _check(ruin_ok and f.ruins.size() == Balance.RUIN_COUNT, "유적지는 평원·사막 모래에 %d곳" % f.ruins.size())
	# 모래: 밭 불가, 체력 절반(도시 포함). 숲: 모든 땅 건물, 공사 20초. 평원 식량 없음
	var sand: Vector2i = _find(f, Piece.SAND)
	var forest: Vector2i = _find(f, Piece.FOREST)
	f.territory_enabled = false
	fails += _check(not f.can_build(Balance.FARM, sand) and f.can_build(Balance.BARRACKS, sand), "모래: 밭 불가, 병영 가능")
	fails += _check(f.can_build(Balance.FARM, forest) and f.can_build(Balance.MARKET, forest) and f.can_build(Balance.BARRACKS, forest), "숲: 밭·시장·병영 가능")
	f.build(Balance.TOWER, sand)
	fails += _check(f.max_hp(sand) == 50.0 and f.hp[sand] == 50.0, "모래 위 방어탑 체력 100 → 50")
	f.upgrade(sand)
	fails += _check(f.max_hp(sand) == 75.0, "레벨 2도 절반 (75)")
	fails += _check(f.hq_max(sand) == Balance.HQ_HP * 0.5 and f.hq_max(forest) == Balance.HQ_HP, "모래 위 도시 체력 50")
	fails += _check(f.found_block(forest) == "" and f.found_block(rc) != "" and f.found_block(_find(f, Piece.MOUNTAIN)) != "", "도시: 숲 가능, 강·산 불가")
	f.build(Balance.HOUSE, forest)
	f.start_job(forest, "build", 0)
	fails += _check(f.jobs[forest]["left"] == Balance.BUILD_TIME * 2.0, "숲 공사 20초")
	fails += _check(f.income().y == 0, "평원 칸 식량 없음 (식량 %d)" % f.income().y)
	# 강 옆 밭: 식량 +20%, 농기구·풍차와 덧셈 (밭 레벨 3 = 12)
	var bank: Vector2i = Vector2i(-1, -1)
	for c: Vector2i in f.river_h:
		for d in Field.DIRS:
			if bank.x < 0 and f.can_build(Balance.FARM, c + d):
				bank = c + d
	f.build(Balance.FARM, bank)
	f.upgrade(bank)
	f.upgrade(bank)
	fails += _check(f.income().y == floori(12 * 1.2), "강 옆 밭 12 × 1.2 (식량 %d)" % f.income().y)
	fails += _check(f.income({"irrigation": true, "tools": true, "windmill": true}).y == 24, "관개·농기구·풍차와 더해 +100%% (식량 %d)" % f.income({"irrigation": true, "tools": true, "windmill": true}).y)
	print("점검 실패 %d건" % fails)
	quit()


func _find(f: Field, t: int) -> Vector2i:
	for c: Vector2i in f.cells:
		if f.cells[c] == t and not f.ruins.has(c):
			return c
	return Vector2i(-1, -1)


func _check(ok: bool, msg: String) -> int:
	print(("OK   " if ok else "FAIL ") + msg)
	return 0 if ok else 1
