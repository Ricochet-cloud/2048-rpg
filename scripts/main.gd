extends Node
## 시작 장면. 지금은 바로 두물 마을로 들어가요 (타이틀 화면은 나중에).

func _ready() -> void:
	var w = preload("res://scenes/world/world.tscn").instantiate()
	w.map_id = Game.place
	add_child(w)
