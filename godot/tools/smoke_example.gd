# 화면 흐름 연기 시험의 예. 복사해서 고쳐 쓰고, 다 쓰면 지워요.
# 실행: cd godot && godot --headless --script res://tools/smoke_example.gd
extends SceneTree
var m
var step := 0
func _initialize():
	m = load("res://ui/main.tscn").instantiate()
	root.add_child(m)
func _process(_d):
	step += 1
	if step == 2:
		print("scene: ", m.scene_name())
		m.start_new_run(false)
	elif step == 3:
		print("phase: ", m.run.phase, " scene: ", m.scene_name())
		m.core.chooseGift(m.run, -1); m.core.startDay(m.run); m.after_action()
	elif step == 4:
		print("phase: ", m.run.phase, " scene: ", m.scene_name())
		m.core.debugEndDay(m.run); m.after_action()
	elif step == 5:
		print("phase: ", m.run.phase, " scene: ", m.scene_name())
		return true
	return false
