class_name Battle
extends Node3D
## 판 내내 도는 전투 시뮬레이션: 웨이브마다 해적선이 와서 상륙하고, 병사가 막는다. 섬 사이는 항구의 보트로만 건넌다 (기획서 2장, 6장)
## 웨이브는 겹칠 수 있고 끝이라는 구분이 없다. 모든 도시가 무너지면 finished(false)

signal finished(victory: bool)

const BOAT_IDLE: int = 0
const BOAT_OUT: int = 1
const BOAT_BACK: int = 2

var field: Field
var gs: Node ## GameState (테스트에서 주입할 수 있도록 인자로 받는다)
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var ships: Array[Unit] = []
var boats: Array[Unit] = []
var soldiers: Array[Unit] = []
var pirates: Array[Unit] = []
var warships: Array[Unit] = [] ## 아군 전함 (바다 전용) (기획서 6장)
var done: bool = false
var time: float = 0.0
var land_nav: AStarGrid2D ## 아군용 땅 길찾기 (성벽을 그냥 지난다)
var enemy_nav: AStarGrid2D ## 적용 땅 길찾기 (성벽 칸은 비용이 높다) (기획서 6장)
var _tower_cd: Dictionary = {} ## 방어탑 위치 → 다음 공격까지 남은 시간
var _fx: Array = [] ## 방어탑 공격 선 표시 {node, t}
var _queue: Array[int] = [] ## 아직 해적선에 태우지 않은 적 종류(강한 적이 먼저)
var sea_nav: AStarGrid2D
var cross_nav: AStarGrid2D ## 바다를 건너는 해적용 길찾기 (필요할 때 만든다) (기획서 6장)
var _nav_key: int = 0 ## 마지막으로 길찾기 격자를 만든 때의 건물·도시 상태 (기획서 7.3)
var islands: Dictionary = {} ## 땅 칸 → 섬 번호
const NO_CELL: Vector2i = Vector2i(-999, -999)
var _ships_left: int = 0
## 아직 해적선에 태우지 않은 적 수 (테스트에서 0으로 줄여 웨이브를 끝낼 수 있다)
var _pirates_left: int:
	get:
		return _queue.size()
	set(v):
		while _queue.size() > maxi(v, 0):
			_queue.pop_back()
var _ship_timer: float = 0.0
var _ship_gap: float = 0.0 ## 해적선이 나오는 간격(초)
var speed_scale: float = 1.0 ## 전투 배속
var _mult: float = 1.0 ## 다음에 나올 해적선이 태울 적의 배율
var target_city: Vector2i = NO_CELL ## 마지막 웨이브의 목표 도시: 해적선은 이 도시와 마주 보는 가장자리에서 나온다 (기획서 6장)
var side: int = 0 ## 마지막 웨이브가 오는 방향(0 북·1 동·2 남·3 서) (기획서 6장)
var rallies: Dictionary = {} ## 병영·조선소 칸 → 집결지 칸 (기획서 6장)
var forge_jobs: Dictionary = {} ## 대장간 칸 → {"line": "atk"/"hp", "left": 남은 시간, "cost": 낸 골드} (기획서 5.1.2)
var settler_jobs: Dictionary = {} ## 도시 칸 → {"left": 남은 생산 시간, "cost": 낸 비용} (도시마다 한 번에 1명) (기획서 4장)
var queues: Dictionary = {} ## 병영 칸 → 대기열 [{"type", "kind", "left": 남은 생산 시간, "gold": 낸 골드}], 맨 앞만 만든다 (유닛 1명씩)


## 첫 도시를 세운 뒤 한 번 부른다: 시작 경비병(첫 도시가 집)과 이미 있는 항구의 보트 (기획서 2장)
func setup(f: Field, g: Node) -> void:
	field = f
	field.halted = settler_jobs # 같은 딕셔너리를 함께 본다 (기획서 4장)
	gs = g
	_rebuild_nav()
	islands = f.island_map()
	rng.randomize()
	if f.hq.x >= 0: # 옛 점검처럼 도시가 이미 있으면 그 도시에 시작 경비병을 둔다
		add_guards(f.hq)
	for c in f.buildings:
		if f.buildings[c] == Balance.PORT:
			add_port(c)


## 시작 경비병 2명을 c에 둔다(부대 지정 없음). 판이 시작될 때 개척자와 함께 한 번만 (기획서 2장, 6장)
func add_guards(c: Vector2i) -> void:
	for i in Balance.HQ_GUARDS:
		_spawn_unit(Balance.U_GUARD, c)


## c에 개척자를 둔다 (시작 개척자)
func add_settler(c: Vector2i) -> Unit:
	return _spawn_unit(Balance.U_SETTLER, c)


## 항구 c의 보트를 띄운다. 항구를 지을 때 부른다
func add_port(c: Vector2i) -> void:
	var home: Vector2i = field.sea_neighbor(c)
	if home.x == -999:
		return
	var b: Unit = _add_unit(Balance.U_BOAT, field.cell_to_world(home), 1.0)
	b.home_port = c
	b.home_sea = home
	b.speed *= Balance.BOAT_SPEED_LV[field.levels[c] - 1]
	if gs.has_tech("navigation"): # 항해술 (기획서 5.4)
		b.speed *= Balance.NAVIGATION_BOAT_SPEED
	b.speed *= 1.0 + Balance.tech_bonus(gs.researched, "boat") # ◦ 보트
	if gs.has_relic("compass"): # 항해 나침반 (기획서 5.7)
		b.speed *= Balance.RELIC_SPEED_MULT


## 웨이브 w가 온다: 적을 해적선에 태워 2초 안에 내보내고, 병영 정원을 채운다. 앞 웨이브가 남아 있어도 된다 (기획서 2장, 6장)
func launch_wave(w: int) -> void:
	_queue.append_array(Balance.enemy_queue(w, gs.run_seed, gs.has_relic("bounty")))
	_ships_left += Balance.ship_count(w, gs.run_seed, gs.has_relic("bounty"))
	_ship_gap = Balance.SHIP_SPAWN_TIME / maxi(_ships_left, 1)
	_ship_timer = 0.0
	_mult = Balance.enemy_mult(field.hqs.size())
	var cities: Array = field.hqs.keys() # 세운 순서 = 도시 번호 순서 (기획서 5.3)
	if not cities.is_empty():
		target_city = cities[Balance.wave_target(w, gs.run_seed, cities.size())]
	side = Balance.wave_side(w, gs.run_seed)


## 아직 남은 적: 나올 해적선 + 떠 있는 해적선 + 상륙한 해적
func enemies_left() -> int:
	return _ships_left + ships.size() + pirates.size()


## c에서 r칸 안에 적이 있는지 (수리 조건) (기획서 5.2.2)
func enemy_near(c: Vector2i, r: float) -> bool:
	var at: Vector3 = field.cell_to_world(c)
	for p in pirates:
		if _dist(at, p.position) <= r:
			return true
	return false


