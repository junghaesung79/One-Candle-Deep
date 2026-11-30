# 정산(하루 끝): 오늘 주머니 → 금고. 웹 ui.js settleHtml / settleNext / stampProgress 를 옮긴 것.
# 숫자 세기 연출은 없어요(마지막 숫자만). 아래쪽 '같이 쓰는 조각'은 payment·final·box 도 preload 해서 써요.
# 판 밖 기록·도감·'처음' 안내는 ui/meta.gd(Meta).
extends RefCounted

static func build(m) -> Control:
	var run = m.run
	var core = m.core
	var S = run.settle
	var title: String
	if S.reason == "collapse": title = "쓰러졌습니다 · 구조꾼 곽 씨가 업고 나왔습니다"
	elif S.reason == "return": title = "일찍 올라왔습니다" + ((" · 버린 촛불 " + n(run.d.candle)) if run.get("d") != null and run.d.candle > 0 else "")
	elif J.t(core.CONFIG.features.get("embers")): title = "불씨까지 다 쓰고 올라왔습니다"
	else: title = "촛불을 다 쓰고 올라왔습니다"
	var dl := scene_dialog(n(S.day) + "일째 끝" + h2sub(" · " + title), 640, true, Kit.DIM)
	var c: VBoxContainer = dl.content
	if J.t(S.get("quote")): c.add_child(quote("구조꾼 곽 씨: \"" + str(S.quote) + "\""))
	c.add_child(h3("층별 수입"))
	var i := 0
	for fl in S.floors:
		if i >= 6: break
		i += 1
		c.add_child(row("지하 " + n(fl.depth) + "층 (" + str(core.RULES[fl.rule].name) + ")", Kit.fmt(fl.value)))
	var L = S.lines
	if J.t(L.get("gravel")): c.add_child(row("그중 자갈" + ("(큰 와르르)" if core.CONFIG.features.get("gravel") == "chain" else ""), Kit.fmt(L.gravel), true))
	if J.t(L.get("sold")): c.add_child(row("그중 곽 씨에게 판 도구", Kit.fmt(L.sold), true))
	if J.t(L.get("fee")): c.add_child(row("그중 일꾼 일당", "−" + Kit.fmt(L.fee), true))
	if J.t(L.get("kwak")): c.add_child(row(str(core.TEXT.vaultTools.kwakLine), Kit.fmt(L.kwak), true))
	if J.t(L.get("tooth")): c.add_child(row(str(core.TEXT.vaultTools.toothLine), "−" + Kit.fmt(L.tooth), true))
	if J.t(L.get("drip")): c.add_child(row("촛농 받이(남은 촛불)", Kit.fmt(L.drip)))
	for q in J.or2(S.get("vault"), []):   # 금고로 바로 들어간 돈(광차, 깊은 주머니, 이자 장부)
		c.add_child(row(str(q.label) + " · " + str(core.TEXT.vaultTools.vaultNote), Kit.fmt(q.n)))
	if J.t(L.get("order")): c.add_child(row("주문 보수", Kit.fmt(L.order)))
	# 오늘 주머니 ────▶ 금고 (연출 없이 마지막 숫자)
	var after = S.after if S.get("after") != null else S.before + S.net
	var bb := "오늘 주머니 [b]" + Kit.fmt(S.gross) + "[/b]"
	if J.t(S.get("lost")): bb += "  [font_size=12][color=#a59fb3](절반은 곽 씨 수고비 -" + Kit.fmt(S.lost) + ")[/color][/font_size]"
	bb += "  [color=#a59fb3]────▶[/color]  금고 " + Kit.fmt(S.before) + " → [b][font_size=24][color=#ffd25a]" + Kit.fmt(after) + "[/color][/font_size][/b]"
	var pocket := Kit.rich(bb, 592, 17)
	pocket.custom_minimum_size.y = 34
	c.add_child(pocket)
	if J.t(S.get("line")): c.add_child(quote("중개인 구 실장: \"" + str(S.line) + "\""))
	var o = run.get("order")
	if o != null and core.ORDER_BY_ID.has(o.id):
		var def = core.ORDER_BY_ID[o.id]
		var ob := "주문 " + str(def.text) + ": " + ("[color=#ffd25a]이뤘습니다[/color]" if J.t(o.get("done")) else n(min(o.prog, def.goal)) + "/" + n(def.goal) + " · 못 이뤘습니다")
		var ol := Kit.rich("[color=#a59fb3]" + ob + "[/color]", 592, 14)
		c.add_child(ol)
	var np = core.nextPayment(run)
	if np != null and np.day <= run.day and not (J.t(S.get("line")) and str(S.line).contains("도장")):
		c.add_child(Kit.rich(goal_line(m), 592, 15))
	if np != null and np.day > run.day: c.add_child(stamp_progress(m, np))   # 구 실장 말에 이미 있으면 되풀이하지 않아요
	var go := Kit.button("도장 찍으러 가기" if J.t(S.get("payDay")) else "상점으로", func(): m.act("afterSettle"), true)
	c.add_child(right_row([go]))
	return dl.root

