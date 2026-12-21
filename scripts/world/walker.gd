extends Node2D
## 칸 단위로 걷는 사람(주인공·주민) 공용. 그림이 오기 전까지는 색 네모로 그려요.

const DIRS := {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}
const STEP_TIME := 0.16

@export var body_color := Color("#e9573f")
var grid := Vector2i.ZERO
var facing := "down"
var tile := 32
var moving := false
var _walk_t := 0.0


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
