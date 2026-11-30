# 밤 상점(심 씨 가게, 회색 상자 단계). 웹 prototype/src/ui.js 의 shopHtml·toolCardFace·buyTool·goNextDay·pqTabsHtml 를 옮긴 것.
# 판매대 위 도구 카드 셋(넷), 다른 물건, 가진 도구 팔기·자리 바꾸기, 소모품 버리기, 합치기, 남은 도장 모두 찍기, 다음 날로.
# 탭 줄(심 씨 가게 | 도 씨 평상), '처음' 안내, 도감 표시 같은 도우미는 도 씨 평상(back_room.gd)도 같이 써요.
# 그림·연출은 아직 없어요(사각형과 글자). 상인 방(v2.1 광산 안 상인)은 옮기지 않았어요.
extends RefCounted

const DLG := Rect2(100, 72, 1080, 636)    # 웹 .shopDlg 1080×636. #stage.page 에서 위 72 px(날짜 줄) 아래
const CARD := Vector2(176, 248)
const RT := {"일반": Color("#2a2633"), "고급": Color("#1f3a24"), "희귀": Color("#16284a"), "합침": Color("#2e1f44"), "유물": Color("#3a2e10")}
const WARN_T := Color("#ff8a7a")
const PAPER := Color("#efe7d6")
const PAPER_INK := Color("#1a120b")
const PAPER_WHO := Color("#6b4a2a")

static func build(m) -> Control:
	var run = m.run
	var C = m.core
	var T = C.TEXT
	var S = run.shop
	var np = C.nextPayment(run)
	var eve: bool = np != null and J.eq(np.day, run.day + 1)
	var root := page_root()
	page_dim(root, Kit.BG)
	var frame := Kit.panel(DLG, Kit.PANEL, Color("#c4432b") if eve else Kit.INK)
	root.add_child(frame)
	var v := Kit.vbox([], 0)
	v.position = Vector2(22, 14)
	v.size = Vector2(DLG.size.x - 44, DLG.size.y - 30)
	frame.add_child(v)
	var tabs = tabs_row(m, "shop")
	if tabs != null: v.add_child(tabs)
	# 머리: 제목·목표 한 줄 | 금고
	var title := "[color=#c9c3d6][font_size=16]지상 · 밤 · [/font_size][/color]상인 심 씨"
	if eve: title += " [font_size=12][bgcolor=#3a0f14][color=#f1ece2] 내일 도장 찍는 날 [/color][/bgcolor][/font_size]"
	var head_l := Kit.vbox([Kit.rich("[b]" + title + "[/b]", 0, 24), goal_line(m)], 2)
	head_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Kit.hbox([head_l, vault_box("금고", run.cash)], 8))
	# '처음' 안내(강제): 남은 도장 모두 찍기 → 흐름 → 합치기 → 다른 물건 가운데 처음 만난 하나
	var PO = C.payOffInfo(run)
	var tip = null
	if PO != null and J.t(PO.get("ok")): tip = tip_note(m, "payoff")
	if tip == null: tip = tip_note(m, "flow")
	if tip == null and not J.or2(S.get("fuse"), []).is_empty(): tip = tip_note(m, "fuse")
	if tip == null and J.t(S.get("rerolls")): tip = tip_note(m, "reroll")
	# 첫 계약 강제 안내(R146, coach.gd): 곽 씨 상자를 제목 아래에, '처음' 한 줄은 띄우지 않아요(같은 말을 두 번 하지 않게)
	var sc = Coach.screen_tut(m)
	if sc != null:
		m.ui.tipPending = null
		tip = null
		var cgap := Control.new(); cgap.custom_minimum_size.y = 6
		v.add_child(cgap)
		v.add_child(Coach.screen_box(m, sc))
	# 설명 칸(가진 도구·카드에 마우스를 올리면 바뀜). 아래에서 자리에 넣어요
	var desc := Kit.rich("", 356, 12)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var note = m.ui.get("shopNote")
	if note != null and Time.get_ticks_msec() - int(note.at) < 5000: desc.text = note.h
	else: desc.text = "[color=#a59fb3]가진 도구에 마우스를 올리면 설명이 보입니다.[/color]"
	# 가게 장면
	var scene := Kit.panel(Rect2(0, 0, 1032, 300), Color("#2a2129"), Kit.INK)
	scene.custom_minimum_size = Vector2(1032, 300)
	scene.mouse_filter = Control.MOUSE_FILTER_PASS
	var spacer8 := Control.new(); spacer8.custom_minimum_size.y = 8
	v.add_child(spacer8)
	v.add_child(scene)
	var sim := Kit.panel(Rect2(8, 102, 192, 144), Kit.WOOD, Kit.INK)
	var sim_l := Kit.label("심 씨", 14, Kit.TEXT, true); sim_l.position = Vector2(70, 60)
	sim.add_child(sim_l)
	scene.add_child(sim)
	var bub := paper_bubble("심 씨", T.shopTalk[int(run.day) % T.shopTalk.size()], 192)
	bub.position = Vector2(196, 48)
	scene.add_child(bub)
	var BI = C.backInfo(run)
	if J.t(BI.open):   # 도 씨 평상(R171): 오른쪽 끝 등불 아래 평상과 도 씨. 누르면 평상 창
		var pq := Kit.button("평상\n\n도 씨" + ("\n\n" + T.backRoom.tabDone if J.t(BI.done) else ""), Coach.gate(m, "tab", func(): open_back(m)))
		pq.tooltip_text = T.backRoom.door
		pq.position = Vector2(958, 62)
		pq.size = Vector2(70, 190)
		scene.add_child(pq)
	var stock: Array = S.stock
	var step: int = int(floor((954 - 418 - 176) / float(stock.size() - 1))) if stock.size() > 3 else 180
	for i in stock.size():
		scene.add_child(shop_card(m, i, Vector2(418 + i * step, 14), np, desc, sc))
	# 판매대 아래: 가진 것(왼쪽) | 설명·합치기·단추(오른쪽)
	var spacer22 := Control.new(); spacer22.custom_minimum_size.y = 22
	v.add_child(spacer22)
	var low := Kit.hbox([], 16)
	low.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(low)
	low.add_child(own_column(m, desc))
	var side := Kit.vbox([], 6)
	side.custom_minimum_size.x = 380
	low.add_child(side)
	var fl: Array = J.or2(S.get("fuse"), [])
	for fi in fl.size():   # 합치기: 재료 둘을 가진 밤. 곽 씨 말은 첫 칸에만
		side.add_child(fuse_panel(m, fl[fi], fi == 0))
	var dp := PanelContainer.new()
	var ds := Kit.box(Color("#17151d"), Kit.PANEL_LINE)
	ds.content_margin_left = 10; ds.content_margin_right = 10; ds.content_margin_top = 8; ds.content_margin_bottom = 8
	dp.add_theme_stylebox_override("panel", ds)
	dp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dp.custom_minimum_size.y = 60 if fl.is_empty() else 24   # 합치기 칸이 있는 밤은 설명 칸을 줄여 창 안에 들게
	dp.clip_contents = true
	dp.add_child(desc)
	side.add_child(dp)
	var btns := Kit.hbox([], 8)
	var rp: int = C.rerollPrice(run)
	var rr := Kit.button("다른 물건 %d" % rp, Coach.gate(m, "reroll", func(): m.act("reroll")), false, run.cash < rp)
	rr.name = "Reroll"
	if Coach.screen_marked(sc, "reroll"): Coach.mark(rr)
	btns.add_child(rr)
	var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(fill)
	if PO != null and J.t(PO.get("ok")):
		btns.add_child(Kit.button("남은 도장 모두 찍기 −" + Kit.fmt(PO.total), Coach.gate(m, "payoff", func(): ask_payoff(m))))
	var day_b := Kit.button("다음 날로", Coach.gate(m, "day", func(): go_next_day(m)), true)
	day_b.name = "NextDay"
	if Coach.screen_marked(sc, "day"): Coach.mark(day_b)
	day_b.add_theme_font_size_override("font_size", 16)
	day_b.custom_minimum_size = Vector2(130, 42)
	btns.add_child(day_b)
	side.add_child(btns)
	if tip != null: frame.add_child(tip_overlay(m, tip, frame.size))
	elif pq_meet_on(m, BI): root.add_child(pq_meet_overlay(m))
	return root

