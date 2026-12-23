extends Control
## 실시간 2048 배틀 (결투장 규칙을 줄인 첫 판).
## 목표 타일을 만들면 공격, 숫자를 합칠 때마다 기술 게이지 +10, 상대는 시간마다 공격해요.
## start(내 몬스터, 상대 몬스터, 설정) 으로 시작하고, 끝나면 finished(이겼는지) 를 보내요.

signal finished(won: bool)

const Board := preload("res://scripts/battle/board_2048.gd")
const BAL := {"hp": 3.0, "atk": 0.25, "fast": 5.0, "fast_mul": 1.5, "combo": 0.1, "combo_max": 5, "gauge_merge": 10}
const STAGE_MUL := [0.6, 0.8, 1.0]
const SHEET_CELL := 112
const TOP_H := 320.0      # 위 화면 높이 (main.gd 와 같아요)
const BOARD_Y := TOP_H + 44.0
const BOARD_SIZE := 232.0
const TILE_COLORS := {2: "#eee4da", 4: "#ede0c8", 8: "#f2b179", 16: "#f59563", 32: "#f67c5f", 64: "#f65e3b", 128: "#edcf72", 256: "#edcc61"}

var me: Dictionary
var foe: Dictionary
var opt: Dictionary
var cells: Array = []
var target := 16
var moves_left := 0
var combo := 0
var puzzle_t := 0.0      # 이 퍼즐을 시작한 뒤 지난 시간
var time_left := 60.0
var foe_t := 0.0         # 상대 다음 공격까지 남은 시간
var foe_hits := 0
var lock_t := 0.0        # 판이 잠깐 묶이는 시간 (퍼즐 실패 뒤)
var over := false
var won := false
var msg := ""
var msg_t := 0.0
var shake := 0.0
var rng := RandomNumberGenerator.new()
var skill_btn: Button
var _touch_from := Vector2.ZERO
var _tex := {}


func start(my_mon: Dictionary, foe_mon: Dictionary, options: Dictionary = {}) -> void:
	opt = options
	me = _fighter(my_mon)
	foe = _fighter(foe_mon)
	time_left = float(opt.get("time", 60))
	foe_t = float(opt.get("foe_iv", 4.0))
	rng.randomize()
	_new_puzzle()


func _fighter(m: Dictionary) -> Dictionary:
	var d: Dictionary = Data.monsters.get(m.id, {})
	var stage: int = int(m.get("stage", 1))
	var pw: float = float(Data.grades.get(d.get("grade", "n"), {}).get("pw", 100)) * STAGE_MUL[stage - 1]
	var hp: float = pw * BAL.hp
	return {
		"id": m.id, "art": d.get("art", m.id), "stage": stage, "type": d.get("type", "cosmic"),
		"name": Data.mon_name(m.id, stage), "hp": hp, "max": hp, "atk": pw * BAL.atk, "gauge": 0.0,
	}


func _ready() -> void:
	# CanvasLayer 아래라서 앵커가 안 먹어요: 화면 크기를 직접 맞춰요
	_fit()
	get_viewport().size_changed.connect(_fit)
	mouse_filter = Control.MOUSE_FILTER_STOP
	skill_btn = Button.new()
	skill_btn.focus_mode = Control.FOCUS_NONE
	skill_btn.position = Vector2(220, BOARD_Y + BOARD_SIZE + 6)
	skill_btn.size = Vector2(124, 30)
	skill_btn.pressed.connect(_use_skill)
	add_child(skill_btn)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	if skill_btn:
		skill_btn.position = Vector2(size.x - 140, BOARD_Y + BOARD_SIZE + 6)


func _new_puzzle() -> void:
	var pool: Array = opt.get("targets", [8, 16])
	target = pool[rng.randi_range(0, pool.size() - 1)]
	var p := Board.make_puzzle(target, rng)
	cells = p.cells
	moves_left = int(p.min) + 2
	puzzle_t = 0.0


