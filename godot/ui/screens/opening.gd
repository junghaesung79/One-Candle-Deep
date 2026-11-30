# 오프닝 3컷 만화(웹 openingHtml·openingNext·openingEnd, R52, 02 6.12). 그림 없이 어두운 칸과 글귀만.
# 첫 판: 만화 뒤 곧장 지하 1층으로, 권리증은 첫 밤에(reviews/16).
extends RefCounted

static func build(m) -> Control:
	var k := int(J.or2(m.ui.get("opening"), 0))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Kit.INK))
	var panels := Kit.hbox([], 16)
	var ops: Array = m.core.TEXT.opening
	for i in ops.size():
		var o = ops[i]
		var on := i <= k
		var col := Kit.vbox([], 8)
		col.custom_minimum_size.x = 312
		var cv := Panel.new()
		cv.custom_minimum_size = Vector2(312, 234)
		cv.add_theme_stylebox_override("panel", Kit.box(Color("#14121a"), Kit.PANEL_LINE, 3))
		col.add_child(cv)
		var cap := Control.new()
		cap.custom_minimum_size = Vector2(312, 72)
		if on:
			var txt: String
			if J.t(o.get("who")): txt = "[color=#ffd25a][b]%s[/b][/color]: \"%s\"" % [o.who, o.cap]
			else: txt = String(o.cap)
			var r := Kit.rich(txt, 312, 15)
			cap.add_child(r)
		col.add_child(cap)
		col.modulate.a = 1.0 if on else 0.12
		panels.add_child(col)
	var row := Kit.hbox([], 8)
	row.add_child(Kit.button("건너뛰기", func(): opening_end(m)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(Kit.button("시작하기" if k >= 2 else "다음", func(): opening_next(m), true))
	var v := Kit.vbox([panels, row], 10)
	v.custom_minimum_size.x = 968
	v.position = Vector2((1280 - 968) / 2.0, 175)
	root.add_child(v)
	return root

static func opening_next(m) -> void:
	if m.ui.get("opening") == null: return
	if int(m.ui.opening) >= 2: opening_end(m)
	else:
		m.ui.opening = int(m.ui.opening) + 1
		m.refresh()

static func opening_end(m) -> void:
	var first := not J.t(m.settings.get("openingSeen"))
	m.ui.opening = null
	if first:
		m.settings.openingSeen = true
		m.save_settings()
	var run = m.run
	if first and run != null and J.t(run.get("tutorial")) and run.phase == "deed" and J.eq(run.day, 1) and not m.ui.title:   # 첫 판은 만화 뒤 곧장 지하 1층. 권리증은 첫 밤에
		run.deedLater = true
		m.begin_day()
		return
	m.refresh()
