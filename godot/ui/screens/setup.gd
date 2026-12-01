# 판 준비(웹 setupHtml·setupGrade·deedGo, reviews/18): 누구로(가장 크게) → 어느 광산(권리증) → 시드(접어 둠).
# 장면 'setup' = run.phase 'deed'. 왼쪽은 무대 위 사람(촛불 빛이 도는 나무 무대에 7배 그림)과 열 명 띠, 오른쪽은 권리증.
# 키: Enter·Space 계약하기, Esc 타이틀로(웹 keydown).
extends RefCounted

const U = preload("res://ui/screens/settle.gd")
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
	var skey := "%s:%s" % [J.str_(run.seed), J.str_(run.get("grade"))]
	if m.ui.get("setupKey") != skey:   # 새 판 준비가 열린 때(웹 ui.shownAt). 1.2초 안의 계약하기는 받지 않아요
		m.ui.setupKey = skey
		m.ui.setupAt = U.now()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Color("#14121a")))
	var back := Kit.button("타이틀로", func(): m.go_title())
	back.position = Vector2(64, 28)
	root.add_child(back)

	# 왼쪽: 사람
	var left := Control.new()
	left.position = Vector2(64, 96)
	left.size = Vector2(680, 560)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lh := _head("누구로 캘지 고르십시오", "고를 수 있는 사람 %d / %d" % [n_open, C.CHARACTERS.size()], 680)
	left.add_child(lh)
	var hero := Hero.new()
	hero.position = Vector2(0, 32)
	hero.size = Vector2(680, 304)
	var port := Port.new()
	port.position = Vector2(18, 18)
	port.size = Vector2(200, 272)
	port.tex = Spr.tex("minerBy." + String(peek if peek != null else cur.id))
	port.locked = peek != null
	hero.add_child(port)
	var info := Kit.vbox([], 0)
	info.position = Vector2(240, 18)
	info.custom_minimum_size.x = 422
	if peek != null:
		info.add_child(_name_tag("???"))
		info.add_child(Kit.para(String(J.or2(C.TEXT.charLock.get(peek), "")), 422, 14, Kit.SUB))
	else:
		info.add_child(_name_tag(String(cur.name)))
		info.add_child(Kit.para(cur.line, 422, 14, Kit.SUB))
		info.add_child(U.gap(0, 14))
		var cl := Meta.clearedOf(m, cur.id)
		if cl:
			info.add_child(Kit.label("완납한 가장 높은 광산 " + Meta.gradeName(m, cl), 12, Kit.MUTED))
			info.add_child(U.gap(0, 6))
		info.add_child(_skill("x", cur.x))
		info.add_child(U.gap(0, 8))
		info.add_child(_skill("o", cur.o))
		if J.t(cur.get("perk")):
			info.add_child(U.gap(0, 8))
			info.add_child(Kit.para(cur.perk, 422, 14, Kit.ACC))
		if J.t(cur.get("weak")):
			info.add_child(U.gap(0, 4))
			info.add_child(Kit.para("약점: " + String(cur.weak), 422, 14, Kit.WARN))
	hero.add_child(info)
	left.add_child(hero)
	var strip := Kit.hbox([], 6)   # 열 명: 한 줄에 열
	strip.position = Vector2(0, 32 + 304 + 14)
	strip.size = Vector2(680, 108)
	for c in C.CHARACTERS:
		var id: String = c.id
		strip.add_child(Chip.make(m, c, peek, cur, func(): _pick_char(m, id)))
	left.add_child(strip)
	root.add_child(left)

	# 오른쪽: 광산(권리증)
	var right := Control.new()
	right.position = Vector2(800, 96)
	right.size = Vector2(416, 520)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_head("어느 광산을 사시겠습니까?", "", 416))
	var deed := PanelContainer.new()
	var ds := Kit.box(PAPER, INK2, 3)
	ds.content_margin_left = 21; ds.content_margin_right = 21; ds.content_margin_top = 17; ds.content_margin_bottom = 15
	deed.add_theme_stylebox_override("panel", ds)
	deed.position = Vector2(0, 32)
	deed.custom_minimum_size.x = 416
	var dv := Kit.vbox([], 0)
	var grow := Kit.hbox([], 8)
	if not daily: grow.add_child(_arrow("◀", func(): _grade_step(m, -1), g <= 1))
	var ttl := Kit.label((String(C.TEXT.daily) + " · " + String(run.daily)) if daily else (Meta.gradeName(m, g) + " 권리증"), 18, INK2, true)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grow.add_child(ttl)
	if not daily: grow.add_child(_arrow("▶", func(): _grade_step(m, 1), g >= C.CONFIG.gradeNames.size()))
	dv.add_child(grow)
	dv.add_child(U.gap(0, 2))
	if g_lock:
		var lk := Kit.label(Meta.withRo(String(cur.name)) + " " + Meta.gradeName(m, g - 1) + "을 완납하면 열립니다", 14, Color("#c4432b"), true)
		lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dv.add_child(lk)
		dv.add_child(U.gap(0, 10))
	if C.CONFIG.preset == "v22":   # v2.2는 광맥이 등급과 상관없이 모두라 불리한 조건만 보여요(R151)
		dv.add_child(U.gap(0, 2))
		dv.add_child(_pen_list(m, g))
		dv.add_child(U.gap(0, 10))
	elif not g_lock:
		var mul = Meta.gradeMulOf(m, g)
		var meta := Kit.label("광맥 " + Meta.gradeRulesLine(m, g) + ((" · 도장 값 ×" + J.str_(mul)) if not J.eq(mul, 1) else ""), 12, Color("#6f6880"))
		meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dv.add_child(meta)
		dv.add_child(U.gap(0, 10))
	var pays := Meta.gradePays(m, g)
	for i in pays.size():
		var p = pays[i]
		var row := PayRow.new()
		var nm := Kit.label(String(names[i]) if i < names.size() else "", 14, INK2, true)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var amt := U.px_label(Kit.fmt(p.amount), 12, INK2)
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
	right.add_child(deed)
	# 권리증 아래(자리는 늘 남겨요. 권리증 높이가 등급마다 달라도 이 줄은 제자리)
	var below := Kit.vbox([], 0)
	below.position = Vector2(0, 384)
	below.custom_minimum_size.x = 416
	var bl := Kit.label(("이 광산 최고 점수 " + Kit.fmt(best)) if (J.t(best) and not g_lock) else "", 12, Kit.MUTED)
	bl.custom_minimum_size.y = 18
	below.add_child(bl)
	below.add_child(U.gap(0, 14))
	if J.t(m.ui.get("seedOpen")) or J.t(run.get("seedSet")):   # 오늘의 광산은 뺐어요(R158). 같은 판을 겨루려면 시드를 나눠요
		var srow := Kit.hbox([], 8)
		var sl := Kit.label(String(C.TEXT.seed.label), 12, Kit.MUTED)
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(sl)
		var inp := _input()
		inp.placeholder_text = String(C.TEXT.seed.hint)
		if m.ui.get("seedText") == null: m.ui.seedText = C.seedCode(run.seed) if J.t(run.get("seedSet")) else ""
		inp.text = String(m.ui.seedText)
		inp.text_changed.connect(func(t): m.ui.seedText = t)
		inp.text_submitted.connect(func(_t): _seed_apply(m))
		srow.add_child(inp)
		if J.t(m.ui.get("seedFocus")):   # '시드 넣기'를 누른 바로 뒤에는 칸에 글쇠를 둬요(웹 si.focus())
			m.ui.seedFocus = false
			inp.ready.connect(func(): inp.grab_focus())
		srow.add_child(Kit.button(String(C.TEXT.seed.apply), func(): _seed_apply(m)))
		below.add_child(srow)
	else:   # 지금 시드는 판 중에 설정에서 봐요
		var open_b := LinkButton.new()
		open_b.text = "시드 넣기"
		open_b.underline = LinkButton.UNDERLINE_MODE_ALWAYS
		open_b.focus_mode = Control.FOCUS_NONE
		open_b.add_theme_font_size_override("font_size", 12)
		open_b.add_theme_color_override("font_color", Kit.MUTED)
		open_b.add_theme_color_override("font_hover_color", Kit.TEXT)
		open_b.add_theme_color_override("font_pressed_color", Kit.TEXT)
		open_b.pressed.connect(func():
			m.ui.seedOpen = true
			m.ui.seedFocus = true
			m.refresh())
		open_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		below.add_child(open_b)
	right.add_child(below)
	root.add_child(right)

	var can := _can(m)
	var go := Kit.button("계약하기" if can else "아직 잠겨 있습니다", func(): _deed_go(m), true, not can)
	go.add_theme_font_size_override("font_size", 22)
	Kit.style_button(go, "primary" if can else "normal", Vector2(48, 14))   # 웹 .suGo button: 안쪽 14·48
	go.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	go.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	go.grow_vertical = Control.GROW_DIRECTION_BEGIN
	go.offset_right = -64
	go.offset_bottom = -44
	root.add_child(go)
	root.add_child(U.keys(m, func(e: InputEventKey):
		if e.echo: return false
		if e.keycode == KEY_ESCAPE:   # 판 준비에서 Esc는 타이틀로
			m.go_title()
			return true
		if e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER or e.keycode == KEY_SPACE:
			if _can(m): _deed_go(m)
			return true
		return false))
	return root

