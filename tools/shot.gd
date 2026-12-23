extends SceneTree
## 미리보기 그림 찍기 (개발용). 실행:
##   godot --path . --script res://tools/shot.gd -- town out.png
##   godot --path . --script res://tools/shot.gd -- battle out.png
##   godot --path . --script res://tools/shot.gd -- town out.png girl   (choose = 주인공 고르기 화면)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "town"
	var out: String = args[1] if args.size() > 1 else "shot.png"
	var game = root.get_node("Game")
	game.gender = "" if mode == "choose" else (args[2] if args.size() > 2 else "boy")
	if args.size() > 3:   # 4번째 = 서 있을 칸 "x,y"
		var xy: PackedStringArray = args[3].split(",")
		game.pos = Vector2i(int(xy[0]), int(xy[1]))
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	if mode == "choose":
		root.get_texture().get_image().save_png(out)
		print("찍음: ", out)
		quit()
		return
	var world = main.world
	if mode.begins_with("battle"):
		var daon: Dictionary = {}
		for n in world.map.npcs:
			if n.id == "daon":
				daon = n
		world._start_battle(daon.battle)
		await _frames(10)
		var b = main.get_child(main.get_child_count() - 1).get_child(0)
		for d in ["left", "up", "right", "down"]:
			b._move(d)
		await _frames(30)
		if mode == "battle_hit":
			b.me.gauge = 100.0
			b._hit(b.me, b.foe, 1.0, "빠르게! ", false)
			await _frames(9)
		elif mode == "battle_skill":
			b.me.gauge = 100.0
			b._use_skill()
			await _frames(40)
		elif mode == "battle_win":
			b._hit(b.me, b.foe, 99.0, "", true)
			await _frames(110)
	if mode == "talk":
		main.dialog.say("다온", ["들길에서 몬스터가 내 도토리 바구니를 가져갔어…"])
		await _frames(90)
	root.get_texture().get_image().save_png(out)
	print("찍음: ", out)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