# ---------- 입력 ----------
func _input(event: InputEvent) -> void:
	if over:
		if (event is InputEventScreenTouch and event.pressed) or event.is_action_pressed("accept"):
			if msg_t <= 0.0:
				finished.emit(won)
				queue_free()
		return
	for d in Board.DIRS:
		if event.is_action_pressed("move_" + d):
			_move(d)
			accept_event()
			return
	if event.is_action_pressed("cancel") or event.is_action_pressed("accept"):
		_use_skill()
	var st := event as InputEventScreenTouch
	if st:
		if st.pressed:
			_touch_from = st.position
		else:
			var v := st.position - _touch_from
			if v.length() > 24.0 and _touch_from.y > BOARD_Y - 40:
				_move(("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("down" if v.y > 0 else "up"))


func _move(dir: String) -> void:
	if lock_t > 0.0:
		return
	var r := Board.slide(cells, dir)
	if not r.moved:
		return
	cells = r.cells
	moves_left -= 1
	me.gauge = minf(100.0, me.gauge + r.merges * BAL.gauge_merge)
	if Board.has_tile(cells, target):
		var fast: bool = puzzle_t <= BAL.fast
		combo = mini(combo + 1, BAL.combo_max)
		var mul: float = 1.0 + BAL.combo * (combo - 1)
		if fast:
			mul *= BAL.fast_mul
		_hit(me, foe, mul * (1.0 + (target / 16) * 0.2), "빠르게! " if fast else "")
		_new_puzzle()
	elif moves_left <= 0:
		combo = 0
		_say("실패! 새 판")
		lock_t = 0.8
		_new_puzzle()
	queue_redraw()


func _use_skill() -> void:
	if over or me.stage < 2 or me.gauge < 100.0:
		return
	me.gauge = 0.0
	var sk: Dictionary = Data.skills.by_type[me.type][0]
	_hit(me, foe, 2.0, sk.name + "! ")


func _hit(a: Dictionary, b: Dictionary, mul: float, label: String) -> void:
	var m: float = Data.type_mult(a.type, b.type)
	var dmg := roundf(a.atk * mul * m)
	b.hp = maxf(0.0, b.hp - dmg)
	var tag := "효과가 굉장해! " if m > 1.0 else ("효과가 별로… " if m < 1.0 else "")
	_say("%s%s%d" % [label, tag, dmg])
	if is_same(b, me):
		shake = 0.3
	if b.hp <= 0.0:
		_end(is_same(b, foe))


func _say(t: String) -> void:
	msg = t
	msg_t = 1.2


func _end(win: bool) -> void:
	over = true
	won = win
	msg = "이겼다!" if win else "졌다…"
	msg_t = 1.0   # 1초 뒤부터 눌러서 나가기


# ---------- 시간 ----------
func _process(delta: float) -> void:
	if me.is_empty():
		return
	msg_t = maxf(0.0, msg_t - delta)
	shake = maxf(0.0, shake - delta)
	if not over:
		time_left -= delta
		puzzle_t += delta
		lock_t = maxf(0.0, lock_t - delta)
		foe_t -= delta
		if foe_t <= 0.0:
			foe_hits += 1
			_hit(foe, me, 1.5 if foe_hits % 4 == 0 else 1.0, "%s의 %s" % [foe.name, "기술! " if foe_hits % 4 == 0 else "공격! "])
			foe_t = float(opt.get("foe_iv", 4.0))
		if time_left <= 0.0 and not over:
			_end(foe.hp / foe.max < me.hp / me.max)
	var ready: bool = me.stage >= 2 and me.gauge >= 100.0
	skill_btn.text = ("기술 준비!" if ready else "기술 %d%%" % int(me.gauge)) if me.stage >= 2 else "기술 (2단부터)"
	skill_btn.disabled = not ready or over
	queue_redraw()


# ---------- 그리기 ----------
func _draw() -> void:
	if me.is_empty():
		return
	var font := get_theme_default_font()
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f4ead5"))
	var bg := _art("battle/bg.png")
	if bg:
		draw_texture_rect(bg, Rect2(0, 0, w, TOP_H), false)
	else:
		draw_rect(Rect2(0, 0, w, TOP_H), Color("#a6d8f0"))
		draw_rect(Rect2(0, 190, w, TOP_H - 190), Color("#8fc46a"))
	draw_rect(Rect2(0, TOP_H, w, 6), Color("#2b2233"))
	# 남은 시간
	var tcol := Color("#c0392b") if time_left < 10.0 else Color("#2b2b2b")
	draw_rect(Rect2(w / 2 - 30, 6, 60, 24), Color(1, 1, 1, 0.75))
	draw_string(font, Vector2(w / 2 - 20, 24), "%d초" % ceili(maxf(time_left, 0.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tcol)
	# 몬스터
	var sh := Vector2(rng.randf_range(-3, 3), 0) if shake > 0.0 else Vector2.ZERO
	_draw_mon(foe, Vector2(262, 165), true)
	_draw_mon(me, Vector2(98, 262) + sh, false)
	_draw_bar(foe, Vector2(16, 44))
	_draw_bar(me, Vector2(w - 176, 196))
	# 상대 공격 예고
	if not over and foe_t < 1.0:
		var al := _art("battle/alert.png")
		if al:
			draw_texture(al, Vector2(296, 44 - (int(foe_t * 8.0) % 2) * 2))
		else:
			draw_string(font, Vector2(300, 60), "❗", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#c0392b"))
	# 퍼즐 정보
	draw_string(font, Vector2(20, BOARD_Y - 12), "목표 %d   남은 수 %d   콤보 %d" % [target, moves_left, combo], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#2b2b2b"))
	# 판
	var bx := (w - BOARD_SIZE) / 2.0
	draw_rect(Rect2(bx, BOARD_Y, BOARD_SIZE, BOARD_SIZE), Color("#bbada0") if lock_t <= 0.0 else Color("#8a8178"))
	var gap := 8.0
	var ts := (BOARD_SIZE - gap * 5) / 4.0
	for i in 16:
		var r := Rect2(bx + gap + (i % 4) * (ts + gap), BOARD_Y + gap + (i / 4) * (ts + gap), ts, ts)
		var v: int = cells[i]
		var tt := _art("battle/tiles/%d.png" % v) if v > 0 else null
		if tt:
			draw_texture_rect(tt, r, false)
			if v >= target:
				draw_rect(r.grow(1), Color("#ffd700"), false, 3.0)
			continue
		draw_rect(r, Color(TILE_COLORS.get(v, "#3c3a32")) if v > 0 else Color("#cdc1b4"))
		if v > 0:
			var fs := 22 if v < 100 else 18
			var tc := Color("#776e65") if v <= 4 else Color("#f9f6f2")
			var sw := font.get_string_size(str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, r.position + Vector2((ts - sw) / 2.0, ts / 2.0 + fs / 3.0), str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tc)
			if v >= target:
				draw_rect(r, Color("#ffd700"), false, 3.0)
	# 기술 게이지
	var gy := BOARD_Y + BOARD_SIZE + 10
	var ge := _art("battle/gauge_empty.png")
	var gf := _art("battle/gauge_full.png")
	if ge and gf:
		draw_texture(ge, Vector2(12, gy - 6))
		# 왼쪽 별 장식(약 16%)은 늘 보이고, 나머지가 게이지만큼 차요
		var fw: float = gf.get_width() * (0.16 + 0.84 * me.gauge / 100.0)
		draw_texture_rect_region(gf, Rect2(12, gy - 6, fw, gf.get_height()), Rect2(0, 0, fw, gf.get_height()))
	else:
		draw_rect(Rect2(16, gy, 190, 14), Color("#555555"))
		draw_rect(Rect2(16, gy, 190 * me.gauge / 100.0, 14), Color("#f1c40f"))
	# 알림 글자
	if msg != "" and (msg_t > 0.0 or over):
		var fs2 := 24 if over else 14
		var mw := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		draw_rect(Rect2((w - mw) / 2 - 10, 248, mw + 20, fs2 + 14), Color(0, 0, 0, 0.6))
		draw_string(font, Vector2((w - mw) / 2, 254 + fs2), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color.WHITE)
	if over and msg_t <= 0.0:
		draw_string(font, Vector2(w / 2 - 50, 296), "눌러서 돌아가기", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#2b2b2b"))


func _art(p: String) -> Texture2D:
	var full := "res://assets/art/" + p
	if not _tex.has(full):
		_tex[full] = load(full) if ResourceLoader.exists(full) else null
	return _tex[full]


func _draw_mon(f: Dictionary, at: Vector2, flip: bool) -> void:
	var path := "res://assets/monsters/%s-%d.webp" % [f.art, f.stage]
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	var tex: Texture2D = _tex[path]
	var bob := sin(Time.get_ticks_msec() / 250.0) * 2.0
	# 쓰러진 몬스터는 반투명하게
	var col := Color(1, 1, 1, 0.35 if f.hp <= 0.0 else 1.0)
	if tex:
		# 발밑(at) 기준으로 1.5배. 상대는 좌우를 뒤집어 나를 바라보게
		var s := SHEET_CELL * 1.5
		draw_set_transform(at + Vector2(0, bob), 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect_region(tex, Rect2(-s / 2.0, -s, s, s), Rect2(0, 0, SHEET_CELL, SHEET_CELL), col)
		draw_set_transform(Vector2.ZERO)
	else:
		var tc := Color(Data.types.get("types", {}).get(f.type, {}).get("c", "#999999"))
		tc.a = col.a
		draw_circle(at + Vector2(0, -40 + bob), 36, tc)
		draw_string(get_theme_default_font(), at + Vector2(-30, -36 + bob), "그림 없음", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


func _draw_bar(f: Dictionary, at: Vector2) -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(at, Vector2(160, 40)), Color(1, 1, 1, 0.85))
	var tname: String = Data.types.get("types", {}).get(f.type, {}).get("name", "")
	draw_string(font, at + Vector2(6, 15), "%s [%s]" % [f.name, tname], HORIZONTAL_ALIGNMENT_LEFT, 150, 12, Color("#2b2b2b"))
	var r: float = f.hp / f.max
	draw_rect(Rect2(at + Vector2(6, 22), Vector2(148, 10)), Color("#555555"))
	draw_rect(Rect2(at + Vector2(6, 22), Vector2(148 * r, 10)), Color("#2ecc71") if r > 0.5 else (Color("#f1c40f") if r > 0.2 else Color("#e74c3c")))