# 웹 .suH: 금빛 제목(그림자 2·2), 오른쪽에 작은 글
static func _head(text: String, note: String, w: float) -> Control:
	var h := Kit.hbox([], 8)
	h.custom_minimum_size = Vector2(w, 22)
	h.size = h.custom_minimum_size
	var t := Kit.label(text, 17, Kit.ACC, true)
	t.add_theme_color_override("font_shadow_color", Color("#3a2608"))
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if note != "":
		var nl := Kit.label(note, 12, Kit.MUTED)
		nl.size_flags_vertical = Control.SIZE_SHRINK_END
		h.add_child(nl)
	return h

# 웹 .suName: 28 px, 아래 4 px 금빛 줄
static func _name_tag(text: String) -> Control:
	var l := Kit.label(text, 28, Color("#fff4dc"), true)
	var line := ColorRect.new()
	line.color = Color("#a8781c")
	line.custom_minimum_size = Vector2(0, 4)
	var v := Kit.vbox([l, line], 2)
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_child(v)
	pad.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return Kit.vbox([pad, U.gap(0, 8)], 0)

# 웹 .suSkill + skillRow + skDesc: 어두운 홈 안에 X·O 표식, 이름, 설명
static func _skill(k: String, sk) -> Control:
	var box := SkillBox.new()
	box.bar = Color("#c4432b") if k == "x" else Color("#3e8a8a")
	var mk := Mark.new()
	mk.kind = k
	mk.custom_minimum_size = Vector2(18, 18)
	mk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nm := Kit.label(String(sk.name), 15, Kit.TEXT, true)
	var row := Kit.hbox([mk, nm], 5)
	var d := Kit.para(String(sk.desc), 398, 12, Kit.SUB)
	box.add_child(Kit.vbox([row, d], 4))
	return box

