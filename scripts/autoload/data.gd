extends Node
## 게임 데이터(json)를 한 번 읽어 두는 곳. 숫자는 data/ 에서만 바꿔요.

var monsters: Dictionary = {}   # id -> { id, art, grade, type, trait, names, sig }
var grades: Dictionary = {}     # id -> { name, w, evo, dup, pw }
var types: Dictionary = {}      # 타입 이름·색·상성
var skills: Dictionary = {}
var traits: Dictionary = {}
var dialogue: Dictionary = {}


func _ready() -> void:
	var m := load_json("res://data/monsters.json")
	for g in m.get("grades", []):
		grades[g.id] = g
	for mon in m.get("monsters", []):
		monsters[mon.id] = mon
	types = load_json("res://data/types.json")
	skills = load_json("res://data/skills.json")
	traits = load_json("res://data/traits.json")
	dialogue = load_json("res://data/dialogue/r01.json")


func load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("json 을 못 열었어요: %s" % path)
		return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


## 공격 타입 a 가 방어 타입 b 를 칠 때 배수 (유리 1.5, 불리 0.75, 코스믹은 늘 1)
func type_mult(a: String, b: String) -> float:
	if a == "cosmic" or b == "cosmic":
		return 1.0
	var beats: Dictionary = types.get("beats", {})
	if beats.get(a, "") == b:
		return float(types.get("strong", 1.5))
	if beats.get(b, "") == a:
		return float(types.get("weak", 0.75))
	return 1.0


func mon_name(id: String, stage: int = 1) -> String:
	var m: Dictionary = monsters.get(id, {})
	var names: Array = m.get("names", [])
	return names[clampi(stage - 1, 0, names.size() - 1)] if names.size() > 0 else id


func lines(key: String) -> Array:
	return dialogue.get(key, ["…"])
