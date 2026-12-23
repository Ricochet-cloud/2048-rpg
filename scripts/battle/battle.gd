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

# ---- 연출 ----
const SLIDE := 0.09       # 타일 미끄러지는 시간
const POP := 0.16         # 합쳐진 타일 튀는 시간
const ME_AT := Vector2(98, 262)
const FOE_AT := Vector2(262, 165)
var slide_t := 1.0        # 0→1 미끄러지는 중
var slide_moves: Array = []
var pops := {}            # 칸 → 남은 시간
var appear_t := 1.0       # 새 판이 뿅 나타나는 중
var solved_t := 0.0       # 목표를 만든 판을 잠깐 보여 주는 중
var lunge := {"me": 0.0, "foe": 0.0}
var flash := {"me": 0.0, "foe": 0.0}
var wobble := {"me": 0.0, "foe": 0.0}
var floaters: Array = []  # 떠오르는 글자
var fxs: Array = []       # 이펙트 그림
var quake := 0.0          # 화면 흔들림
var skill_t := 0.0
var skill_name := ""
var end_t := 0.0
var t_all := 0.0


func start(my_mon: Dictionary, foe_mon: Dictionary, options: Dictionary = {}) -> void:
	opt = options
	me = _fighter(my_mon)
	foe = _fighter(foe_mon)
	time_left = float(opt.get("time", 60))
	foe_t = float(opt.get("foe_iv", 4.0))
	rng.randomize()
	_new_puzzle()
	_float("배틀 시작!", Vector2(180, 150), Color("#fff3b0"), 22, 1.0)