# ---------- 판매대 위 카드 ----------
static func shop_card(m, i: int, pos: Vector2, np, desc: RichTextLabel, coach = null) -> Control:
	var run = m.run
	var C = m.core
	var S = run.shop
	var id = S.stock[i]
	if id == null or String(id) == "":
		var e := Kit.panel(Rect2(pos, CARD), Color(0.078, 0.07, 0.1, 0.6), Color("#2a2633"))
		var el := Kit.label("빈 자리", 14, Color("#5d5868"))
		el.position = Vector2(60, 112)
		e.add_child(el)
		return e
	var t = C.TOOL_BY_ID[id]
	var sold: bool = S.get("sold") != null and J.t(S.sold.get(J.k(i)))   # 자리 번호 키는 글자(JS 객체 키와 같게)
	if sold:
		var sc := card_face(m, t, t_name(m, id), false)
		sc.position = pos
		sc.modulate = Color(0.6, 0.6, 0.6)
		var st := Kit.label("팔렸습니다", 18, Kit.WARN, true)
		var sp := PanelContainer.new()
		var sb := Kit.box(Color(0.1, 0.086, 0.125, 0.85), Kit.WARN, 3)
		sb.content_margin_top = 4; sb.content_margin_bottom = 4
		sp.add_theme_stylebox_override("panel", sb)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sp.add_child(st)
		sp.position = Vector2(22, 150)
		sp.size = Vector2(132, 36)
		sp.rotation_degrees = -10
		sc.add_child(sp)
		return sc
	var pr: int = C.priceOf(run, id)
	var can: bool = run.cash >= pr
	var left: int = run.cash - pr
	var short: int = max(0, np.amount - left) if np != null else 0
	var warn: bool = np != null and J.eq(np.day, run.day + 1) and left < np.amount
	var unk: bool = t.kind == "passive" and not seen(m, id)
	var c := card_face(m, t, t_name(m, id) if t.kind == "passive" else t.name, unk)
	c.position = pos
	if not can:
		c.modulate = Color(0.7, 0.68, 0.75)
	var hit := Button.new()   # 카드를 눌러도 삽니다
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.disabled = not can
	hit.position = Vector2.ZERO
	hit.size = CARD
	hit.pressed.connect(Coach.gate(m, "buy", func(): buy_tool(m, i)))
	hit.mouse_entered.connect(func(): desc.text = tool_desc(m, id))
	c.add_child(hit)
	if can and warn and short > 0:
		var wn := Kit.label("사면 내일 도장 값이 " + Kit.fmt(short) + " 모자랍니다", 12, WARN_T)
		wn.add_theme_stylebox_override("normal", Kit.box(Color("#2a1214"), Color("#2a1214"), 0))
		wn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wn.position = Vector2(10, 184)
		wn.size = Vector2(156, 30)
		wn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(wn)
	var tag := Kit.button(Kit.fmt(pr), Coach.gate(m, "buy", func(): buy_tool(m, i)), true, not can)
	tag.name = "Buy%d" % i
	if can and Coach.screen_marked(coach, "buy"): Coach.mark(tag)
	tag.tooltip_text = Kit.fmt(pr) + "에 사기"
	tag.position = Vector2(48, CARD.y - 18)
	tag.size = Vector2(80, 32)
	c.add_child(tag)
	return c

