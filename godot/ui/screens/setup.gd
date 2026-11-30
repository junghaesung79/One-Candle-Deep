# 판 준비(웹 setupHtml·setupGrade·deedGo, reviews/18): 누구로(가장 크게) → 어느 광산(권리증) → 시드(접어 둠).
# 장면 'setup' = run.phase 'deed'. 그림(사람 초상)은 색 사각형으로 대신해요.
extends RefCounted

const PAPER := Color("#e9dfc8")
const INK2 := Color("#3a3542")

static func _shown_grade(m) -> int:
	return 1 if J.t(m.run.get("daily")) else int(J.or2(m.ui.get("peekGrade"), J.or2(m.run.get("grade"), 1)))

static func _open(m) -> int:
	return 1 if J.t(m.run.get("daily")) else Meta.gradeOpenOf(m, m.run.char)

static func _can(m) -> bool:
	return m.ui.get("peekChar") == null and _shown_grade(m) <= _open(m)

static func build(m) -> Control:
	var run = m.run
	var C = m.core
	var daily: bool = J.t(run.get("daily"))
	var cur = C.charOf(run)
	var peek = m.ui.get("peekChar")
	var g := _shown_grade(m)
	var g_lock := g > _open(m)
	var names = C.stampNames(run)
	var best = J.or2(J.or2(m.settings.get("bestBy"), {}).get(Meta.bestKey(m) if daily else "grade:%d" % g), 0)
	var n_open := Meta.openChars(m).size()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Kit.BG))
	var back := Kit.button("타이틀로", func(): m.go_title())
	back.position = Vector2(64, 28)
	root.add_child(back)

	# 왼쪽: 사람
	var left := Kit.vbox([], 10)
	left.position = Vector2(64, 96)
	left.custom_minimum_size.x = 680
	left.add_child(_head("누구로 캘지 고르십시오", "고를 수 있는 사람 %d / %d" % [n_open, C.CHARACTERS.size()], 680))
	var hero := Kit.panel(Rect2(0, 0, 680, 312))
	hero.custom_minimum_size = Vector2(680, 312)
	var port := Panel.new()
	port.position = Vector2(20, 20)
	port.size = Vector2(176, 176)
	var pc: Color = Color("#0b0a10") if peek != null else Color(String(J.or2(cur.get("color"), "#6f6880")))
	port.add_theme_stylebox_override("panel", Kit.box(pc.darkened(0.3) if peek == null else pc, Kit.INK))
	hero.add_child(port)
	var info := Kit.vbox([], 4)
	info.position = Vector2(220, 20)
	info.custom_minimum_size.x = 440
	if peek != null:
		info.add_child(Kit.label("???", 24, Kit.TEXT, true))
		info.add_child(Kit.para(String(J.or2(C.TEXT.charLock.get(peek), "")), 440, 14, Kit.SUB))
	else:
		info.add_child(Kit.label(cur.name, 24, Kit.TEXT, true))
		info.add_child(Kit.para(cur.line, 440, 14, Kit.SUB))
		var cl := Meta.clearedOf(m, cur.id)
		if cl: info.add_child(Kit.label("완납한 가장 높은 광산 " + Meta.gradeName(m, cl), 12, Kit.MUTED))
		info.add_child(_skill("X", cur.x))
		info.add_child(_skill("O", cur.o))
		if J.t(cur.get("perk")): info.add_child(Kit.para(cur.perk, 440, 14, Kit.ACC))
		if J.t(cur.get("weak")): info.add_child(Kit.para("약점: " + String(cur.weak), 440, 14, Kit.WARN))
	hero.add_child(info)
	left.add_child(hero)
	var strip := GridContainer.new()
	strip.columns = 5
	strip.add_theme_constant_override("h_separation", 8)
	strip.add_theme_constant_override("v_separation", 8)
	for c in C.CHARACTERS:
		strip.add_child(_chip(m, c, peek, cur))
	left.add_child(strip)
	root.add_child(left)

	# 오른쪽: 광산(권리증)
	var right := Control.new()
	right.position = Vector2(800, 96)
	right.size = Vector2(416, 520)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rv := Kit.vbox([], 10)
	rv.custom_minimum_size.x = 416
	rv.add_child(_head("어느 광산을 사시겠습니까?", "", 416))
	var deed := PanelContainer.new()
	var ds := Kit.box(PAPER, INK2, 3)
	ds.content_margin_left = 18; ds.content_margin_right = 18; ds.content_margin_top = 14; ds.content_margin_bottom = 12
	deed.add_theme_stylebox_override("panel", ds)
	var dv := Kit.vbox([], 4)
	var grow := Kit.hbox([], 8)
	if not daily:
		grow.add_child(Kit.button("◀", func(): _grade_step(m, -1), false, g <= 1))
	var ttl := Kit.label((String(C.TEXT.daily) + " · " + String(run.daily)) if daily else (Meta.gradeName(m, g) + " 권리증"), 18, INK2, true)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grow.add_child(ttl)
	if not daily:
		grow.add_child(Kit.button("▶", func(): _grade_step(m, 1), false, g >= C.CONFIG.gradeNames.size()))
	dv.add_child(grow)
	if g_lock:
		var lk := Kit.label(Meta.withRo(String(cur.name)) + " " + Meta.gradeName(m, g - 1) + "을 완납하면 열립니다", 14, Color("#c4432b"), true)
		lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dv.add_child(lk)
	if C.CONFIG.preset == "v22":   # v2.2는 광맥이 등급과 상관없이 모두라 불리한 조건만 보여요(R151)
		var pens := Meta.gradePenList(m, g)
		var pg := GridContainer.new()
		pg.columns = 2
		pg.add_theme_constant_override("h_separation", 12)
		if pens.is_empty():
			var none := Kit.label(String(C.TEXT.gradePenText.none), 12, Color("#5a5263"))
			dv.add_child(none)
		for p in pens:
			var t := Kit.rich(("[color=#b8322a][b]%s[/b] [u]%s[/u][/color]" % [p.text, C.TEXT.gradePenText.added]) if p.nw else ("[color=#5a5263]%s[/color]" % p.text), 180, 12)
			pg.add_child(t)
		dv.add_child(pg)
	elif not g_lock:
		var mul = Meta.gradeMulOf(m, g)
		var meta := Kit.label("광맥 " + Meta.gradeRulesLine(m, g) + ((" · 도장 값 ×" + J.str_(mul)) if not J.eq(mul, 1) else ""), 12, Color("#6f6880"))
		dv.add_child(meta)
	var pays := Meta.gradePays(m, g)
	for i in pays.size():
		var p = pays[i]
		var row := Kit.hbox([], 4)
		var nm := Kit.label(String(names[i]) if i < names.size() else "", 14, INK2, true)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var amt := Kit.label(Kit.fmt(p.amount), 12, INK2)
		amt.custom_minimum_size.x = 90
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(amt)
		var d := Kit.label("%s일째" % J.str_(p.day), 14, Color("#6f6880"))
		d.custom_minimum_size.x = 64
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(d)
		if g_lock: row.modulate.a = 0.35
		dv.add_child(row)
	deed.add_child(dv)
	rv.add_child(deed)
	right.add_child(rv)
	# 권리증 아래(자리는 늘 남겨요. 권리증 높이가 등급마다 달라도 이 줄은 제자리)
	var below := Kit.vbox([], 14)
	below.position = Vector2(0, 384)
	below.custom_minimum_size.x = 416
	var bl := Kit.label(("이 광산 최고 점수 " + Kit.fmt(best)) if (J.t(best) and not g_lock) else "", 12, Kit.MUTED)
	bl.custom_minimum_size.y = 18
	below.add_child(bl)
	if J.t(m.ui.get("seedOpen")) or J.t(run.get("seedSet")):
		var srow := Kit.hbox([], 8)
		srow.add_child(Kit.label(String(C.TEXT.seed.label), 12, Kit.MUTED))
		var inp := LineEdit.new()
		inp.custom_minimum_size.x = 130
		inp.placeholder_text = String(C.TEXT.seed.hint)
		if m.ui.get("seedText") == null: m.ui.seedText = C.seedCode(run.seed) if J.t(run.get("seedSet")) else ""
		inp.text = String(m.ui.seedText)
		inp.text_changed.connect(func(t): m.ui.seedText = t)
		inp.text_submitted.connect(func(_t): _seed_apply(m))
		srow.add_child(inp)
		srow.add_child(Kit.button(String(C.TEXT.seed.apply), func(): _seed_apply(m)))
		below.add_child(srow)
	else:
		var open_b := Kit.button("시드 넣기", func():
			m.ui.seedOpen = true
			m.refresh())
		open_b.flat = true
		open_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		below.add_child(open_b)
	right.add_child(below)
	root.add_child(right)

	var can := _can(m)
	var go := Kit.button("계약하기" if can else "아직 잠겨 있습니다", func(): _deed_go(m), true, not can)
	go.add_theme_font_size_override("font_size", 20)
	go.custom_minimum_size = Vector2(220, 52)
	go.position = Vector2(1280 - 64 - 220, 720 - 44 - 52)
	root.add_child(go)
	return root