## 남은 적을 모두 지운다 (마지막 웨이브 뒤 안전장치)
func clear_enemies() -> void:
	for arr in [ships, pirates]:
		for u: Unit in arr:
			u.queue_free()
	ships.clear()
	pirates.clear()
	_queue.clear()
	_ships_left = 0


## 인구 상한: 도시 수, 도시마다 (레벨 − 1), 군사 훈련 (기획서 6장)
func pop_cap() -> int:
	var levels: int = 0
	for h in field.hqs:
		levels += field.hq_level.get(h, 1) - 1
	return mini(Balance.POP_MAX, Balance.pop_cap(field.hqs.size()) + levels * Balance.POP_PER_CITY_LEVEL + (Balance.DRILL_POP if gs.has_tech("drill") else 0))


## 지금 인구: 살아 있는 병사(보트에 탄 병사 포함)와 전함. 개척자와 대기열은 세지 않는다
func pop_used() -> int:
	return army().size()


## 아군 병사·전함 전부 (보트에 탄 병사 포함, 개척자 제외)
func army() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in soldiers + warships:
		if u.kind != Balance.U_SETTLER:
			out.append(u)
	for b in boats:
		for r: Unit in b.cargo:
			if r.kind != Balance.U_SETTLER:
				out.append(r)
	return out