# 도구 카드 앞면(웹 toolCardFace): 종류 띠, 희귀도 보석, 그림 창(그림 대신 짧은 이름), 이름판, 설명 칸
static func card_face(m, t, name: String, unk: bool) -> Panel:
	var rc: Color = Kit.RARITY.get(t.get("rarity"), Kit.RARITY["일반"])
	var p := Kit.panel(Rect2(Vector2.ZERO, CARD), Color("#241f2c"), rc)
	p.get_theme_stylebox("panel").set_border_width_all(3)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var ax := Kit.label(axis_name(m, t), 12, Kit.SUB)
	ax.position = Vector2(10, 8)
	p.add_child(ax)
	var gem := ColorRect.new()
	gem.color = rc
	gem.position = Vector2(CARD.x - 22, 10)
	gem.size = Vector2(10, 10)
	gem.tooltip_text = String(J.or2(t.get("rarity"), ""))
	p.add_child(gem)
	var art := Kit.panel(Rect2(10, 30, CARD.x - 20, 76), RT.get(t.get("rarity"), RT["일반"]), Kit.INK)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var al := Kit.label("" if unk else String(J.or2(t.get("short"), t.name)), 14, Kit.MUTED)
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	al.size = art.size
	art.add_child(al)
	p.add_child(art)
	var plate := Kit.panel(Rect2(4, 110, CARD.x - 8, 24), Color("#3a2f24"), Kit.INK)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pl := Kit.label(name, 14, Kit.MUTED if unk else Color("#fff4dc"), true)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.clip_text = true
	pl.size = plate.size
	plate.add_child(pl)
	p.add_child(plate)
	var ds := Kit.para(String(t.desc), CARD.x - 32, 12, Color("#e9dfc8"))
	var dbox := Kit.panel(Rect2(10, 140, CARD.x - 20, 78), Color("#1a1620"), Color("#1a1620"))
	dbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dbox.clip_contents = true
	ds.position = Vector2(6, 3)
	ds.size = Vector2(CARD.x - 32, 72)
	ds.add_theme_constant_override("line_spacing", -1)
	dbox.add_child(ds)
	p.add_child(dbox)
	for ch in [ax, al, pl, ds]: ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# ---------- 가진 도구·소모품·유물 ----------
