# 계약 끝: 완납(점수·최고 기록·열린 갱·끝없는 갱으로) 또는 계약 해지. 웹 ui.js finalHtml / unlockBlock / recordFold 를 옮긴 것.
# 판 밖 기록(통계·열림)은 ui/meta.gd(Meta).
extends RefCounted

const U = preload("res://ui/screens/settle.gd")

static func build(m) -> Control:
	var run = m.run
	var core = m.core
	var F = run.final
	Meta.countRun(m, J.t(F.success))   # 한 번만 세요(run.statDone)
	var chart := _chart(m)
	var S = run.stats
	var st := "가장 깊이 내려간 층 지하 " + U.n(S.deepest) + "층 · 캔 보물 " + U.n(S.treasures) + " · 발파 " + U.n(S.blasts) + "번 · 쓰러진 날 " + U.n(S.collapses) + "일"
	var root: Control
	if J.t(F.success): root = _won(m, chart, st)
	else: root = _lost(m, chart, st)
	m.save_run()   # countRun·F.view 를 판에 남겨 다시 열어도 두 번 세지 않게
	return root

static func _won(m, chart: Control, st: String) -> Control:
	var run = m.run
	var core = m.core
	var F = run.final
	var st_ = m.settings
	var grade: int = int(J.or2(run.get("grade"), 1))
	var who: String = str(J.or2(run.get("char"), "miner"))
	var n_grades: int = core.CONFIG.gradeNames.size()
	if not st_.has("bestBy"): st_.bestBy = {}
	var EN = F.get("endless")
	var bk: String = ("endless:" + str(grade)) if EN != null else (("daily:" + str(run.daily)) if J.t(run.get("daily")) else "grade:" + str(grade))   # 끝없는 갱은 버틴 날로 따로 겨뤄요
	var fv = EN.day if EN != null else F.score
	if F.get("view") == null:   # 처음 그릴 때 한 번만 재요. 다시 그려도 새 기록·열린 갱 표시가 그대로 남게
		var b0 = J.or2(st_.bestBy.get(bk), (J.or2(st_.get("best"), 0) if bk == "grade:1" else 0))
		var g0: int = Meta.gradeOpenOf(m, who)
		F.view = {"best": b0, "isNew": fv > b0, "unlocked": not J.t(run.get("daily")) and not J.t(run.get("tutorial")) and grade < n_grades and g0 <= grade}
		if fv > b0:
			st_.bestBy[bk] = fv
			if bk == "grade:1": st_.best = fv
	var best = F.view.best
	var is_new: bool = J.t(F.view.isNew)
	var unlocked: bool = J.t(F.view.unlocked)
	var g_open: int = Meta.gradeOpenOf(m, who)
	if not J.t(run.get("daily")):
		if not st_.has("clearedBy"): st_.clearedBy = {}
		st_.clearedBy[who] = max(Meta.clearedOf(m, who), grade)
	if not J.t(run.get("daily")) and grade >= g_open and grade < n_grades:
		if not st_.has("gradeOpenBy"): st_.gradeOpenBy = {}
		st_.gradeOpenBy[who] = grade + 1
	m.save_settings()
	var gname := Meta.gradeName(m, grade)
	var title: String
	if EN != null: title = J.replace1(core.TEXT.endless.title, "{day}", U.n(EN.day))
	elif F.get("early") != null: title = U.h2sub(U.n(F.early.day) + "일째 · ") + "남은 도장을 미리 모두 찍었습니다. " + gname + "은 이제 내 것입니다"
	else: title = U.h2sub(U.n(core.CONFIG.days) + "일째 · ") + "마지막 도장을 찍었습니다. " + gname + "은 이제 내 것입니다"
	var dl := U.scene_dialog(title, 800, false, Kit.BG)
	var c: VBoxContainer = dl.content
	if EN != null: c.add_child(U.quote(J.replace1(core.TEXT.endless.sub, "{n}", U.n(EN.stamps))))
	elif F.get("early") != null: c.add_child(U.quote(U.n(F.early.daysLeft) + "일 앞당겨 다 갚았습니다"))
	if EN != null:
		c.add_child(Kit.rich("버틴 날 [b][font_size=32][color=#ffd25a]" + U.n(EN.day) + "[/color][/font_size][/b]일째 [font_size=14][color=#c9c3d6]남긴 돈 " + Kit.fmt(F.score) + "[/color][/font_size]", 752, 20))
	else:
		c.add_child(Kit.rich("남긴 돈 (이번 계약 점수) [b][font_size=32][color=#ffd25a]" + Kit.fmt(F.score) + "[/color][/font_size][/b]", 752, 20))
	var sub := (str(core.TEXT.daily) + " " + str(run.daily) + " · ") if J.t(run.get("daily")) else ""
	if J.t(best):
		sub += ("이 광산 끝없는 갱 최고 " + U.n(best) + "일째") if EN != null else ("이 광산 최고 점수 " + Kit.fmt(best))
		if is_new: sub += " → [color=#ffd25a]새 기록[/color]"
	else: sub += "이 광산 첫 기록"
	c.add_child(Kit.rich("[color=#c9c3d6]" + sub + "[/color]", 752, 15))
	if unlocked:
		c.add_child(U.panel_box([Kit.rich(str(core.charOf(run).name) + "의 [b][color=#ffd25a]" + Meta.gradeName(m, grade + 1) + "[/color][/b]이 열렸습니다. 불리한 조건이 하나 더 붙습니다", 720, 15)], Color("#a8781c")))
	c.add_child(_unlock_block(m))
	var extra := Kit.vbox([], 4)
	extra.add_child(U.note("권리증 뒷면, 작은 글씨"))
	extra.add_child(Kit.para(str(core.TEXT.deedBack), 0, 15))
	extra.add_child(U.quote("중개인 구 실장: \"" + str(core.TEXT.deedNext) + "\""))
	c.add_child(_record_fold(m, chart, st, extra))
	var can_endless: bool = EN == null and not J.t(run.get("tutorial"))
	if can_endless: c.add_child(U.quote("중개인 구 실장: \"" + str(core.TEXT.endless.ask) + "\""))
	var btns: Array = []
	if can_endless: btns.append(Kit.button(str(core.TEXT.endless.button), func(): m.act("continueEndless")))
	if unlocked:
		btns.append(Kit.button("같은 광산 다시", func(): m.start_new_run(false, {"grade": grade})))
		btns.append(Kit.button(Meta.withRo(Meta.gradeName(m, grade + 1)), func(): m.start_new_run(false, {"grade": grade + 1}), true))   # 갱이 막 열렸으면 그 갱으로 바로
	else:
		btns.append(Kit.button("같은 광산 다시", func(): m.start_new_run(false, {"grade": grade}), true))
	c.add_child(U.right_row(btns))
	if can_endless:
		var tip = Meta.tipNote(m, "endless")
		if tip != null: dl.root.add_child(tip)
	return dl.root