static func _head(text: String, note: String, w: float) -> Control:
	var h := Kit.hbox([], 8)
	h.custom_minimum_size.x = w
	var t := Kit.label(text, 15, Kit.SUB, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if note != "": h.add_child(Kit.label(note, 12, Kit.MUTED))
	return h

static func _skill(k: String, sk) -> Control:   # 웹 skillRow + skDesc
	var v := Kit.vbox([], 2)
	var col := "#e5484d" if k == "X" else "#7ccf6a"
	v.add_child(Kit.rich("[color=%s][b]%s[/b][/color] [b]%s[/b]" % [col, k, sk.name], 440, 14))
	var d := Kit.para(sk.desc, 417, 14, Kit.TEXT)
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 23)
	mc.add_child(d)
	v.add_child(mc)
	return v

static func _chip(m, c, peek, cur) -> Control:
	var lk := not Meta.charOpen(m, c.id)
	var sel: bool = (c.id == peek) if peek != null else (c.id == cur.id)
	var cl := 0 if lk else Meta.clearedOf(m, c.id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(129, 104)
	var bg := Color("#2a2418") if sel else Kit.PANEL
	var line := Kit.ACC if sel else Kit.PANEL_LINE
	b.add_theme_stylebox_override("normal", Kit.box(bg, line))
	b.add_theme_stylebox_override("hover", Kit.box(bg, Kit.ACC if sel else Color("#6f6880")))
	b.add_theme_stylebox_override("pressed", Kit.box(bg, line))
	var sp := ColorRect.new()
	sp.color = Color("#0b0a10") if lk else Color(String(J.or2(c.get("color"), "#6f6880")))
	sp.position = Vector2(32, 8)
	sp.size = Vector2(64, 64)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sp)
	var nm := Kit.label("???" if lk else String(c.name), 12, Color("#5d5868") if lk else Kit.TEXT, true)
	nm.position = Vector2(0, 78)
	nm.size = Vector2(129, 18)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	if cl:
		b.tooltip_text = Meta.gradeName(m, cl) + " 완납"
		var gr := Kit.label("%d호" % cl, 11, Kit.ACC, true)
		gr.position = Vector2(100, 2)
		gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(gr)
	var id: String = c.id
	b.pressed.connect(func(): _pick_char(m, id))
	return b