## 부대 n의 살아 있는 유닛 (보트에 탄 병사 포함)
func group_units(n: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in army():
		if u.squad == n:
			out.append(u)
	return out


## 유닛 1명 생산 비용(골드). 징병관의 북이 있으면 ×1.5 올림, 전함 제외 (기획서 5.7)
func train_price(type: String) -> int:
	var t: Dictionary = Balance.TRAIN[type]
	return ceili(t["gold"] * (Balance.RELIC_DRUM_COST_MULT if gs.has_relic("war_drum") and not t.has("naval") else 1.0))


## 유닛 1명 생산 시간. 징병관의 북이 있으면 −30%, 전함 제외 (기획서 5.7)
func train_time(type: String) -> float:
	var t: Dictionary = Balance.TRAIN[type]
	return t["time"] * (Balance.RELIC_DRUM_TIME_MULT if gs.has_relic("war_drum") and not t.has("naval") else 1.0)


## 병영 c에 유닛 1명을 넣을 수 있는지: 대기열 5칸, 연구, 골드. 인구는 나올 때 본다 (기획서 6장)
func can_queue(c: Vector2i, type: String) -> bool:
	var t: Dictionary = Balance.TRAIN[type]
	return field.buildings.get(c, 0) == t.get("building", Balance.BARRACKS) and not field.is_building(c) and (queues.get(c, []) as Array).size() < Balance.TRAIN_QUEUE \
		and (not t.has("tech") or gs.has_tech(t["tech"])) and gs.gold >= train_price(type)


func queue_unit(c: Vector2i, type: String) -> bool:
	if not can_queue(c, type):
		return false
	var price: int = train_price(type)
	gs.spend(price, 0, "유닛 생산")
	if not queues.has(c):
		queues[c] = []
	(queues[c] as Array).append({"type": type, "kind": Balance.TRAIN[type]["units"][field.levels[c] - 1], "left": train_time(type), "gold": price})
	return true


## 대기열 i번째를 취소하고 낸 골드를 모두 돌려준다
func cancel_unit(c: Vector2i, i: int) -> bool:
	var q: Array = queues.get(c, [])
	if i < 0 or i >= q.size():
		return false
	gs.refund(int(q[i]["gold"]), 0, "유닛 생산")
	q.remove_at(i)
	if q.is_empty():
		queues.erase(c)
	return true


## 맨 앞 유닛의 생산 시간을 줄이고, 다 되면 병영 옆에 낸다. 인구가 상한이면 멈춘다. 병영이 무너지면 대기열을 환불하고 집결지를 지운다 (기획서 5.2, 6장)
func _queue_tick(dt: float) -> void:
	for c: Vector2i in rallies.keys():
		if not [Balance.BARRACKS, Balance.SHIPYARD].has(field.buildings.get(c, 0)):
			rallies.erase(c)
	for c: Vector2i in queues.keys():
		if field.buildings.get(c, 0) != Balance.TRAIN[queues[c][0]["type"]].get("building", Balance.BARRACKS): # 병영·조선소가 무너지면 환불
			while queues.has(c):
				cancel_unit(c, 0)
			continue
		if pop_used() >= pop_cap():
			continue
		var item: Dictionary = queues[c][0]
		item["left"] -= dt
		if item["left"] <= 0.0:
			queues[c].pop_front()
			if (queues[c] as Array).is_empty():
				queues.erase(c)
			_train(item["kind"], c)


## 병영(조선소) c에서 유닛 하나가 나온다. 집결지가 있으면 그리로 걸어간다 (기획서 6장)
func _train(kind: int, c: Vector2i) -> Unit:
	var u: Unit = _spawn_warship(kind, c) if Balance.WARSHIP_KINDS.has(kind) else _barracks_soldier(kind, c)
	if rallies.has(c):
		if Balance.WARSHIP_KINDS.has(kind):
			var sea: Vector2i = _nearest_sea(rallies[c])
			if sea != NO_CELL:
				u.order = sea
		else:
			u.order = field.free_cell(rallies[c])
	return u


## 병영·조선소 c의 집결지를 정한다 (기획서 6장)
func set_rally(c: Vector2i, cell: Vector2i) -> bool:
	if not [Balance.BARRACKS, Balance.SHIPYARD].has(field.buildings.get(c, 0)):
		return false
	rallies[c] = cell
	return true


## 조선소 c 옆 물 칸에 전함을 띄운다. 항해 나침반 유물 이동 +10% (기획서 5.4, 6장)
func _spawn_warship(kind: int, c: Vector2i) -> Unit:
	var sea: Vector2i = field.sea_neighbor(c)
	if sea.x == -999:
		sea = c
	var w: Unit = _add_unit(kind, field.cell_to_world(sea), 1.0)
	w.home = sea
	w.island = -1
	if gs.has_relic("compass"):
		w.speed *= Balance.RELIC_SPEED_MULT
	return w


## 병영에서 나온 병사는 병영 체력에 비례해 약하다 (기획서 5.2.2)
func _barracks_soldier(kind: int, cell: Vector2i) -> Unit:
	var u: Unit = _spawn_unit(kind, cell)
	if field.buildings.get(cell, 0) == Balance.BARRACKS:
		var worn: float = Balance.soldier_damage_mult(field.hp_ratio(cell))
		u.hp *= worn
		u.atk *= worn
	return u


## 도시 c에서 개척자를 생산한다: 도시마다 한 번에 1명, 비용은 도시 수에 따라 오른다 (기획서 4장)
func can_settler(c: Vector2i) -> bool:
	var cost: Vector2i = Balance.settler_cost(field.hqs.size())
	return field.hqs.has(c) and not settler_jobs.has(c) and gs.gold >= cost.x and gs.food >= cost.y


func queue_settler(c: Vector2i) -> bool:
	if not can_settler(c):
		return false
	var cost: Vector2i = Balance.settler_cost(field.hqs.size())
	gs.spend(cost.x, cost.y, "개척자")
	settler_jobs[c] = {"left": Balance.SETTLER_TIME, "cost": cost}
	return true


## 생산 중인 개척자를 취소하고 낸 비용을 돌려준다
func cancel_settler(c: Vector2i) -> bool:
	if not settler_jobs.has(c):
		return false
	var cost: Vector2i = settler_jobs[c]["cost"]
	gs.refund(cost.x, cost.y, "개척자")
	settler_jobs.erase(c)
	return true


## 다 되면 도시 옆에 개척자를 낸다. 도시가 무너지면 환불한다
func _settler_tick(dt: float) -> void:
	for c: Vector2i in settler_jobs.keys():
		if not field.hqs.has(c):
			cancel_settler(c)
			continue
		settler_jobs[c]["left"] -= dt
		if settler_jobs[c]["left"] <= 0.0:
			settler_jobs.erase(c)
			_spawn_unit(Balance.U_SETTLER, c)


## 살아 있는 개척자 (보트에 탄 개척자 제외)
func settlers() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in soldiers:
		if u.kind == Balance.U_SETTLER:
			out.append(u)
	return out


## 고른 유닛(units, 비면 모든 병사·전함)이 클릭한 칸으로 이동한다(보트에 탄 병사 포함). 깃발 없이 한 번의 명령이다 (기획서 6장)
func command_move(cell: Vector2i, units: Array = []) -> void:
	var land: Vector2i = field.free_cell(cell) # 건물·도시 칸이면 가장 가까운 빈 칸 (기획서 5.1)
	var sea: Vector2i = _nearest_sea(cell) # 전함은 가장 가까운 물 칸으로 (기획서 6장)
	for u in army():
		if not units.is_empty() and not units.has(u):
			continue
		if not warships.has(u):
			u.order = land
		elif sea != NO_CELL:
			u.order = sea


## c에서 가장 가까운 배가 다닐 수 있는 바다 칸(WARSHIP_SEARCH칸 안), 없으면 NO_CELL
func _nearest_sea(c: Vector2i) -> Vector2i:
	for r in Balance.WARSHIP_SEARCH + 1:
		var best: Vector2i = NO_CELL
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p: Vector2i = c + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and field.terrain_at(p) == Field.SEA and not field.buildings.has(p) and field.bounds.has_point(p):
					if best == NO_CELL or (p - c).length_squared() < (best - c).length_squared():
						best = p
		if best != NO_CELL:
			return best
	return NO_CELL


## 전함: 사거리 안 해적선을 먼저, 없으면 해적을 쏜다. 쏠 것이 없으면 명령 칸 → 가까운 해적선 → 집 순서로 간다 (기획서 6장)
func _warship_turn(w: Unit, dt: float) -> void:
	w.cooldown = maxf(0.0, w.cooldown - dt)
	var t: Unit = null
	var best: float = w.reach
	for arr: Array in [ships, pirates]:
		for e in arr:
			var d: float = _dist(w.position, e.position)
			if d <= best:
				best = d
				t = e
		if t != null:
			break
	if t != null:
		if w.cooldown <= 0.0:
			_hit(Balance.UNITS[w.kind]["name"], t, w.atk, true)
			w.cooldown = Balance.ATTACK_INTERVAL
			_shot_fx(w.position, t.position)
			_sfx("tower")
		return
	var here: Vector2i = field.world_to_cell(w.position)
	var goal: Vector2i = w.home
	if w.order.x != -1:
		goal = w.order
		if here == goal and w.path.is_empty():
			w.home = goal
			w.order = Vector2i(-1, -1)
			return
	else:
		var chase: Unit = _nearest(w.position, ships)
		if chase != null and _dist(w.position, chase.position) <= Balance.GUARD_RANGE:
			goal = field.world_to_cell(chase.position)
	if goal == here and w.path.is_empty():
		return
	w.repath -= dt
	if w.repath <= 0.0:
		w.repath = 0.5
		w.path = field.path(sea_nav, here, goal)
	_follow(w, dt)


func _process(delta: float) -> void:
	var left: float = delta * speed_scale # 배속이 커도 한 번에 0.1초씩만 계산해 움직임이 튀지 않게 한다
	while left > 0.0 and not done:
		var step: float = minf(left, 0.1)
		tick(step)
		left -= step


## 건물·도시·공사가 바뀌면 길찾기 격자를 다시 만든다: 건물은 막고 길은 싸다 (기획서 5.1, 7.3)
func _rebuild_nav() -> void:
	_nav_key = field.nav_key()
	land_nav = field.nav(false)
	enemy_nav = field.nav(false, true)
	sea_nav = field.nav(true)
	cross_nav = null


func tick(dt: float) -> void:
	if done:
		return
	time += dt
	if field.nav_key() != _nav_key:
		_rebuild_nav()
	_queue_tick(dt)
	_forge_tick(dt)
	_settler_tick(dt)
	_spawn_ships(dt)
	for s in ships.duplicate():
		_ship_turn(s, dt)
	for u in soldiers.duplicate():
		_soldier_turn(u, dt)
	for w in warships.duplicate():
		_warship_turn(w, dt)
	for u in pirates.duplicate():
		_pirate_turn(u, dt)
	for b in boats.duplicate():
		_boat_turn(b, dt)
	_towers_turn(dt)
	for u in soldiers:
		u.animate(dt)
	for u in pirates:
		u.animate(dt)
	_push_apart(soldiers + pirates, false)
	_push_apart(ships + boats + warships, true)
	_prune(ships)
	_prune(boats)
	_prune(soldiers)
	_prune(pirates)
	_prune(warships)
	# 패배: 도시를 잃어 하나도 없거나, 첫 도시를 세우기 전에 개척자가 모두 죽었다 (기획서 1장)
	if field.hqs.is_empty() and (field.hq_lost > 0 or settlers().is_empty()):
		_finish(false)


## 효과음. 검사 스크립트에서는 오토로드가 없을 수 있어 이름으로 찾는다 (기획서 9.1)
func _sfx(sfx_name: String) -> void:
	var a: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("AudioManager")
	if a != null:
		a.play(sfx_name)


func summary() -> String:
	return "%s · 병사 %d · 해적 %d · 해적선 %d" % [field.hq_status(), soldiers.size(), pirates.size(), ships.size() + _ships_left]


func _finish(victory: bool) -> void:
	done = true
	for b in boats:
		for r in b.cargo:
			r.queue_free()
	for e in _fx:
		e["node"].queue_free()
	_fx.clear()
	for arr in [ships, boats, soldiers, pirates, warships]:
		for u: Unit in arr:
			u.queue_free()
	warships.clear()
	ships.clear()
	boats.clear()
	soldiers.clear()
	pirates.clear()
	_sfx("win" if victory else "lose")
	finished.emit(victory)


func _add_unit(kind: int, pos: Vector3, mult: float) -> Unit:
	var u: Unit = Unit.new()
	u.setup(kind, mult)
	u.position = Vector3(pos.x, u.base_y, pos.z)
	add_child(u)
	if Balance.SOLDIER_KINDS.has(kind):
		soldiers.append(u)
	elif Balance.ENEMY_KINDS.has(kind):
		pirates.append(u)
	elif kind == Balance.U_BOAT:
		boats.append(u)
	elif Balance.WARSHIP_KINDS.has(kind):
		warships.append(u)
	else:
		ships.append(u)
	return u


## 갑옷 제작은 병사 체력 +20%, 용광로는 공격 +20% (기획서 5.4)
func _spawn_unit(kind: int, cell: Vector2i) -> Unit:
	var jitter: Vector3 = Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2)) # 한곳에서 한꺼번에 나와도 겹치지 않게
	cell = field.free_cell(cell) # 건물·도시 칸이면 가장 가까운 빈 칸에 나온다 (기획서 5.1)
	var u: Unit = _add_unit(kind, field.cell_to_world(cell) + jitter, 1.0)
	if Balance.SOLDIER_KINDS.has(kind):
		u.hp *= Balance.ARMOR_HP_MULT if gs.has_tech("armor") else 1.0
		u.atk *= Balance.FURNACE_ATK_MULT if gs.has_tech("furnace") else 1.0
		u.hp *= 1.0 + Balance.tech_bonus(gs.researched, "soldier_hp") # ◦ 체력·공격 (기획서 5.4)
		u.atk *= 1.0 + Balance.tech_bonus(gs.researched, "soldier_atk")
	if Balance.SOLDIER_KINDS.has(kind) and kind != Balance.U_SETTLER: # 대장간 강화 (기획서 5.1.2)
		u.atk *= forge_mult("atk")
		u.hp *= forge_mult("hp")
	if Balance.SOLDIER_KINDS.has(kind): # 유물: 병사 공격·체력, 아군 이동속도 (기획서 5.7)
		u.atk *= Balance.RELIC_ATK_MULT if gs.has_relic("banner") else 1.0
		u.hp *= Balance.RELIC_HP_MULT if gs.has_relic("amulet") else 1.0
		u.speed *= Balance.RELIC_SPEED_MULT if gs.has_relic("compass") else 1.0
	u.island = islands.get(cell, -1)
	u.home = cell
	return u


