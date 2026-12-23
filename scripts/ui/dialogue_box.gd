extends CanvasLayer
## 화면 아래 대화창. say(이름, 줄들) 을 부르면 한 글자씩 보여 주고, 확인 키로 넘겨요.

signal finished

const CPS := 40.0   # 초당 글자 수

var _lines: Array = []
var _i := 0
var _shown := 0.0
var panel: PanelContainer
var name_label: Label
var text_label: Label
var arrow: Label


func _ready() -> void:
	layer = 10
	panel = PanelContainer.new()
	var sb: StyleBox
	if ResourceLoader.exists("res://assets/art/ui/dialog.png"):
		var st := StyleBoxTexture.new()
		st.texture = load("res://assets/art/ui/dialog.png")
		st.set_texture_margin_all(16)
		sb = st
	else:
		var sf := StyleBoxFlat.new()
		sf.bg_color = Color("#fffaf0")
		sf.border_color = Color("#3b2a1a")
		sf.set_border_width_all(3)
		sf.set_corner_radius_all(6)
		sb = sf
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	# 두 칸 화면: 아래 화면 맨 위 (위 화면 320 + 경첩 6)
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 8
	panel.offset_right = -8
	panel.offset_top = 334
	panel.offset_bottom = 444
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	name_label = Label.new()
	name_label.add_theme_color_override("font_color", Color("#c0504d"))
	box.add_child(name_label)
	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(0, 56)
	text_label.add_theme_color_override("font_color", Color("#2b2b2b"))
	box.add_child(text_label)
	arrow = Label.new()
	arrow.text = "▼"
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	arrow.add_theme_color_override("font_color", Color("#3b2a1a"))
	box.add_child(arrow)
	panel.visible = false


func say(who: String, lines: Array) -> void:
	_lines = lines
	_i = 0
	name_label.text = who
	name_label.visible = who != ""
	Game.busy = true
	panel.visible = true
	_show_line()


func _show_line() -> void:
	text_label.text = str(_lines[_i])
	_shown = 0.0
	text_label.visible_characters = 0


func _process(delta: float) -> void:
	if not panel.visible:
		return
	var total := text_label.get_total_character_count()
	if _shown < total:
		_shown += delta * CPS
		text_label.visible_characters = int(_shown)
	arrow.modulate.a = 1.0 if _shown >= total and int(Time.get_ticks_msec() / 400.0) % 2 == 0 else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not panel.visible:
		return
	var st := event as InputEventScreenTouch
	var tap := st != null and st.pressed and st.position.y > 320.0 and st.position.y < 450.0
	if event.is_action_pressed("accept") or tap:
		get_viewport().set_input_as_handled()
		Sound.sfx("sfx_talk", -4.0)
		if _shown < text_label.get_total_character_count():
			_shown = 9999.0
			text_label.visible_characters = -1
		elif _i + 1 < _lines.size():
			_i += 1
			_show_line()
		else:
			panel.visible = false
			# 같은 키 입력으로 바로 다시 말 걸지 않게 한 프레임 뒤에 풀어요
			await get_tree().process_frame
			Game.busy = false
			finished.emit()
