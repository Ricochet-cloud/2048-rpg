extends Node
## 진행 상태와 저장. 입력 키도 여기서 한 번에 정해요.

const SAVE_PATH := "user://save.json"

var flags: Dictionary = {}      # 이야기 진행 표시
var place: String = "dumul_town"
var pos: Vector2i = Vector2i(-1, -1)   # -1 이면 맵의 시작 자리
var busy := false               # 대화 중에는 못 움직여요


func _ready() -> void:
	_setup_input()
	load_game()


func _setup_input() -> void:
	var keys := {
		"move_up": [KEY_UP, KEY_W], "move_down": [KEY_DOWN, KEY_S],
		"move_left": [KEY_LEFT, KEY_A], "move_right": [KEY_RIGHT, KEY_D],
		"accept": [KEY_Z, KEY_ENTER, KEY_SPACE], "cancel": [KEY_X, KEY_ESCAPE],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 1, "flags": flags, "place": place, "pos": [pos.x, pos.y]}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var v = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if v is Dictionary:
		flags = v.get("flags", {})
		place = v.get("place", place)
		var p: Array = v.get("pos", [-1, -1])
		pos = Vector2i(int(p[0]), int(p[1]))
