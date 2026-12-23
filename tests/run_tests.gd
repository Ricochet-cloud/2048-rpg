extends SceneTree
## 머리 없이 도는 간단한 시험. 실행: godot --headless --script res://tests/run_tests.gd

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("실패: ", what)


func _initialize() -> void:
	var data = load("res://scripts/autoload/data.gd").new()
	data._ready()
	check(data.monsters.size() == 179, "몬스터 179마리 (지금 %d)" % data.monsters.size())
	check(data.monsters.has("ostrich") and data.monsters.ostrich.type == "elec", "번개 병아리 = 번개")
	check(data.type_mult("water", "fire") == 1.5, "물 → 불 1.5")
	check(data.type_mult("fire", "water") == 0.75, "불 → 물 0.75")
	check(data.type_mult("cosmic", "dark") == 1.0, "코스믹 1배")
	check(data.mon_name("droplet", 2) == "물장구 개구리", "2단 이름")

	var B = load("res://scripts/battle/board_2048.gd")
	# 타일 미끄러짐 그림 자료가 실제 밀기 결과와 같아야 해요
	var trng := RandomNumberGenerator.new()
	trng.seed = 7
	var bad := 0
	for n in 300:
		var c: Array = []
		for k in 16:
			c.append([0, 0, 2, 4, 8][trng.randi_range(0, 4)])
		for d in B.DIRS:
			var out: Array = []
			out.resize(16)
			out.fill(0)
			for mv in B.slide_moves(c, d).moves:
				out[mv[1]] += mv[2]
			if out != B.slide(c, d).cells:
				bad += 1
	check(bad == 0, "미끄러짐 그림 = 밀기 결과 (틀림 %d)" % bad)

	# 그림: 주인공 두 명 걷기 그림(3칸 x 4줄, 한 칸 40x48)과 타일판
	for g in ["boy", "girl"]:
		var t: Texture2D = load("res://assets/art/chars/%s.png" % g)
		check(t != null and t.get_width() == 120 and t.get_height() == 192, "주인공 그림 " + g)
	check(ResourceLoader.exists("res://assets/art/tiles/town.png"), "마을 타일 그림")
	for n in ["bgm_town", "bgm_battle", "sfx_merge", "sfx_attack", "sfx_hit", "sfx_skill", "sfx_win", "sfx_lose"]:
		check(ResourceLoader.exists("res://assets/sound/%s.%s" % [n, "ogg" if n.begins_with("bgm") else "wav"]), "소리 " + n)
	for v in [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048]:
		check(ResourceLoader.exists("res://assets/art/battle/tiles/%d.png" % v), "숫자 타일 %d" % v)

	# 맵: 줄 길이가 같고, 시작 자리에서 모든 주민·물건 옆 칸까지 걸어갈 수 있어야 해요
	var map: Dictionary = data.load_json("res://data/maps/dumul_town.json")
	var rows: Array = map.rows
	for r in rows:
		check(r.length() == rows[0].length(), "맵 줄 길이")
	var walk := ".,:="
	var start := Vector2i(map.spawn[0], map.spawn[1])
	var seen := {start: true}
	var q := [start]
	var blocked := {}
	for n in map.npcs:
		blocked[Vector2i(n.pos[0], n.pos[1])] = true
	while q.size() > 0:
		var p: Vector2i = q.pop_front()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = p + d
			if n.y < 0 or n.y >= rows.size() or n.x < 0 or n.x >= rows[0].length():
				continue
			if walk.contains(rows[n.y][n.x]) and not seen.has(n) and not blocked.has(n):
				seen[n] = true
				q.append(n)
	var targets: Array = []
	for n in map.npcs:
		targets.append(n.pos)
	for t in map.things:
		targets.append(t.pos)
	for t in targets:
		var p := Vector2i(t[0], t[1])
		var near := false
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			near = near or seen.has(p + d)
		check(near, "말 걸 수 있는 자리 %s" % p)
	for n in map.npcs:
		check(data.dialogue.has(n.talk), "대사 있음: %s" % n.talk)
	for t in map.things:
		check(data.dialogue.has(t.talk), "대사 있음: %s" % t.talk)

	# 2048 판 규칙
	var r: Dictionary = B.slide([2, 2, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "left")
	check(r.cells.slice(0, 4) == [4, 4, 0, 0] and r.merges == 1, "왼쪽 밀기 2+2")
	check(B.min_moves([8, 0, 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 16) == 1, "최소 수 1")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for t in [8, 16, 32]:
		var p: Dictionary = B.make_puzzle(t, rng)
		check(B.min_moves(p.cells, t) == p.min, "퍼즐 최소 수 맞음 %d" % t)

	data.free()
	print("시험 끝: 실패 %d" % fails)
	quit(1 if fails > 0 else 0)