## ---- 대장간 강화 연구 (기획서 5.1.2) ----
## 줄 line의 다음 단계 비용, 다 했으면 0
func forge_cost(line: String) -> int:
	var lv: int = gs.forge[line]
	return Balance.FORGE_COST[lv] if lv < Balance.FORGE_COST.size() else 0


## 대장간 c에서 줄 line의 다음 단계를 연구할 수 있는지: 대장간 레벨, 한 번에 하나, 같은 줄은 한 곳, 골드
func can_forge(c: Vector2i, line: String) -> bool:
	if field.buildings.get(c, 0) != Balance.SMITHY or field.is_building(c) or forge_jobs.has(c) or forge_cost(line) == 0:
		return false
	for j: Dictionary in forge_jobs.values():
		if j["line"] == line:
			return false
	return gs.forge[line] < Balance.FORGE_MAX_BY_LEVEL[field.levels[c] - 1] and gs.gold >= forge_cost(line)


func start_forge(c: Vector2i, line: String) -> bool:
	if not can_forge(c, line):
		return false
	var cost: int = forge_cost(line)
	gs.spend(cost, 0, "대장간")
	forge_jobs[c] = {"line": line, "left": Balance.FORGE_TIME, "cost": cost}
	return true


## 진행 중인 연구를 취소하고 낸 골드를 돌려준다
func cancel_forge(c: Vector2i) -> bool:
	if not forge_jobs.has(c):
		return false
	gs.refund(int(forge_jobs[c]["cost"]), 0, "대장간")
	forge_jobs.erase(c)
	return true


## 연구 시간을 줄이고, 끝나면 단계를 올려 모든 병사에 적용한다. 대장간이 무너지면 환불 (기획서 5.1.2)
func _forge_tick(dt: float) -> void:
	for c: Vector2i in forge_jobs.keys():
		if field.buildings.get(c, 0) != Balance.SMITHY:
			cancel_forge(c)
			continue
		forge_jobs[c]["left"] -= dt
		if forge_jobs[c]["left"] <= 0.0:
			var line: String = forge_jobs[c]["line"]
			forge_jobs.erase(c)
			var before: float = forge_mult(line)
			gs.forge[line] += 1
			var k: float = forge_mult(line) / before
			for u in army():
				if not Balance.WARSHIP_KINDS.has(u.kind):
					if line == "atk":
						u.atk *= k
					else:
						u.hp *= k # 남은 비율 유지
			gs.changed.emit()


## 줄 line의 지금 배율: 1 + 단계 × 10%
func forge_mult(line: String) -> float:
	return 1.0 + gs.forge[line] * Balance.FORGE_STEP


## 유물을 얻은 순간 이미 있는 병사(보트에 탄 병사 포함)·보트에도 적용한다 (기획서 5.7)
func apply_relic(id: String) -> void:
	var mine: Array[Unit] = soldiers.duplicate()
	for b in boats:
		mine.append_array(b.cargo)
	for u in mine:
		match id:
			"banner":
				u.atk *= Balance.RELIC_ATK_MULT
			"amulet":
				u.hp *= Balance.RELIC_HP_MULT
			"compass":
				u.speed *= Balance.RELIC_SPEED_MULT
	if id == "compass":
		for b in boats + warships:
			b.speed *= Balance.RELIC_SPEED_MULT


## 연구한 순간 이미 있는 병사(보트에 탄 병사 포함)·보트에도 적용한다: 갑옷 제작·용광로·항해술 (기획서 5.4)
func apply_tech(id: String) -> void:
	var mine: Array[Unit] = soldiers.duplicate()
	for b in boats:
		mine.append_array(b.cargo)
	for u in mine:
		if u.kind == Balance.U_SETTLER:
			continue
		if id == "armor":
			u.hp *= Balance.ARMOR_HP_MULT
		elif id == "furnace":
			u.atk *= Balance.FURNACE_ATK_MULT
		var bonus: Dictionary = Balance.TECHS[id].get("bonus", {}) # ◦ 체력·공격: 지금 병사에도 (기획서 5.4)
		u.hp *= 1.0 + float(bonus.get("soldier_hp", 0.0))
		u.atk *= 1.0 + float(bonus.get("soldier_atk", 0.0))
	for b in boats:
		if id == "navigation":
			b.speed *= Balance.NAVIGATION_BOAT_SPEED
		b.speed *= 1.0 + float(Balance.TECHS[id].get("bonus", {}).get("boat", 0.0))


