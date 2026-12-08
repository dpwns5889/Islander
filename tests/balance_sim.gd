extends SceneTree
## 밸런스 시뮬레이션 (기획서 9.2): 단순 규칙 봇이 main.tscn을 30웨이브까지 플레이하고 웨이브별 표를 출력한다.
## 통과 = 승리 + 생산 틱마다 잰 보유 골드 최댓값 < GOLD_LIMIT. 시드 10개 중 8판 이상 통과해야 합격(여러 판 집계는 tools/balance_sim.sh)
## 오래 걸려서 PR 전 점검(*_check·*_flow) 목록에는 넣지 않는다
## godot --headless --path . --remote-debug tcp://127.0.0.1:1 --script tests/balance_sim.gd -- <시드>

const STEP: float = 0.1 ## Battle.tick이 한 번에 계산하는 시간과 같게
const THINK: float = 1.0 ## 봇이 판단하는 간격(게임 초)
const CITY_TARGET: int = 3 ## 봇이 세울 도시 수 (기획서 9.2)
const GOLD_LIMIT: int = 400
const TIME_LIMIT: float = 3600.0 ## 이 게임 시간이 넘으면 판을 끝낸다(안전장치)
const MILITARY_TECHS: Array[String] = ["archery", "bronze", "ironwork", "fortification", "armor", "drill"] ## 군사 우선일 때 먼저 하는 연구 (기획서 9.2)

var main: Node
var f: Field
var b: Battle
var gs: Node
var max_gold: int = 0
var settler_goal: Dictionary = {} ## 개척자 → 정착할 칸


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var sim_seed: int = int(args[0]) if args.size() > 0 else 1
	var save: Node = root.get_node("SaveManager")
	save.run_path = "user://balance_sim_run.json" # 패배 때 지우는 판 저장을 실제 파일과 분리한다
	var best: int = save.best_wave
	save.best_wave = 1 << 30 # 최고 기록을 건드리지 않는다
	main = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false
	main.sim_seed = sim_seed
	root.add_child(main)
	await process_frame
	main.paused = true # 프레임으로는 흐르지 않고 아래 반복문만 시간을 흘린다
	f = main.field
	b = main.battle
	b.speed_scale = 0.0
	b.rng.seed = sim_seed # 전투 안의 무작위도 시드로 고정한다
	gs = root.get_node("GameState")
	print("시드 %d · 맵 시드 %d" % [sim_seed, main.map_seed])
	print("웨이브 | 시간 | 전투력 | 도시 | 인구 | 인구 상한 | 골드 | 식량 | 연구P | 골드/분 | 식량/분 | 연구수치/분")
	var think: float = 0.0
	var last_wave: int = gs.wave
	var frame: float = 0.0
	while not main.over and not main.victory_shown and main.game_time < TIME_LIMIT:
		main.advance(STEP)
		b.tick(STEP)
		max_gold = maxi(max_gold, gs.gold) # 생산 틱 사이에는 쓰기만 하므로 매 걸음 재도 틱마다 잰 최댓값과 같다
		think -= STEP
		if think <= 0.0:
			think = THINK
			_bot()
		if gs.wave != last_wave:
			last_wave = gs.wave
			_row(gs.wave - 1)
		frame += STEP
		if frame >= 1.0: # queue_free한 노드를 치운다
			frame = 0.0
			await process_frame
	var win: bool = main.victory_shown
	var ok: bool = win and max_gold < GOLD_LIMIT
	print("결과 시드 %d: %s · 도달 웨이브 %d · 최대 보유 골드 %d · 도시 %d · %s" % [sim_seed, "승리" if win else "패배", gs.wave - 1, max_gold, f.hqs.size(), "통과" if ok else "실패"])
	if not win:
		print("패배 원인: 시간 %.0f초, 인구 %d, 웨이브 %d 전투력 %d" % [main.game_time, b.pop_used(), gs.wave - 1, Balance.wave_power(gs.wave - 1, gs.run_seed, gs.has_relic("bounty"))])
	save.best_wave = best
	save.delete_run()
	print("점검 실패 %d건" % (0 if ok else 1))
	quit()


