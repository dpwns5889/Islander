extends SceneTree
const Instant = preload("res://tests/instant.gd") ## 건설·강화 공사를 바로 끝낸다
## 화면 캡처: godot --script tests/screenshot.gd -- <png 경로> [대기 초] [모드]
## 모드 start: 개척자·경비병으로 막 시작한 화면(첫 도시 전), menu: 건설 메뉴 목록, npc: 교역 NPC 거래 창, defense: 방어탑과 12웨이브 전투,
## prep: 준비 단계(건물·패널), 뒤에 research를 더 붙이면 연구 패널도 연다. pause: Esc 일시정지 메뉴, settings: 일시정지 메뉴의 설정 창, title: 메인 메뉴(설정 창은 뒤에 settings), relics: 유물 줄과 거래 창.
## city: 도시 2개·개척자 선택·개척자 생산, units: 병영 패널(생산 버튼·대기열·집결지 깃발)과 고른 유닛 5명·선택 줄(일시정지), forge: 대장간 패널의 강화 연구(공격 연구 중, 일시정지), build: 공사 모델 1·2·3단계 건물과 레벨업 중인 집(일시정지), road: 흙길·돌길과 집(일시정지).
## 모드가 없으면 첫 도시를 세우고 전투를 캡처한다


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var wait: float = float(args[1]) if args.size() > 1 else 6.0
	var mode: String = args[2] if args.size() > 2 else ""
	var main: Node = load("res://assets/scenes/main.tscn").instantiate()
	main.edge_pan = false # 캡처 중 마우스 위치로 카메라가 움직이지 않게
	root.add_child(main)
	await process_frame
	var f: Field = main.field
	var gs: Node = root.get_node("GameState")
	if mode == "title": # 메인 메뉴 (기획서 7.4)
		main.queue_free()
		var menu: Control = load("res://assets/scenes/menu.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		if args.size() > 3 and args[3] == "settings":
			menu.open_settings()
		await create_timer(wait).timeout
		root.get_texture().get_image().save_png(args[0])
		quit()
		return
	if mode == "start":
		await create_timer(wait).timeout
		root.get_texture().get_image().save_png(args[0])
		quit()
		return
	var start: Vector2i = preload("res://tests/coastal_start.gd").pick(f) # 평원과 바다가 함께 있는 자리
	main.found_start(start)
	gs.gold = 1000
	if mode == "defense": # 방어탑과 12웨이브 구성으로 전투
		gs.researched["archery"] = true
		gs.wave = 12
		_build(main, [Balance.TOWER, Balance.HOUSE, Balance.HOUSE, Balance.HOUSE])
		main.call_wave()
	elif mode == "menu": # 뒤에 숫자를 붙이면 연구 없이 그 카테고리를 연다 (빈 목록 안내 확인용)
		if args.size() > 3:
			main._toggle_category(int(args[3]))
		else:
			gs.researched["measures"] = true
			main._toggle_category(0)
	elif mode == "npc":
		gs.researched["commerce"] = true
		gs.researched["fishing"] = true
		_build(main, [Balance.TRADING_POST])
		if f.trading_post().x >= 0:
			main.spawn_npc(f.trading_post())
			main._toggle_trade()
	elif mode == "city": # 도시 2개(도시 목록), 개척자를 고른 상태, 첫 도시 패널의 개척자 생산
		gs.food = 1000
		var b: Battle = main.battle
		for c: Vector2i in f.cells:
			if f.hqs.size() < 2 and b.islands.get(c, -2) == b.islands.get(f.hq, -1) and f.found_block(c) == "" and maxi(absi(c.x - f.hq.x), absi(c.y - f.hq.y)) >= 6:
				f.found_city(c)
		var settler: Unit = b._spawn_unit(Balance.U_SETTLER, f.hq)
		main.select_settler(settler)
		main.select_building(f.hq)
		main.toggle_settler()
	elif mode == "expand": # 넓힌 밭 3칸·집 2칸, 밭을 고른 상태(화살표) (기획서 5.2.3)
		f.grow_territory(f.hq, 12)
		var farm: Vector2i = Vector2i(-1, -1)
		var house: Vector2i = Vector2i(-1, -1)
		for c: Vector2i in f.territory_of[f.hq]:
			if farm.x < 0 and f.can_build(Balance.FARM, c):
				f.build(Balance.FARM, c)
				if f.expand_targets(c).size() >= 2:
					farm = c
				else:
					f._forget(c)
		for i in 2:
			if farm.x >= 0 and not f.expand_targets(farm).is_empty():
				f.expand(farm, f.expand_targets(farm)[0])
		for c: Vector2i in f.territory_of[f.hq]:
			if house.x < 0 and f.can_build(Balance.HOUSE, c) and (c - farm).length() > 2.0:
				f.build(Balance.HOUSE, c)
				if f.expand_targets(c).is_empty():
					f._forget(c)
				else:
					house = c
					f.expand(c, f.expand_targets(c)[0])
		main.select_building(farm)
		main._pan = f.cell_to_world(farm) - f.center_world() + Vector3(0, 0, -1.5) # 밭을 패널 아래 가운데로
		for i in 3:
			main._wheel_zoom(Balance.ZOOM_STEP)
		main._update_camera()
	elif mode == "road": # 도시 영역 안 빈 칸에 흙길을 깔고 몇 칸은 돌길로, 집 하나 (기획서 5.1)
		var n: int = 0
		for c: Vector2i in f.territory_of[f.hq]:
			if f.can_build(Balance.ROAD, c) and n < 6:
				f.build(Balance.ROAD, c)
				if n % 2 == 1:
					f.evolve(c, Balance.STONE_ROAD)
				n += 1
			elif f.can_build(Balance.HOUSE, c) and not f.buildings.values().has(Balance.HOUSE):
				f.build(Balance.HOUSE, c)
		var rv: Array = f.river_h.keys()
		if OS.get_cmdline_user_args().has("bridge") and not rv.is_empty(): # 가장 가까운 강에 다리와 이어진 길, 카메라를 그쪽으로 (기획서 5.1)
			rv.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_to(f.hq) < b.distance_to(f.hq))
			var bc: Vector2i = rv[0]
			f.build(Balance.ROAD, bc)
			var across: Vector2i = Vector2i(0, 1) if f.river_h[bc] else Vector2i(1, 0)
			for k in [1, 2, -1, -2]:
				var rc: Vector2i = bc + across * k
				if f.cells.has(rc) and not f.buildings.has(rc) and not f.hqs.has(rc) and f.is_walkable(rc):
					f.build(Balance.ROAD, rc)
			f.reveal(bc, 5.0)
			main._pan = f.cell_to_world(bc) - f.center_world()
			main._update_camera()
		main.toggle_pause()
		for _z in 3:
			main._wheel_zoom(Balance.ZOOM_STEP)
	elif mode == "build": # 레벨업 중인 집 하나, 집·밭·병영을 공사 80% / 50% / 20%에 멈춰 둔다 (기획서 5.1.1)
		_build(main, [Balance.HOUSE]) # Instant.build가 모든 공사를 끝내므로 공사 건물보다 먼저 짓는다
		for c: Vector2i in f.buildings:
			if f.buildings[c] == Balance.HOUSE:
				f.start_job(c, "upgrade", 0)
		var progress: Array[float] = [0.3, 0.3, 0.2] # tick_jobs는 모든 공사를 함께 진행하므로 앞 건물일수록 많이 쌓인다
		var i: int = 0
		for id: int in [Balance.HOUSE, Balance.FARM, Balance.BARRACKS]:
			main.set_build(id)
			for c: Vector2i in f.territory_of[f.hq]:
				if main.try_build(c):
					f.tick_jobs(Balance.BUILD_TIME * progress[i])
					i += 1
					break
		main.set_build(0)
		main.toggle_pause()
		for _z in 4: # 모델이 보이게 확대
			main._wheel_zoom(Balance.ZOOM_STEP)
	elif mode == "prep":
		for t in ["settlement", "math", "mining", "archery"]:
			gs.researched[t] = true
		gs.research_points = 2
		_build(main, [Balance.HOUSE, Balance.FARM, Balance.BARRACKS, Balance.PORT])
		for c in f.buildings:
			if f.buildings[c] == Balance.BARRACKS:
				f.upgrade(c)
				main.select_building(c)
		if args.size() > 3 and args[3] == "research":
			main._toggle_research()
			main.select_tech("astronomy")
	elif mode == "relics": # 유물 3개와 교역 NPC 거래 창 (기획서 5.6, 5.7)
		for id: String in ["gold_pouch", "banner", "compass"]:
			main.gain_relic(id)
		gs.researched["commerce"] = true
		_build(main, [Balance.TRADING_POST])
		if f.trading_post().x >= 0:
			main.spawn_npc(f.trading_post())
			main._toggle_trade()
	elif mode == "units": # 유닛 생산 개편 (기획서 6장): 병영 패널·대기열·집결지, 고른 유닛과 선택 줄
		_build(main, [Balance.BARRACKS])
		var b: Battle = main.battle
		var bar: Vector2i = Vector2i(-1, -1)
		for c: Vector2i in f.buildings:
			if f.buildings[c] == Balance.BARRACKS:
				bar = c
		for _i in 3:
			b._train(Balance.U_GUARD, bar).squad = 1
		gs.researched["archery"] = true
		main.toggle_pause()
		main.select_building(bar)
		b.set_rally(bar, f.free_cell(f.hq + Vector2i(2, 2)))
		main.queue_selected("melee")
		main.queue_selected("ranged")
		main.queue_selected("melee")
		main.selected_units.assign(b.army())
		for u: Unit in b.army():
			u.set_selected(true)
		main._refresh_hud()
	elif mode == "forge": # 대장간 강화 연구 (기획서 5.1.2)
		gs.researched["bronze"] = true
		_build(main, [Balance.SMITHY])
		var sm: Vector2i = Vector2i(-1, -1)
		for c: Vector2i in f.buildings:
			if f.buildings[c] == Balance.SMITHY:
				sm = c
		gs.forge["hp"] = 1
		main.toggle_pause()
		main.select_building(sm)
		main.forge_selected("atk")
		main._refresh_hud()
	elif mode == "pause" or mode == "settings": # Esc 일시정지 메뉴와 설정 창 (기획서 7.4)
		_build(main, [Balance.HOUSE])
		main.open_pause_menu()
		if mode == "settings":
			main.open_settings()
	else:
		_build(main, [Balance.BARRACKS, Balance.HOUSE])
		main.call_wave()
	await create_timer(wait).timeout
	root.get_texture().get_image().save_png(args[0])
	quit()


## 첫 도시 영역 안에 건물을 차례로 짓는다
func _build(main: Node, ids: Array) -> void:
	var f: Field = main.field
	for id: int in ids:
		main.set_build(id)
		for c: Vector2i in f.territory_of[f.hq]:
			if Instant.build(main, c):
				break
	main.set_build(0)