class SkillBox extends PanelContainer:
	var bar := Color("#c4432b")
	func _init() -> void:
		var s := StyleBoxEmpty.new()
		s.content_margin_left = 12; s.content_margin_right = 12; s.content_margin_top = 10; s.content_margin_bottom = 10
		add_theme_stylebox_override("panel", s)
	func _draw() -> void:
		U.Draw.cut_rect(self, Rect2(Vector2.ZERO, size), Color("#0b0a10"))
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color("#15121b"))
		draw_rect(Rect2(2, 2, size.x - 4, 2), Color(0, 0, 0, 0.4))
		draw_rect(Rect2(2, 4, 2, size.y - 6), Color(0, 0, 0, 0.4))
		draw_rect(Rect2(2, 2, 3, size.y - 4), bar)

class Mark extends Control:   # 웹 .mk: 18×18, 2 px 테, 가운데 X·O
	var kind := "x"
	func _draw() -> void:
		var line := Color("#c4432b") if kind == "x" else Color("#3e8a8a")
		var ink := Color("#ff8f6b") if kind == "x" else Color("#7fe9ef")
		U.Draw.ring_rect(self, Rect2(Vector2.ZERO, size), 2, line)
		var f := Kit.bold_font()
		var t := "X" if kind == "x" else "O"
		var ts := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		draw_string(f, Vector2((size.x - ts.x) / 2.0, (size.y + f.get_ascent(12) - f.get_descent(12)) / 2.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)

# 웹 .suHero: 돌 판(먹선, 위·왼쪽 빛, 아래·오른쪽 그늘, 모서리 깎기)
class Hero extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		U.Draw.cut_rect(self, Rect2(Vector2.ZERO, size), Color("#0f0d14"))
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color("#1d1a24"))
		draw_rect(Rect2(2, 2, size.x - 4, 2), Color(1, 0.957, 0.863, 0.07))
		draw_rect(Rect2(2, 4, 2, size.y - 6), Color(1, 0.957, 0.863, 0.07))
		draw_rect(Rect2(2, size.y - 4, size.x - 4, 2), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(size.x - 4, 2, 2, size.y - 6), Color(0, 0, 0, 0.35))