static func _lost(m, chart: Control, st: String) -> Control:
	var run = m.run
	var core = m.core
	var F = run.final
	var P: Array = core.pays(run)
	var names: Array = core.stampNames(run)
	var parts: Array = []
	for i in mini(int(run.stamps), P.size()): parts.append(str(names[i]) + " " + Kit.fmt(P[i].amount))
	var paid := ", ".join(parts) if parts.size() > 0 else "없습니다"
	var dl := U.scene_dialog("계약 해지", 720, false, Kit.INK, Kit.WARN)
	var c: VBoxContainer = dl.content
	var body: Array = J.or2(F.get("body"), [])
	for i in range(1, body.size()): c.add_child(U.quote(str(body[i])))   # 첫 줄의 모자란 돈은 아래 큰 글씨가 말해요
	c.add_child(Kit.label(Kit.fmt(F.short) + " 모자랐습니다", 24, Kit.WARN, true))
	if J.t(F.get("compare")): c.add_child(Kit.para(str(F.compare), 672, 15))
	c.add_child(_unlock_block(m))
	c.add_child(_record_fold(m, chart, "낸 돈: " + paid + "\n" + st, null))
	var grade = J.or2(run.get("grade"), 1)
	c.add_child(U.right_row([Kit.button("다시 계약하기", func(): m.start_new_run(false, {"grade": grade}), true)]))
	return dl.root

