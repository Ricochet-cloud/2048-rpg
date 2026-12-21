extends Node2D
## 맵 글자 칸을 임시 그림(색 네모)으로 그려요. 진짜 타일 그림이 오면 TileMapLayer 로 바꿀 자리예요.

const WALK := ".,:="   # 걸을 수 있는 칸

var rows: PackedStringArray = []
var tile := 32
var _t := 0.0

var C := {
	"grass": Color("#7ec850"), "grass2": Color("#6fb944"), "path": Color("#d9b77a"), "path2": Color("#c9a467"),
	"tree": Color("#2f7d32"), "tree2": Color("#1f5e24"), "trunk": Color("#6b4423"),
	"water": Color("#4aa3df"), "water2": Color("#8fd0f5"), "bridge": Color("#a0703c"),
	"roof": Color("#c0504d"), "roof_lab": Color("#5b7fc7"), "roof_shop": Color("#e39b3b"), "roof_shrine": Color("#7a5bb0"),
	"wall": Color("#f1e3c6"), "door": Color("#5a3a1e"), "stone": Color("#9aa3ab"), "sign": Color("#b07a3c"),
	"flower": Color("#ff8fb1"), "flower2": Color("#ffe066"),
}


func setup(map_rows: PackedStringArray, tile_size: int) -> void:
	rows = map_rows
	tile = tile_size
	queue_redraw()


func size_px() -> Vector2i:
	return Vector2i(rows[0].length() * tile, rows.size() * tile) if rows.size() > 0 else Vector2i.ZERO


func cell(p: Vector2i) -> String:
	if p.y < 0 or p.y >= rows.size() or p.x < 0 or p.x >= rows[p.y].length():
		return "T"
	return rows[p.y][p.x]


func walkable(p: Vector2i) -> bool:
	return WALK.contains(cell(p))


func _process(delta: float) -> void:
	_t += delta
	if int(_t * 2.0) != int((_t - delta) * 2.0):   # 물결은 0.5초마다 한 번 다시 그려요
		queue_redraw()


func _draw() -> void:
	for y in rows.size():
		for x in rows[y].length():
			_draw_cell(x, y, rows[y][x])


func _draw_cell(x: int, y: int, ch: String) -> void:
	var r := Rect2(x * tile, y * tile, tile, tile)
	var checker := (x + y) % 2 == 0
	# 바닥
	match ch:
		":", "N":
			draw_rect(r, C.path if checker else C.path2)
		"~":
			draw_rect(r, C.water)
			var off := (int(_t * 2.0) + x) % 2 * 8
			draw_rect(Rect2(r.position + Vector2(4 + off, 10), Vector2(10, 3)), C.water2)
			draw_rect(Rect2(r.position + Vector2(18 - off, 22), Vector2(8, 3)), C.water2)
		"=":
			draw_rect(r, C.water)
			for i in 4:
				draw_rect(Rect2(r.position + Vector2(0, i * 8 + 1), Vector2(tile, 6)), C.bridge)
		_:
			draw_rect(r, C.grass if checker else C.grass2)
	# 위에 올라가는 것
	match ch:
		",":
			draw_rect(Rect2(r.position + Vector2(7, 8), Vector2(5, 5)), C.flower)
			draw_rect(Rect2(r.position + Vector2(20, 18), Vector2(5, 5)), C.flower2)
		"T":
			draw_rect(Rect2(r.position + Vector2(13, 20), Vector2(6, 12)), C.trunk)
			draw_circle(r.position + Vector2(16, 13), 13, C.tree2)
			draw_circle(r.position + Vector2(15, 11), 10, C.tree)
		"R":
			var roof: Color = C.roof
			var below := cell(Vector2i(x, y + 1))
			if below == "L":
				roof = C.roof_lab
			elif below == "S":
				roof = C.roof_shop
			elif below == "G":
				roof = C.roof_shrine
			draw_rect(r, roof)
			draw_rect(Rect2(r.position + Vector2(0, tile - 5), Vector2(tile, 5)), roof.darkened(0.3))
		"H", "L", "S", "G":
			draw_rect(r, C.wall)
			draw_rect(Rect2(r.position + Vector2(8, 8), Vector2(16, 12)), Color("#8ecae6"))
			draw_rect(Rect2(r.position + Vector2(8, 8), Vector2(16, 12)), Color("#5a3a1e"), false, 2.0)
		"D":
			draw_rect(r, C.wall)
			draw_rect(Rect2(r.position + Vector2(6, 4), Vector2(20, 28)), C.door)
			draw_circle(r.position + Vector2(21, 19), 2, Color("#f2c94c"))
		"W":
			draw_circle(r.position + Vector2(16, 17), 14, C.stone)
			draw_circle(r.position + Vector2(16, 17), 10, C.water)
			draw_circle(r.position + Vector2(16, 14 - (int(_t * 2.0) % 2) * 2), 3, C.water2)
		"P":
			draw_rect(Rect2(r.position + Vector2(14, 16), Vector2(4, 14)), C.trunk)
			draw_rect(Rect2(r.position + Vector2(5, 5), Vector2(22, 13)), C.sign)
			draw_rect(Rect2(r.position + Vector2(8, 9), Vector2(16, 2)), C.trunk)
			draw_rect(Rect2(r.position + Vector2(8, 13), Vector2(12, 2)), C.trunk)
		"N":
			draw_rect(Rect2(r.position + Vector2(0, 0), Vector2(tile, 6)), C.trunk)
