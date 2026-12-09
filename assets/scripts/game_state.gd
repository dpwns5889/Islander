extends Node
## 오토로드: 판 상태 — 자원과 웨이브 (기획서 5장, 7.5)

signal changed

var gold: int = Balance.START_GOLD
var food: int = Balance.START_FOOD
var wave: int = 1
var research_points: int = 0 ## 연구수치가 기준을 넘을 때마다 +1 (기획서 5.4)
var research_progress: int = 0 ## 아직 연구포인트가 못 된 연구수치
var research_gained: int = 0 ## 연구수치로 얻은 연구포인트 수 (다음 기준을 정한다) (기획서 5.4)
var researched: Dictionary = {} ## 연구를 마친 항목 id → true (기획서 5.4)
var run_seed: int = randi() ## 이 판의 적 구성을 정하는 값. 같은 웨이브는 예고와 전투에서 같은 구성이 나온다 (기획서 6장)
var forge: Dictionary = {"atk": 0, "hp": 0} ## 대장간 강화 연구를 마친 단계 (기획서 5.1.2)
var relics: Array[String] = [] ## 얻은 유물 id, 얻은 순서 (기획서 5.7)
var stats: Dictionary = RunStats.empty() ## 이 판의 플레이 통계 (기획서 7.6)
var load_on_start: bool = false ## 메인 메뉴의 이어하기: 다음 게임 화면이 저장한 판을 불러온다 (기획서 7.4)


func reset() -> void:
	gold = Balance.START_GOLD
	food = Balance.START_FOOD
	wave = 1
	research_points = 0
	research_progress = 0
	research_gained = 0
	researched.clear()
	forge = {"atk": 0, "hp": 0}
	relics.clear()
	run_seed = randi()
	stats = RunStats.empty()
	changed.emit()


## 판 저장용 (기획서 7.4)
func to_dict() -> Dictionary:
	return {"gold": gold, "food": food, "wave": wave, "rp": research_points, "rp_progress": research_progress,
		"rp_gained": research_gained, "researched": researched.keys(), "run_seed": run_seed, "relics": relics, "forge": forge, "stats": stats}


func from_dict(d: Dictionary) -> void:
	gold = int(d["gold"])
	food = int(d["food"])
	wave = int(d["wave"])
	research_points = int(d["rp"])
	research_progress = int(d["rp_progress"])
	research_gained = int(d["rp_gained"])
	researched.clear()
	for id: String in d["researched"]:
		researched[id] = true
	run_seed = int(d["run_seed"])
	relics.assign(d.get("relics", [])) # 유물이 없는 옛 저장은 유물 없음
	var fg: Dictionary = d.get("forge", {})
	forge = {"atk": int(fg.get("atk", 0)), "hp": int(fg.get("hp", 0))}
	stats = RunStats.restore(d["stats"]) if d.has("stats") else RunStats.empty() # 통계가 없는 옛 저장은 빈 통계
	changed.emit()


## why: 통계에 남길 수입 항목 (기획서 7.6)
func add(g: int, f: int, why: String = "기타") -> void:
	if g > 0:
		RunStats.gold(stats, true, why, g)
	gold += g
	food += f
	changed.emit()


## 연구수치를 쌓고 기준을 넘은 만큼 연구포인트로 바꾼다. 얻은 연구포인트를 돌려 준다 (기획서 5.4)
func add_research_progress(n: int) -> int:
	research_progress += n
	var gained: int = 0
	while research_progress >= Balance.research_threshold(research_gained):
		research_progress -= Balance.research_threshold(research_gained)
		research_gained += 1
		gained += 1
	research_points += gained
	changed.emit()
	return gained


## 본부가 파괴되면 보유 골드·식량이 rate만큼 줄어든다(내림) (기획서 5.5)
func lose_share(rate: float) -> void:
	RunStats.gold(stats, false, "도시 함락", gold - floori(gold * (1.0 - rate)))
	gold = floori(gold * (1.0 - rate))
	food = floori(food * (1.0 - rate))
	changed.emit()


func add_research(n: int) -> void:
	research_points += n
	changed.emit()


func has_relic(id: String) -> bool:
	return relics.has(id)


## 아직 없는 유물 중 하나를 고른다: 남은 유물이 있는 등급(max_grade 이하)을 비율대로 뽑고 그 안에서 무작위. 없으면 "" (기획서 5.7)
func random_new_relic(rng: RandomNumberGenerator, max_grade: int = 2) -> String:
	var left: Array = [[], [], []]
	for id: String in Balance.RELICS:
		var g: int = Balance.RELICS[id]["grade"]
		if not relics.has(id) and g <= max_grade:
			left[g].append(id)
	var w: PackedFloat32Array = PackedFloat32Array()
	for g in left.size():
		w.append(Balance.RELIC_GRADE_WEIGHTS[g] if not (left[g] as Array).is_empty() else 0.0)
	var pick: int = rng.rand_weighted(w)
	return "" if pick < 0 else left[pick][rng.randi() % (left[pick] as Array).size()]


func has_tech(id: String) -> bool:
	return researched.has(id)


## 포인트가 충분하고 앞 단계를 마쳤으며 아직 안 한 연구인지
func can_research(id: String) -> bool:
	if researched.has(id):
		return false
	for pre: String in Balance.tech_prereqs(id):
		if not researched.has(pre):
			return false
	return research_points >= Balance.tech_cost(id)


func research(id: String) -> bool:
	if not can_research(id):
		return false
	research_points -= Balance.tech_cost(id)
	researched[id] = true
	changed.emit()
	return true


## 공학을 연구하면 건물 레벨업 비용이 20% 싸진다 (기획서 5.4)
func upgrade_discounted(cost: int) -> int:
	return roundi(cost * (1.0 - Balance.ENGINEERING_UPGRADE_DISCOUNT if has_tech("engineering") else 1.0))


## why: 통계에 남길 지출 항목 (기획서 7.6)
func spend(cost: int, food_cost: int = 0, why: String = "기타") -> bool:
	if gold < cost or food < food_cost:
		return false
	RunStats.gold(stats, false, why, cost)
	gold -= cost
	food -= food_cost
	changed.emit()
	return true


func next_wave() -> void:
	wave += 1
	changed.emit()


## 취소로 돌려받는다: 통계에서는 그 지출을 줄인다 (기획서 7.6)
func refund(g: int, f: int, why: String) -> void:
	RunStats.gold(stats, false, why, -g)
	gold += g
	food += f
	changed.emit()
