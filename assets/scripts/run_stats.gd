class_name RunStats
## 한 판의 플레이 통계: GameState.stats에 쌓고 판이 끝날 때 JSON으로 남긴다. 화면에는 보여 주지 않는다 (기획서 7.6)

const DIR: String = "user://stats"
static var dir: String = DIR ## 점검 스크립트는 다른 폴더를 쓴다
const FLOAT_KEYS: Array[String] = ["dealt", "taken", "ally_dealt", "ally_taken", "time", "land_use"] ## 소수로 두는 값. 나머지 숫자는 정수다


static func empty() -> Dictionary:
	return {"gold_in": {}, "gold_out": {}, "units": {}, "built": {}, "cities": [], "lost_buildings": {}, "waves": [],
		"ally_dealt": 0.0, "ally_taken": 0.0, "last": {"time": 0.0, "in": 0, "out": 0, "dealt": 0.0, "taken": 0.0}}


## 판 저장에서 읽은 통계: JSON은 숫자를 모두 소수로 읽으므로 정수 값을 되돌린다 (기획서 7.4)
static func restore(v: Variant, key: String = "") -> Variant:
	if v is Dictionary:
		var out: Dictionary = {}
		for k: String in v:
			out[k] = restore(v[k], k)
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return restore(x, key))
	if v is float and not FLOAT_KEYS.has(key):
		return int(v)
	return v


## 골드 수입(income) 또는 지출. 환불은 지출에 음수로 넣는다
static func gold(s: Dictionary, income: bool, why: String, n: int) -> void:
	var d: Dictionary = s["gold_in" if income else "gold_out"]
	d[why] = int(d.get(why, 0)) + n


## by가 to에게 amount만큼 피해를 줬다. ally: 공격한 쪽이 아군인지 (기획서 7.6)
static func hit(s: Dictionary, by: String, to: String, amount: float, killed: bool, ally: bool) -> void:
	var a: Dictionary = _unit(s, by)
	var t: Dictionary = _unit(s, to)
	a["dealt"] = float(a["dealt"]) + amount
	t["taken"] = float(t["taken"]) + amount
	if killed:
		a["kills"] = int(a["kills"]) + 1
		t["lost"] = int(t["lost"]) + 1
	var k: String = "ally_dealt" if ally else "ally_taken"
	s[k] = float(s[k]) + amount


static func _unit(s: Dictionary, name: String) -> Dictionary:
	var u: Dictionary = s["units"]
	if not u.has(name):
		u[name] = {"dealt": 0.0, "taken": 0.0, "kills": 0, "lost": 0}
	return u[name]


## 도시 번호(세운 순서, 1부터). 처음 보는 도시면 새 번호를 준다
static func city_no(s: Dictionary, hq: Vector2i) -> int:
	var key: String = "%d,%d" % [hq.x, hq.y]
	var i: int = (s["cities"] as Array).find(key)
	if i < 0:
		(s["cities"] as Array).append(key)
		i = (s["cities"] as Array).size() - 1
	return i + 1


## hq 도시 영역에서 건물 하나가 완공됐다
static func built(s: Dictionary, hq: Vector2i, name: String) -> void:
	var key: String = "도시 %d" % city_no(s, hq)
	var b: Dictionary = s["built"]
	if not b.has(key):
		b[key] = {}
	b[key][name] = int(b[key].get(name, 0)) + 1


static func building_lost(s: Dictionary, name: String) -> void:
	s["lost_buildings"][name] = int(s["lost_buildings"].get(name, 0)) + 1


## [건물·도시가 있는 땅 칸, 땅 칸] (영역 안). hq가 (-999, -999)면 모든 영역 (기획서 7.6)
static func land(f: Field, hq: Vector2i = Vector2i(-999, -999)) -> Vector2i:
	var cells: Dictionary = f.territory if hq.x == -999 else f.territory_of.get(hq, {})
	var used: int = 0
	var total: int = 0
	for c: Vector2i in cells:
		if f.terrain_at(c) == Field.SEA:
			continue
		total += 1
		if f.buildings.has(c) or f.hqs.has(c):
			used += 1
	return Vector2i(used, total)


