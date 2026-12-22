extends Node2D
## 맵 하나(마을·필드)를 띄우는 곳: 맵 그리기, 주인공, 주민, 말 걸기, 카메라.

@export var map_id := "dumul_town"

const PlayerScript := preload("res://scripts/world/player.gd")
const WalkerScript := preload("res://scripts/world/walker.gd")

var map: Dictionary
var view
var player
var npcs: Dictionary = {}     # Vector2i -> { node, data }
var things: Dictionary = {}   # Vector2i -> 대사 키
var dialog


func _ready() -> void:
	map = Data.load_json("res://data/maps/%s.json" % map_id)
	var tile := int(map.get("tile", 32))

	view = preload("res://scripts/world/map_view.gd").new()
	add_child(view)
	view.setup(PackedStringArray(map.rows), tile)

	var actors := Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)

	for n in map.get("npcs", []):
		var w = WalkerScript.new()
		w.body_color = Color(n.get("color", "#888888"))
		w.place_at(Vector2i(n.pos[0], n.pos[1]), tile)
		w.face(n.get("face", "down"))
		actors.add_child(w)
		npcs[w.grid] = {"node": w, "data": n}
	for t in map.get("things", []):
		things[Vector2i(t.pos[0], t.pos[1])] = t.talk

	player = PlayerScript.new()
	player.world = self
	player.body_color = Color("#e9573f")
	var sp: Array = map.get("spawn", [1, 1, "down"])
	var start := Game.pos if Game.place == map_id and Game.pos.x >= 0 else Vector2i(sp[0], sp[1])
	player.place_at(start, tile)
	player.face(sp[2])
	actors.add_child(player)
	player.interact.connect(_on_interact)
	player.stepped.connect(_on_stepped)

	var cam := Camera2D.new()
	var sz: Vector2i = view.size_px()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = sz.x
	cam.limit_bottom = sz.y
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 10.0
	player.add_child(cam)

	dialog = preload("res://scripts/ui/dialogue_box.gd").new()
	add_child(dialog)
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web") or OS.has_feature("show_pad"):
		add_child(preload("res://scripts/ui/touch_pad.gd").new())
	var banner := preload("res://scripts/ui/place_banner.gd").new()
	add_child(banner)
	banner.show_name(map.get("name", ""))


func _on_stepped(p: Vector2i) -> void:
	Game.place = map_id
	Game.pos = p


func can_walk(p: Vector2i) -> bool:
	return view.walkable(p) and not npcs.has(p)


func _on_interact(p: Vector2i) -> void:
	if npcs.has(p):
		var n: Dictionary = npcs[p]
		var back := {"up": "down", "down": "up", "left": "right", "right": "left"}
		n.node.face(back[player.facing])
		dialog.say(n.data.name, Data.lines(n.data.talk))
		if n.data.has("battle"):
			await dialog.finished
			_start_battle(n.data.battle)
	elif things.has(p):
		var key: String = things[p]
		dialog.say("", Data.lines(key))
		if key == "spring":
			Game.save_game()


## 배틀은 맵 위에 덮어서 띄우고, 끝나면 지워져요
func _start_battle(b: Dictionary) -> void:
	Game.busy = true
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var battle = preload("res://scripts/battle/battle.gd").new()
	layer.add_child(battle)
	battle.start(b.me, b.foe, b.get("opt", {}))
	var won: bool = await battle.finished
	layer.queue_free()
	await get_tree().process_frame
	Game.busy = false
	dialog.say("", Data.lines("battle_win" if won else "battle_lose"))
