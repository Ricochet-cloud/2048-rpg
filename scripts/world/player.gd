extends "res://scripts/world/walker.gd"
## 주인공. 방향키(또는 화면 패드)를 누르는 동안 한 칸씩 걸어요.

signal interact(target: Vector2i)
signal stepped(p: Vector2i)

var world   # world.gd (걸을 수 있는지 물어볼 곳)


func _process(delta: float) -> void:
	super._process(delta)
	if moving or Game.busy:
		return
	var dir := ""
	for d in ["up", "down", "left", "right"]:
		if Input.is_action_pressed("move_" + d):
			dir = d
			break
	if dir != "":
		var turned := dir != facing
		face(dir)
		var to := front()
		if world.can_walk(to) and not (turned and Input.is_action_just_pressed("move_" + dir)):
			await step_to(to)
			stepped.emit(grid)


func _unhandled_input(event: InputEvent) -> void:
	if moving or Game.busy:
		return
	if event.is_action_pressed("accept"):
		get_viewport().set_input_as_handled()
		interact.emit(front())
