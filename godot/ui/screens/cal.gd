# 달력(웹 ui.js calHtml·rainMark, index.html .calRow·.cday·.calSide): 한 줄이 도장 하나까지의 날들이에요.
# 지난날은 번 돈, 오늘은 금빛, 도장 날은 점선 동그라미(찍으면 붉은 도장 테). 마지막 도장 날엔 장마 구름이 칸 모서리에 걸쳐요.
# 풀이는 다음 도장 줄에만(줄마다 같은 말을 되풀이하지 않아요). 어두운 바탕을 눌러도 닫혀요.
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
	var d := Kit.dialog("달력", 760, -1, true)
	var v: VBoxContainer = d.content
	v.add_theme_constant_override("separation", 0)
	Kit.gap(v, 10)   # 제목 아래(h2 margin-bottom)
	if run == null:   # 판 밖에서는 열리지 않지만 혹시 몰라 빈 창
		v.add_child(_close_row(m))
		root.add_child(d.root)
		return root
	var P: Array = core.pays(run)
	var S: Array = C.stages
	var names = core.stampNames(run)
	var G = core.goalInfo(run)
	var start := 1
	var rain_day = C.payments[C.payments.size() - 1].day   # 마지막 도장 날 = 장마가 오는 날(끝없는 갱의 도장은 그 뒤)
	var inc_of := {}
	for x in run.history: inc_of[int(x.day)] = x
	v.add_child(Kit.note("동그라미 날 밤에 금고에서 도장 값을 냅니다."))
	Kit.gap(v, 4)
	for i in P.size():
		var p = P[i]
		var row := Kit.hbox([], 6)   # .calRow: 위아래 6, 칸 사이 6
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
		# .calSide: 왼쪽 10, 12 px, 줄 높이 19
		var side := Kit.vbox([], 0)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line := Kit.rich("[b]" + _esc(nm) + " " + Kit.fmt(p.amount) + "[/b] · " + J.str_(p.day) + "일째" + ((" · " + st) if st != "" else ""), 0.0, 12)
		line.custom_minimum_size.y = 19
		side.add_child(line)
		var side_w: float = 700.0 - (int(p.day) - start + 1) * 52.0 - 10.0   # 창 안쪽 700 − 날 칸들 − 왼쪽 10
		var nt := Kit.note(" · ".join(fx) if is_next else "", maxf(80.0, side_w))
		Kit.line_h(nt, 12, 19)
		nt.custom_minimum_size.y = 19
		side.add_child(nt)
		var sm := MarginContainer.new()
		sm.add_theme_constant_override("margin_left", 10)
		sm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sm.add_child(side)
		row.add_child(sm)
		Kit.gap(v, 6)
		v.add_child(row)
		Kit.gap(v, 6)
		start = int(p.day) + 1
	Kit.gap(v, 12)
	v.add_child(_close_row(m))
	root.add_child(d.root)
	return root