## 보트 한 척에 탑승할 수 있는 병사 수: 항구 레벨로 정해진다
func boat_capacity(b: Unit) -> int:
	return maxi(1, floori(Balance.PORT_CAPACITY_LV[field.levels[b.home_port] - 1] * field.performance(b.home_port)))


## by가 t에게 피해를 준다. 통계에는 남은 체력까지만 피해로 센다 (기획서 7.6)
func _hit(by: String, t: Unit, amount: float, ally: bool) -> void:
	var before: float = t.hp
	t.hp -= amount
	RunStats.hit(gs.stats, by, Balance.UNITS[t.kind]["name"], minf(amount, maxf(before, 0.0)), before > 0.0 and t.hp <= 0.0, ally)


func _prune(arr: Array[Unit]) -> void:
	for i in range(arr.size() - 1, -1, -1):
		if arr[i].hp <= 0.0:
			arr[i].queue_free()
			arr.remove_at(i)


func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _nearest(pos: Vector3, arr: Array[Unit], island: int = -2) -> Unit:
	var best: Unit = null
	var best_d: float = INF
	for u in arr:
		if island != -2 and u.island != island:
			continue
		if island == -2 and u.crossing and u.island < 0: # 바다 위 해적은 아군이 쫓을 수 없다 (기획서 6장)
			continue
		var d: float = _dist(pos, u.position)
		if d < best_d:
			best_d = d
			best = u
	return best


## 경로를 따라 이동한다. 경로 끝에 닿으면 true
func _follow(u: Unit, dt: float) -> bool:
	var budget: float = u.speed * dt * field.speed_mult_at(u.position, u.crossing) # 숲·바다 건너기는 느리다 (기획서 3·6장)
	while budget > 0.0 and not u.path.is_empty():
		var wp: Vector3 = field.cell_to_world(u.path[0])
		var d: Vector3 = Vector3(wp.x - u.position.x, 0.0, wp.z - u.position.z)
		if d.length() <= budget:
			u.position.x = wp.x
			u.position.z = wp.z
			u.path.remove_at(0)
			budget -= d.length()
		else:
			u.position += d.normalized() * budget
			u.rotation.y = -atan2(d.z, d.x)
			budget = 0.0
	return u.path.is_empty()


## 땅 위를 goal 칸으로 걸어간다. 경로는 0.5초마다 다시 계산한다
func _walk(u: Unit, goal: Vector2i, dt: float) -> void:
	u.repath -= dt
	if u.repath <= 0.0:
		u.repath = 0.5
		var nav: AStarGrid2D = enemy_nav if Balance.ENEMY_KINDS.has(u.kind) else land_nav
		if u.crossing:
			if cross_nav == null:
				cross_nav = field.nav_cross()
			nav = cross_nav
		var here: Vector2i = field.world_to_cell(u.position)
		u.path = field.path(nav, here, goal)
		if u.path.is_empty() and here == goal: # 목표 칸 안이면 가운데까지 걷는다
			u.path = [goal]
	_follow(u, dt)


## 사거리 밖이면 다가가고, 사거리 안이면 공격 준비가 됐는지를 돌려 준다
## stand: 목표가 물 위(낚시터)일 때 올라서는 육지 칸. 거기서 목표를 공격한다 (기획서 6장)
func _engage(u: Unit, tpos: Vector3, dt: float, stand: Vector2i = NO_CELL, edge: float = 0.0) -> bool:
	u.cooldown = maxf(0.0, u.cooldown - dt)
	var reach: float = u.reach if stand == NO_CELL else maxf(u.reach, 1.3)
	if _dist(u.position, tpos) - edge > reach: # 건물은 가장자리부터 잰다 (기획서 6장)
		var goal: Vector2i = field.world_to_cell(tpos) if stand == NO_CELL else stand
		if goal == field.world_to_cell(u.position): # 같은 칸 안이면 길찾기 경로가 비어 서로 멈추므로 곧장 다가간다
			var to: Vector3 = Vector3(tpos.x - u.position.x, 0.0, tpos.z - u.position.z)
			u.path.clear()
			u.position += to.normalized() * minf(to.length(), u.speed * dt * field.speed_mult_at(u.position, u.crossing))
		else:
			_walk(u, goal, dt)
		return false
	return u.cooldown <= 0.0


## 물 위 목표(낚시터)에 닿을 수 있는 같은 섬의 육지 칸 중 u에서 가장 가까운 칸, 없으면 NO_CELL
func _stand_cell(c: Vector2i, u: Unit) -> Vector2i:
	var best: Vector2i = NO_CELL
	var best_d: float = INF
	for d in Field.DIRS:
		var n: Vector2i = c + d
		if islands.get(n, -1) == u.island:
			var dd: float = _dist(u.position, field.cell_to_world(n))
			if dd < best_d:
				best_d = dd
				best = n
	return best


## 집에서 수비 반경 안의 가장 가까운 적. 없으면 지원 범위(반경 × 배율) 안의 가까운 적. 둘 다 없으면 null (기획서 6장)
## 명령 없는 병사가 상대할 적: 같은 섬에서 자기 주변 GUARD_RANGE 안의 가장 가까운 적, 없으면 null (기획서 6장)
func _guard_target(u: Unit) -> Unit:
	var t: Unit = _nearest(u.position, pirates, u.island)
	return t if t != null and _dist(u.position, t.position) <= Balance.GUARD_RANGE else null


## 집 칸 밖이면 집 칸 가운데까지 걸어간다. 집 칸 안에서 밀려난 정도는 그대로 둔다 (기획서 6장)
func _go_home(u: Unit, dt: float) -> void:
	if field.world_to_cell(u.position) != u.home or not u.path.is_empty():
		_walk(u, u.home, dt)


