extends RefCounted
## 2048 퍼즐 규칙만 (그림 없음). 판 = 16칸 배열, 0 은 빈칸. 새 타일은 생기지 않아요 (결투장 규칙).

const N := 4
const DIRS := ["up", "down", "left", "right"]


## 한 방향으로 밀기. 돌려주는 값: { cells, moved, merges(합친 횟수), made(만든 숫자들) }
static func slide(cells: Array, dir: String) -> Dictionary:
	var out := cells.duplicate()
	var moved := false
	var merges := 0
	var made: Array = []
	for line in N:
		var idx: Array = []
		for k in N:
			match dir:
				"left": idx.append(line * N + k)
				"right": idx.append(line * N + (N - 1 - k))
				"up": idx.append(k * N + line)
				"down": idx.append((N - 1 - k) * N + line)
		var vals: Array = []
		for i in idx:
			if out[i] != 0:
				vals.append(out[i])
		var merged: Array = []
		var j := 0
		while j < vals.size():
			if j + 1 < vals.size() and vals[j] == vals[j + 1]:
				merged.append(vals[j] * 2)
				made.append(vals[j] * 2)
				merges += 1
				j += 2
			else:
				merged.append(vals[j])
				j += 1
		while merged.size() < N:
			merged.append(0)
		for k in N:
			if out[idx[k]] != merged[k]:
				moved = true
			out[idx[k]] = merged[k]
	return {"cells": out, "moved": moved, "merges": merges, "made": made}


static func has_tile(cells: Array, target: int) -> bool:
	for v in cells:
		if v >= target:
			return true
	return false


## 목표 타일을 만드는 최소 수 (max_depth 안에 못 만들면 -1). 너비 우선 탐색
static func min_moves(cells: Array, target: int, max_depth: int = 7) -> int:
	if has_tile(cells, target):
		return 0
	var seen := {str(cells): true}
	var frontier: Array = [cells]
	for depth in range(1, max_depth + 1):
		var next: Array = []
		for c in frontier:
			for d in DIRS:
				var r := slide(c, d)
				if not r.moved:
					continue
				if has_tile(r.cells, target):
					return depth
				var key := str(r.cells)
				if not seen.has(key):
					seen[key] = true
					next.append(r.cells)
		frontier = next
	return -1


## 목표 숫자를 쪼개 흩어 놓은 판을 만들어요. 최소 수가 min_m~max_m 인 판만 써요
static func make_puzzle(target: int, rng: RandomNumberGenerator, min_m := 2, max_m := 6) -> Dictionary:
	for attempt in 200:
		var parts: Array = [target]
		var want := rng.randi_range(3, 6)
		while parts.size() < want:
			parts.sort()
			var big: int = parts.pop_back()
			if big <= 2:
				parts.append(big)
				break
			parts.append(big / 2)
			parts.append(big / 2)
		var cells: Array = []
		cells.resize(N * N)
		cells.fill(0)
		var spots := range(N * N)
		for i in range(spots.size() - 1, 0, -1):
			var k := rng.randi_range(0, i)
			var t = spots[i]
			spots[i] = spots[k]
			spots[k] = t
		for i in parts.size():
			cells[spots[i]] = parts[i]
		var m := min_moves(cells, target, max_m)
		if m >= min_m:
			return {"cells": cells, "min": m}
	# 못 찾으면 두 칸 띄운 쉬운 판
	var easy: Array = []
	easy.resize(N * N)
	easy.fill(0)
	easy[0] = target / 2
	easy[3] = target / 2
	return {"cells": easy, "min": 1}


## 그림용: 밀 때 타일이 어디서 어디로 가는지. [[from, to, 값], ...] 와 합쳐진 칸 목록
static func slide_moves(cells: Array, dir: String) -> Dictionary:
	var moves: Array = []
	var merged_at: Array = []
	for line in N:
		var idx: Array = []
		for k in N:
			match dir:
				"left": idx.append(line * N + k)
				"right": idx.append(line * N + (N - 1 - k))
				"up": idx.append(k * N + line)
				"down": idx.append((N - 1 - k) * N + line)
		var dest := 0
		var last_v := 0
		var last_open := false   # 바로 앞 칸이 아직 합칠 수 있는지
		for k in N:
			var v: int = cells[idx[k]]
			if v == 0:
				continue
			if last_open and v == last_v:
				moves.append([idx[k], idx[dest - 1], v])
				merged_at.append(idx[dest - 1])
				last_open = false
			else:
				moves.append([idx[k], idx[dest], v])
				last_v = v
				last_open = true
				dest += 1
	return {"moves": moves, "merged": merged_at}