func _fighter(m: Dictionary) -> Dictionary:
	var d: Dictionary = Data.monsters.get(m.id, {})
	var stage: int = int(m.get("stage", 1))
	var pw: float = float(Data.grades.get(d.get("grade", "n"), {}).get("pw", 100)) * STAGE_MUL[stage - 1]
	var hp: float = pw * BAL.hp
	return {
		"id": m.id, "art": d.get("art", m.id), "stage": stage, "type": d.get("type", "cosmic"),
		"name": Data.mon_name(m.id, stage), "hp": hp, "max": hp, "shown": hp, "atk": pw * BAL.atk, "gauge": 0.0,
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
	appear_t = 0.0
	pops.clear()


# ---------- 입력 ----------
func _input(event: InputEvent) -> void:
	if over:
		if (event is InputEventScreenTouch and event.pressed) or event.is_action_pressed("accept"):
			if end_t > 1.2:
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
	if lock_t > 0.0 or solved_t > 0.0 or over:
		return
	var r := Board.slide(cells, dir)
	if not r.moved:
		return
	var mv := Board.slide_moves(cells, dir)
	slide_moves = mv.moves
	slide_t = 0.0
	appear_t = 1.0
	pops.clear()
	for i in mv.merged:
		pops[i] = POP + SLIDE
	cells = r.cells
	moves_left -= 1
	if r.merges > 0:
		Sound.sfx("sfx_merge")
	me.gauge = minf(100.0, me.gauge + r.merges * BAL.gauge_merge)
	if Board.has_tile(cells, target):
		var fast: bool = puzzle_t <= BAL.fast
		combo = mini(combo + 1, BAL.combo_max)
		var mul: float = 1.0 + BAL.combo * (combo - 1)
		if fast:
			mul *= BAL.fast_mul
		if combo >= 2:
			_float("%d 콤보!" % combo, Vector2(180, BOARD_Y - 30), Color("#ffb020"), 18, 0.8)
		_hit(me, foe, mul * (1.0 + (target / 16) * 0.2), "빠르게! " if fast else "", false)
		solved_t = 0.35
	elif moves_left <= 0:
		combo = 0
		_float("실패! 새 판", Vector2(180, BOARD_Y + BOARD_SIZE / 2.0), Color("#ff6b6b"), 18, 0.9)
		lock_t = 0.8
		_new_puzzle()
	queue_redraw()


func _use_skill() -> void:
	if over or me.stage < 2 or me.gauge < 100.0 or skill_t > 0.0:
		return
	me.gauge = 0.0
	var sk: Dictionary = Data.skills.by_type[me.type][0]
	skill_name = sk.name
	skill_t = 1.1
	Sound.sfx("sfx_skill")
	var rage := _art_any("res://assets/battle/rage/%s.webp" % me.type)
	if rage:
		fxs.append({"tex": rage, "n": 16, "at": FOE_AT + Vector2(0, -60), "scale": 1.6, "t": 0.0, "dur": 0.9})
	# 큰 그림이 터진 뒤에 맞아요
	get_tree().create_timer(0.45).timeout.connect(func():
		if not over:
			_hit(me, foe, 2.0, "", true))


func _side(f: Dictionary) -> String:
	return "me" if is_same(f, me) else "foe"


func _hit(a: Dictionary, b: Dictionary, mul: float, label: String, big: bool) -> void:
	var m: float = Data.type_mult(a.type, b.type)
	var dmg := roundf(a.atk * mul * m)
	b.hp = maxf(0.0, b.hp - dmg)
	var sa := _side(a)
	var sb := _side(b)
	var at: Vector2 = FOE_AT if sb == "foe" else ME_AT
	lunge[sa] = 0.3
	flash[sb] = 0.22
	wobble[sb] = 0.35
	if big or sb == "me":
		quake = 0.3 if big else 0.18
	Sound.sfx("sfx_attack")
	Sound.sfx("sfx_hit", -3.0)
	var slash := _art_any("res://assets/battle/fx/slash.webp")
	if slash and not big:
		fxs.append({"tex": slash, "n": 8, "at": at + Vector2(0, -60), "scale": 1.0, "t": -0.1, "dur": 0.35})
	_float(str(int(dmg)), at + Vector2(rng.randf_range(-16, 16), -80), Color("#ffffff") if m == 1.0 else (Color("#ffd23f") if m > 1.0 else Color("#b8c4d0")), 28 if big else 22, 0.9)
	if m > 1.0:
		_float("효과 굉장!", at + Vector2(0, -102), Color("#ff9f1c"), 14, 0.9)
	elif m < 1.0:
		_float("효과 별로…", at + Vector2(0, -102), Color("#c8d6e5"), 13, 0.9)
	if label != "":
		_float(label.strip_edges(), at + Vector2(0, -118), Color("#7fd6ff"), 13, 0.8)
	if b.hp <= 0.0:
		_end(sb == "foe")


func _float(t: String, at: Vector2, col: Color, fs: int, dur: float) -> void:
	floaters.append({"text": t, "at": at, "col": col, "fs": fs, "t": 0.0, "dur": dur})


func _end(win: bool) -> void:
	over = true
	won = win
	end_t = 0.0
	msg = "승리!" if win else "패배…"
	Sound.sfx("sfx_win" if win else "sfx_lose")


# ---------- 시간 ----------
func _process(delta: float) -> void:
	if me.is_empty():
		return
	t_all += delta
	slide_t = minf(1.0, slide_t + delta / SLIDE)
	appear_t = minf(1.0, appear_t + delta / 0.3)
	for i in pops.keys():
		pops[i] -= delta
		if pops[i] <= 0.0:
			pops.erase(i)
	for k in ["me", "foe"]:
		lunge[k] = maxf(0.0, lunge[k] - delta)
		flash[k] = maxf(0.0, flash[k] - delta)
		wobble[k] = maxf(0.0, wobble[k] - delta)
	for f in [me, foe]:
		f.shown = move_toward(f.shown, f.hp, f.max * delta * 0.8)
	for fl in floaters:
		fl.t += delta
	floaters = floaters.filter(func(fl): return fl.t < fl.dur)
	for fx in fxs:
		fx.t += delta
	fxs = fxs.filter(func(fx): return fx.t < fx.dur)
	quake = maxf(0.0, quake - delta)
	skill_t = maxf(0.0, skill_t - delta)
	position = Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 3)) * (quake / 0.3) if quake > 0.0 else Vector2.ZERO
	if over:
		end_t += delta
	else:
		if solved_t > 0.0:
			solved_t -= delta
			if solved_t <= 0.0:
				_new_puzzle()
		time_left -= delta
		puzzle_t += delta
		lock_t = maxf(0.0, lock_t - delta)
		foe_t -= delta
		if foe_t <= 0.0:
			foe_hits += 1
			var strong := foe_hits % 4 == 0
			_hit(foe, me, 1.5 if strong else 1.0, "%s의 %s" % [foe.name, "기술!" if strong else "공격!"], strong)
			foe_t = float(opt.get("foe_iv", 4.0))
		if time_left <= 0.0 and not over:
			_end(foe.hp / foe.max < me.hp / me.max)
	var ready: bool = me.stage >= 2 and me.gauge >= 100.0
	skill_btn.text = ("기술 준비!" if ready else "기술 %d%%" % int(me.gauge)) if me.stage >= 2 else "기술 (2단부터)"
	skill_btn.disabled = not ready or over
	skill_btn.modulate = Color(1.0 + 0.3 * sin(t_all * 8.0), 1.0 + 0.3 * sin(t_all * 8.0), 1.0) if ready and not over else Color.WHITE
	queue_redraw()