func _soldier_turn(u: Unit, dt: float) -> void:
	u.waiting = false
	if u.home.x < 0 or islands.get(u.home, -1) != u.island: # 섬이 바뀌면(보트) 내린 자리가 새 집이다
		u.home = field.world_to_cell(u.position)
	if not field.is_passable(u.home): # 집 칸에 건물이 들어서면 가장 가까운 빈 칸이 집이다 (기획서 5.1)
		u.home = field.free_cell(u.home)
	var here: Vector2i = field.world_to_cell(u.position)
	if u.order.x < 0 and not field.is_passable(here) and u.path.is_empty(): # 서 있는 칸에 건물이 들어서면 빈 칸으로 나온다
		u.order = field.free_cell(here)
	# 이동 명령을 받은 병사는 그곳에 도착할 때까지 가까운 적(AGGRO_RANGE 안)만 상대하고 계속 간다. 도착하면 명령이 끝나고 그 칸이 새 집이 된다 (기획서 6장)
	var ordered: bool = u.order.x >= 0
	var settler: bool = u.kind == Balance.U_SETTLER
	if settler and not ordered: # 개척자는 싸우지 않고, 명령이 없으면 그 자리에 선다 (기획서 4장)
		return
	var t: Unit = null if settler else (_nearest(u.position, pirates, u.island) if ordered else _guard_target(u))
	if t != null and (not ordered or _dist(u.position, t.position) <= Balance.AGGRO_RANGE):
		if _engage(u, t.position, dt):
			_hit(Balance.UNITS[u.kind]["name"], t, u.atk, true)
			u.cooldown = Balance.ATTACK_INTERVAL
			u.lunge(t.position)
			_sfx("hit") # 전투 효과음 (기획서 9.1)
		return
	if not ordered: # 주변에 적이 없으면 멀리 있는 적을 쫓지 않고 집에서 대기한다 (기획서 6장)
		_go_home(u, dt)
		return
	var goal_island: int = islands.get(u.order, -1)
	var goal_pos: Vector3 = field.cell_to_world(u.order)
	if goal_island == u.island:
		_walk(u, u.order, dt)
		if u.path.is_empty() and field.world_to_cell(u.position) == u.order: # 칸 가운데에 닿으면 도착
			u.home = u.order
			u.order = Vector2i(-1, -1)
		return
	# 건너가야 한다: 같은 섬의 항구로 가서 보트를 기다린다
	var port: Vector2i = _port_on_island(u)
	if port.x < 0:
		return
	var stand: Vector2i = field.free_cell(port) # 항구 칸은 막혀 있어 옆 빈 칸에서 기다린다 (기획서 5.1)
	if _dist(u.position, field.cell_to_world(stand)) > 0.6:
		_walk(u, stand, dt)
		return
	u.waiting = true
	u.port = port
	u.goal_island = goal_island
	u.goal_pos = goal_pos


## 유닛끼리 겹치지 않게 밀어낸다. 땅 유닛은 땅 위에서, 배는 바다 위에서만 움직인다 (기획서 6장)
func _push_apart(units: Array[Unit], sea: bool) -> void:
	for i in units.size():
		for j in range(i + 1, units.size()):
			var a: Unit = units[i]
			var b: Unit = units[j]
			var d: Vector3 = Vector3(a.position.x - b.position.x, 0.0, a.position.z - b.position.z)
			var dist: float = d.length()
			if dist >= Balance.UNIT_GAP:
				continue
			var dir: Vector3 = d / dist if dist > 0.001 else Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized()
			var push: Vector3 = dir * (Balance.UNIT_GAP - dist) * 0.5
			_nudge(a, push, sea)
			_nudge(b, -push, sea)


func _nudge(u: Unit, push: Vector3, sea: bool) -> void:
	var np: Vector3 = u.position + push
	var c: Vector2i = field.world_to_cell(np)
	var ok: bool = (field.terrain_at(c) == Field.SEA) if sea else field.is_walkable(c) # 건물·도시 칸으로도 밀린다 (기획서 5.1)
	if u.crossing and field.terrain_at(c) == Field.SEA: # 바다를 건너는 해적은 바다 칸에서도 밀린다 (기획서 6장)
		ok = true
	if ok:
		u.position = np


func _port_on_island(u: Unit) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_d: float = INF
	for c in field.buildings:
		if field.buildings[c] == Balance.PORT and islands.get(c, -1) == u.island:
			var d: float = _dist(u.position, field.cell_to_world(c))
			if d < best_d:
				best_d = d
				best = c
	return best


func _pirate_turn(u: Unit, dt: float) -> void:
	var best_d: float = INF
	var tpos: Vector3 = u.position
	var tunit: Unit = null
	var tcell: Vector2i = Vector2i(-1, -1)
	var tstand: Vector2i = NO_CELL
	if u.crossing: # 섬 제한 없이 걷되, 지금 서 있는 섬을 기록해 같은 섬의 아군이 맞설 수 있게 한다 (기획서 6장)
		u.island = islands.get(field.world_to_cell(u.position), -1)
	for s in soldiers:
		var d: float = _dist(u.position, s.position)
		if (u.crossing or s.island == u.island) and d < best_d:
			best_d = d
			tpos = s.position
			tunit = s
	if u.ranged: # 전함은 사거리 안의 원거리 적만 쏠 수 있다 (기획서 6장)
		for w in warships:
			var d: float = _dist(u.position, w.position)
			if d <= u.reach and d < best_d:
				best_d = d
				tpos = w.position
				tunit = w
	var tower_first: bool = tunit == null # 같은 섬에 아군 병사가 없으면 방어탑부터 공격한다 (기획서 6장)
	if tower_first:
		tower_first = false
		for c in field.targets():
			if Balance.is_tower(field.buildings.get(c, 0)) and (u.crossing or islands.get(c, -1) == u.island):
				tower_first = true
				break
	for c in field.targets():
		if tower_first and not Balance.is_tower(field.buildings.get(c, 0)):
			continue
		var p: Vector3 = field.cell_to_world(c)
		var d: float = _dist(u.position, p)
		if field.cells.get(c, -1) == Piece.MOUNTAIN: # 산 위 방어탑: 걸어서 못 가므로 사거리 안의 원거리 적만 공격한다 (기획서 3장)
			if u.ranged and d - Balance.BUILDING_EDGE <= u.reach and d < best_d:
				best_d = d
				tpos = p
				tunit = null
				tcell = c
			continue
		var stand: Vector2i = NO_CELL
		var reachable: bool = u.crossing or islands.get(c, -1) == u.island
		if not reachable and not field.cells.has(c): # 물 위 낚시터는 육지 쪽에서 공격한다 (기획서 6장)
			stand = _stand_cell(c, u)
			reachable = stand != NO_CELL
		if reachable and d < best_d:
			best_d = d
			tpos = p
			tunit = null
			tcell = c
			tstand = stand
	if best_d == INF:
		if not u.crossing and not field.targets().is_empty(): # 이 섬이 비었어도 다른 섬에 대상이 남아 있으면 바다를 건너 간다 (기획서 6장)
			u.crossing = true
			return
		u.hp = 0.0 # 노릴 대상이 어디에도 없으면 물러간다
		return
	if not _engage(u, tpos, dt, tstand, Balance.BUILDING_EDGE if tunit == null else 0.0):
		return
	u.cooldown = Balance.ATTACK_INTERVAL
	u.lunge(tpos)
	_sfx("hit")
	if tunit != null:
		_hit(Balance.UNITS[u.kind]["name"], tunit, u.atk, false)
		return
	var bname: String = "도시" if field.hqs.has(tcell) else str(Balance.BUILDINGS[field.buildings[tcell]]["name"]) if field.buildings.has(tcell) else ""
	var before: float = field.hqs[tcell] if field.hqs.has(tcell) else float(field.hp.get(tcell, 0.0))
	var hq_down: bool = field.damage(tcell, u.atk)
	var gone: bool = bname != "" and not field.hqs.has(tcell) and not field.buildings.has(tcell)
	RunStats.hit(gs.stats, Balance.UNITS[u.kind]["name"], "건물", minf(u.atk, maxf(before, 0.0)), gone, false)
	if gone:
		RunStats.building_lost(gs.stats, bname)
	if hq_down: # 본부가 파괴되면 보유 골드·식량이 줄어든다 (기획서 5.5)
		gs.lose_share(Balance.HQ_LOSS_RATE)


