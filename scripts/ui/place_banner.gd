extends CanvasLayer
## 장소에 들어오면 왼쪽 위에 이름표가 잠깐 내려왔다 올라가요.

func show_name(text: String) -> void:
	layer = 15
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#3b2a1a")
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color("#fffaf0"))
	p.add_child(l)
	p.position = Vector2(10, -40)
	add_child(p)
	var tw := create_tween()
	tw.tween_property(p, "position:y", 10.0, 0.3)
	tw.tween_interval(2.0)
	tw.tween_property(p, "position:y", -40.0, 0.3)
	tw.tween_callback(p.queue_free)
