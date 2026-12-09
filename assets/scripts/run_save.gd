class_name RunSave
extends RefCounted
## 판 1칸 저장: 게임 화면(main) 전체를 JSON에 쓸 수 있는 사전으로 바꾸고 되돌린다 (기획서 7.4)
## 맵은 시드로 다시 만들고, 건물 → 전투 → 도시 → 공사 → 유닛 → 안개·유적지 → 시간 순서로 복원한다


## ---- 저장 ----
static func capture(main: Node) -> Dictionary:
	var f: Field = main.field
	var b: Battle = main.battle
	var blds: Array = []
	for c: Vector2i in f.buildings:
		blds.append({"c": _v2(c), "id": f.buildings[c], "lv": f.levels[c], "hp": f.hp[c]})
	var jobs: Array = []
	for c: Vector2i in f.jobs:
		var j: Dictionary = f.jobs[c]
		jobs.append({"c": _v2(c), "kind": j["kind"], "left": j["left"], "total": j["total"], "cost": j["cost"], "to": j["to"]})
	var cities: Array = []
	for c: Vector2i in f.hqs: # 세운 순서 = 도시 번호 (기획서 5.3)
		cities.append({"c": _v2(c), "hp": f.hqs[c], "lv": f.hq_level.get(c, 1), "food": f.hq_food.get(c, 0), "terr": _cells(f.territory_of.get(c, {}).keys())})
	var units: Array = []
	for arr: Array[Unit] in [b.soldiers, b.pirates, b.ships, b.boats, b.warships]:
		for u in arr:
			if u.hp > 0.0:
				units.append(_unit(u))
	var queues: Array = []
	for c: Vector2i in b.queues:
		queues.append({"c": _v2(c), "items": b.queues[c]})
	var settler_jobs: Array = []
	for c: Vector2i in b.settler_jobs:
		var sj: Dictionary = b.settler_jobs[c]
		settler_jobs.append({"c": _v2(c), "left": sj["left"], "cost": _v2(sj["cost"])})
	var forge_jobs: Array = [] # 대장간 강화 연구 (기획서 5.1.2)
	for c: Vector2i in b.forge_jobs:
		var fj: Dictionary = b.forge_jobs[c]
		forge_jobs.append({"c": _v2(c), "line": fj["line"], "left": fj["left"], "cost": fj["cost"]})
	var rallies: Array = []
	for c: Vector2i in b.rallies:
		rallies.append({"c": _v2(c), "to": _v2(b.rallies[c])})
	return {
		"game": _gs().to_dict(),
		"map_seed": main.map_seed,
		"buildings": blds,
		"groups": _groups(f),
		"jobs": jobs,
		"cities": cities,
		"hq_lost": f.hq_lost,
		"explored": _cells(f.explored.keys()),
		"ruins": _cells(f.ruins.keys()),
		"units": units,
		"rallies": rallies,
		"queues": queues,
		"settler_jobs": settler_jobs,
		"forge_jobs": forge_jobs,
		"battle": {"time": b.time, "queue": b._queue, "ships_left": b._ships_left, "ship_timer": b._ship_timer,
			"ship_gap": b._ship_gap, "mult": b._mult, "target_city": _v2(b.target_city)},
		"main": {"game_time": main.game_time, "wave_timer": main.wave_timer, "prod_timer": main.prod_timer,
			"last_wave_time": main.last_wave_time, "victory_shown": main.victory_shown, "speed": main.battle_speed_index,
			"npc_next": main.npc_next_time, "npc_present": main.npc_present, "npc_leave": main.npc_leave_time,
			"trade_sold": main.trade_sold.keys(), "repairing": _cells(main.repairing.keys()),
			"zoom": main._zoom, "pitch": main._pitch, "yaw": main._yaw, "pan": _v3(main._pan)},
	}


## 확장한 건물마다 칸 목록(처음 칸부터)
static func _groups(f: Field) -> Array:
	var out: Array = []
	for c: Vector2i in f.groups:
		if f.anchor(c) == c:
			out.append(_cells(f.members(c)))
	return out