static func _day_cell(run, day: int, i: int, pay_day: int, hx, rain: bool) -> Control:
	var c := DayCell.new()
	c.day = day
	c.past = day < int(run.day)
	c.today = day == int(run.day)
	c.stamp_day = day == pay_day
	c.done = c.stamp_day and i < int(run.stamps)
	c.rain = rain
	c.custom_minimum_size = Vector2(46, 46)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ncol := Kit.SUB
	if c.past: ncol = Color("#6f6880")
	if c.today: ncol = Kit.ACC
	if c.done: ncol = Kit.WARN
	var v := Kit.vbox([], 1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size = Vector2(46, 46)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := Kit.label(str(day), 12, ncol)   # .cday .n: 숫자 글꼴 12
	n.add_theme_font_override("font", Kit.px_font())
	v.add_child(n)
	var inc: Label = null
	if hx != null:
		if J.t(hx.get("collapsed")): inc = Kit.label("쓰러짐", 11, Kit.WARN, true)
		else: inc = Kit.label("+" + Kit.fmt(hx.income), 11, Color("#f2c14e"), true)
	elif c.today:
		inc = Kit.label("오늘", 11, Kit.ACC, true)
	if inc != null: v.add_child(inc)
	for x in v.get_children():
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.custom_minimum_size.x = 46
	c.add_child(v)
	if rain:   # 마지막 도장 날: 장마. 동그라미 바깥 모서리에 걸쳐 숫자를 가리지 않아요(14×12, 위 −5, 오른쪽 −7)
		var r := TextureRect.new()
		r.texture = rain_tex()
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.position = Vector2(46 + 7 - 14, -5)
		r.size = Vector2(14, 12)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(r)
	return c

static var _rain: ImageTexture = null

static func rain_tex() -> ImageTexture:   # 웹 rainMark: 7×6 점 그림(구름과 빗방울)
	if _rain != null: return _rain
	var rows := ["..cc...", ".cCCcc.", "cCcccc.", ".ccccc.", ".d.d.d.", "d.d.d.."]
	var col := {"c": Color("#8a8496"), "C": Color("#a59fb3"), "d": Color("#6f8fb0")}
	var img := Image.create(7, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		for x in 7:
			var ch: String = rows[y][x]
			if col.has(ch): img.set_pixel(x, y, col[ch])
	_rain = ImageTexture.create_from_image(img)
	return _rain

static func _close_row(m) -> Control:
	var h := Kit.hbox([Kit.button("닫기", func(): m.set_look(null), true)])
	h.alignment = BoxContainer.ALIGNMENT_END
	return h

static func _esc(s: String) -> String:   # BBCode 안에 넣을 이름
	return s.replace("[", "[lb]")

# .cday 칸 하나(46×46): 깎은 모서리 돌판(var(--bevel)). 도장 날은 동그라미(점선, 오늘이면 금빛 실선, 찍으면 붉은 3 px 실선)
class DayCell extends Control:
	var day := 0
	var past := false
	var today := false
	var stamp_day := false
	var done := false
	var rain := false

	func _draw() -> void:
		var bg := Color("#26222e")
		var line := Color("#34303f")
		if past:
			bg = Color("#1d1a24"); line = Color("#2a2633")
		if today:
			bg = Color("#3a3220"); line = Kit.ACC
		if not stamp_day:
			Kit.bevel_style(bg, line).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
			return
		var lw := 2.0
		var dashed := true
		line = Kit.ACC if today else Kit.MUTED
		if today: dashed = false
		if done:
			bg = Color(184 / 255.0, 50 / 255.0, 42 / 255.0, 0.12); line = Color("#b8322a"); lw = 3.0; dashed = false
		var c := size / 2.0
		var r := size.x / 2.0
		_disc(c, r - lw, bg)
		# 안쪽 빛과 그늘(둥글게): 위·왼쪽 밝게, 아래·오른쪽 어둡게
		draw_arc(c, r - lw - 1, PI, PI * 1.5, 24, Kit.BEVEL_HI, 2.0, false)
		draw_arc(c, r - lw - 1, 0, PI * 0.5, 24, Kit.BEVEL_LO, 2.0, false)
		if dashed:   # 2 px 점선(점 6, 틈 4 정도)
			var n := 18
			for k in n:
				var a0 := TAU * k / n
				draw_arc(c, r - lw / 2.0, a0, a0 + TAU / n * 0.55, 4, line, lw, false)
		else:
			draw_arc(c, r - lw / 2.0, 0, TAU, 48, line, lw, false)

	func _disc(c: Vector2, r: float, col: Color) -> void:   # 점 모양 원(가로줄로 채워요)
		var ri := int(r)
		for dy in range(-ri, ri + 1):
			var w := floorf(sqrt(maxf(0.0, r * r - dy * dy)))
			draw_rect(Rect2(c.x - w, c.y + dy, w * 2, 1), col)