# ---------- 그리기 ----------
func _cell_rect(i: int) -> Rect2:
	var bx := (size.x - BOARD_SIZE) / 2.0
	var gap := 8.0
	var ts := (BOARD_SIZE - gap * 5) / 4.0
	return Rect2(bx + gap + (i % 4) * (ts + gap), BOARD_Y + gap + (i / 4) * (ts + gap), ts, ts)


func _draw_tile(v: int, r: Rect2, scale := 1.0, glow := false) -> void:
	if scale != 1.0:
		r = Rect2(r.get_center() - r.size * scale / 2.0, r.size * scale)
	var tt := _art("battle/tiles/%d.png" % v)
	if tt:
		draw_texture_rect(tt, r, false)
	else:
		var font := get_theme_default_font()
		draw_rect(r, Color(TILE_COLORS.get(v, "#3c3a32")))
		var fs := 22 if v < 100 else 18
		var sw := font.get_string_size(str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, r.position + Vector2((r.size.x - sw) / 2.0, r.size.y / 2.0 + fs / 3.0), str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#776e65") if v <= 4 else Color("#f9f6f2"))
	if glow:
		var a := 0.55 + 0.45 * sin(t_all * 10.0)
		draw_rect(r.grow(2), Color(1.0, 0.85, 0.2, a), false, 3.0)


func _draw() -> void:
	if me.is_empty():
		return
	var font := get_theme_default_font()
	var w := size.x
	draw_rect(Rect2(Vector2(-8, -8), size + Vector2(16, 16)), Color("#f4ead5"))
	var bg := _art("battle/bg.png")
	if bg:
		draw_texture_rect(bg, Rect2(0, 0, w, TOP_H), false)
	else:
		draw_rect(Rect2(0, 0, w, TOP_H), Color("#a6d8f0"))
		draw_rect(Rect2(0, 190, w, TOP_H - 190), Color("#8fc46a"))
	# 몬스터
	_draw_mon(foe, FOE_AT, true, "foe")
	_draw_mon(me, ME_AT, false, "me")
	# 이펙트
	for fx in fxs:
		if fx.t < 0.0:
			continue
		var tex: Texture2D = fx.tex
		var fw: float = tex.get_width() / float(fx.n)
		var fr := mini(int(fx.t / fx.dur * fx.n), fx.n - 1)
		var sz := Vector2(fw, tex.get_height()) * float(fx.scale)
		draw_texture_rect_region(tex, Rect2(fx.at - sz / 2.0, sz), Rect2(fr * fw, 0, fw, tex.get_height()))
	_draw_bar(foe, Vector2(16, 44))
	_draw_bar(me, Vector2(w - 176, 196))
	# 남은 시간
	var tcol := Color("#c0392b") if time_left < 10.0 else Color("#2b2b2b")
	draw_rect(Rect2(w / 2 - 30, 6, 60, 24), Color(1, 1, 1, 0.75))
	draw_string(font, Vector2(w / 2 - 20, 24), "%d초" % ceili(maxf(time_left, 0.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tcol)
	# 상대 공격 예고
	if not over and foe_t < 1.0:
		var al := _art("battle/alert.png")
		if al:
			draw_texture(al, Vector2(296, 44 - (int(foe_t * 8.0) % 2) * 2))
		else:
			draw_string(font, Vector2(300, 60), "❗", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#c0392b"))
	# 기술: 화면이 어두워지고 이름 띠
	if skill_t > 0.0:
		var k := minf(1.0, skill_t / 0.3) * minf(1.0, (1.1 - skill_t) / 0.15)
		draw_rect(Rect2(0, 0, w, TOP_H), Color(0, 0, 0, 0.35 * k))
		draw_rect(Rect2(0, 70, w, 34), Color(0.1, 0.05, 0.2, 0.75 * k))
		var sw := font.get_string_size(skill_name + "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var slide_in := (1.0 - minf(1.0, (1.1 - skill_t) / 0.2)) * 120.0
		draw_string(font, Vector2((w - sw) / 2.0 + slide_in, 95), skill_name + "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.9, 0.4, k))
	draw_rect(Rect2(0, TOP_H, w, 6), Color("#2b2233"))
	# 퍼즐 정보: 목표 타일 그림 + 남은 수 + 콤보
	draw_string(font, Vector2(20, BOARD_Y - 14), "목표", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#2b2b2b"))
	_draw_tile(target, Rect2(50, BOARD_Y - 34, 30, 30))
	draw_string(font, Vector2(92, BOARD_Y - 14), "남은 수 %d" % moves_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#c0392b") if moves_left <= 1 else Color("#2b2b2b"))
	if combo > 0:
		draw_string(font, Vector2(170, BOARD_Y - 14), "콤보 %d" % combo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e67e22"))
	# 판
	var bx := (w - BOARD_SIZE) / 2.0
	draw_rect(Rect2(bx, BOARD_Y, BOARD_SIZE, BOARD_SIZE), Color("#bbada0") if lock_t <= 0.0 else Color("#8a8178"))
	for i in 16:
		draw_rect(_cell_rect(i), Color("#cdc1b4"))
	if slide_t < 1.0:
		var e := 1.0 - pow(1.0 - slide_t, 2.0)
		for mv in slide_moves:
			var a := _cell_rect(mv[0])
			var b := _cell_rect(mv[1])
			_draw_tile(mv[2], Rect2(a.position.lerp(b.position, e), a.size))
	else:
		for i in 16:
			var v: int = cells[i]
			if v <= 0:
				continue
			var sc := 1.0
			if pops.has(i) and pops[i] < POP:
				sc = 1.0 + 0.22 * sin(PI * (1.0 - pops[i] / POP))
			if appear_t < 1.0:
				sc *= clampf(appear_t * 2.0 - (i % 4 + i / 4) * 0.12, 0.0, 1.0)
			if sc > 0.0:
				_draw_tile(v, _cell_rect(i), sc, v >= target)
	if solved_t > 0.0:
		draw_rect(Rect2(bx, BOARD_Y, BOARD_SIZE, BOARD_SIZE), Color(1, 1, 0.8, 0.25 * solved_t / 0.35))
	# 기술 게이지 (가득 차면 반짝)
	var gy := BOARD_Y + BOARD_SIZE + 10
	var ge := _art("battle/gauge_empty.png")
	var gf := _art("battle/gauge_full.png")
	var full: bool = me.gauge >= 100.0
	if ge and gf:
		draw_texture(ge, Vector2(12, gy - 6))
		# 왼쪽 별 장식(약 16%)은 늘 보이고, 나머지가 게이지만큼 차요
		var fw: float = gf.get_width() * (0.16 + 0.84 * me.gauge / 100.0)
		var gc := Color(1.25, 1.25, 1.0) if full and int(t_all * 6.0) % 2 == 0 else Color.WHITE
		draw_texture_rect_region(gf, Rect2(12, gy - 6, fw, gf.get_height()), Rect2(0, 0, fw, gf.get_height()), gc)
	else:
		draw_rect(Rect2(16, gy, 190, 14), Color("#555555"))
		draw_rect(Rect2(16, gy, 190 * me.gauge / 100.0, 14), Color("#f1c40f"))
	# 떠오르는 글자
	for fl in floaters:
		var k: float = fl.t / fl.dur
		var pos: Vector2 = fl.at + Vector2(0, -30.0 * k)
		var a := 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
		var pop_s := 1.0 + 0.4 * maxf(0.0, 1.0 - fl.t / 0.12)
		var fs := int(fl.fs * pop_s)
		var sw := font.get_string_size(fl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var c: Color = fl.col
		c.a = a
		draw_string_outline(font, pos - Vector2(sw / 2.0, 0), fl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.1, 0.07, 0.05, a))
		draw_string(font, pos - Vector2(sw / 2.0, 0), fl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	# 승패
	if over:
		var k2 := minf(1.0, end_t / 0.4)
		draw_rect(Rect2(-8, -8, w + 16, size.y + 16), Color(0, 0, 0, 0.45 * k2))
		var s2 := 1.0 + 0.6 * maxf(0.0, 1.0 - end_t / 0.25)
		var fs2 := int(36 * s2)
		var mw := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		var col2 := Color("#ffd23f") if won else Color("#b8c4d0")
		col2.a = k2
		draw_string_outline(font, Vector2((w - mw) / 2.0, 120), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 6, Color(0.15, 0.08, 0.02, k2))
		draw_string(font, Vector2((w - mw) / 2.0, 120), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, col2)
		if won:
			for i in 10:
				var ang := TAU * i / 10.0 + end_t
				var rr := 60.0 + 40.0 * minf(1.0, end_t)
				draw_circle(Vector2(w / 2.0, 108) + Vector2(cos(ang), sin(ang) * 0.5) * rr, 3.0, Color(1, 0.9, 0.4, k2))
		if end_t > 1.2:
			var hint := "눌러서 돌아가기"
			var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(font, Vector2((w - hw) / 2.0, 160), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.6 + 0.4 * sin(t_all * 4.0)))


func _art(p: String) -> Texture2D:
	return _art_any("res://assets/art/" + p)


func _art_any(full: String) -> Texture2D:
	if not _tex.has(full):
		_tex[full] = load(full) if ResourceLoader.exists(full) else null
	return _tex[full]


func _draw_mon(f: Dictionary, at: Vector2, flip: bool, side: String) -> void:
	var path := "res://assets/monsters/%s-%d.webp" % [f.art, f.stage]
	var tex := _art_any(path)
	var bob := sin(Time.get_ticks_msec() / 250.0) * 2.0
	# 공격할 때 상대 쪽으로 돌진, 맞으면 흔들림
	var toward := (FOE_AT - ME_AT).normalized() * (-1.0 if flip else 1.0)
	var off := toward * 28.0 * sin(PI * (1.0 - lunge[side] / 0.3)) if lunge[side] > 0.0 else Vector2.ZERO
	if wobble[side] > 0.0:
		off += Vector2(sin(wobble[side] * 70.0) * 5.0 * wobble[side] / 0.35, 0)
	var col := Color.WHITE
	if flash[side] > 0.0 and int(flash[side] * 30.0) % 2 == 0:
		col = Color(3.0, 3.0, 3.0)
	# 쓰러지면 가라앉으며 흐려져요
	if f.hp <= 0.0:
		var k := minf(1.0, end_t / 0.6) if over else 1.0
		col.a = 1.0 - 0.75 * k
		off.y += 18.0 * k
	if tex:
		# 발밑(at) 기준으로 1.5배. 상대는 좌우를 뒤집어 나를 바라보게
		var s := SHEET_CELL * 1.5
		draw_set_transform(at + off + Vector2(0, bob), 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect_region(tex, Rect2(-s / 2.0, -s, s, s), Rect2(0, 0, SHEET_CELL, SHEET_CELL), col)
		draw_set_transform(Vector2.ZERO)
	else:
		var tc := Color(Data.types.get("types", {}).get(f.type, {}).get("c", "#999999"))
		tc.a = col.a
		draw_circle(at + off + Vector2(0, -40 + bob), 36, tc)
		draw_string(get_theme_default_font(), at + off + Vector2(-30, -36 + bob), "그림 없음", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


func _draw_bar(f: Dictionary, at: Vector2) -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(at, Vector2(160, 40)), Color(1, 1, 1, 0.85))
	var tname: String = Data.types.get("types", {}).get(f.type, {}).get("name", "")
	draw_string(font, at + Vector2(6, 15), "%s [%s]" % [f.name, tname], HORIZONTAL_ALIGNMENT_LEFT, 150, 12, Color("#2b2b2b"))
	var r: float = f.hp / f.max
	var rs: float = f.shown / f.max
	draw_rect(Rect2(at + Vector2(6, 22), Vector2(148, 10)), Color("#555555"))
	# 깎인 만큼 빨간 꼬리가 천천히 따라와요
	draw_rect(Rect2(at + Vector2(6, 22), Vector2(148 * rs, 10)), Color("#ff7675"))
	draw_rect(Rect2(at + Vector2(6, 22), Vector2(148 * r, 10)), Color("#2ecc71") if r > 0.5 else (Color("#f1c40f") if r > 0.2 else Color("#e74c3c")))