# 웹 .suPort: 나무 무대(널 줄무늬), 가운데 아래쪽 촛불 빛 세 겹, 바닥 26 px, 그 위에 사람 7배(잠기면 검은 그림자)
class Port extends Control:
	var tex: Texture2D
	var locked := false
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#0b0a10"))
		var y := 2.0
		while y < h - 2:
			draw_rect(Rect2(2, y, w - 4, minf(22, h - 2 - y)), Color("#1e150f"))
			if y + 22 < h - 2: draw_rect(Rect2(2, y + 22, w - 4, minf(2, h - 2 - y - 22)), Color("#19110c"))
			y += 24
		var cx := 2 + (w - 4) * 0.5
		var cy := 2 + (h - 4) * 0.62
		var R := sqrt(pow((w - 4) * 0.5, 2) + pow((h - 4) * 0.62, 2))   # circle 의 가장 먼 모서리
		var rings := [[R * 0.52, 0.045], [R * 0.36, 0.09], [R * 0.22, 0.16]]
		for yy in range(2, int(h - 2)):
			var dy := yy + 0.5 - cy
			var prev := 0.0
			for i in range(2, -1, -1):   # 안쪽부터 띠마다 한 번씩(겹치지 않게)
				var rr: float = rings[i][0]
				if absf(dy) >= rr:
					continue
				var hw := sqrt(rr * rr - dy * dy)
				var col := Color(1, 0.745, 0.431, rings[i][1])
				if prev == 0.0:
					draw_rect(Rect2(cx - hw, yy, hw * 2, 1), col)
				else:
					draw_rect(Rect2(cx - hw, yy, hw - prev, 1), col)
					draw_rect(Rect2(cx + prev, yy, hw - prev, 1), col)
				prev = hw
		draw_rect(Rect2(2, h - 2 - 28, w - 4, 2), Color("#0b0a10"))   # 바닥 위 먹선
		draw_rect(Rect2(2, h - 2 - 26, w - 4, 26), Color("#3a2a1c"))   # 바닥
		draw_rect(Rect2(2, 2, w - 4, 2), Color(1, 0.91, 0.745, 0.05))
		draw_rect(Rect2(2, 4, 2, h - 6), Color(1, 0.91, 0.745, 0.05))
		if tex != null:
			draw_texture_rect(tex, Rect2((w - 168) / 2.0, h - 2 - 4 - 168, 168, 168), false, Color(0, 0, 0, 0.6) if locked else Color.WHITE)