## 방어탑: 사거리 안에서 가장 가까운 적 유닛을 1초마다 하나씩 공격한다 (해적선 제외) (기획서 6장)
func _towers_turn(dt: float) -> void:
	_fx_tick(dt)
	for c in field.buildings:
		if Balance.is_tower(field.buildings[c]) and not field.is_building(c): # 새로 짓는 방어탑은 공격하지 않는다 (기획서 5.1.1)
			var lv: int = field.levels[c]
			_shoot(c, Balance.tower_atk(field.buildings[c], lv) * field.performance(c) * ((Balance.SIEGE_TOWER_ATK_MULT if gs.has_tech("siege") else 1.0) + Balance.tech_bonus(gs.researched, "tower_atk")), Balance.tower_range(field.buildings[c], lv) + (Balance.RELIC_TOWER_RANGE if gs.has_relic("hawk_eye") else 0.0), dt)


## c 칸의 방어탑이 사거리 안 가장 가까운 해적을 쏜다
func _shoot(c: Vector2i, atk: float, rng_: float, dt: float) -> void:
	_tower_cd[c] = maxf(0.0, float(_tower_cd.get(c, 0.0)) - dt)
	if _tower_cd[c] > 0.0:
		return
	var from: Vector3 = field.cell_to_world(c)
	var t: Unit = null
	var best: float = rng_
	for e in pirates:
		var d: float = _dist(from, e.position)
		if d <= best:
			best = d
			t = e
	if t != null:
		_hit("방어탑", t, atk, true)
		_tower_cd[c] = Balance.TOWER_INTERVAL
		_shot_fx(from, t.position)
		_sfx("tower")


## 방어탑 공격 선 표시를 정리한다
func _fx_tick(dt: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		_fx[i]["t"] -= dt
		if _fx[i]["t"] <= 0.0:
			_fx[i]["node"].queue_free()
			_fx.remove_at(i)


## 방어탑에서 적에게 가는 짧은 선
func _shot_fx(from: Vector3, to: Vector3) -> void:
	var d: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	var m: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, maxf(d.length(), 0.1))
	m.mesh = bm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.2)
	m.material_override = mat
	m.position = Vector3(from.x + d.x / 2.0, Field.BLOCK_H + 0.6, from.z + d.z / 2.0)
	m.rotation.y = atan2(d.x, d.z)
	add_child(m)
	_fx.append({"node": m, "t": 0.12})


func _boat_turn(b: Unit, dt: float) -> void:
	if not field.buildings.has(b.home_port): # 항구가 부서지면 보트도 잃는다
		for r in b.cargo:
			r.queue_free()
		b.cargo.clear()
		b.hp = 0.0
		return
	match b.state:
		BOAT_IDLE:
			_boat_load(b)
		BOAT_OUT:
			if _follow(b, dt):
				for r in b.cargo:
					r.position = Vector3(b.dest_land.x + rng.randf_range(-0.2, 0.2), r.base_y, b.dest_land.z + rng.randf_range(-0.2, 0.2))
					r.visible = true
					r.island = b.dest_island
					r.path.clear()
					soldiers.append(r)
				b.cargo.clear()
				b.path = field.path(sea_nav, field.world_to_cell(b.position), b.home_sea)
				b.state = BOAT_BACK
		_:
			if _follow(b, dt):
				var home: Vector3 = field.cell_to_world(b.home_sea)
				b.position = Vector3(home.x, b.base_y, home.z)
				b.state = BOAT_IDLE


## 항구에서 기다리는 병사를 태워 목표 섬 해안으로 출발한다
func _boat_load(b: Unit) -> void:
	var riders: Array[Unit] = []
	for s in soldiers:
		if s.waiting and s.port == b.home_port and riders.size() < boat_capacity(b):
			riders.append(s)
	if riders.is_empty():
		return
	var dest: Dictionary = field.coast_for(riders[0].goal_island, riders[0].goal_pos, islands)
	if dest.is_empty():
		return
	var route: Array[Vector2i] = field.path(sea_nav, field.world_to_cell(b.position), dest["stop"])
	if route.is_empty():
		return
	for r in riders:
		soldiers.erase(r)
		r.visible = false
		b.cargo.append(r)
	b.path = route
	b.dest_land = field.cell_to_world(dest["land"])
	b.dest_island = islands.get(dest["land"], -1)
	b.state = BOAT_OUT


## 간격이 한 번의 계산(dt)보다 짧으면 한 번에 여러 척이 나온다 (기획서 6장)
func _spawn_ships(dt: float) -> void:
	_ship_timer -= dt
	while _ships_left > 0 and _ship_timer <= 0.0:
		_ship_timer += _ship_gap
		_spawn_ship()


func _spawn_ship() -> void:
	_ships_left -= 1
	var load: Array[int] = [] # 강한 적이 먼저 탄다
	var n_load: int = ceili(_queue.size() / float(_ships_left + 1)) # 남은 인원을 남은 배에 고르게 나눠 한 명짜리 배가 없게 한다 (기획서 6장)
	for i in n_load:
		if _queue.is_empty():
			break
		load.append(_queue.pop_front())
	var from: Vector2i = _edge_on(target_city, side) if target_city != NO_CELL else _edge_cell()
	var tgt: Dictionary = _pick_landing(field.cell_to_world(from))
	if tgt.is_empty():
		return
	var route: Array[Vector2i] = field.path(sea_nav, from, tgt["stop"])
	# 섬에 막혀 길이 없으면 다른 가장자리를 시도하고, 끝내 없으면 상륙 지점 바로 앞 바다에서 출발한다 (전투 없이 끝나는 것을 막는다)
	for _try in 40:
		if not route.is_empty():
			break
		from = _edge_cell()
		route = field.path(sea_nav, from, tgt["stop"])
	var crossing: bool = false
	if route.is_empty(): # 바닷길이 막혔다: 가장 가까운 땅에 내려 걸어서 바다를 건넌다 (기획서 6장)
		var alt: Dictionary = _blocked_landing(from)
		if alt.is_empty():
			from = tgt["stop"]
		else:
			tgt = alt
			route = alt["route"]
			crossing = true
	var s: Unit = _add_unit(Balance.U_SHIP, field.cell_to_world(from), _mult) # 체력 60 × 도시 배율, 전함에 가라앉으면 탄 적도 죽는다 (기획서 6장)
	s.path = route
	s.crossing = crossing
	s.landing = field.cell_to_world(tgt["land"])
	s.island = tgt["island"]
	s.crew = load.size()
	s.crew_kinds = load
	s.crew_mult = _mult


