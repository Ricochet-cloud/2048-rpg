extends Control
## 두 칸 화면. 위 = 맵(SubViewport), 아래 = 대화창·파티·메뉴·패드. 배틀은 두 화면 전체를 덮어요.

const TOP_H := 320
const HINGE := 6

var sub: SubViewport
var world
var dialog
var party_box: HBoxContainer


func _ready() -> void:
	var vs := get_viewport_rect().size
	size = vs

	var bottom_bg := ColorRect.new()
	bottom_bg.color = Color("#f4ead5")
	bottom_bg.size = vs
	add_child(bottom_bg)

	# 위 화면
	var box := SubViewportContainer.new()
	box.stretch = true
	box.position = Vector2.ZERO
	box.size = Vector2(vs.x, TOP_H)
	add_child(box)
	sub = SubViewport.new()
	sub.size = Vector2i(int(vs.x), TOP_H)
	sub.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	box.add_child(sub)

	# 경첩
	var hinge := ColorRect.new()
	hinge.color = Color("#2b2233")
	hinge.position = Vector2(0, TOP_H)
	hinge.size = Vector2(vs.x, HINGE)
	add_child(hinge)

	# 아래 화면: 파티 칸 + 메뉴 (대화할 땐 대화창이 그 위를 덮어요)
	_build_party(vs)
	_build_menu(vs)
	dialog = preload("res://scripts/ui/dialogue_box.gd").new()
	add_child(dialog)
	add_child(preload("res://scripts/ui/touch_pad.gd").new())

	world = preload("res://scenes/world/world.tscn").instantiate()
	world.map_id = Game.place
	world.dialog = dialog
	world.host = self
	sub.add_child(world)


func _build_party(vs: Vector2) -> void:
	var title := Label.new()
	title.text = "파티"
	title.position = Vector2(14, TOP_H + 14)
	title.add_theme_color_override("font_color", Color("#3b2a1a"))
	add_child(title)
	party_box = HBoxContainer.new()
	party_box.position = Vector2(12, TOP_H + 32)
	party_box.add_theme_constant_override("separation", 8)
	add_child(party_box)
	for i in 4:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(76, 60)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#fffaf0")
		sb.border_color = Color("#c9b48f")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		slot.add_theme_stylebox_override("panel", sb)
		party_box.add_child(slot)
		if i < Game.party.size():
			var m: Dictionary = Game.party[i]
			var art: String = Data.monsters.get(m.id, {}).get("art", m.id)
			var path := "res://assets/monsters/%s-%d.webp" % [art, int(m.stage)]
			if ResourceLoader.exists(path):
				var at := AtlasTexture.new()
				at.atlas = load(path)
				at.region = Rect2(0, 0, 112, 112)
				var tr := TextureRect.new()
				tr.texture = at
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.position = Vector2(8, 0)
				tr.size = Vector2(60, 60)
				slot.add_child(tr)


func _build_menu(vs: Vector2) -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(12, TOP_H + 102)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for item in [["가방", "bag"], ["도감", "dex"], ["저장", "save"]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(76, 30)
		b.pressed.connect(_on_menu.bind(item[1]))
		row.add_child(b)


func _on_menu(what: String) -> void:
	if Game.busy:
		return
	if what == "save":
		Game.save_game()
		dialog.say("", ["저장했어요."])
	else:
		dialog.say("", ["아직 준비 중이에요."])


## 배틀: 두 화면 전체를 덮고, 끝나면 이겼는지 돌려줘요
func start_battle(b: Dictionary) -> bool:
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
	return won