static func _unit(u: Unit) -> Dictionary:
	var cargo: Array = []
	for r in u.cargo:
		cargo.append(_unit(r))
	return {"kind": u.kind, "pos": _v3(u.position), "rot": u.rotation.y, "hp": u.hp, "atk": u.atk, "speed": u.speed,
		"cd": u.cooldown, "squad": u.squad, "path": _cells(u.path), "island": u.island, "crossing": u.crossing,
		"home": _v2(u.home), "order": _v2(u.order), "waiting": u.waiting, "port": _v2(u.port), "goal_island": u.goal_island,
		"goal_pos": _v3(u.goal_pos), "stop": _v3(u.stop), "landing": _v3(u.landing), "crew": u.crew, "crew_kinds": u.crew_kinds,
		"crew_mult": u.crew_mult, "home_port": _v2(u.home_port), "home_sea": _v2(u.home_sea), "state": u.state,
		"dest_land": _v3(u.dest_land), "dest_island": u.dest_island, "cargo": cargo}


## ---- 불러오기 ----
## main의 _ready에서 맵·UI를 만들기 전에 부른다: 맵을 시드로 다시 만든다
static func restore_map(main: Node, d: Dictionary) -> void:
	_gs().from_dict(d["game"])
	main.map_seed = int(d["map_seed"])
	(main.field as Field).generate_map(main.map_seed)


## 맵과 UI를 만든 뒤 부른다: 나머지 판 상태를 되돌린다
static func restore_state(main: Node, d: Dictionary) -> void:
	var f: Field = main.field
	for e: Dictionary in d["buildings"]:
		var c: Vector2i = _to_v2(e["c"])
		f.build(int(e["id"]), c, int(e["lv"]))
		f.hp[c] = float(e["hp"])
	for g: Array in d.get("groups", []): # 확장한 건물 (기획서 5.2.3). 옛 저장은 모두 1칸
		f.set_group(_to_cells(g))
	var b: Battle = main.start_battle()
	for u in b.boats: # 항구 보트는 저장한 보트로 다시 놓는다
		u.queue_free()
	b.boats.clear()
	var cities: Array = d["cities"]
	for e: Dictionary in cities:
		f.found_city(_to_v2(e["c"]))
	for e: Dictionary in cities:
		var c: Vector2i = _to_v2(e["c"])
		var terr: Dictionary = {}
		for q in _to_cells(e["terr"]):
			terr[q] = true
		f.territory_of[c] = terr
		f.hq_level[c] = int(e["lv"])
		f.hq_food[c] = int(e["food"])
		f.hqs[c] = float(e["hp"])
	f._rebuild_territory()
	f.hq_lost = int(d["hq_lost"])
	for e: Dictionary in d["jobs"]:
		var c: Vector2i = _to_v2(e["c"])
		f.start_job(c, e["kind"], int(e["cost"]), int(e["to"]))
		f.jobs[c]["left"] = float(e["left"])
		f.jobs[c]["total"] = float(e["total"])
		f._job_label(c)
	for c: Vector2i in f.buildings.keys() + f.hqs.keys():
		f._tint(c)
	for e: Dictionary in d["units"]:
		_make_unit(b, e)
	for e: Dictionary in d["rallies"]:
		b.rallies[_to_v2(e["c"])] = _to_v2(e["to"])
	for e: Dictionary in d["queues"]:
		var items: Array = []
		for it: Dictionary in e["items"]:
			items.append({"type": it["type"], "kind": int(it["kind"]), "left": float(it["left"]), "gold": int(it["gold"])})
		b.queues[_to_v2(e["c"])] = items
	for e: Dictionary in d.get("forge_jobs", []):
		b.forge_jobs[_to_v2(e["c"])] = {"line": String(e["line"]), "left": float(e["left"]), "cost": int(e["cost"])}
	b.settler_jobs.clear() # field.halted가 같은 사전을 본다
	for e: Dictionary in d["settler_jobs"]:
		b.settler_jobs[_to_v2(e["c"])] = {"left": float(e["left"]), "cost": _to_v2(e["cost"])}
	var bt: Dictionary = d["battle"]
	b.time = float(bt["time"])
	b._queue.clear()
	for k in bt["queue"]:
		b._queue.append(int(k))
	b._ships_left = int(bt["ships_left"])
	b._ship_timer = float(bt["ship_timer"])
	b._ship_gap = float(bt["ship_gap"])
	b._mult = float(bt["mult"])
	b.target_city = _to_v2(bt["target_city"])
	for c in _to_cells(d["explored"]):
		f.explored[c] = true
	f.enable_fog()
	for c in _to_cells(d["ruins"]):
		f.add_ruin(c)
	var m: Dictionary = d["main"]
	main.game_time = float(m["game_time"])
	main.wave_timer = float(m["wave_timer"])
	main.prod_timer = float(m["prod_timer"])
	main.last_wave_time = float(m["last_wave_time"])
	main.victory_shown = bool(m["victory_shown"])
	main.battle_speed_index = int(m["speed"])
	main.npc_next_time = float(m["npc_next"])
	if bool(m["npc_present"]) and f.trading_post().x >= 0:
		main.spawn_npc(f.trading_post())
		main.npc_leave_time = float(m["npc_leave"])
		for id: String in m["trade_sold"]:
			main.trade_sold[id] = true
		main._note = ""
	for c in _to_cells(m["repairing"]):
		main.repairing[c] = true
	main._zoom = float(m["zoom"])
	main._pitch = float(m["pitch"])
	main._yaw = float(m["yaw"])
	main._pan = _to_v3(m["pan"])


