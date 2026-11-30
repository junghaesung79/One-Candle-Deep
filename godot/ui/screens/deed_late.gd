# 첫 판: 만화 뒤 곧장 판으로 들어갔으니, 첫 밤 정산 뒤 구 실장이 권리증을 건네요. 첫 도장만 또렷하게(웹 deedLateHtml·deedTake)
extends RefCounted

static func build(m) -> Control:
	var C = m.core
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Kit.BG))
	var d := Kit.dialog("", 640, 150)
	d.content.add_child(Kit.para("중개인 구 실장: \"%s\"" % C.TEXT.firstRun.deedHand, 584, 15, Kit.SUB))
	d.content.add_child(Meta.deedCard(m, 0, true))
	d.content.add_child(Kit.para(String(C.TEXT.firstRun.more), 584, 12, Kit.MUTED))
	var row := Kit.hbox([], 8)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(Kit.button(String(C.TEXT.firstRun.deedTake), func(): deed_take(m), true))
	d.content.add_child(row)
	root.add_child(d.root)
	return root

static func deed_take(m) -> void:
	var run = m.run
	if not J.t(run.get("deedLater")) or J.t(run.get("deedHanded")): return
	run.deedHanded = true
	m.after_action()