# 열 명 띠의 한 칸(웹 .suChip): 위는 작은 무대(3배 그림), 아래 이름. 고르면 금빛 테·금빛 이름, 올리면 3 px 떠요
class Chip extends Button:
	var body: ChipBody
	var sel := false
	var lk := false
	static func make(m, c, peek, cur, cb: Callable) -> Chip:
		var b := Chip.new()
		b.lk = not Meta.charOpen(m, c.id)
		b.sel = (c.id == peek) if peek != null else (c.id == cur.id)
		var cl := 0 if b.lk else Meta.clearedOf(m, c.id)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 107)
		b.body = ChipBody.new()
		b.body.tex = Spr.tex("minerBy." + String(c.id))
		b.body.lk = b.lk
		b.body.sel = b.sel
		b.body.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(b.body)
		var nm := Kit.label("???" if b.lk else String(c.name), 12, Color("#5d5868") if b.lk else (Kit.ACC if b.sel else Kit.TEXT), true)
		nm.set_anchors_preset(Control.PRESET_TOP_WIDE)
		nm.offset_top = 86
		nm.offset_bottom = 102
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.body.add_child(nm)
		if cl:
			b.tooltip_text = Meta.gradeName(m, cl) + " 완납"
			var gr := Kit.label("%d호" % cl, 11, Kit.ACC, true)
			gr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			gr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			gr.offset_right = -6
			gr.offset_top = 3
			gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.body.add_child(gr)
		b.pressed.connect(cb)
		if b.sel: b.body.position.y = -3
		return b
	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(func():
			if not lk: body.position.y = -3)
		mouse_exited.connect(func():
			if not sel: body.position.y = 0)

class ChipBody extends Control:
	var tex: Texture2D
	var lk := false
	var sel := false
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	func _draw() -> void:
		var w := size.x
		var h := size.y
		U.Draw.cut_rect(self, Rect2(0, 0, w, h), Color("#0b0a10") if sel else Color("#34303f"))
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color("#2a2418") if sel else Color("#15121b"))
		if sel: U.Draw.ring_rect(self, Rect2(2, 2, w - 4, h - 4), 2, Kit.ACC)
		else:
			draw_rect(Rect2(2, 2, w - 4, 2), Color(1, 0.957, 0.863, 0.07))
			draw_rect(Rect2(2, h - 4, w - 4, 2), Color(0, 0, 0, 0.35))
		var sp := Rect2(2, 2, w - 4, 80)   # 작은 무대: 벽 66, 바닥 띠 6, 그 아래 어두운 흙
		draw_rect(Rect2(sp.position.x, sp.position.y, sp.size.x, 66), Color("#1e150f"))
		draw_rect(Rect2(sp.position.x, sp.position.y + 66, sp.size.x, 6), Color("#3a2a1c"))
		draw_rect(Rect2(sp.position.x, sp.position.y + 72, sp.size.x, 8), Color("#2a1c12"))
		if tex != null:   # 72×72(3배)를 무대 가운데 아래에, 6 px 내려 묻고 무대 밖은 잘라요
			var dst := Rect2(w / 2.0 - 36, sp.position.y + 80 + 6 - 72, 72, 72)
			var cut := dst.intersection(sp)
			if cut.size.x > 0 and cut.size.y > 0:
				var src := Rect2((cut.position - dst.position) / 3.0, cut.size / 3.0)
				draw_texture_rect_region(tex, cut, src, Color(0, 0, 0, 0.55) if lk else Color.WHITE)

