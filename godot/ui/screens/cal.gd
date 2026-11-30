# 달력(웹 ui.js calHtml): 한 줄이 도장 하나까지의 날들이에요. 지난날은 번 돈, 오늘은 금빛, 도장 날은 동그라미(찍으면 붉은 도장).
# 풀이는 다음 도장 줄에만(줄마다 같은 말을 되풀이하지 않아요). 어두운 바탕을 눌러도 닫혀요.
# 장마 비구름 그림은 자리만(작은 사각형).
extends RefCounted

static func build(m) -> Control:
	var run = m.run
	var core = m.core
	var C = core.CONFIG
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := Kit.dim()
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: m.set_look(null))
	root.add_child(dim)
	var d := Kit.dialog("달력", 760)
	var v: VBoxContainer = d.content
	v.add_theme_constant_override("separation", 0)
	_gap(v, 10)   # 제목 아래(h2 margin-bottom)
	if run == null:   # 판 밖에서는 열리지 않지만 혹시 몰라 빈 창
		v.add_child(_close_row(m))
		root.add_child(d.root)
		_center(d.frame)
		return root
	var P: Array = core.pays(run)
	var S: Array = C.stages
	var names = core.stampNames(run)
	var G = core.goalInfo(run)
	var start := 1
	var rain_day = C.payments[C.payments.size() - 1].day   # 마지막 도장 날 = 장마가 오는 날(끝없는 갱의 도장은 그 뒤)
	var inc_of := {}
	for x in run.history: inc_of[int(x.day)] = x
	var note := Kit.para("동그라미 날 밤에 금고에서 도장 값을 냅니다.", 0.0, 12, Kit.MUTED)
	v.add_child(note)
	_gap(v, 4)
	for i in P.size():
		var p = P[i]
		var row := Kit.hbox([], 6)
		for day in range(start, int(p.day) + 1):
			row.add_child(_day_cell(run, day, i, int(p.day), inc_of.get(day), J.eq(day, rain_day)))
		var a = S[mini(i, S.size() - 1)]
		var bb = S[mini(i + 1, S.size() - 1)]
		var fx := []
		var is_next: bool = i == int(run.stamps)
		if i == P.size() - 1: fx.append("금고에 남은 돈이 이번 계약 점수입니다")
		else:
			if not J.eq(bb.valueMul, a.valueMul): fx.append("다음 날부터 캔 값이 ×" + J.str_(bb.valueMul) + "로 오릅니다")
			if bb.rowShift > a.rowShift: fx.append("다음 날부터 갱이 한 층 깊어집니다")
			if J.t(C.features.get("stampReward")): fx.append("도장 선물을 하나 고릅니다")
		var chunks = C.get("chunks")
		var ck = null
		if chunks is Dictionary: ck = chunks.get(J.k(p.day), chunks.get(int(p.day)))
		if ck != null: fx.append("그날 지하 " + J.str_(ck.depth) + "층에 큰 덩이가 묻힙니다")
		var st := ""
		if i < int(run.stamps): st = "[color=#a59fb3]찍었습니다[/color]"   # 지난 일은 흐리게. 빨강은 '모자랍니다' 경고에만
		elif G != null and J.eq(G.day, p.day):
			st = ("[color=#e5484d]" + Kit.fmt(G.left) + " 모자랍니다[/color]") if G.left > 0 else "[color=#ffd25a]채웠습니다[/color]"
		var nm: String = String(names[i]) if i < names.size() and names[i] != null else "도장 " + str(i + 1)
		var side := Kit.vbox([], 0)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line := Kit.rich("[b]" + _esc(nm) + " " + Kit.fmt(p.amount) + "[/b] · " + J.str_(p.day) + "일째" + ((" · " + st) if st != "" else ""), 0.0, 12)
		side.add_child(line)
		var nt := Kit.para(" · ".join(fx) if is_next else "", 0.0, 12, Kit.MUTED)
		side.add_child(nt)
		var sm := MarginContainer.new()
		sm.add_theme_constant_override("margin_left", 10)
		sm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sm.add_child(side)
		row.add_child(sm)
		_gap(v, 6)
		v.add_child(row)
		_gap(v, 6)
		start = int(p.day) + 1
	_gap(v, 12)
	v.add_child(_close_row(m))
	root.add_child(d.root)
	_center(d.frame)
	return root

# .cday 칸 하나(46×46). 지난날·오늘·도장 날(동그라미)·찍은 날(붉은 테)
static func _day_cell(run, day: int, i: int, pay_day: int, hx, rain: bool) -> Control:
	var past: bool = day < int(run.day)
	var today: bool = day == int(run.day)
	var sd: bool = day == pay_day
	var done: bool = sd and i < int(run.stamps)
	var bg := Color("#26222e")
	var line := Color("#34303f")
	var lw := 2
	var ncol := Kit.SUB
	if past:
		bg = Color("#1d1a24"); line = Color("#2a2633"); ncol = Color("#6f6880")
	if today:
		bg = Color("#3a3220"); line = Kit.ACC; ncol = Kit.ACC
	if sd:
		line = Kit.ACC if today else Kit.MUTED
	if done:
		line = Color("#b8322a"); lw = 3; bg = Color(184 / 255.0, 50 / 255.0, 42 / 255.0, 0.12); ncol = Kit.WARN
	var p := Panel.new()
	p.custom_minimum_size = Vector2(46, 46)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = line
	s.set_border_width_all(lw)
	if sd: s.set_corner_radius_all(23)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := Kit.vbox([], 1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = Vector2(0, 0)
	v.size = Vector2(46, 46)
	var n := Kit.label(str(day), 12, ncol)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var inc: Label = null
	if hx != null:
		if J.t(hx.get("collapsed")): inc = Kit.label("쓰러짐", 11, Kit.WARN, true)
		else: inc = Kit.label("+" + Kit.fmt(hx.income), 11, Color("#f2c14e"), true)
	elif today:
		inc = Kit.label("오늘", 11, Kit.ACC, true)
	if inc != null:
		inc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(inc)
	for c in v.get_children(): c.custom_minimum_size.x = 46
	p.add_child(v)
	if rain:   # 장마 표시: 칸 구석에 겹쳐 그려 칸 크기는 그대로(그림 자리)
		var r := ColorRect.new()
		r.color = Color("#6f8fb0")
		r.position = Vector2(46 - 7, -5)
		r.size = Vector2(14, 12)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.tooltip_text = "장마"
		p.add_child(r)
	return p

static func _close_row(m) -> Control:
	var h := Kit.hbox([Kit.button("닫기", func(): m.set_look(null), true)])
	h.alignment = BoxContainer.ALIGNMENT_END
	return h

static func _gap(v: Control, h: int) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)

static func _esc(s: String) -> String:   # BBCode 안에 넣을 이름
	return s.replace("[", "[lb]")

static func _center(frame: Control) -> void:   # 웹 .dlg: 화면 한가운데
	frame.resized.connect(func(): frame.position = ((Vector2(1280, 720) - frame.size) / 2.0).floor())