static func own_column(m, desc: RichTextLabel) -> Control:
	var run = m.run
	var C = m.core
	var T = C.TEXT
	var F = C.CONFIG.features
	var col := Kit.vbox([], 5)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var used: int = C.slotsUsed(run)
	var can_sell: bool = (J.t(F.get("sellBack")) or J.t(F.get("toolSell"))) and (not J.t(run.get("tutorial")) or used >= C.slotsOf(run))   # 첫 판은 칸이 찼을 때만 팔기(reviews/16)
	var lbl := "가진 도구 %d/%d" % [used, C.slotsOf(run)]
	if can_sell and used > 0:
		if J.t(F.get("toolSell")): lbl += " · 심 씨는 상점 값 그대로 삽니다" if C.owns(run, "regular") else " · 심 씨는 상점 값의 절반에 삽니다"
		else: lbl += " · 되팔면 산 값의 절반입니다"
	col.add_child(Kit.label(lbl, 12, Kit.MUTED, true))
	var sc := ScrollContainer.new()   # 넘치면 이 안에서만 스크롤해요
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(grid)
	col.add_child(sc)
	var owned: Array = run.owned
	for oi in owned.size():
		var id = owned[oi]
		var t = C.TOOL_BY_ID[id]
		var row := own_row(String(t.name), Kit.RARITY.get(t.get("rarity"), Kit.RARITY["일반"]))
		if can_sell:
			var rm: bool = C.canRemove(run, id, false)
			var sb := Kit.button(("팔기" if J.t(F.get("toolSell")) else "되팔기") + " +" + J.str_(C.sellPrice(run, id)), Coach.gate(m, "sell", func(): ask_sell(m, id)), false, not rm)
			if not rm: sb.tooltip_text = "이 도구를 빼면 칸이 모자랍니다"
			row.get_child(0).add_child(sb)
		row.mouse_entered.connect(func(): desc.text = tool_desc(m, id))
		var idx: int = oi
		var tn := String(t.name)
		row.set_drag_forwarding(func(_at): return _drag_data(row, idx, tn), func(_at, data): return data is Dictionary and data.has("oi"), func(_at, data): _drop(m, data, idx))   # 상점에서도 도구 자리를 끌어 바꿔요
		grid.add_child(row)
	for e in J.or2(run.get("consumables"), []):   # 소모품: 팔 수 없고 버릴 수만 있어요(돈 0)
		var k = C.CONS_BY_ID[e.id]
		var row := own_row(String(k.name) + " ×" + J.str_(e.n), Color("#c9b49c"))
		var cid = e.id
		row.get_child(0).add_child(Kit.button(T.cons.drop, Coach.gate(m, "drop", func(): ask_drop(m, cid))))
		row.mouse_entered.connect(func(): desc.text = cons_desc(m, cid))
		grid.add_child(row)
	if owned.is_empty() and J.or2(run.get("consumables"), []).is_empty():
		grid.add_child(Kit.label("아직 없습니다", 12, Kit.MUTED))
	var keeps: Array = J.or2(run.get("keeps"), [])
	if not keeps.is_empty():   # 유물
		col.add_child(Kit.label(T.keep.row, 12, Kit.MUTED, true))
		var kf := HFlowContainer.new()
		kf.add_theme_constant_override("h_separation", 12)
		for kid in keeps:
			var kk = C.KEEP_BY_ID[kid]
			var kl := Kit.label(String(kk.name), 12, Kit.TEXT)
			kl.mouse_filter = Control.MOUSE_FILTER_STOP
			kl.mouse_entered.connect(func(): desc.text = "[b][color=#ffd25a]" + esc(kk.name) + "[/color][/b] [color=#a59fb3]" + esc(T.keep.row) + "[/color]\n" + esc(kk.desc))
			kf.add_child(kl)
		col.add_child(kf)
	if J.t(C.CONFIG.shop.get("cons")):   # v2.1: 버튼으로 쓰는 것
		var probe: bool = J.t(F.get("probeBase")) or C.owns(run, "tapper")
		var parts: Array = []
		if probe: parts.append("두드려 보기")
		var cons: Array = J.or2(run.get("cons"), [])
		for a in cons: parts.append(String(C.TOOL_BY_ID[a.id].name) + " ×" + J.str_(a.n))
		var line := " · ".join(parts) + ("" if not cons.is_empty() else (" · " if probe else "") + "한 번 쓰는 물건은 없습니다")
		col.add_child(Kit.label("버튼으로 쓰는 것", 12, Kit.MUTED, true))
		col.add_child(Kit.label(line, 12, Kit.MUTED))
	return col

