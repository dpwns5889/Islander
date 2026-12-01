extends SceneTree
## M28 점검: 건물 모델 번호(종류·레벨마다 하나) (기획서 7.2) godot --headless --script tests/m28_check.gd


func _initialize() -> void:
	var fails: int = 0
	var f: Field = preload("res://tests/small_field.gd").make()
	var p: Piece = Piece.new()
	for i in 8:
		p.cells.append(Vector2i(i, 0))
		p.terrain.append(Piece.PLAINS)
	p.hq_index = 0
	f.place(p, Vector2i(2, 2))
	var mesh_of: Callable = func(kind: String, level: int, v: int) -> Mesh: return Toon.model(Balance.model_path(kind, level, v))["mesh"]
	# 집은 레벨 1 / 2 / 3마다 3 / 1 / 3번 모델
	var c0: Vector2i = Vector2i(3, 2)
	f.build(Balance.HOUSE, c0)
	var mesh1: Mesh = (f._nodes[c0][0] as MeshInstance3D).mesh
	f.upgrade(c0)
	var mesh2: Mesh = (f._nodes[c0][0] as MeshInstance3D).mesh
	f.upgrade(c0)
	var mesh3: Mesh = (f._nodes[c0][0] as MeshInstance3D).mesh
	fails += _check(mesh1 == mesh_of.call("house", 1, 3) and mesh2 == mesh_of.call("house", 2, 1) and mesh3 == mesh_of.call("house", 3, 3), "집: 레벨마다 3 / 1 / 3번 모델")
	# 진화하면 모델이 없는 저택 상자
	f.evolve(c0, Balance.MANSION)
	fails += _check(not f.variants.has(c0) and (f._nodes[c0][0] as MeshInstance3D).mesh is BoxMesh, "저택은 상자, 바리에이션 기록 삭제")
	# 지정한 번호로 짓기, 파괴
	f.build(Balance.HOUSE, Vector2i(9, 2), 1, 3)
	fails += _check(f.variants[Vector2i(9, 2)] == 3, "번호를 지정해 지을 수 있다")
	f.damage(Vector2i(9, 2), 9999.0)
	fails += _check(not f.variants.has(Vector2i(9, 2)), "파괴되면 기록 삭제")
	# 밭은 모든 레벨 1번, 진화하면 상자
	var fc: Vector2i = Vector2i(5, 2)
	f.build(Balance.FARM, fc)
	var fm1: Mesh = (f._nodes[fc][0] as MeshInstance3D).mesh
	f.upgrade(fc)
	fails += _check(fm1 == mesh_of.call("field", 1, 1) and (f._nodes[fc][0] as MeshInstance3D).mesh == mesh_of.call("field", 2, 1), "밭: 레벨마다 1번 모델")
	# 대학은 번호 보류: 지을 때 1~3 중 무작위
	f.build(Balance.LAB, Vector2i(6, 2))
	fails += _check(f.model_variant(Vector2i(6, 2)) >= 1 and f.model_variant(Vector2i(6, 2)) <= 3, "대학: 1~3 중 무작위")
	f.upgrade(fc)
	f.evolve(fc, Balance.FARMSTEAD)
	fails += _check(not f.variants.has(fc) and (f._nodes[fc][0] as MeshInstance3D).mesh is BoxMesh, "농장은 상자")
	var house: Vector2i = Vector2i(4, 2)
	f.build(Balance.HOUSE, house)
	f.upgrade(house)
	fails += _check((f._nodes[house][1] as Label3D).text == "" and (f._nodes[fc][1] as Label3D).text != "", "모델 건물은 글자 없음, 상자 건물은 글자 있음")
	print("M28 점검 실패 %d건" % fails)
	quit(fails)


func _check(ok: bool, msg: String) -> int:
	if not ok:
		print("실패: ", msg)
	return 0 if ok else 1
