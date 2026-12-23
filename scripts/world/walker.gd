extends Node2D
## 칸 단위로 걷는 사람(주인공·주민) 공용. sheet 그림(한 칸 40x48, 줄 = 아래·왼·오른·위)이 있으면 그걸로, 없으면 색 네모로 그려요.

const DIRS := {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}
const STEP_TIME := 0.16

@export var body_color := Color("#e9573f")
var grid := Vector2i.ZERO
var facing := "down"
var tile := 32
var moving := false
var _walk_t := 0.0
var sheet: Texture2D
const CELL := Vector2(40, 48)
const ROW := {"down": 0, "left": 1, "right": 2, "up": 3}


## 그림 이름(assets/art/chars/<이름>.png)으로 모습 정하기
func use_art(art_name: String) -> void:
	var p := "res://assets/art/chars/%s.png" % art_name
	sheet = load(p) if ResourceLoader.exists(p) else null
	queue_redraw()


func place_at(p: Vector2i, size: int) -> void:
	tile = size
	grid = p
	position = Vector2(p * tile) + Vector2(tile / 2.0, tile / 2.0)
	queue_redraw()


func face(dir: String) -> void:
	facing = dir
	queue_redraw()


func front() -> Vector2i:
	return grid + DIRS[facing]


func step_to(p: Vector2i) -> void:
	moving = true
	grid = p
	var tw := create_tween()
	tw.tween_property(self, "position", Vector2(p * tile) + Vector2(tile / 2.0, tile / 2.0), STEP_TIME)
	await tw.finished
	moving = false


func _process(delta: float) -> void:
	if moving:
		_walk_t += delta
		queue_redraw()
	elif _walk_t != 0.0:
		_walk_t = 0.0
		queue_redraw()


func _draw() -> void:
	if sheet:
		_draw_sheet()
		return
	var bob := -2.0 if moving and int(_walk_t * 12.0) % 2 == 0 else 0.0
	# 그림자
	draw_circle(Vector2(0, 12), 9, Color(0, 0, 0, 0.25))
	# 몸 (32x48 사람 칸 자리)
	draw_rect(Rect2(-9, -10 + bob, 18, 20), body_color)
	draw_rect(Rect2(-9, -10 + bob, 18, 20), body_color.darkened(0.45), false, 2.0)
	# 머리
	draw_circle(Vector2(0, -18 + bob), 9, Color("#ffd9b3"))
	draw_arc(Vector2(0, -18 + bob), 9, 0, TAU, 20, Color("#5a3a1e"), 2.0)
	# 바라보는 쪽 눈
	var eye := Color("#2b2b2b")
	match facing:
		"down":
			draw_rect(Rect2(-5, -19 + bob, 3, 3), eye)
			draw_rect(Rect2(2, -19 + bob, 3, 3), eye)
		"left":
			draw_rect(Rect2(-6, -19 + bob, 3, 3), eye)
		"right":
			draw_rect(Rect2(3, -19 + bob, 3, 3), eye)
		"up":
			draw_rect(Rect2(-8, -26 + bob, 16, 5), Color("#5a3a1e"))


func _draw_sheet() -> void:
	var cols := int(sheet.get_width() / CELL.x)
	var col := 0
	if moving:
		var step := int(_walk_t * 8.0)
		col = step % cols if cols >= 4 else [1, 0, 2, 0][step % 4]
	draw_circle(Vector2(0, 13), 9, Color(0, 0, 0, 0.22))
	var src := Rect2(Vector2(col, ROW.get(facing, 0)) * CELL, CELL)
	# 발끝이 칸 아래쪽에 닿게
	draw_texture_rect_region(sheet, Rect2(Vector2(-CELL.x / 2.0, tile / 2.0 - CELL.y), CELL), src)