static func _make_unit(b: Battle, e: Dictionary) -> Unit:
	var u: Unit = b._add_unit(int(e["kind"]), _to_v3(e["pos"]), 1.0)
	u.position = _to_v3(e["pos"])
	u.rotation.y = float(e["rot"])
	u.hp = float(e["hp"])
	u.atk = float(e["atk"])
	u.speed = float(e["speed"])
	u.cooldown = float(e["cd"])
	u.squad = int(e["squad"])
	u.path.assign(_to_cells(e["path"]))
	u.island = int(e["island"])
	u.crossing = bool(e["crossing"])
	u.home = _to_v2(e["home"])
	u.order = _to_v2(e["order"])
	u.waiting = bool(e["waiting"])
	u.port = _to_v2(e["port"])
	u.goal_island = int(e["goal_island"])
	u.goal_pos = _to_v3(e["goal_pos"])
	u.stop = _to_v3(e["stop"])
	u.landing = _to_v3(e["landing"])
	u.crew = int(e["crew"])
	u.crew_kinds.clear()
	for k in e["crew_kinds"]:
		u.crew_kinds.append(int(k))
	u.crew_mult = float(e["crew_mult"])
	u.home_port = _to_v2(e["home_port"])
	u.home_sea = _to_v2(e["home_sea"])
	u.state = int(e["state"])
	u.dest_land = _to_v3(e["dest_land"])
	u.dest_island = int(e["dest_island"])
	for ce: Dictionary in e["cargo"]: # 보트에 탄 병사는 병사 목록에서 빼고 숨긴다
		var r: Unit = _make_unit(b, ce)
		b.soldiers.erase(r)
		r.visible = false
		u.cargo.append(r)
	return u


## 오토로드 GameState. 점검 스크립트에서도 컴파일되게 이름으로 찾는다
static func _gs() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("GameState")


## ---- 좌표 변환 (JSON에는 배열로 쓴다) ----
static func _v2(v: Vector2i) -> Array:
	return [v.x, v.y]


static func _v3(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _to_v2(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


static func _to_v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _cells(arr: Array) -> Array:
	var out: Array = []
	for c: Vector2i in arr:
		out.append(_v2(c))
	return out


static func _to_cells(arr: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for a: Array in arr:
		out.append(_to_v2(a))
	return out