func _row(w: int) -> void:
	var inc: Vector2i = f.income(gs.researched)
	print("%d | %.0f | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d" % [w, main.game_time, Balance.wave_power(w, gs.run_seed, gs.has_relic("bounty")), f.hqs.size(), b.pop_used(), b.pop_cap(), gs.gold, gs.food, gs.research_points, inc.x * 6, inc.y * 6, f.research_income(gs.researched) * 6])


## ---- 봇 (기획서 9.2): 웨이브 부르기·유적지·교역은 하지 않는다 ----
func _bot() -> void:
	if f.hqs.is_empty():
		main.found_start(preload("res://tests/coastal_start.gd").pick(f))
		return
	_research()
	_settlers()
	_deploy()
	main.repair_everything()
	for i in 20: # 쓸 데가 없어질 때까지 쓴다
		if not _spend_once():
			break


## 아군 전투력이 다음 웨이브보다 약하면 군사 연구 먼저(앞 단계부터), 아니면 가장 싼 연구부터. 값이 같으면 트리 앞쪽 열부터 (기획서 9.2)
func _research() -> void:
	if _army_power() < _next_wave_power():
		for id: String in MILITARY_TECHS:
			if _research_toward(id):
				return
	var best: String = ""
	for id: String in Balance.TECHS:
		if gs.can_research(id) and (best == "" or [Balance.tech_cost(id), Balance.TECHS[id]["col"]] < [Balance.tech_cost(best), Balance.TECHS[best]["col"]]):
			best = id
	if best != "":
		main.research(best)


## id를 향해 할 수 있는 연구를 하나 한다(앞 단계가 남았으면 앞 단계). 이미 했거나 포인트가 모자라면 false
func _research_toward(id: String) -> bool:
	if gs.has_tech(id):
		return false
	for pre: String in Balance.tech_prereqs(id):
		if not gs.has_tech(pre):
			return _research_toward(pre)
	return main.research(id)


## 전투력 점수: 체력×공격/50 (해적 1점, 적 점수 ENEMY_POWER와 같은 잣대, 기획서 6장). 방어탑은 세지 않는다
func _army_power() -> float:
	var p: float = 0.0
	for u: Unit in b.soldiers:
		p += u.hp * u.atk / 50.0
	return p


## 다음 웨이브 적 점수에 도시 배율을 체력·공격에 한 번씩 곱한 값
func _next_wave_power() -> float:
	var m: float = Balance.enemy_mult(f.hqs.size())
	return Balance.wave_power(gs.wave, gs.run_seed, gs.has_relic("bounty")) * m * m


## 한 번 쓰고 true. 우선순위: 병영 → 유닛(병영마다 대기열 1칸) → 개척자 → 식량 → 강화 → 방어탑(집 3채당 1) → 집 → 남는 칸에 방어탑
func _spend_once() -> bool:
	for h: Vector2i in f.hqs:
		if _count(h, Balance.BARRACKS) == 0 and _build(h, Balance.BARRACKS):
			return true
	var queued: int = 0
	for c: Vector2i in b.queues:
		queued += (b.queues[c] as Array).size()
	if b.pop_used() + queued < b.pop_cap():
		var type: String = "ranged" if gs.has_tech("archery") and b.army().size() % 2 == 1 else "melee"
		for c: Vector2i in f.buildings:
			if f.buildings[c] == Balance.BARRACKS and not b.queues.has(c) and b.queue_unit(c, type):
				return true
	if f.hqs.size() + b.settler_jobs.size() + b.settlers().size() < CITY_TARGET and _site(f.hqs.keys()[0], -1) != Battle.NO_CELL:
		if b.queue_settler(f.hqs.keys()[0]):
			return true
	for h: Vector2i in f.hqs:
		if _count(h, Balance.FARM) + _count(h, Balance.FISHERY) <= _count(h, Balance.HOUSE) / 2:
			if _build(h, Balance.FARM) or _build(h, Balance.FISHERY):
				return true
	if _upgrade_cheapest():
		return true
	for h: Vector2i in f.hqs:
		if _count(h, Balance.TOWER) < _count(h, Balance.HOUSE) / 3 and _build(h, Balance.TOWER):
			return true
	for h: Vector2i in f.hqs:
		if _build(h, Balance.HOUSE):
			return true
	for h: Vector2i in f.hqs:
		if _build(h, Balance.TOWER):
			return true
	return false