static func own_row(text: String, line: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Kit.box(Kit.PANEL, line)
	s.content_margin_top = 2; s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.y = 36
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var h := Kit.hbox([], 6)
	var n := Kit.label(text, 12, Kit.TEXT, true)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.clip_text = true
	h.add_child(n)
	p.add_child(h)
	return p

static func fuse_panel(m, fid, first: bool) -> Control:
	var C = m.core
	var T = C.TEXT
	var ft = C.TOOL_BY_ID[fid]
	var a = C.TOOL_BY_ID[ft.fusion[0]]
	var b = C.TOOL_BY_ID[ft.fusion[1]]
	var p := PanelContainer.new()
	var s := Kit.box(Kit.PANEL, Color("#a8781c"))
	s.content_margin_top = 8; s.content_margin_bottom = 8; s.content_margin_left = 10; s.content_margin_right = 10
	p.add_theme_stylebox_override("panel", s)
	var v := Kit.vbox([], 4)
	if first: v.add_child(Kit.para("구조꾼 곽 씨: \"" + T.fuse.talk + "\"", 356, 12, Kit.SUB))
	var nm := Kit.label(t_name(m, fid), 14, Kit.TEXT if seen(m, fid) else Kit.MUTED, true)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Kit.hbox([Kit.label(String(a.short) + "+" + String(b.short) + "→", 12, Kit.SUB), nm,
		Kit.button(T.fuse.button, Coach.gate(m, "fuse", func(): do_fuse(m, fid)), true)], 6)
	v.add_child(row)
	v.add_child(Kit.para(String(ft.desc), 356, 12, Kit.SUB))
	p.add_child(v)
	return p

# ---------- 행동 ----------
static func buy_tool(m, i: int) -> void:
	var bid = m.run.shop.stock[i] if m.run.get("shop") != null else null
	var r = m.core.buy(m.run, i)
	if J.t(r.get("ok")) and bid != null and m.core.TOOL_BY_ID[bid].kind == "passive": reveal(m, [bid])
	m.after_action()

static func ask_sell(m, id) -> void:
	var C = m.core
	m.ask_confirm(C.josa(C.TOOL_BY_ID[id].name, "을", "를") + " 파시겠습니까? 금고 +" + J.str_(C.sellPrice(m.run, id)), "네",
		func(): _sell(m, id), "아니요")

static func ask_drop(m, cid) -> void:
	var C = m.core
	var T = C.TEXT
	var txt: String = J.replace1(J.replace1(T.cons.dropAsk, "{name}", C.CONS_BY_ID[cid].name), "{n}", J.str_(C.consumableCount(m.run, cid)))
	m.ask_confirm(txt, T.cons.drop, func(): _drop_cons(m, cid), "그만두기")

static func do_fuse(m, fid) -> void:
	var C = m.core
	var T = C.TEXT
	if J.t(C.fuse(m.run, fid).get("ok")):
		reveal(m, [fid])
		var ft = C.TOOL_BY_ID[fid]
		var fa = C.TOOL_BY_ID[ft.fusion[0]].name
		var fb = C.TOOL_BY_ID[ft.fusion[1]].name
		var done: String = J.replace1(J.replace1(J.replace1(T.fuse.done, "{a}", C.josa(fa, "과", "와")), "{b}", C.josa(fb, "을", "를")), "{name}", C.josa(ft.name, "을", "를"))
		m.ui.shopNote = {"h": "[color=#ffd25a]" + esc(done) + "[/color]\n" + esc(ft.desc), "at": Time.get_ticks_msec()}   # 합친 것은 상점 설명 칸에 바로 알려요
	m.after_action()

static func ask_payoff(m) -> void:
	var I = m.core.payOffInfo(m.run)
	if I == null or not J.t(I.get("ok")): return
	m.ask_confirm("남은 도장 " + J.str_(I.count) + "개 값 " + Kit.fmt(I.total) + "을 지금 모두 내고 계약을 끝내시겠습니까? 남은 " + J.str_(I.daysLeft) + "일은 캐지 않습니다.", "모두 찍기",
		func(): m.act("payOff"), "더 캐기")

static func go_next_day(m) -> void:   # JS goNextDay(+ 고를 주문이 없으면 beginDay)
	var run = m.run
	if not J.t(m.core.nextDay(run).get("ok")):
		m.refresh()
		return
	if J.t(run.get("tutorial")) and run.day > 3:
		m.settings.tutorialDone = true
		m.save_settings()
	m.ui.sub = null
	m.ui.shopNote = null
	if run.phase == "board" and J.or2(run.get("orders"), []).is_empty():   # 고를 주문이 없으면 아침 게시판은 건너뛰어요
		m.core.startDay(run)
	m.after_action()

static func _sell(m, id) -> void:
	m.core.sellBack(m.run, id)
	m.after_action()

static func _drop_cons(m, cid) -> void:
	m.core.discardConsumable(m.run, cid)
	m.after_action()

static func _drag_data(row: Control, idx: int, name: String):
	row.set_drag_preview(Kit.label(name, 12, Kit.ACC, true))
	return {"oi": idx}

static func _drop(m, data, to: int) -> void:
	if J.t(m.core.moveTool(m.run, int(data.oi), to).get("ok")): m.call_deferred("after_action")

static func _tip_ack(m, tip: Dictionary) -> void:
	m.ui.tipAck[tip.k] = tip.at
	m.ui.tipPending = null
	m.refresh()

static func _meet_ok(m) -> void:
	mark_tip(m, "pqMeet")
	m.refresh()

# ---------- 설명 글(웹 shopDesc) ----------
static func axis_name(m, t) -> String:   # 화면에 '축'을 쓰지 않아요
	if t.get("kind") == "consumable": return "한 번 쓰는 물건"
	var A = m.core.TEXT.axisName
	return String(J.or2(A.get(J.or2(t.get("axis"), "")), A[""]))

static func tool_desc(m, id) -> String:
	var t = m.core.TOOL_BY_ID[id]
	var nm: String = t_name(m, id) if t.kind == "passive" else String(t.name)
	return "[b][color=#ffd25a]" + esc(nm) + "[/color][/b] [color=#a59fb3]" + esc(axis_name(m, t)) + "[/color]\n" + esc(t.desc) + synergy_line(m, t) + (mimic_line(m, id) if J.has(m.run.owned, id) else "")

static func synergy_line(m, t) -> String:
	var C = m.core
	var T = C.TEXT
	var run = m.run
	var out := ""   # R152: 엮임(같은 갈래 도구) 표시는 뺐어요
	if J.t(C.CONFIG.features.get("fusion")) and not J.t(run.get("tutorial")):   # 합쳐지는 재료: 만들어 본 적이 있으면 짝과 결과를, 없으면 귀띔만
		for q in C.TOOLS:
			if q.get("fusion") != null and J.has(q.fusion, t.id):
				var mate = C.TOOL_BY_ID[q.fusion[1] if q.fusion[0] == t.id else q.fusion[0]]
				var line: String = J.replace1(J.replace1(T.fuse.recipe, "{mate}", C.josa(mate.name, "과", "와")), "{name}", q.name) if seen(m, q.id) else String(T.fuse.hint)
				out += "\n[color=#ffd25a]" + esc(line) + "[/color]"
				break
	if run.get("boxed") != null and J.t(run.boxed.get(t.id)) and J.has(run.owned, t.id):
		out += "\n[color=#a59fb3]" + esc(T.fuse.old) + "[/color]"
	return out

static func mimic_line(m, id) -> String:   # 본뜬 연장: 지금 무엇을 베끼는지 한 줄
	if id != "mimic" or m.run == null: return ""
	var mt = m.core.mimicTarget(m.run)
	var s: String = ("지금 베끼는 도구: " + String(m.core.TOOL_BY_ID[mt].name)) if mt != null else "오른쪽 칸에 도구가 없습니다"
	return "\n[color=#c9c3d6]" + esc(s + " · " + m.core.TEXT.vaultTools.moveHint) + "[/color]"

static func cons_desc(m, id) -> String:
	var C = m.core
	var k = C.CONS_BY_ID.get(id)
	if k == null: return ""
	return "[b][color=#ffd25a]" + esc(k.name) + "[/color][/b] [color=#a59fb3]" + esc(C.TEXT.cons.kind) + " · " + J.str_(C.consumableCount(m.run, id)) + "개[/color]\n" + esc(k.desc) + "\n[color=#a59fb3]" + esc(C.TEXT.cons.noSell) + "[/color]"

static func goal_line(m) -> RichTextLabel:   # 02 6.1: "다음 도장까지 120 · 3일째"
	var run = m.run
	var G = m.core.goalInfo(run)
	var s := ""
	var tip := ""
	if G != null:
		if J.eq(G.daysLeft, 0):
			s = ("[color=#e5484d]오늘 도장 찍는 날[/color] · [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] 모자랍니다") if G.left > 0 else "[color=#ffd25a]오늘 도장 찍는 날[/color] · 도장 값이 찼습니다"
		elif G.left <= 0:
			s = "[color=#ffd25a]도장 값이 찼습니다[/color] · " + J.str_(G.day) + "일째"
		else:
			s = "다음 도장까지 [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] · " + J.str_(G.day) + "일째"
			if run.get("loan") != null and J.eq(run.loan.get("day"), G.day): tip = "심 씨에게 갚을 돈(" + Kit.fmt(run.loan.amount) + ")을 더한 값입니다"
	var r := Kit.rich(s, 0, 14)
	r.tooltip_text = tip
	if tip != "": r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r

static func vault_box(label: String, cash) -> Control:
	var p := PanelContainer.new()
	var s := Kit.box(Color("#1a1410"), Color("#5a3d28"))
	s.content_margin_top = 4; s.content_margin_bottom = 4; s.content_margin_left = 14; s.content_margin_right = 14
	p.add_theme_stylebox_override("panel", s)
	var h := Kit.hbox([Kit.label(label, 15, Kit.TEXT, true), Kit.label(Kit.fmt(cash), 18, Kit.ACC, true)], 8)
	p.add_child(h)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return p

static func paper_bubble(who: String, text: String, width: float) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Kit.box(PAPER, Kit.INK)
	s.content_margin_left = 10; s.content_margin_right = 10; s.content_margin_top = 8; s.content_margin_bottom = 8
	s.shadow_color = Color(0.02, 0.016, 0.03, 0.6)
	s.shadow_offset = Vector2(4, 4)
	s.shadow_size = 1
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = width
	var w := Kit.label(who, 12, PAPER_WHO, true)
	var t := Kit.para(text, width - 20, 14, PAPER_INK)
	t.add_theme_font_override("font", Kit.bold_font())
	p.add_child(Kit.vbox([w, t], 2))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# ---------- 같이 쓰는 것(도 씨 평상도 씀) ----------
static func page_root() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root

# 장면 바탕: 화면 전체를 덮되 날짜·달력·톱니 줄(808, 12, 432×48)만 비워요(웹 #stage.page)
static func page_dim(root: Control, color: Color) -> void:
	for r in [Rect2(0, 0, 1280, 12), Rect2(0, 12, 808, 48), Rect2(1240, 12, 40, 48), Rect2(0, 60, 1280, 660)]:
		var c := ColorRect.new()
		c.color = color
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		root.add_child(c)

# 상점 맨 위 탭 줄(R171): 심 씨 가게 | 도 씨 평상. 지금 보는 쪽이 켜져요
static func tabs_row(m, on: String):
	var BI = m.core.backInfo(m.run)
	var T = m.core.TEXT.backRoom
	if not J.t(BI.open) or J.t(m.run.get("practice")): return null
	var h := Kit.hbox([], 4)
	var a := tab_button(T.tabShop, on == "shop", Coach.gate(m, "tab", func(): close_back(m)) if on == "pq" else Callable())
	if on == "pq" and J.t(BI.live):
		a.disabled = true
		a.tooltip_text = T.live
	var b := tab_button(T.tabPq + ("  · " + T.tabDone if J.t(BI.done) else ""), on == "pq", Coach.gate(m, "tab", func(): open_back(m)) if on == "shop" else Callable())
	b.name = "TabPq"
	h.add_child(a)
	h.add_child(b)
	var line := ColorRect.new()
	line.color = Color("#5a3d28")
	line.custom_minimum_size = Vector2(0, 2)
	var v := Kit.vbox([h, line], 0)
	var gap := Control.new(); gap.custom_minimum_size.y = 8
	v.add_child(gap)
	return v

static func tab_button(text: String, on: bool, cb: Callable) -> Button:
	var b := Kit.button(text, cb)
	var base := Color("#3a2614") if on else Color("#241a12")
	for st in ["normal", "hover", "pressed"]:
		var s := Kit.box(base if st != "hover" or on else Color("#2e2216"), Kit.INK)
		s.content_margin_left = 18; s.content_margin_right = 18; s.content_margin_top = 5; s.content_margin_bottom = 4
		if on:
			s.border_width_top = 3
			s.border_color = Color("#c9a227")
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color("#fff4c2") if on else Kit.MUTED)
	b.add_theme_color_override("font_hover_color", Color("#fff4c2") if on else Kit.ACC)
	return b