## side 쪽 맵 가장자리에서 c와 마주 보는 칸 둘레 ±SHIP_EDGE_SPREAD칸 중 하나 (가장자리 MAP_EDGE_SEA칸은 항상 바다다) (기획서 6장)
func _edge_on(c: Vector2i, s: int) -> Vector2i:
	var ext: Rect2i = field.bounds
	var k: int = rng.randi_range(-Balance.SHIP_EDGE_SPREAD, Balance.SHIP_EDGE_SPREAD)
	var x: int = clampi(c.x + k, ext.position.x, ext.end.x - 1)
	var y: int = clampi(c.y + k, ext.position.y, ext.end.y - 1)
	match s:
		0: return Vector2i(x, ext.position.y)
		1: return Vector2i(ext.end.x - 1, y)
		2: return Vector2i(x, ext.end.y - 1)
	return Vector2i(ext.position.x, y)


## 맵 가장자리의 무작위 바다 칸: 목표 쪽 가장자리에서 길이 막혔을 때 쓴다 (기획서 6장)
func _edge_cell() -> Vector2i:
	var ext: Rect2i = field.bounds
	for _i in 100:
		var x: int = rng.randi_range(ext.position.x, ext.end.x - 1)
		var y: int = rng.randi_range(ext.position.y, ext.end.y - 1)
		var c: Vector2i
		match rng.randi() % 4:
			0: c = Vector2i(x, ext.position.y)
			1: c = Vector2i(x, ext.end.y - 1)
			2: c = Vector2i(ext.position.x, y)
			_: c = Vector2i(ext.end.x - 1, y)
		if field.terrain_at(c) == Field.SEA:
			return c
	return ext.position


## 바닷길이 막혔을 때: from에서 바다로 갈 수 있는 가장 가까운 땅(산 제외)의 해안. 없으면 빈 Dictionary (기획서 6장)
func _blocked_landing(from: Vector2i) -> Dictionary:
	var ext: Rect2i = field.bounds
	var cands: Array[Vector2i] = []
	for y in range(ext.position.y, ext.end.y):
		for x in range(ext.position.x, ext.end.x):
			var c: Vector2i = Vector2i(x, y)
			var t: int = field.terrain_at(c)
			if t != Field.SEA and t != Piece.MOUNTAIN and field.sea_neighbor(c).x != -999:
				cands.append(c)
	var origin: Vector3 = field.cell_to_world(from)
	cands.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _dist(origin, field.cell_to_world(a)) < _dist(origin, field.cell_to_world(b)))
	for c in cands.slice(0, 60):
		var stop: Vector2i = field.sea_neighbor(c)
		var route: Array[Vector2i] = field.path(sea_nav, from, stop)
		if not route.is_empty() or stop == from:
			return {"stop": stop, "land": c, "island": islands.get(c, -1), "route": route}
	return {}


## 노릴 대상이 있는 섬의 해안(모래·평원 모두) 중 가장 가까운 곳을 기준으로, 반경 LANDING_SPREAD칸 안의 같은 섬 해안 하나를 무작위로 (기획서 6장)
## skip: 상륙하지 못해 포기한 해안 칸
func _pick_landing(from: Vector3, skip: Dictionary = {}) -> Dictionary:
	var has_target: Dictionary = {}
	for c in field.targets():
		has_target[islands.get(c, -1)] = true
	if has_target.is_empty(): # 건물이 하나도 없으면(첫 도시 전) 아군 유닛이 있는 섬 (기획서 6장)
		for u in soldiers:
			has_target[u.island] = true
	var best: Vector2i = NO_CELL
	var best_d: float = INF
	for c in islands:
		if not has_target.has(islands[c]) or skip.has(c) or field.sea_neighbor(c).x == -999:
			continue
		var d: float = _dist(from, field.cell_to_world(field.sea_neighbor(c)))
		if d < best_d:
			best_d = d
			best = c
	if best == NO_CELL:
		return {}
	var near: Array[Vector2i] = []
	for c in islands:
		if islands[c] == islands[best] and not skip.has(c) and (c - best).length() <= Balance.LANDING_SPREAD and field.sea_neighbor(c).x != -999:
			near.append(c)
	var land: Vector2i = near[rng.randi() % near.size()]
	return {"stop": field.sea_neighbor(land), "land": land, "island": islands[land]}


func _ship_turn(s: Unit, dt: float) -> void:
	if not s.path.is_empty():
		var stop: Vector2i = s.path.back()
		var d: float = _dist(s.position, field.cell_to_world(stop))
		if d <= 0.5: # 목표 칸 0.5칸 안이면 그 자리에서 상륙한다 (기획서 6장)
			s.path.clear()
		else:
			var left: float = s.path.size() + _dist(s.position, field.cell_to_world(s.path[0])) # 남은 뱃길: 섬을 돌아가도 줄어든다
			if left < s.best_d - 0.05:
				s.best_d = left
				s.stuck_t = 0.0
			else:
				s.stuck_t += dt
			if s.stuck_t >= Balance.SHIP_STUCK_TIME or field.buildings.has(stop): # 막혔다: 다른 해안으로 (기획서 6장)
				_reland(s)
	if not _follow(s, dt):
		return
	for kind in s.crew_kinds: # 모래·평원 어느 해안이든 상륙한다 (기획서 6장)
		var p: Unit = _add_unit(kind, s.landing + Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2)), s.crew_mult)
		p.island = s.island
		p.crossing = s.crossing
	_sfx("landing")
	if s.crew_kinds.has(Balance.U_CAPTAIN):
		_sfx("boss") # 선장 등장 (기획서 9.1)
	s.hp = 0.0


## 상륙하지 못한 해적선: 지금 해안을 빼고 다시 고른다. 갈 곳이 없으면 가장 가까운 해안에 바로 내린다 (기획서 6장)
func _reland(s: Unit) -> void:
	s.tried[field.world_to_cell(s.landing)] = true
	s.best_d = INF
	s.stuck_t = 0.0
	var here: Vector2i = field.world_to_cell(s.position)
	for _try in 5:
		var tgt: Dictionary = _pick_landing(s.position, s.tried)
		if tgt.is_empty():
			break
		var route: Array[Vector2i] = field.path(sea_nav, here, tgt["stop"])
		if not route.is_empty():
			s.path = route
			s.landing = field.cell_to_world(tgt["land"])
			s.island = tgt["island"]
			return
		s.tried[tgt["land"]] = true
	var best: Vector2i = NO_CELL
	for c in islands:
		if field.sea_neighbor(c).x != -999 and (best == NO_CELL or _dist(s.position, field.cell_to_world(c)) < _dist(s.position, field.cell_to_world(best))):
			best = c
	s.path.clear()
	if best != NO_CELL:
		s.landing = field.cell_to_world(best)
		s.island = islands[best]
