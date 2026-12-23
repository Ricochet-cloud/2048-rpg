extends Node2D
## 맵 글자 칸을 타일 그림(assets/art/tiles/town.png, 32px 8x7)으로 그려요.
## 건물·샘·표지판·북문은 칸 위에 큰 그림을 한 장씩 얹어요. 그림이 없으면 색 네모로 그려요.

const WALK := ".,:="   # 걸을 수 있는 칸

var rows: PackedStringArray = []
var tile := 32
var _t := 0.0
var atlas: Texture2D
var big: Dictionary = {}   # 건물 등 큰 그림
const ART := "res://assets/art/"
const BUILDING := {"H": "house", "L": "lab", "S": "shop", "G": "shrine"}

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
	atlas = _tex("tiles/town.png")
	for k in ["house", "lab", "shop", "shrine", "well", "sign", "gate"]:
		big[k] = _tex("town/%s.png" % k)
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


func _tex(p: String) -> Texture2D:
	return load(ART + p) if ResourceLoader.exists(ART + p) else null


func _draw() -> void:
	for y in rows.size():
		for x in rows[y].length():
			if atlas:
				_draw_tile(x, y, rows[y][x])
			else:
				_draw_cell(x, y, rows[y][x])
	if atlas:
		for y in rows.size():
			for x in rows[y].length():
				_draw_big(x, y, rows[y][x])


## 타일 그림 한 칸 (tx, ty = 그림판의 칸 자리)
func _put(x: int, y: int, tx: int, ty: int, rot := 0.0) -> void:
	var src := Rect2(tx * 32, ty * 32, 32, 32)
	if rot == 0.0:
		draw_texture_rect_region(atlas, Rect2(x * tile, y * tile, tile, tile), src)
	else:
		var c := Vector2(x * tile + tile / 2.0, y * tile + tile / 2.0)
		draw_set_transform(c, rot)
		draw_texture_rect_region(atlas, Rect2(-tile / 2.0, -tile / 2.0, tile, tile), src)
		draw_set_transform(Vector2.ZERO)


func _is_path(p: Vector2i) -> bool:
	return ":N=D".contains(cell(p))


func _is_water(p: Vector2i) -> bool:
	return "~=".contains(cell(p))


func _draw_tile(x: int, y: int, ch: String) -> void:
	var h := (x * 7 + y * 13) % 4   # 같은 풀도 칸마다 조금씩 다르게
	var p := Vector2i(x, y)
	var frame := int(_t * 2.0) % 2
	match ch:
		":", "N":
			var up := not _is_path(p + Vector2i.UP)
			var down := not _is_path(p + Vector2i.DOWN)
			var left := not _is_path(p + Vector2i.LEFT)
			var right := not _is_path(p + Vector2i.RIGHT)
			if up and left:
				_put(x, y, 6, 1)
			elif up and right:
				_put(x, y, 7, 1)
			elif up:
				_put(x, y, 2, 1)
			elif down:
				_put(x, y, 3, 1)
			elif left:
				_put(x, y, 4, 1)
			elif right:
				_put(x, y, 5, 1)
			else:
				_put(x, y, h % 2, 1)
		"~":
			if not _is_water(p + Vector2i.UP) and y > 0:
				_put(x, y, 2 + (frame + x) % 2, 3)
			else:
				_put(x, y, (frame + x) % 2, 3)
		"=":
			_put(x, y, (frame + x) % 2, 3)
			_put(x, y, 0, 4, PI / 2.0)
		"T":
			_put(x, y, h % 2, 5)
		",":
			_put(x, y, 4 + h, 0)
		_:
			_put(x, y, h, 0)


## 큰 그림: 건물은 지붕(R) 왼쪽 위 칸에서 한 번만 그려요
func _draw_big(x: int, y: int, ch: String) -> void:
	var r := Rect2(x * tile, y * tile, tile, tile)
	match ch:
		"R":
			if cell(Vector2i(x - 1, y)) == "R" or cell(Vector2i(x, y - 1)) == "R":
				return
			var w := 0
			while cell(Vector2i(x + w, y)) == "R":
				w += 1
			var hgt := 0
			while "RHLSGD".contains(cell(Vector2i(x, y + hgt))):
				hgt += 1
			var kind: String = BUILDING.get(cell(Vector2i(x, y + 1)), "house")
			var tex: Texture2D = big.get(kind)
			if tex:
				var bottom := (y + hgt) * tile + 6
				var cx := (x + w / 2.0) * tile
				draw_texture(tex, Vector2(cx - tex.get_width() / 2.0, bottom - tex.get_height()))
		"W":
			_draw_at_feet(big.get("well"), r)
		"P":
			_draw_at_feet(big.get("sign"), r)
		"N":
			if cell(Vector2i(x - 1, y)) != "N" and big.get("gate"):
				var g: Texture2D = big.gate
				var gw := 84.0
				var gh := gw * g.get_height() / g.get_width()
				draw_texture_rect(g, Rect2(x * tile + tile - gw / 2.0, tile + 10 - gh, gw, gh), false)


func _draw_at_feet(tex: Texture2D, r: Rect2) -> void:
	if tex:
		draw_texture(tex, Vector2(r.position.x + (tile - tex.get_width()) / 2.0, r.end.y + 2 - tex.get_height()))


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
