extends CanvasLayer
## 폰용 화면 패드. 왼쪽 아래 방향 4개, 오른쪽 아래 A(확인)·B(취소). 누르면 키보드와 같은 동작을 눌러 줘요.

const SIZE := 52


func _ready() -> void:
	layer = 20
	var vs := get_viewport().get_visible_rect().size
	var cx := 16.0 + SIZE
	var cy := vs.y - 110.0
	_btn("▲", Vector2(cx, cy - SIZE), "move_up")
	_btn("▼", Vector2(cx, cy + SIZE), "move_down")
	_btn("◀", Vector2(cx - SIZE, cy), "move_left")
	_btn("▶", Vector2(cx + SIZE, cy), "move_right")
	_btn("A", Vector2(vs.x - 16 - SIZE - 4, cy - 34), "accept", true)
	_btn("B", Vector2(vs.x - 16 - SIZE * 2 - 16, cy + 14), "cancel", true)


func _btn(label: String, pos: Vector2, action: String, circle := false) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = Vector2(SIZE, SIZE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.35)
	sb.border_color = Color(0.2, 0.15, 0.1, 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(SIZE / 2 if circle else 8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	var sp: StyleBoxFlat = sb.duplicate()
	sp.bg_color = Color(1, 1, 1, 0.65)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_color_override("font_color", Color("#3b2a1a"))
	b.button_down.connect(func(): _press(action, true))
	b.button_up.connect(func(): _press(action, false))
	add_child(b)


func _press(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = true
		Input.parse_input_event(ev)
	else:
		Input.action_release(action)