static func open_back(m) -> void:
	if not J.t(m.core.backInfo(m.run).open): return
	mark_tip(m, "pqMeet")
	m.ui.backStake = 0
	m.ui.sub = "back"
	m.refresh()

static func close_back(m) -> void:
	if J.t(m.core.backInfo(m.run).live): return
	if J.t(m.run.get("practice")):   # 임시 연습 판: 닫으면 타이틀로(저장된 판은 그대로)
		m.run = m._load_var(m.SAVE_RUN, null)
		m.go_title()
		return
	m.ui.sub = null
	m.refresh()

# ---------- '처음' 안내(R124, R148): 처음 만난 장면에서 창을 어둡게 하고 확인만 눌리게 ----------
static func tip_note(m, k: String):
	var run = m.run
	if J.t(run.get("skipTips")):   # 첫 판 안내를 건너뛴 판: 안내서에만 남겨요
		mark_tip(m, k)
		return null
	if m.ui.get("tipAck") == null: m.ui.tipAck = {}
	if m.ui.get("tipAt") == null: m.ui.tipAt = {}
	if J.t(run.get("practice")):   # 임시 연습 판: 이 실행에서 한 번 보여 주되 설정에는 남기지 않아요
		if m.ui.tipAck.get(k) == "practice": return null
		m.ui.tipPending = {"k": k, "at": "practice"}
		return m.ui.tipPending
	var at := "%s:%s:%s" % [run.phase, J.str_(run.day), J.str_(run.stamps)]
	if tip_seen(m, k) and m.ui.tipAt.get(k) != at: return null
	if m.ui.tipAck.get(k) == at: return null
	mark_tip(m, k)
	m.ui.tipAt[k] = at
	m.ui.tipPending = {"k": k, "at": at}
	return m.ui.tipPending

