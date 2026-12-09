extends SceneTree
## 플레이 통계 흐름 점검: godot --headless --script tests/stats_flow.gd (기획서 7.6)


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false
	root.add_child(main)
	await process_frame
	var gs: Node = root.get_node("GameState")
	RunStats.dir = "user://stats_test"
	main.found_start(preload("res://tests/coastal_start.gd").pick(main.field))
	var f: Field = main.field
	fails += _check(gs.stats["cities"].size() == 1, "첫 도시가 도시 1")
	# 건설 지출과 완공 수
	main.set_build(Balance.HOUSE)
	var spot: Vector2i = Vector2i(-999, -999)
	for c: Vector2i in f.territory_of[f.hq]:
		if main._build_ok(c):
			spot = c
			break
	var cost: int = main._cost_at(spot)
	fails += _check(main.try_build(spot) and int(gs.stats["gold_out"]["건설"]) == cost, "건설 지출 %d골드" % cost)
	for _i in int(Balance.BUILD_TIME * 10) + 5:
		main.advance(0.1)
	fails += _check(int(gs.stats["built"]["도시 1"]["집"]) == 1, "완공한 집 1채가 도시 1에 (%s)" % [gs.stats["built"]])
	fails += _check(int(gs.stats["gold_in"].get("생산", 0)) > 0, "생산 수입")
	# 공사 취소 환불은 지출에서 뺀다
	main.set_build(Balance.HOUSE)
	var spot2: Vector2i = Vector2i(-999, -999)
	for c: Vector2i in f.territory_of[f.hq]:
		if main._build_ok(c):
			spot2 = c
			break
	main.try_build(spot2)
	main.selected_cell = spot2
	main.upgrade_selected()
	fails += _check(int(gs.stats["gold_out"]["건설"]) == cost and not f.buildings.has(spot2), "취소한 공사는 지출에서 빠진다 (%d)" % int(gs.stats["gold_out"]["건설"]))
	# 도시별 남은 건물과 땅 사용률 (전투 전에 본다: 전투에서 집이 무너질 수 있다)
	var c1: Dictionary = RunStats.report(gs.stats, f, "중단", 0, main.game_time, 0)["cities"]["도시 1"]
	var lu: Vector2i = RunStats.land(f, f.hq)
	fails += _check(int(c1["alive"].get("집", 0)) == 1 and lu.x == 2 and is_equal_approx(float(c1["land_use"]), snappedf(2.0 / lu.y, 0.001)), "남은 집 1채, 땅 사용률 %.3f (%d/%d)" % [float(c1["land_use"]), lu.x, lu.y])
	# 나가기 전에 통계 기록을 묻는다
	main.open_pause_menu()
	main._leave(func() -> void: pass)
	var title: Label = (main.pause_menu.get_child(0) as VBoxContainer).get_child(0)
	fails += _check("통계" in title.text, "나가기 전에 통계 기록을 묻는다 (%s)" % title.text)
	((main.pause_menu.get_child(0) as VBoxContainer).get_child(2) as Button).pressed.emit() # 기록 안 함
	title = (main.pause_menu.get_child(0) as VBoxContainer).get_child(0)
	fails += _check("저장하지 않은" in title.text, "그다음 저장을 묻는다 (%s)" % title.text)
	main.close_pause_menu()
	# 웨이브와 전투
	main.call_wave()
	fails += _check(gs.stats["waves"].size() == 1 and int(gs.stats["waves"][0]["wave"]) == 0, "웨이브가 오면 앞 구간을 한 줄 남긴다")
	for _i in 3000:
		if main.battle.enemies_left() == 0 or main.over:
			break
		main.battle.tick(0.1)
		main.advance(0.1)
	fails += _check(not gs.stats["units"].is_empty() and float(gs.stats["ally_dealt"]) > 0.0, "유닛 피해가 쌓인다 (%s)" % [gs.stats["units"].keys()])
	# 파일로 쓰기
	var path: String = main.write_stats("중단")
	var rep: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if path != "" else null
	fails += _check(rep is Dictionary, "통계 파일을 쓴다 (%s)" % ProjectSettings.globalize_path(path))
	if rep is Dictionary:
		var d: Dictionary = rep
		fails += _check(d["result"] == "중단" and d["version"] != "" and float(d["play_time"]) > 0.0 and float(d["gold_per_min"]) > 0.0, "판 정보·분당 수입")
		fails += _check(d["cities"].has("도시 1") and int(d["cities"]["도시 1"]["built"]["집"]) == 1, "파일에 도시별 지은 건물")
		var rows: Array = d["waves"]
		fails += _check(rows.size() >= 2 and int(rows[-1]["wave"]) == int(gs.wave) - 1 and absf(float(rows[-1]["time"]) - main.game_time) < 0.1, "끝낼 때 마지막 구간도 남긴다 (%d줄)" % rows.size())
		DirAccess.remove_absolute(path)
	print("통계 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
		return 1
	return 0
