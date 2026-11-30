# 가방(웹 ui.js bagHtml): 표지판, 오늘 갱 상태·변덕·주문(v2.1), 가진 도구.
# 웹 가방은 도구만 적어요. 여기서는 소모품·유물이 있으면 같은 꼴로 한 줄씩 더 적어요(없으면 그 머리도 없음).
extends RefCounted

static func build(m) -> Control:
	var run = m.run
	var core = m.core
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.75)))
	var dl := Kit.dialog("가방", 620)
	var v: VBoxContainer = dl.content
	v.add_theme_constant_override("separation", 0)
	_gap(v, 10)
	if run != null:
		var d = run.get("d")
		var f = d.get("floor") if d != null else null
		if f != null and core.RULES.has(f.rule):
			var R = core.RULES[f.rule]
			v.add_child(_h3("표지판"))
			v.add_child(Kit.rich("[b]" + _esc(String(R.name)) + "[/b] · " + _esc(String(R.sign)), 564, 14))
			v.add_child(Kit.para(String(R.help), 564, 12, Kit.MUTED))
		if J.t(run.get("gang")):
			v.add_child(_h3("오늘 갱 상태"))
			v.add_child(Kit.para(String(run.gang.name) + " · " + String(run.gang.desc), 564, 14))
		if d != null and d.get("mutations") != null and d.mutations.size():
			v.add_child(_h3("오늘 광산 변덕"))
			for mu in d.mutations:
				var M = core.MUTATIONS[mu]
				v.add_child(Kit.para(String(M.name) + " · " + String(M.today), 564, 14))
		if J.t(run.get("order")):
			var O = core.ORDER_BY_ID[run.order.id]
			v.add_child(_h3("주문"))
			v.add_child(Kit.para(String(O.text) + " (" + str(mini(int(run.order.prog), int(O.goal))) + "/" + str(O.goal) + ")", 564, 14))
		v.add_child(_h3("가진 도구"))
		if run.owned.size():
			for id in run.owned:
				var t = core.TOOL_BY_ID[id]
				v.add_child(_item(String(t.name), String(t.get("desc", ""))))
		else:
			v.add_child(Kit.para("없습니다", 0.0, 12, Kit.MUTED))
		var cons: Array = J.or2(run.get("consumables"), [])
		if cons.size():
			v.add_child(_h3("소모품"))
			for e in cons:
				var k = core.CONS_BY_ID[e.id]
				v.add_child(_item(String(k.name) + " ×" + str(e.n), String(k.get("desc", ""))))
		var keeps: Array = J.or2(run.get("keeps"), [])
		if keeps.size():
			v.add_child(_h3("유물"))
			for id in keeps:
				var K = core.KEEP_BY_ID[id]
				v.add_child(_item(String(K.name), String(K.get("desc", ""))))
	_gap(v, 12)
	var foot := Kit.hbox([Kit.button("닫기", func(): m.set_look(null), true)])
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(foot)
	root.add_child(dl.root)
	dl.frame.resized.connect(func(): dl.frame.position = ((Vector2(1280, 720) - dl.frame.size) / 2.0).floor())
	return root

static func _item(name: String, desc: String) -> Control:   # 굵은 이름 + 흐린 풀이(14 / 12)
	var r := Kit.rich("[b]" + _esc(name) + "[/b] [color=#a59fb3][font_size=12]" + _esc(desc) + "[/font_size][/color]", 564, 14)
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_top", 3)
	mc.add_theme_constant_override("margin_bottom", 3)
	mc.add_child(r)
	return mc

static func _h3(text: String) -> Control:   # .dlg h3: 위 8, 아래 4
	var v := Kit.vbox([], 0)
	_gap(v, 8)
	v.add_child(Kit.label(text, 14, Kit.MUTED, true))
	_gap(v, 4)
	return v

static func _gap(v: Control, h: int) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)

static func _esc(s: String) -> String:
	return s.replace("[", "[lb]")