static func _pick_char(m, id: String) -> void:
	var run = m.run
	if run == null or run.phase != "deed" or run.d != null: return
	if not Meta.charOpen(m, id):   # 잠긴 사람은 여는 조건만 보여 줘요
		m.ui.peekChar = id
		m.refresh()
		return
	m.ui.peekChar = null
	m.ui.peekGrade = null
	run.char = id
	m.settings.char = id
	m.save_settings()
	if not J.t(run.get("daily")) and int(J.or2(run.get("grade"), 1)) > Meta.gradeOpenOf(m, id):   # 그 사람에게 아직 안 열린 광산이면 열린 가장 높은 광산으로
		m.start_new_run(false, _keep_seed(m, {"grade": Meta.gradeOpenOf(m, id)}))
		return
	m.after_action()

static func _keep_seed(m, o: Dictionary) -> Dictionary:
	if J.t(m.run.get("seedSet")): o.seed = m.run.seed
	return o

static func _grade_step(m, dir: int) -> void:   # 웹 setupGrade
	var g := _shown_grade(m) + dir
	if g < 1 or g > m.core.CONFIG.gradeNames.size(): return
	if g > _open(m):   # 잠긴 광산은 보기만
		m.ui.peekGrade = g
		m.refresh()
		return
	m.settings.grade = g
	m.save_settings()
	m.start_new_run(false, _keep_seed(m, {"grade": g}))

static func _seed_apply(m) -> void:
	var sv = m.core.parseSeed(m.ui.get("seedText"))
	var o := {"grade": m.run.grade}
	if sv != null: o.seed = sv
	m.ui.seedText = null
	m.start_new_run(false, o)

static func _deed_go(m) -> void:   # 웹 deedGo
	if not _can(m): return
	var run = m.run
	if m.core.toGift(run):
		m.ui.sel = 0
		m.after_action()
		return
	m.begin_day()   # 주문이 있으면 begin_day 가 첫 주문을 골라요(v2.2 시험에는 게시판이 없어요)