func _count(h: Vector2i, id: int) -> int:
	var n: int = 0
	for c: Vector2i in f.territory_of[h]:
		if f.buildings.get(c, 0) == id:
			n += 1
	return n


## 길을 막지 않게 x·y가 3의 배수인 줄은 비워 두고 짓는다
func _build(h: Vector2i, id: int) -> bool:
	main.set_build(id)
	for c: Vector2i in f.territory_of[h]:
		if posmod(c.x, 3) != 0 and posmod(c.y, 3) != 0 and main.try_build(c):
			return true
	main.set_build(0)
	return false


func _upgrade_cheapest() -> bool:
	var best: Vector2i = Battle.NO_CELL
	var best_cost: int = 1 << 30
	for c: Vector2i in f.buildings:
		if f.jobs.has(c) or not f.can_upgrade(c) or main._upgrade_locked(c):
			continue
		var cost: int = Balance.upgrade_cost(f.buildings[c], f.levels[c] + 1)
		if cost < best_cost:
			best_cost = cost
			best = c
	if best == Battle.NO_CELL or best_cost > gs.gold:
		return false
	main.select_building(best)
	return main.upgrade_selected()


## 같은 섬에서 from에 가장 가까운 정착 가능 칸
func _site(from: Vector2i, island: int) -> Vector2i:
	var isl: int = b.islands.get(from, -1) if island < 0 else island
	var best: Vector2i = Battle.NO_CELL
	var best_d: int = 1 << 30
	for r in range(4, 16):
		for y in range(from.y - r, from.y + r + 1):
			for x in range(from.x - r, from.x + r + 1):
				var c: Vector2i = Vector2i(x, y)
				if b.islands.get(c, -2) != isl or f.found_block(c) != "":
					continue
				var d: int = maxi(absi(x - from.x), absi(y - from.y))
				if d < best_d:
					best_d = d
					best = c
		if best != Battle.NO_CELL:
			return best
	return best


func _settlers() -> void:
	for s: Unit in b.settlers():
		if not settler_goal.has(s):
			settler_goal[s] = _site(f.hqs.keys()[0], -1)
			s.order = settler_goal[s]
		if s.home == settler_goal[s]:
			main.select_settler(s)
			if main.found_with_settler():
				settler_goal.erase(s)
			else:
				settler_goal[s] = _site(s.home, -1) # 자리가 막혔으면 다시 찾는다
				s.order = settler_goal[s]


## 병력 배치 (기획서 9.2): 밝힌 곳에 적이 보이면 그 적에게 가장 가까운 도시로 모두 보내고, 아니면 도시마다 고르게 나눈다
func _deploy() -> void:
	var cities: Array = f.hqs.keys()
	var threat: Vector2i = _threatened_city(cities)
	var army: Array[Unit] = b.army()
	for i in army.size():
		var u: Unit = army[i]
		if b.warships.has(u):
			continue
		var goal: Vector2i = threat if threat != Battle.NO_CELL else cities[i % cities.size()]
		var spot: Vector2i = f.free_cell(goal)
		if u.order.x >= 0 or u.home == spot or f.cell_to_world(goal).distance_to(u.position) <= 2.5:
			continue # 이미 가는 중이거나 그 도시 곁에 있다
		b.command_move(goal, [u])


## 보이는 해적·해적선 가운데 어느 도시에 가장 가까운 것이 있으면 그 도시, 없으면 NO_CELL
func _threatened_city(cities: Array) -> Vector2i:
	var best: Vector2i = Battle.NO_CELL
	var best_d: float = INF
	for e: Unit in b.pirates + b.ships:
		if not f.is_explored(f.world_to_cell(e.position)):
			continue
		for h: Vector2i in cities:
			var d: float = f.cell_to_world(h).distance_to(e.position)
			if d < best_d:
				best_d = d
				best = h
	return best