# 창 위에 겹쳐 뜨는 안내(웹 .tipNote.forced: 창 아래쪽, 창은 어둡게). size 는 창 크기
static func tip_overlay(m, tip: Dictionary, size: Vector2) -> Control:
	var T = m.core.TEXT
	var M = T.guide.meet[tip.k]
	var o := Control.new()
	o.position = Vector2.ZERO
	o.size = size
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := ColorRect.new()
	d.color = Color(0.043, 0.04, 0.063, 0.55)
	d.size = size
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	o.add_child(d)
	var p := PanelContainer.new()
	var s := Kit.box(Color("#2a2418"), Kit.ACC)
	s.content_margin_left = 14; s.content_margin_right = 14; s.content_margin_top = 10; s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	var w: float = size.x - 44
	var ok := Kit.button(T.coach.ok, func(): _tip_ack(m, tip), true)
	var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(Kit.vbox([Kit.rich("[b][color=#ffd25a]" + esc(T.guide.note) + " · " + esc(M[0]) + "[/color][/b]  " + esc(M[1]), w - 28, 14), Kit.hbox([fill, ok])], 10))
	p.custom_minimum_size.x = w
	o.add_child(p)
	p.position = Vector2(22, size.y - 58 - 110)
	p.resized.connect(func(): p.position.y = size.y - 58 - p.size.y)
	return o

