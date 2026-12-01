# 첫 판: 만화 뒤 곧장 판으로 들어갔으니, 첫 밤 정산 뒤 구 실장이 권리증을 건네요. 첫 도장만 또렷하게(웹 deedLateHtml·deedTake).
# 밤 장면이라 날짜 줄 아래 가운데(웹 #stage.page). 키: Enter 받기(웹 상점 장면의 Enter).
extends RefCounted

const U = preload("res://ui/screens/settle.gd")
const PAY = preload("res://ui/screens/payment.gd")

static func build(m) -> Control:
	var C = m.core
	var dl := U.scene_dialog("", 640, true, Color("#14121a"))
	var c: VBoxContainer = dl.content
	c.add_child(U.quote("중개인 구 실장: \"" + str(C.TEXT.firstRun.deedHand) + "\""))
	c.add_child(PAY.deed_card(m, 0, false, true, false, U.now()))
	c.add_child(U.gap(0, 2))
	c.add_child(U.note(String(C.TEXT.firstRun.more)))
	c.add_child(U.gap(0, 6))
	c.add_child(U.right_row([Kit.button(String(C.TEXT.firstRun.deedTake), func(): deed_take(m), true)]))
	dl.root.add_child(U.keys(m, func(e: InputEventKey):
		if e.echo or not (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER): return false
		deed_take(m)
		return true))
	return dl.root

static func deed_take(m) -> void:
	var run = m.run
	if not J.t(run.get("deedLater")) or J.t(run.get("deedHanded")): return
	run.deedHanded = true
	m.after_action()