# 권리증의 납부 줄(웹 .suPay): 위에 점선, 위아래 6
class PayRow extends HBoxContainer:
	func _init() -> void:
		add_theme_constant_override("separation", 0)
		custom_minimum_size.y = 31
	func _draw() -> void:
		var x := 0.0
		while x < size.x:
			draw_rect(Rect2(x, 0, minf(3, size.x - x), 1), Color("#c4b89f"))
			x += 6

# 권리증의 불리한 조건 목록(R151): 두 칸씩, 이 등급에서 새로 붙은 것은 한 줄을 다 써서 붉게 + 꼬리표
static func _pen_list(m, g: int) -> Control:
	var C = m.core
	var pens := Meta.gradePenList(m, g)
	var v := Kit.vbox([], 2)
	if pens.is_empty():
		var none := Kit.label(String(C.TEXT.gradePenText.none), 12, Color("#5a5263"))
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(none)
		return v
	var row: HBoxContainer = null
	for p in pens:
		if p.nw:
			row = null
			var tag := PanelContainer.new()
			var ts := StyleBoxFlat.new()
			ts.bg_color = Color(0, 0, 0, 0)
			ts.border_color = Color("#b8322a")
			ts.set_border_width_all(1)
			ts.content_margin_left = 3; ts.content_margin_right = 3
			tag.add_theme_stylebox_override("panel", ts)
			tag.add_child(Kit.label(String(C.TEXT.gradePenText.added), 11, Color("#b8322a")))
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			v.add_child(Kit.hbox([Kit.label(String(p.text), 12, Color("#b8322a"), true), tag], 4))
			continue
		var l := Kit.label(String(p.text), 12, Color("#5a5263"))
		l.custom_minimum_size.x = 181
		if row == null or row.get_child_count() >= 2:
			row = Kit.hbox([], 12)
			v.add_child(row)
		row.add_child(l)
	return v

# 권리증 위 등급 화살표(웹 .suArrow): 빈 바탕, 갈색 테, 잠기면 흐리게
static func _arrow(t: String, cb: Callable, disabled: bool) -> Button:
	var b := Button.new()
	b.text = t
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.227, 0.208, 0.259, 0.08) if st == "hover" else Color(0, 0, 0, 0)
		s.border_color = INK2 if st == "hover" else Color("#8f8576")
		s.set_border_width_all(2)
		s.content_margin_left = 9; s.content_margin_right = 9; s.content_margin_top = 2; s.content_margin_bottom = 2
		b.add_theme_stylebox_override(st, s)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]: b.add_theme_color_override(k, INK2)
	if disabled: b.modulate.a = 0.25
	b.pressed.connect(cb)
	return b

# 글 넣는 칸(웹 input): 먹선, 파인 홈, 고르면 금빛 테
static func _input() -> LineEdit:
	var inp := LineEdit.new()
	inp.custom_minimum_size = Vector2(130, 34)
	inp.add_theme_font_size_override("font_size", 15)
	inp.add_theme_color_override("font_color", Kit.TEXT)
	inp.add_theme_color_override("font_placeholder_color", Color("#6f6880"))
	for st in ["normal", "focus", "read_only"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("#0f0d14")
		s.border_color = Kit.ACC if st == "focus" else Color("#0b0a10")
		s.set_border_width_all(2)
		s.content_margin_left = 10; s.content_margin_right = 10; s.content_margin_top = 6; s.content_margin_bottom = 6
		inp.add_theme_stylebox_override(st, s)
	return inp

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
	if U.now() - float(J.or2(m.ui.get("setupAt"), -1e9)) < 1200: return
	var run = m.run
	if m.core.toGift(run):
		m.ui.sel = 0
		m.after_action()
		return
	m.begin_day()   # 주문이 있으면 begin_day 가 첫 주문을 골라요(v2.2 시험에는 게시판이 없어요)
