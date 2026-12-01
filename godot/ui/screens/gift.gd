# 선물 고르기(웹 giftHtml·giftGo 와 index.html 의 .cardRow·.giftOwn): 도장 선물(도구 셋 가운데 하나 또는 금고 돈, run.giftKind == 'stamp')과
# 판 시작 중개소 선물(v2.1, 지금 규칙 묶음에서는 꺼져 있어요). 장면 'gift' = run.phase 'gift'.
# 도구 카드·단추·창 틀은 상점(shop.gd)과 같은 것을 써요.
extends RefCounted

const Shop = preload("res://ui/screens/shop.gd")
const Box = preload("res://ui/screens/box.gd")

static func build(m) -> Control:
	var run = m.run
	var C = m.core
	var stamp_r: bool = run.get("giftKind") == "stamp"
	var full: bool = C.slotsUsed(run) >= C.slotsOf(run)
	var root := Shop.page_root()
	Shop.page_dim(root, Kit.BG)
	var title: String
	if stamp_r:
		var nm = J.g(C.stampNames(run), int(run.stamps) - 1)
		title = (String(nm) + " 선물") if J.t(nm) else String(C.TEXT.reward.title)
	else:
		title = String(C.TEXT.gift.title)
	var dl := Shop.auto_dlg(root, 900, 390, 72, Shop.h2_title(title))   # 장면: 날짜 줄 아래 가운데(웹 #stage.page)
	var c: VBoxContainer = dl.content
	var sc = Coach.screen_tut(m)   # 첫 계약 강제 안내(R146): 처음 받는 선물. 곽 씨 상자를 제목 아래에
	var tip = null
	if stamp_r:
		tip = Shop.tip_note(m, "gift")
		if sc != null:   # 곽 씨 상자가 같은 말을 해요. '처음' 한 줄은 띄우지 않아요
			m.ui.tipPending = null
			tip = null
	if sc != null: c.add_child(Coach.screen_box(m, sc))
	var q: String = String(C.TEXT.reward.enter) if stamp_r else (String(C.TEXT.gift.enter) if J.t(run.get("tutorial")) else String(C.TEXT.gift.enter) + " " + String(C.TEXT.gift.enter2))
	c.add_child(Box.quote("중개인 구 실장: \"%s\"" % q, 840))
	if stamp_r and full:   # 칸이 가득: 도구를 팔거나 소모품을 버려 비워요(R152)
		c.add_child(Box.gap(6))
		c.add_child(Kit.para(String(C.TEXT.reward.full), 840, 12, Kit.MUTED))
		c.add_child(Box.gap(6))
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 6)
		fl.add_theme_constant_override("v_separation", 6)
		for id in run.owned:
			var t = C.TOOL_BY_ID[id]
			var sid: String = id
			var b := Shop.btn("%s 팔기 +%s" % [t.name, Kit.fmt(C.sellPrice(run, id))], Coach.gate(m, "psell", func(): _ask_sell(m, sid)), false, not C.canRemove(run, id, false), 14, Vector2(8, 4))
			_icon(b, "icons." + String(t.icon))
			fl.add_child(b)
		for e in J.or2(run.get("consumables"), []):
			var k = C.CONS_BY_ID[e.id]
			var cid: String = e.id
			var b := Shop.btn("%s ×%s 버리기" % [k.name, J.str_(e.n)], Coach.gate(m, "gdrop", func(): _ask_drop(m, cid)), false, false, 14, Vector2(8, 4))
			_icon(b, "icons." + String(k.icon))
			fl.add_child(b)
		c.add_child(fl)
	var cards := Kit.hbox([], 24)   # 웹 .cardRow
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	if stamp_r and full: cards.modulate.a = 0.45
	var sel := int(J.or2(m.ui.get("sel"), 0))
	var opts: Array = J.or2(run.get("giftOpts"), [])
	for i in opts.size():
		var id = opts[i]
		var ii: int = i
		cards.add_child(Shop.tool_card(m, C.TOOL_BY_ID[id], Meta.tName(m, id), not Shop.seen(m, id), {"sel": sel == i, "on_click": Coach.gate(m, "giftcard", func():
			m.ui.sel = ii
			m.refresh())}))
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 8)
	pad.add_child(cards)
	c.add_child(pad)
	var row := Kit.hbox([], 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if not (stamp_r and full):   # 엮이는 도구를 고르려면 지금 가진 것이 보여야 해요(reviews/21 5). 칸이 차서 팔기 줄이 있으면 그 줄이 대신해요
		var own := Kit.hbox([], 4)
		own.alignment = BoxContainer.ALIGNMENT_CENTER
		var ol := Shop.lab("가진 도구 %s/%s" % [J.str_(C.slotsUsed(run)), J.str_(C.slotsOf(run))], 12, Kit.MUTED, true)
		own.add_child(ol)
		own.add_child(Box.gap(0))
		for id in run.owned:
			var t = C.TOOL_BY_ID[id]
			own.add_child(_slot("icons." + String(t.icon), Shop.RC.get(t.get("rarity"), Shop.RC["일반"]), Meta.tName(m, id), false))
		for e in J.or2(run.get("consumables"), []):
			var k = C.CONS_BY_ID[e.id]
			own.add_child(_slot("icons." + String(k.icon), Color("#8a7a62"), "%s ×%s" % [k.name, J.str_(e.n)], true))
		row.add_child(own)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	if stamp_r:
		row.add_child(Shop.btn(String(C.TEXT.reward.cash).replace("{cash}", Kit.fmt(J.or2(run.get("giftCash"), 0))), Coach.gate(m, "giftcash", func(): gift_go(m, -1)), full))
	if not (stamp_r and full):
		row.add_child(Shop.btn(String(C.TEXT.gift.button), Coach.gate(m, "gift", func(): gift_go(m, null)), true))
	c.add_child(Box.gap(14))
	c.add_child(row)
	if tip != null: Shop.tip_attach(m, tip, dl.frame)
	return root

static func _icon(b: Button, name: String) -> void:   # 단추 앞 작은 그림(16)
	b.icon = Spr.tex(name)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_constant_override("h_separation", 4)

# 가진 도구 칸(웹 .giftOwn .slot 28×28): 파인 돌 칸, 희귀도 테, 그림 16
static func _slot(ic: String, line: Color, tip: String, cons: bool) -> Control:
	var p := Shop.Pix.new()
	p.custom_minimum_size = Vector2(28, 28)
	var z := Rect2(0, 0, 28, 28)
	p.ops = [["r", z.grow(-2), Color("#17141d")], ["bev", z.grow(-2), 2, Color(0, 0, 0, 0.45), Color(1, 244 / 255.0, 220 / 255.0, 0.05)], ["cut", z, line]]
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.tooltip_text = tip
	var i := Shop.icon(ic, 16)
	i.position = Vector2(6, 6)
	p.add_child(i)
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
	var r = m.core.chooseGift(run, int(J.or2(m.ui.get("sel"), 0)) if i == null else i)
	if not J.t(r.get("ok")): return
	if J.t(r.get("id")): Shop.reveal(m, [r.id])
	m.ui.sel = 0
	if run.phase == "shop" or r.get("id") == null:   # 도장 선물 → 상점
		m.after_action()
		return
	m.ui.giftLine = "중개인 구 실장: \"%s\" · 받은 도구: %s" % [m.core.TEXT.gift.after, m.core.TOOL_BY_ID[r.id].name]
	if run.phase == "board": m.after_action()
	else: m.begin_day()
