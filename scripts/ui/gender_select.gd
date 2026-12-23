extends CanvasLayer
## 처음 시작할 때 주인공 고르기: 남자아이 / 여자아이. 누르거나 ◀▶ 와 확인 키로 골라요.

signal chosen(gender: String)

const CHOICES := [["boy", "남자아이"], ["girl", "여자아이"]]

var sel := 0
var cards: Array = []


func _ready() -> void:
	layer = 40
	var vs := get_viewport().get_visible_rect().size
	var bg := ColorRect.new()
	bg.color = Color("#f4ead5")
	bg.size = vs
	add_child(bg)
	var title := Label.new()
	title.text = "누구로 여행을 떠날까요?"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("#3b2a1a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 150)
	title.size = Vector2(vs.x, 24)
	add_child(title)
	for i in CHOICES.size():
		var card := Button.new()
		card.focus_mode = Control.FOCUS_NONE
		card.position = Vector2(24 + i * 164, 200)
		card.size = Vector2(148, 190)
		card.pressed.connect(_pick.bind(i))
		card.mouse_entered.connect(func(): _select(i))
		add_child(card)
		var face := TextureRect.new()
		var p := "res://assets/art/faces/%s.png" % CHOICES[i][0]
		if ResourceLoader.exists(p):
			face.texture = load(p)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.position = Vector2(10, 10)
		face.size = Vector2(128, 128)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(face)
		var lb := Label.new()
		lb.text = CHOICES[i][1]
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.position = Vector2(0, 150)
		lb.size = Vector2(148, 24)
		lb.add_theme_color_override("font_color", Color("#3b2a1a"))
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(lb)
		cards.append(card)
	_select(0)


func _select(i: int) -> void:
	sel = i
	for k in cards.size():
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#fffaf0") if k == sel else Color("#efe3c8")
		sb.border_color = Color("#e39b3b") if k == sel else Color("#c9b48f")
		sb.set_border_width_all(4 if k == sel else 2)
		sb.set_corner_radius_all(10)
		for st in ["normal", "hover", "pressed"]:
			cards[k].add_theme_stylebox_override(st, sb)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		_select(0)
	elif event.is_action_pressed("move_right"):
		_select(1)
	elif event.is_action_pressed("accept"):
		_pick(sel)


func _pick(i: int) -> void:
	chosen.emit(CHOICES[i][0])
	queue_free()
