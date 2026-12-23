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

	# 아래 화면 판 (별빛 덩굴 테두리)
	var panel_tex := _art("ui/panel.png")
	if panel_tex:
		var np := NinePatchRect.new()
		np.texture = panel_tex
		np.patch_margin_left = 34
		np.patch_margin_right = 34
		np.patch_margin_top = 34
		np.patch_margin_bottom = 30
		np.position = Vector2(4, TOP_H + HINGE + 2)
		np.size = Vector2(vs.x - 8, 142)
		add_child(np)

	# 경첩
	var hinge := ColorRect.new()
	hinge.color = Color("#2b2233")
	hinge.position = Vector2(0, TOP_H)
	hinge.size = Vector2(vs.x, HINGE)
	add_child(hinge)
	var hinge_tex := _art("ui/hinge.png")
	if hinge_tex:
		var hp := NinePatchRect.new()
		hp.texture = hinge_tex
		hp.patch_margin_left = 16
		hp.patch_margin_right = 16
		hp.position = Vector2(0, TOP_H - 3)
		hp.size = Vector2(vs.x, 12)
		add_child(hp)

	# 아래 화면: 파티 칸 + 메뉴 (대화할 땐 대화창이 그 위를 덮어요)
	_build_party(vs)
	_build_menu(vs)
	dialog = preload("res://scripts/ui/dialogue_box.gd").new()
	add_child(dialog)
	add_child(preload("res://scripts/ui/touch_pad.gd").new())

	if Game.gender == "":
		var pick = preload("res://scripts/ui/gender_select.gd").new()
		add_child(pick)
		Game.gender = await pick.chosen

	world = preload("res://scenes/world/world.tscn").instantiate()
	world.map_id = Game.place
	world.dialog = dialog
	world.host = self
	sub.add_child(world)
	Sound.play_bgm("bgm_town")


func _build_party(vs: Vector2) -> void:
	party_box = HBoxContainer.new()
	party_box.position = Vector2(26, TOP_H + 34)
	party_box.add_theme_constant_override("separation", 8)
	add_child(party_box)
	for i in 4:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(64, 64)
		var frame := _art("ui/slot.png")
		if frame:
			var fr := TextureRect.new()
			fr.texture = frame
			fr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			fr.size = Vector2(64, 64)
			slot.add_child(fr)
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
				tr.position = Vector2(8, 10)
				tr.size = Vector2(48, 48)
				slot.add_child(tr)


func _build_menu(vs: Vector2) -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(22, TOP_H + 106)
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	for item in [["가방", "bag"], ["도감", "dex"], ["저장", "save"]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(80, 34)
		var tex := _art("ui/menu_%s.png" % item[1])
		if tex:
			var sb := StyleBoxTexture.new()
			sb.texture = tex
			sb.content_margin_left = 30
			var sp := sb.duplicate() as StyleBoxTexture
			sp.modulate_color = Color(0.85, 0.85, 0.85)
			b.add_theme_stylebox_override("normal", sb)
			b.add_theme_stylebox_override("hover", sb)
			b.add_theme_stylebox_override("pressed", sp)
			b.add_theme_color_override("font_color", Color("#3b2a1a"))
			b.add_theme_color_override("font_hover_color", Color("#3b2a1a"))
			b.add_theme_color_override("font_pressed_color", Color("#3b2a1a"))
		b.pressed.connect(_on_menu.bind(item[1]))
		row.add_child(b)


func _art(p: String) -> Texture2D:
	var full := "res://assets/art/" + p
	return load(full) if ResourceLoader.exists(full) else null


func _on_menu(what: String) -> void:
	if Game.busy:
		return
	Sound.sfx("sfx_button")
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
	Sound.play_bgm("bgm_battle")
	var battle = preload("res://scripts/battle/battle.gd").new()
	layer.add_child(battle)
	battle.start(b.me, b.foe, b.get("opt", {}))
	var won: bool = await battle.finished
	layer.queue_free()
	Sound.play_bgm("bgm_town")
	await get_tree().process_frame
	Game.busy = false
	return won