# 도 씨 평상 첫 만남(심 씨 한마디, 강제 안내). 상점의 '처음' 안내가 먼저예요
static func pq_meet_on(m, BI) -> bool:
	var run = m.run
	if J.t(run.get("practice")) or m.ui.sub != null or run.phase != "shop" or J.t(run.get("skipTips")) or J.t(run.get("tutorial")): return false
	return J.t(BI.open) and not tip_seen(m, "pqMeet")

static func pq_meet_overlay(m) -> Control:
	var T = m.core.TEXT.backRoom
	var o := page_root()
	page_dim(o, Color(0.043, 0.04, 0.063, 0.55))
	var p := PanelContainer.new()
	var s := Kit.box(PAPER, Color("#5a3d28"), 3)
	s.content_margin_left = 28; s.content_margin_right = 28; s.content_margin_top = 22; s.content_margin_bottom = 22
	s.shadow_color = Kit.INK
	s.shadow_offset = Vector2(6, 6)
	s.shadow_size = 1
	p.add_theme_stylebox_override("panel", s)
	p.position = Vector2(340, 190)
	p.custom_minimum_size.x = 600
	var txt := Kit.para(T.meet, 544, 20, PAPER_INK)
	txt.add_theme_font_override("font", Kit.bold_font())
	var ok := Kit.button(m.core.TEXT.coach.ok, func(): _meet_ok(m), true)
	var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(Kit.vbox([Kit.label(T.meetWho, 14, PAPER_WHO, true), txt, Kit.hbox([fill, ok])], 10))
	o.add_child(p)
	return o

# ---------- 판 밖 기록(Meta 가 있으면 그쪽을, 없으면 같은 규칙으로 여기서) ----------
static func _meta():
	return load("res://ui/meta.gd") if ResourceLoader.exists("res://ui/meta.gd") else null

static func seen(m, id) -> bool:
	var s = m.codex.get("seen")
	return s != null and J.t(s.get(id))

static func t_name(m, id) -> String:   # 안 가져 본 도구는 이름을 가려요(효과는 보여요)
	return String(m.core.TOOL_BY_ID[id].name) if seen(m, id) else String(m.core.TEXT.unknownTool)

static func tip_seen(m, k: String) -> bool:
	var M = _meta()
	if M != null and M.has_method("tipSeen"): return M.tipSeen(m, k)
	var tips = J.or2(m.settings.get("tips"), {})
	var once = J.or2(m.settings.get("bubblesOnce"), {})
	return J.t(tips.get(k)) or J.t(once.get(k)) or (k == "chunk" and J.t(once.get("gold"))) or (k == "box" and J.t(once.get("boxHere")))

static func mark_tip(m, k: String) -> void:
	var M = _meta()
	if M != null and M.has_method("markTip"):
		M.markTip(m, k)
		return
	if m.settings.get("tips") == null: m.settings.tips = {}
	if J.t(m.settings.tips.get(k)): return
	m.settings.tips[k] = true
	m.save_settings()

static func codex_mark(m, ids: Array) -> Array:
	var M = _meta()
	if M != null and M.has_method("codexMark"): return M.codexMark(m, ids)
	if m.codex.get("seen") == null: m.codex.seen = {}
	var nw: Array = []
	for id in ids:
		if id != null and not J.t(m.codex.seen.get(id)):
			m.codex.seen[id] = 1
			nw.append(id)
	if not nw.is_empty(): m.save_codex()
	return nw

# 처음 가진 도구는 이름이 열려요. 상점 설명 칸에도 띄워요
static func reveal(m, ids: Array) -> void:
	var MT = _meta()
	if MT != null and MT.has_method("reveal"):
		MT.reveal(m, ids)
		return
	var nw := codex_mark(m, ids)
	if nw.is_empty(): return
	var now := Time.get_ticks_msec()
	if m.ui.get("revealAt") == null: m.ui.revealAt = {}
	for id in nw: m.ui.revealAt[id] = now
	if m.run != null:
		if m.run.get("newSeen") == null: m.run.newSeen = []
		m.run.newSeen.append_array(nw)
	var last = nw[nw.size() - 1]
	var t = m.core.TOOL_BY_ID.get(last)
	if t == null: t = m.core.KEEP_BY_ID.get(last)
	m.ui.shopNote = {"h": "[color=#ffd25a]" + esc(m.core.TEXT.revealed) + "[/color] [b]" + esc(t.name) + "[/b]\n" + esc(t.desc), "at": now}

static func esc(s) -> String:   # BBCode 안에 넣는 글(대괄호를 글자로)
	return str(s).replace("[", "[lb]")