static func _rate(v: Vector2i) -> float:
	return snappedf(v.x / float(v.y), 0.001) if v.y > 0 else 0.0


static func _sum(d: Dictionary) -> int:
	var n: int = 0
	for k: String in d:
		n += int(d[k])
	return n


## 웨이브 한 구간을 기록한다: 지금 상태와 지난 기록 뒤 수입·지출·피해 (기획서 7.6)
static func wave_row(s: Dictionary, f: Field, wave: int, time: float, gold_now: int, pop: int) -> void:
	var last: Dictionary = s["last"]
	var tin: int = _sum(s["gold_in"])
	var tout: int = _sum(s["gold_out"])
	(s["waves"] as Array).append({"wave": wave, "time": snappedf(time, 0.1), "gold": gold_now, "pop": pop, "cities": f.hqs.size(),
		"buildings": f.buildings.size(), "land_use": _rate(land(f)), "gold_in": tin - int(last["in"]), "gold_out": tout - int(last["out"]),
		"ally_dealt": snappedf(float(s["ally_dealt"]) - float(last["dealt"]), 0.1), "ally_taken": snappedf(float(s["ally_taken"]) - float(last["taken"]), 0.1)})
	s["last"] = {"time": time, "in": tin, "out": tout, "dealt": s["ally_dealt"], "taken": s["ally_taken"]}


## 판 전체 보고서 (기획서 7.6)
static func report(s: Dictionary, f: Field, result: String, wave: int, time: float, run_seed: int) -> Dictionary:
	var cities: Dictionary = {}
	for key: String in s["built"]:
		cities[key] = {"built": s["built"][key], "alive": {}, "land_use": 0.0, "alive_city": false}
	for hq: Vector2i in f.hqs:
		var key: String = "도시 %d" % city_no(s, hq)
		if not cities.has(key):
			cities[key] = {"built": {}, "alive": {}}
		cities[key]["alive_city"] = true
		cities[key]["land_use"] = _rate(land(f, hq))
	for c: Vector2i in f.buildings:
		var hq: Vector2i = f.owner_of(c)
		if hq.x == -999 or not f.hqs.has(hq):
			continue
		var alive: Dictionary = cities["도시 %d" % city_no(s, hq)]["alive"]
		var name: String = Balance.BUILDINGS[f.buildings[c]]["name"]
		alive[name] = int(alive.get(name, 0)) + 1
	var tin: int = _sum(s["gold_in"])
	return {"result": result, "version": str(ProjectSettings.get_setting("application/config/version", "")),
		"date": Time.get_datetime_string_from_system(), "run_seed": run_seed, "play_time": snappedf(time, 0.1), "wave": wave,
		"cities_lost": f.hq_lost, "gold_in": s["gold_in"], "gold_out": s["gold_out"], "gold_in_total": tin, "gold_out_total": _sum(s["gold_out"]),
		"gold_per_min": snappedf(tin / (time / 60.0), 0.1) if time > 0.0 else 0.0, "cities": cities, "units": s["units"],
		"lost_buildings": s["lost_buildings"], "waves": s["waves"]}


## 보고서를 user://stats/run_<날짜시각>.json으로 쓴다. 쓴 경로, 못 쓰면 ""
## 화면 없이 도는 점검(headless)은 dir을 바꾸지 않으면 쓰지 않는다: 실제 플레이 기록이 섞이지 않게
static func write(rep: Dictionary) -> String:
	if dir == DIR and DisplayServer.get_name() == "headless":
		return ""
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = "%s/run_%s.json" % [dir, Time.get_datetime_string_from_system().replace(":", "-")]
	var fa: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if fa == null:
		return ""
	fa.store_string(JSON.stringify(rep, "\t"))
	fa.close()
	return path
