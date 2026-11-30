# 선물 고르기(웹 giftHtml·giftGo): 도장 선물(도구 셋 가운데 하나 또는 금고 돈, run.giftKind == 'stamp')과
# 판 시작 중개소 선물(v2.1, 지금 규칙 묶음에서는 꺼져 있어요). 장면 'gift' = run.phase 'gift'.
extends RefCounted

static func build(m) -> Control:
	var run = m.run
	var C = m.core
	var stamp_r: bool = run.get("giftKind") == "stamp"
	var full: bool = C.slotsUsed(run) >= C.slotsOf(run)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Kit.BG))
	var title: String
	if stamp_r:
		var nm = J.g(C.stampNames(run), int(run.stamps) - 1)
		title = (String(nm) + " 선물") if J.t(nm) else String(C.TEXT.reward.title)
	else:
		title = String(C.TEXT.gift.title)
	var d := Kit.dialog(title, 900, 96)
	var sc = Coach.screen_tut(m)   # 첫 계약 강제 안내(R146): 처음 받는 선물. 곽 씨 상자를 제목 아래에
	if sc != null:
		var cb := Coach.screen_box(m, sc)
		d.content.add_child(cb)
		d.content.move_child(cb, 1 if title != "" else 0)
	var q: String = String(C.TEXT.reward.enter) if stamp_r else (String(C.TEXT.gift.enter) if J.t(run.get("tutorial")) else String(C.TEXT.gift.enter) + " " + String(C.TEXT.gift.enter2))
	d.content.add_child(Kit.para("중개인 구 실장: \"%s\"" % q, 844, 15, Kit.SUB))
	if stamp_r and full:   # 칸이 가득: 도구를 팔거나 소모품을 버려 비워요(R152)
		d.content.add_child(Kit.para(String(C.TEXT.reward.full), 844, 12, Kit.MUTED))
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 6)
		fl.add_theme_constant_override("v_separation", 6)
		for id in run.owned:
			var t = C.TOOL_BY_ID[id]
			var sid: String = id
			fl.add_child(Kit.button("%s 팔기 +%s" % [t.name, Kit.fmt(C.sellPrice(run, id))], func(): _ask_sell(m, sid), false, not C.canRemove(run, id, false)))
		for e in J.or2(run.get("consumables"), []):
			var k = C.CONS_BY_ID[e.id]
			var cid: String = e.id
			fl.add_child(Kit.button("%s ×%s 버리기" % [k.name, J.str_(e.n)], func(): _ask_drop(m, cid)))
		d.content.add_child(fl)
	var cards := Kit.hbox([], 16)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	if stamp_r and full: cards.modulate.a = 0.45
	var sel := int(J.or2(m.ui.get("sel"), 0))
	var opts: Array = J.or2(run.get("giftOpts"), [])
	for i in opts.size():
		cards.add_child(tool_card(m, opts[i], sel == i, func():
			m.ui.sel = i
			m.refresh()))
	d.content.add_child(cards)
	var row := Kit.hbox([], 10)
	if not (stamp_r and full):   # 엮이는 도구를 고르려면 지금 가진 것이 보여야 해요(reviews/21 5)
		var own := Kit.hbox([], 4)
		own.add_child(Kit.label("가진 도구 %s/%s" % [J.str_(C.slotsUsed(run)), J.str_(C.slotsOf(run))], 14, Kit.TEXT))
		for id in run.owned:
			var t = C.TOOL_BY_ID[id]
			own.add_child(_slot(String(J.or2(t.get("short"), t.name)), Kit.RARITY.get(t.get("rarity"), Kit.PANEL_LINE), Meta.tName(m, id)))
		for e in J.or2(run.get("consumables"), []):
			var k = C.CONS_BY_ID[e.id]
			own.add_child(_slot(String(J.or2(k.get("short"), k.name)), Kit.PANEL_LINE, "%s ×%s" % [k.name, J.str_(e.n)]))
		row.add_child(own)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	if stamp_r:
		row.add_child(Kit.button(String(C.TEXT.reward.cash).replace("{cash}", Kit.fmt(J.or2(run.get("giftCash"), 0))), func(): gift_go(m, -1), full))
	if not (stamp_r and full):
		row.add_child(Kit.button(String(C.TEXT.gift.button), func(): gift_go(m, null), true))
	d.content.add_child(row)
	root.add_child(d.root)
	if stamp_r:
		var tip = Meta.tipNote(m, "gift")
		if sc != null: m.ui.tipPending = null   # 곽 씨 상자가 같은 말을 해요. '처음' 한 줄은 띄우지 않아요
		elif tip != null: root.add_child(tip)
	return root