# 다음 도장까지 얼마나 모았는지: 도장 모양 칸이 금고만큼 차요(reviews/16)
static func stamp_progress(m, np) -> Control:
	var run = m.run
	var names: Array = m.core.stampNames(run)
	var idx: int = m.core.pays(run).find(np)
	var have = min(run.cash, np.amount)
	var k: float = float(have) / float(np.amount) if J.t(np.amount) else 1.0
	var h := Kit.hbox([], 10)
	var slot := Panel.new()
	slot.custom_minimum_size = Vector2(34, 34)
	slot.add_theme_stylebox_override("panel", Kit.box(Color(0, 0, 0, 0), Color("#a59fb3"), 2))
	slot.clip_contents = true
	var fill := ColorRect.new()
	fill.color = Color(0.77, 0.26, 0.17, 0.55)
	fill.anchor_left = 0; fill.anchor_right = 1; fill.anchor_top = 1.0 - k; fill.anchor_bottom = 1
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(fill)
	h.add_child(slot)
	var right := Kit.vbox([], 3)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(0, 8)
	bar.add_theme_stylebox_override("panel", Kit.box(Color("#2a2633"), Color("#3a3542"), 1))
	var bf := ColorRect.new()
	bf.color = Color("#c4432b")
	bf.anchor_left = 0; bf.anchor_top = 0; bf.anchor_bottom = 1; bf.anchor_right = k
	bf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(bf)
	right.add_child(bar)
	var nm = names[idx] if idx >= 0 and idx < names.size() else np.name
	right.add_child(note(J.replace1(J.replace1(J.replace1(m.core.TEXT.firstRun.progress, "{name}", str(nm)), "{amt}", Kit.fmt(np.amount)), "{have}", Kit.fmt(have))))
	h.add_child(right)
	return h

# ================= 같이 쓰는 조각(payment·final·box 가 preload 해서 써요) =================

static func n(x) -> String:   # 숫자를 글자로(정수인 float 은 정수로)
	return str(J.num(x))

static func h2sub(t: String) -> String:   # 제목 뒤 곁말(날짜, 까닭)은 한 단 낮게
	return "[font_size=16][color=#c9c3d6]" + t + "[/color][/font_size]"

# 장면 창(웹 .dlg). page 면 위 72 px(날짜 줄)를 비우고 그 아래 가운데(웹 #stage.page), 아니면 화면 가운데.
# 창이 영역보다 길면 그 안에서 스크롤해요. 돌려주는 것: {root, content, frame}
static func scene_dialog(title_bb: String, width: float, page: bool, dim_color: Color, title_color: Color = Kit.ACC) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(dim_color))
	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 72 if page else 0)
	sc.size = Vector2(1280, 636 if page else 720)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(cc)
	var frame := PanelContainer.new()
	var s := Kit.box(Kit.PANEL, Kit.INK)
	s.content_margin_top = 18; s.content_margin_bottom = 18
	s.content_margin_left = 24; s.content_margin_right = 24
	frame.add_theme_stylebox_override("panel", s)
	frame.custom_minimum_size.x = width
	cc.add_child(frame)
	var v := Kit.vbox([], 8)
	frame.add_child(v)
	if title_bb != "":
		var t := Kit.rich(title_bb, width - 48, 21)
		t.add_theme_font_override("normal_font", Kit.bold_font())
		t.add_theme_color_override("default_color", title_color)
		v.add_child(t)
	return {"root": root, "content": v, "frame": frame}

static func quote(t: String, size: int = 15) -> Label:
	var l := Kit.para(t, 0, size, Kit.SUB)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func note(t: String, color: Color = Kit.MUTED) -> Label:
	var l := Kit.para(t, 0, 12, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func h3(t: String) -> Label:
	return Kit.label(t, 14, Kit.MUTED, true)

static func row(left: String, right: String, muted: bool = false) -> HBoxContainer:   # 웹 .row: 왼쪽 글, 오른쪽 숫자
	var size := 14 if muted else 15
	var col := Kit.MUTED if muted else Kit.TEXT
	var a := Kit.label(left, size, col)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := Kit.label(right, size, col)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return Kit.hbox([a, b], 16)

static func right_row(children: Array, gap: int = 10) -> HBoxContainer:   # 단추 줄(오른쪽 정렬)
	var h := Kit.hbox([], gap)
	h.alignment = BoxContainer.ALIGNMENT_END
	for ch in children: h.add_child(ch)
	return h

static func panel_box(children: Array, line: Color = Kit.PANEL_LINE, gap: int = 4) -> PanelContainer:   # 웹 .panel(안쪽 8·12)
	var p := PanelContainer.new()
	var s := Kit.box(Kit.PANEL, line)
	s.content_margin_top = 8; s.content_margin_bottom = 8; s.content_margin_left = 12; s.content_margin_right = 12
	p.add_theme_stylebox_override("panel", s)
	var v := Kit.vbox(children, gap)
	p.add_child(v)
	return p

# 02 6.1: "다음 도장까지 120 · 3일째" (BBCode)
static func goal_line(m) -> String:
	var G = m.core.goalInfo(m.run)
	if G == null: return ""
	if G.daysLeft == 0:
		return ("[color=#e5484d]오늘 도장 찍는 날[/color] · [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] 모자랍니다") if G.left > 0 else "[color=#ffd25a]오늘 도장 찍는 날[/color] · 도장 값이 찼습니다"
	if G.left <= 0: return "[color=#ffd25a]도장 값이 찼습니다[/color] · " + n(G.day) + "일째"
	return "다음 도장까지 [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] · " + n(G.day) + "일째"