# 판 끝 '이번 계약에서 열린 것': 도감에 새로 열린 도구·유물, 새로 열린 사람, 다음에 열릴 사람 하나(reviews/16)
static func _unlock_block(m) -> Control:
	var run = m.run
	var core = m.core
	var TX = core.TEXT.firstRun
	var items: Array = []
	var seen_ids: Array = []
	for id in J.or2(run.get("newSeen"), []):
		if seen_ids.has(id): continue
		seen_ids.append(id)
		var t = core.TOOL_BY_ID.get(id)
		if t == null: t = core.KEEP_BY_ID.get(id)
		if t != null: items.append(str(t.name))
	for id in J.or2(run.get("newChars"), []):
		var ch = core.CHAR_BY_ID.get(id)
		if ch != null: items.append("[b][color=#ffd25a]" + str(TX.newChar) + "[/color][/b] " + str(ch.name))
	var ns = run.get("newStage")
	if ns != null:
		var nT := 0
		for k in range(int(ns.from) + 1, int(ns.to) + 1): nT += core.stageCount(k)
		items.push_front("[b][color=#ffd25a]" + str(TX.newTools) + "[/color][/b] " + J.replace1(TX.newToolsLine, "{n}", nT))
	var inner: Array = [U.note(str(TX.unlocked))]
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 6)
	if items.is_empty(): flow.add_child(Kit.label(str(TX.none), 14, Kit.MUTED))
	else:
		for x in items: flow.add_child(Kit.rich(x, 0, 14))
	inner.append(flow)
	var next = null
	for ch in core.CHARACTERS:
		if not Meta.charOpen(m, ch.id):
			next = ch; break
	if next != null:
		inner.append(U.note(J.replace1(J.replace1(TX.nextUnlock, "{name}", "???"), "{cond}", str(J.or2(core.TEXT.charLock.get(next.id), "")))))
	var ntl := Meta.nextToolsLine(m)
	if ntl != "": inner.append(U.note(ntl))
	return U.panel_box(inner)

# '이번 계약 기록': 그래프·숫자·시드는 접어 두고 눌러서 펼쳐요(점수가 가장 크게 보이게)
static func _record_fold(m, chart: Control, st: String, extra) -> Control:
	var run = m.run
	var core = m.core
	var open: bool = m.ui.get("recFold") == run.seed
	var p := PanelContainer.new()
	var s := Kit.box(Color(0, 0, 0, 0), Kit.PANEL_LINE, 2)
	s.content_margin_top = 6; s.content_margin_bottom = 6; s.content_margin_left = 12; s.content_margin_right = 12
	p.add_theme_stylebox_override("panel", s)
	var v := Kit.vbox([], 6)
	var head := Button.new()
	head.text = "이번 계약 기록"
	head.flat = true
	head.focus_mode = Control.FOCUS_NONE
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_theme_font_override("font", Kit.bold_font())
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", Kit.SUB)
	var on_head := func():
		m.ui.recFold = null if open else run.seed
		m.refresh()
	head.pressed.connect(on_head)
	v.add_child(head)
	if open:
		v.add_child(chart)
		v.add_child(Kit.para(st, 0, 14))
		if extra != null: v.add_child(extra)
		var sl := Meta.seedLine(m)
		var copied: bool = m.ui.get("seedCopied") == run.seed
		var on_copy := func():
			DisplayServer.clipboard_set(str(core.seedCode(run.seed)))
			m.ui.seedCopied = run.seed
			m.refresh()
		var cp := Kit.button(str(core.TEXT.seed.copied if copied else core.TEXT.seed.copy), on_copy)
		var sl_l := Kit.label(str(sl), 12, Kit.MUTED)
		sl_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(Kit.hbox([sl_l, cp], 8))
	p.add_child(v)
	return p

# 날마다 번 돈 막대: 테두리는 도장 찍는 날, 빗금(회색)은 쓰러진 날
static func _chart(m) -> Control:
	var run = m.run
	var core = m.core
	var hist: Array = run.history
	var mx = 1
	for x in hist: mx = max(mx, x.income)
	var box := Kit.vbox([], 2)
	var bars := Kit.hbox([], 4)
	bars.custom_minimum_size.y = 90
	var days: int = maxi(int(core.CONFIG.days), hist.size())
	for i in days:
		var hi = hist[i] if i < hist.size() else null
		var pay: bool = core.paymentFor(i + 1, run) != null
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		var bar := Panel.new()
		var sb: StyleBoxFlat
		if hi != null:
			sb = Kit.box(Color("#5d5868") if J.t(hi.get("collapsed")) else Color("#b87333"), Kit.ACC if pay else Color(0, 0, 0, 0), 2 if pay else 0)
			bar.custom_minimum_size.y = max(4.0, float(hi.income) / float(mx) * 86.0)
			bar.tooltip_text = U.n(hi.day) + "일째: " + U.n(hi.income)
		else:
			sb = Kit.box(Color(0, 0, 0, 0), Color("#5d5868") if pay else Color(0, 0, 0, 0), 1 if pay else 0)
			bar.custom_minimum_size.y = 2
		bar.add_theme_stylebox_override("panel", sb)
		col.add_child(bar)
		bars.add_child(col)
	box.add_child(bars)
	var base := ColorRect.new()
	base.color = Kit.PANEL_LINE
	base.custom_minimum_size.y = 2
	box.add_child(base)
	box.add_child(U.note("날마다 번 돈 · 테두리는 도장 찍는 날, 빗금은 쓰러진 날"))
	return box