# 도구 카드(웹 .tcard + toolCardFace, 176×248). 그림 대신 짧은 이름
static func tool_card(m, id, selected: bool, on_press: Callable) -> Control:
	var C = m.core
	var t = C.TOOL_BY_ID[id]
	var unk: bool = not J.or2(m.codex.get("seen"), {}).has(id)
	var rc: Color = Kit.RARITY.get(t.get("rarity"), Color("#7c7889"))
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(176, 248)
	var bs := Kit.box(Color("#241f2c"), Kit.ACC if selected else rc, 3)
	b.add_theme_stylebox_override("normal", bs)
	b.add_theme_stylebox_override("hover", Kit.box(Color("#2c2636"), Kit.ACC, 3))
	b.add_theme_stylebox_override("pressed", bs)
	var ax := Kit.label(Meta.axisName(m, t), 12, Kit.SUB)
	ax.position = Vector2(10, 8)
	b.add_child(ax)
	var gem := ColorRect.new()
	gem.color = rc
	gem.position = Vector2(156, 10)
	gem.size = Vector2(10, 10)
	gem.tooltip_text = String(J.or2(t.get("rarity"), ""))
	b.add_child(gem)
	var art := Panel.new()
	art.position = Vector2(10, 30)
	art.size = Vector2(156, 76)
	art.add_theme_stylebox_override("panel", Kit.box(Color("#2a2633"), Kit.INK))
	var sh := Kit.label(String(J.or2(t.get("short"), "")), 20, Kit.MUTED, true)
	sh.position = Vector2(0, 24)
	sh.size = Vector2(156, 28)
	sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	art.add_child(sh)
	b.add_child(art)
	var plate := ColorRect.new()
	plate.color = Color("#3a2f24")
	plate.position = Vector2(4, 110)
	plate.size = Vector2(168, 24)
	var pl := Kit.label(Meta.tName(m, id), 14, Kit.MUTED if unk else Color("#fff4dc"), true)
	pl.size = Vector2(168, 24)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(pl)
	b.add_child(plate)
	var ds := Kit.para(String(t.desc), 156, 12, Color("#e9dfc8"))
	ds.position = Vector2(10, 140)
	ds.size = Vector2(156, 96)
	ds.clip_text = true
	b.add_child(ds)
	for c in b.get_children(): _ignore_mouse(c)
	b.pressed.connect(on_press)
	return b

static func _ignore_mouse(n: Node) -> void:
	if n is Control: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children(): _ignore_mouse(c)

static func _slot(text: String, line: Color, tip: String) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(28, 28)
	p.add_theme_stylebox_override("panel", Kit.box(Kit.PANEL, line))
	p.tooltip_text = tip
	var l := Kit.label(text.substr(0, 1), 12, Kit.TEXT, true)
	l.size = Vector2(28, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

static func _ask_sell(m, sid: String) -> void:
	var C = m.core
	m.ask_confirm(C.josa(C.TOOL_BY_ID[sid].name, "을", "를") + " 파시겠습니까? 금고 +" + J.str_(C.sellPrice(m.run, sid)), "네", func():
		C.sellBack(m.run, sid)
		m.after_action(), "아니요")

static func _ask_drop(m, cid: String) -> void:
	var C = m.core
	m.ask_confirm(C.josa(C.CONS_BY_ID[cid].name, "을", "를") + " 버리시겠습니까? 받는 돈은 없습니다.", "버리기", func():
		C.discardConsumable(m.run, cid)
		m.after_action(), "그대로 두기")

static func gift_go(m, i) -> void:   # 웹 giftGo. i == -1 이면 도구 대신 금고 돈
	var run = m.run
	var sc = Coach.screen_tut(m)
	if sc != null and sc.get("done") == "gift": run.taught.gift = true   # 첫 계약 안내: 선물을 받으면 끝
	var r = m.core.chooseGift(run, int(J.or2(m.ui.get("sel"), 0)) if i == null else i)
	if not J.t(r.get("ok")): return
	if J.t(r.get("id")): Meta.reveal(m, [r.id])
	m.ui.sel = 0
	if run.phase == "shop":   # 도장 선물 → 상점
		m.after_action()
		return
	m.ui.giftLine = "중개인 구 실장: \"%s\" · 받은 도구: %s" % [m.core.TEXT.gift.after, m.core.TOOL_BY_ID[r.id].name]
	if run.phase == "board": m.after_action()
	else: m.begin_day()
