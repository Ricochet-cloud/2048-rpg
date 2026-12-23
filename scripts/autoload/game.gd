extends Node
## 진행 상태와 저장. 입력 키도 여기서 한 번에 정해요.

const SAVE_PATH := "user://save.json"

var flags: Dictionary = {}      # 이야기 진행 표시
var place: String = "dumul_town"
var pos: Vector2i = Vector2i(-1, -1)   # -1 이면 맵의 시작 자리
var gender: String = ""        # "boy" / "girl" (처음 시작할 때 골라요)
var busy := false               # 대화 중에는 못 움직여요
var party: Array = [{"id": "slime64", "stage": 2}]   # 임시 파티 (첫 알을 받으면 바뀌어요)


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


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_F11:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 1, "gender": gender, "flags": flags, "party": party, "place": place, "pos": [pos.x, pos.y]}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var v = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if v is Dictionary:
		flags = v.get("flags", {})
		gender = v.get("gender", "")
		place = v.get("place", place)
		party = v.get("party", party)
		var p: Array = v.get("pos", [-1, -1])
		pos = Vector2i(int(p[0]), int(p[1]))
