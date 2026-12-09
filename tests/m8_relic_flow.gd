extends SceneTree
## M8 유물 흐름 점검: 유적지 보상 확률(유물 10%·연구 30%·골드 60%), 유물 줄(빈 자리 유지·툴팁), 저장 (기획서 3장, 5.7)
## godot --headless --script tests/m8_relic_flow.gd


func _initialize() -> void:
	var fails: int = 0
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false
	root.add_child(main)
	await process_frame
	var gs: Node = root.get_node("GameState")
	var f: Field = main.field
	main.found_start(preload("res://tests/coastal_start.gd").pick(f))
	main._refresh_hud()
	fails += _check(main.relic_bar.get_child_count() == 0 and main.top_panel.position.y == 44 + main.RELIC_ROW, "유물이 없어도 유물 줄 자리를 비워 둔다")
	# 유적지 1000번: 유물은 일반·희귀 11종이 다 차면 골드로 바뀌므로 유물 자리(10%)는 거의 골드가 된다
	var u: Unit = main.battle.soldiers[0]
	var cell: Vector2i = f.world_to_cell(u.position)
	main.rng.seed = 11
	var rp: int = 0
	var n: int = 1000
	for _i in n:
		f.add_ruin(cell)
		var rp0: int = gs.research_points
		main._take_ruins()
		rp += gs.research_points - rp0
	var max_g: int = 0
	for id: String in gs.relics:
		max_g = maxi(max_g, Balance.RELICS[id]["grade"])
	fails += _check(gs.relics.size() == 11 and max_g == Balance.RUIN_RELIC_MAX_GRADE, "유적지에서는 희귀까지 11종만 모은다 (%d종, 최고 등급 %d)" % [gs.relics.size(), max_g])
	fails += _check(absf(rp / float(n) - Balance.RUIN_RP_CHANCE) < 0.05, "연구포인트 약 30%% (%.2f)" % (rp / float(n)))
	await process_frame
	var icons: Array[Node] = main.relic_bar.get_children()
	var first: Dictionary = Balance.RELICS[gs.relics[0]]
	fails += _check(icons.size() == 11 and (icons[0] as Control).tooltip_text == "%s\n[%s] %s" % [first["name"], Balance.RELIC_GRADE_NAMES[first["grade"]], first["desc"]], "유물 줄: 얻은 순서대로 11칸, 툴팁에 이름·등급·설명")
	# 저장하면 유물도 남는다
	var d: Dictionary = RunSave.capture(main)
	fails += _check((d["game"]["relics"] as Array).size() == 11, "판 저장에 유물 목록")
	print("M8 유물 흐름 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
		return 1
	return 0
