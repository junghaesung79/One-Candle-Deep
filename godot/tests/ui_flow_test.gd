# 화면 흐름 시험: 봇이 계약을 끝까지 두는 동안 단계마다 화면을 다시 그려, 모든 장면·보기 창이 오류 없이 만들어지는지 봐요.
# 실행: cd godot && godot --headless --script res://tests/ui_flow_test.gd
extends SceneTree
var m
var steps := 0
func _initialize():
	m = load("res://ui/main.tscn").instantiate()
	root.add_child(m)
func _process(_d):
	var seen := {}
	for spec in [["normal", 1], ["greedy", 2], ["cautious", 3]]:
		var r = Bot.playRun(m.core, spec[1], {"policy": spec[0], "trace": func(run):
			m.run = run
			m.ui.title = false
			m.refresh()
			seen[m.scene_name()] = true
			steps += 1
			if steps % 7 == 0:
				for lk in ["cal", "bag", "pause", "guide", "codex", "settings"]:
					m.ui.look = lk
					m.refresh()
				m.ui.look = null
		})
		m.run = r.run
		m.refresh()
		seen[m.scene_name()] = true
	print("UI_FLOW steps ", steps, " scenes ", seen.keys())
	m.run = null
	m.go_title()
	return true
