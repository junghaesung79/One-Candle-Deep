# 옛 연장함: 캔 자리에서 도구(또는 소모품 묶음) 하나를 고르거나 곽 씨에게 넘겨요. 칸이 가득이면 하나를 내려놓아요.
# 유물이 든 연장함은 챙기기/두고 가기. 웹 ui.js boxHtml·keepHtml·boxGo·isPart·rarAttr 와 index.html 의 .cardRow·.cardCol·.tcard.cons·.fork 를 옮긴 것.
# 도구 카드·단추·창 틀은 상점(shop.gd)과 같은 것을 써요.
extends RefCounted

const Shop = preload("res://ui/screens/shop.gd")
const DIM_BOX := Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.78)

static func build(m) -> Control:
	if J.t(m.run.boxOffer.get("keep")): return _keep(m)
	var run = m.run
	var core = m.core
	var B = run.boxOffer
	var opts: Array = B.opts
	var cons = B.get("cons")
	var n_pick: int = opts.size() + (1 if cons != null else 0)
	var pv = core.boxPassValue(run)
	if m.ui.get("boxSel") == null or int(m.ui.boxSel) >= n_pick: m.ui.boxSel = 0
	var sel: int = int(m.ui.boxSel)
	var sel_cons: bool = cons != null and sel == opts.size()
	var full: bool = (not core.consumableFits(run, cons.id)) if sel_cons else core.slotsUsed(run) >= core.slotsOf(run)   # 소모품 묶음은 같은 것이 있으면 칸이 가득이어도 쌓여요
	var drop = m.ui.get("boxDrop")
	if drop != null and not run.owned.has(drop) and not J.t(core.consumableCount(run, drop)):
		m.ui.boxDrop = null; drop = null
	var root := Shop.page_root()
	root.add_child(Kit.dim(DIM_BOX))
	var dl := Shop.auto_dlg(root, 860, 360, 20, Shop.h2_title(str(core.TEXT.box.title), "icons.box", "그을림" if J.t(B.get("scorch")) else ""))
	var c: VBoxContainer = dl.content
	var tip = Shop.tip_note(m, "box")
	if tip == null and cons != null: tip = Shop.tip_note(m, "cons")
	c.add_child(quote("구조꾼 곽 씨: \"" + str(B.quote) + "\"", 800))
	if n_pick > 0:
		var cards := Kit.hbox([], 24)   # 웹 .cardRow: 가운데, 위 18 아래 8
		cards.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in opts.size():
			var id = opts[i]
			var t = core.TOOL_BY_ID[id]
			var ii: int = i
			var colv := Kit.vbox([], 8)
			colv.add_child(Shop.tool_card(m, t, Meta.tName(m, id), not Shop.seen(m, id), {"sel": sel == i, "on_click": func(): _pick(m, ii)}))
			if J.t(core.CONFIG.features.get("fusion")) and not J.t(run.get("tutorial")) and _is_part(m, id):
				colv.add_child(hint(str(core.TEXT.fuse.boxHint), Kit.ACC))
			cards.add_child(colv)
		if cons != null:   # 소모품 묶음 카드: 흙빛 테두리
			var k = core.CONS_BY_ID[cons.id]
			var have = core.consumableCount(run, cons.id)
			var ci: int = opts.size()
			var colv := Kit.vbox([], 8)
			colv.add_child(Shop.tool_card(m, k, str(k.name), false, {"sel": sel_cons, "rc": Shop.CONS_RC, "rt": Shop.CONS_RT, "ax": str(core.TEXT.cons.boxNote), "cnt": cons.n, "on_click": func(): _pick(m, ci)}))
			if J.t(have): colv.add_child(hint(J.replace1(core.TEXT.cons.have, "{n}", J.str_(have)), Kit.SUB))
			cards.add_child(colv)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 18)
		pad.add_theme_constant_override("margin_bottom", 8)
		pad.add_child(cards)
		c.add_child(pad)
	else:
		c.add_child(gap(10))
		c.add_child(Kit.para("쓸 만한 도구는 이미 다 가졌습니다", 800, 12, Kit.MUTED))
	if full and n_pick > 0:   # 칸이 가득: 하나를 내려놓아요(곽 씨가 4분의 1 값에 받아 감)
		c.add_child(gap(12))
		c.add_child(Kit.para(str(core.TEXT.box.full), 800, 12, Kit.WARN))
		c.add_child(gap(6))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		for id in run.owned:
			var t = core.TOOL_BY_ID[id]
			var ok: bool = core.canRemove(run, id, true)
			var b := Shop.btn(str(t.short) + "  +" + Kit.fmt(core.toolValue(run, id, "site")), _pick_drop(m, id), drop == id, not ok, 14, Vector2(8, 4))
			b.icon = Spr.tex("icons." + str(t.icon))
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.add_theme_constant_override("h_separation", 4)
			if not ok: b.tooltip_text = "이 도구를 빼면 칸이 모자랍니다"
			flow.add_child(b)
		for e in J.or2(run.get("consumables"), []):   # 소모품을 내려놓으면 돈은 없어요
			var k = core.CONS_BY_ID[e.id]
			var b := Shop.btn(str(k.name) + " ×" + J.str_(e.n) + "  +0", _pick_drop(m, e.id), drop == e.id, false, 14, Vector2(8, 4))
			b.icon = Spr.tex("icons." + str(k.icon))
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.add_theme_constant_override("h_separation", 4)
			flow.add_child(b)
		c.add_child(flow)
	var pass_t: String = J.replace1(core.TEXT.box.pass if n_pick > 0 else core.TEXT.box.passEmpty, "{n}", Kit.fmt(pv))
	var pass_b := Shop.btn(pass_t, func(): _go(m, -1))
	pass_b.tooltip_text = "두고 가면 돈은 오늘 주머니로 들어갑니다"
	var row := Kit.hbox([], 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(pass_b)
	if n_pick > 0: row.add_child(Shop.btn("바꿔서 가져가기" if full else "가져가기", func(): _go(m, int(J.or2(m.ui.get("boxSel"), 0))), true, full and drop == null))
	c.add_child(gap(14))
	c.add_child(row)
	if tip != null: Shop.tip_attach(m, tip, dl.frame)
	return root

# 유물: 하나뿐이라 챙기거나 두고 가요(웹 .fork.panel, 유물 금빛 테)
static func _keep(m) -> Control:
	var run = m.run
	var core = m.core
	var B = run.boxOffer
	var k = core.KEEP_BY_ID[B.keep]
	Shop.mark_tip(m, "relic")   # 풀이는 아래 줄(유물 설명)이 늘 하고 있어서 안내서에만 남겨요
	var root := Shop.page_root()
	root.add_child(Kit.dim(DIM_BOX))
	var dl := Shop.auto_dlg(root, 560, 360, 20, Shop.h2_title(str(core.TEXT.keep.title), "icons.box"))
	var c: VBoxContainer = dl.content
	c.add_child(quote("구조꾼 곽 씨: \"" + str(B.quote) + "\"", 500))
	c.add_child(gap(10))
	var known: bool = Shop.seen(m, k.id)
	var p := PanelContainer.new()
	Shop.backed(p, [16, 16, 16, 16], func(z: Rect2): return [["r", z.grow(-2), Color("#1d1a24")], ["bev", z.grow(-2), 4, Color(1, 244 / 255.0, 220 / 255.0, 0.04), Color(0, 0, 0, 0)], ["cut", z, Shop.RC["유물"]]])
	p.custom_minimum_size.y = 150
	var nm := Shop.lab(Meta.kName(m, k.id), 19, Kit.TEXT if known else Color("#8f86a3"), true)
	var tx := Kit.para(str(k.desc), 468, 15, Color("#efe7d6"))
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := Shop.icon("icons." + str(k.icon), 48)
	p.add_child(Kit.vbox([ic, gap(4), nm, tx], 4))
	c.add_child(p)
	c.add_child(gap(8))
	c.add_child(Kit.para(str(core.TEXT.keep.note), 500, 12, Kit.MUTED))
	var row := Kit.hbox([Shop.btn(str(core.TEXT.keep.leave), func(): _go(m, -1)), Shop.btn(str(core.TEXT.keep.take), func(): _go(m, 0), true)], 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	c.add_child(gap(14))
	c.add_child(row)
	return root

static func quote(t: String, w: float) -> Control:   # 웹 .quote: 15 px, 위아래 8
	var l := Kit.para(t, w, 15, Kit.SUB)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_top", 8)
	mc.add_theme_constant_override("margin_bottom", 8)
	mc.add_child(l)
	return mc

static func hint(t: String, col: Color) -> Label:   # 웹 .cardCol .hint: 카드 폭, 가운데
	var l := Kit.para(t, 176, 12, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 176
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func gap(h: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size.y = h
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g

static func _pick(m, i: int) -> void:
	m.ui.boxSel = i
	m.refresh()

static func _go(m, i: int) -> void:
	var run = m.run
	var B = run.boxOffer
	var is_keep: bool = J.t(B.get("keep"))
	var id = (B.keep if is_keep else J.g(B.opts, i)) if i >= 0 else null
	var r = m.core.chooseBox(run, i, m.ui.get("boxDrop"))
	if not J.t(r.get("ok")): return
	m.ui.boxSel = 0
	m.ui.boxDrop = null
	if id != null:   # 오른쪽 띠 칸이 한 번 튀고, 처음 가진 것은 이름이 열려요
		Shop.pop(m, "keepPop" if is_keep else "slotPop", id)
		Shop.reveal(m, [id])
	elif r.get("id") != null and m.core.CONS_BY_ID.has(r.id):
		Shop.pop(m, "slotPop", "c:" + str(r.id))
	m.after_action()

static func _pick_drop(m, id) -> Callable:
	var f := func():
		m.ui.boxDrop = id
		m.refresh()
	return f

static func _is_part(m, id) -> bool:   # 합친 도구의 재료인지
	for q in m.core.TOOLS:
		var f = q.get("fusion")
		if f is Array and f.has(id): return true
	return false
