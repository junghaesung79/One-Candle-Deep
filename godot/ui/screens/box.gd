# 옛 연장함: 캔 자리에서 도구(또는 소모품 묶음) 하나를 고르거나 곽 씨에게 넘겨요. 칸이 가득이면 하나를 내려놓아요.
# 유물이 든 연장함은 챙기기/두고 가기. 웹 ui.js boxHtml / keepHtml / boxGo / isPart 를 옮긴 것. 그림 대신 도구 짧은 이름을 써요.
extends RefCounted

const U = preload("res://ui/screens/settle.gd")
const DIM_BOX := Color(0.043, 0.039, 0.063, 0.78)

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
	var title := str(core.TEXT.box.title) + (" [font_size=14][bgcolor=#6b2a1c][color=#f1ece2] 그을림 [/color][/bgcolor][/font_size]" if J.t(B.get("scorch")) else "")
	var dl := U.scene_dialog(title, 860, false, DIM_BOX)
	var c: VBoxContainer = dl.content
	c.add_child(U.quote("구조꾼 곽 씨: \"" + str(B.quote) + "\""))
	if n_pick > 0:
		var cards := Kit.hbox([], 24)
		cards.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in opts.size():
			var id = opts[i]
			var t = core.TOOL_BY_ID[id]
			var colv := Kit.vbox([], 4)
			colv.add_child(_card(m, i, sel == i, Meta.axisName(m, t), Meta.tName(m, id), not J.or2(m.codex.get("seen"), {}).has(id), str(t.desc), str(t.short), Kit.RARITY.get(t.get("rarity"), Kit.RARITY["일반"])))
			if J.t(core.CONFIG.features.get("fusion")) and not J.t(run.get("tutorial")) and _is_part(m, id):
				var hint := Kit.para(str(core.TEXT.fuse.boxHint), 176, 12, Kit.MUTED)
				colv.add_child(hint)
			cards.add_child(colv)
		if cons != null:   # 소모품 묶음 카드: 흙빛 테두리
			var k = core.CONS_BY_ID[cons.id]
			var have = core.consumableCount(run, cons.id)
			var colv := Kit.vbox([], 4)
			colv.add_child(_card(m, opts.size(), sel_cons, str(core.TEXT.cons.boxNote), str(k.name), false, str(k.desc), str(k.name) + "\n×" + U.n(cons.n), Color("#c9b49c")))
			if J.t(have): colv.add_child(Kit.para(J.replace1(core.TEXT.cons.have, "{n}", U.n(have)), 176, 12, Kit.SUB))
			cards.add_child(colv)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 10)
		pad.add_theme_constant_override("margin_bottom", 4)
		pad.add_child(cards)
		c.add_child(pad)
	else:
		c.add_child(U.note("쓸 만한 도구는 이미 다 가졌습니다"))
	if full and n_pick > 0:
		c.add_child(U.note(str(core.TEXT.box.full), Kit.WARN))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		for id in run.owned:
			var t = core.TOOL_BY_ID[id]
			var ok: bool = core.canRemove(run, id, true)
			var b := Kit.button(str(t.short) + "  +" + Kit.fmt(core.toolValue(run, id, "site")), _pick_drop(m, id), drop == id, not ok)
			if not ok: b.tooltip_text = "이 도구를 빼면 칸이 모자랍니다"
			flow.add_child(b)
		for e in J.or2(run.get("consumables"), []):   # 소모품을 내려놓으면 돈은 없어요
			var k = core.CONS_BY_ID[e.id]
			flow.add_child(Kit.button(str(k.name) + " ×" + U.n(e.n) + "  +0", _pick_drop(m, e.id), drop == e.id))
		c.add_child(flow)
	var pass_t: String = J.replace1(core.TEXT.box.pass if n_pick > 0 else core.TEXT.box.passEmpty, "{n}", Kit.fmt(pv))
	var pass_b := Kit.button(pass_t, func(): _go(m, -1))
	pass_b.tooltip_text = "두고 가면 돈은 오늘 주머니로 들어갑니다"
	var btns: Array = [pass_b]
	if n_pick > 0: btns.append(Kit.button("바꿔서 가져가기" if full else "가져가기", func(): _go(m, int(J.or2(m.ui.get("boxSel"), 0))), true, full and drop == null))
	c.add_child(U.right_row(btns))
	var tip = Meta.tipNote(m, "box")
	if tip == null and cons != null: tip = Meta.tipNote(m, "cons")
	if tip != null: dl.root.add_child(tip)
	return dl.root

# 유물: 하나뿐이라 챙기거나 두고 가요
static func _keep(m) -> Control:
	var run = m.run
	var core = m.core
	var B = run.boxOffer
	var k = core.KEEP_BY_ID[B.keep]
	Meta.markTip(m, "relic")   # 풀이는 아래 줄(유물 설명)이 늘 하고 있어서 안내서에만 남겨요
	var dl := U.scene_dialog(str(core.TEXT.keep.title), 560, false, DIM_BOX)
	var c: VBoxContainer = dl.content
	c.add_child(U.quote("구조꾼 곽 씨: \"" + str(B.quote) + "\""))
	var known: bool = J.or2(m.codex.get("seen"), {}).has(k.id)
	var nm := Kit.label(Meta.kName(m, k.id), 19, Kit.TEXT if known else Kit.MUTED, true)
	var tx := Kit.para(str(k.desc), 0, 15, Color("#efe7d6"))
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := PanelContainer.new()
	var s := Kit.box(Kit.PANEL, Kit.RARITY["유물"], 2)
	s.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.y = 150
	p.add_child(Kit.vbox([Kit.label("유물", 12, Kit.MUTED), nm, tx], 6))
	c.add_child(p)
	c.add_child(U.note(str(core.TEXT.keep.note)))
	c.add_child(U.right_row([Kit.button(str(core.TEXT.keep.leave), func(): _go(m, -1)), Kit.button(str(core.TEXT.keep.take), func(): _go(m, 0), true)]))
	return dl.root

static func _go(m, i: int) -> void:
	var run = m.run
	var B = run.boxOffer
	var id = (B.keep if J.t(B.get("keep")) else J.g(B.opts, i)) if i >= 0 else null
	var r = m.core.chooseBox(run, i, m.ui.get("boxDrop"))
	if not J.t(r.ok): return
	m.ui.boxSel = 0
	m.ui.boxDrop = null
	if id != null: Meta.reveal(m, [id])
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

# 도구 카드(웹 .tcard 176×248): 종류 띠, 희귀도 보석, 그림 자리(짧은 이름), 이름판, 설명 칸. 누르면 고른 카드가 돼요
static func _card(m, i: int, selected: bool, ax: String, name: String, unknown: bool, desc: String, art: String, rc: Color) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(176, 248)
	b.focus_mode = Control.FOCUS_NONE
	var base := Kit.box(Color("#241f2c"), Kit.ACC if selected else rc, 3)
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", Kit.box(Color("#2b2534"), Kit.ACC if selected else rc, 3))
	b.add_theme_stylebox_override("pressed", base)
	var on_pick := func():
		m.ui.boxSel = i
		m.refresh()
	b.pressed.connect(on_pick)
	var axl := Kit.label(ax, 12, Kit.SUB)
	axl.position = Vector2(10, 8)
	b.add_child(axl)
	var gem := ColorRect.new()
	gem.color = rc
	gem.position = Vector2(155, 10)
	gem.size = Vector2(10, 10)
	b.add_child(gem)
	var art_p := Panel.new()
	art_p.position = Vector2(10, 30)
	art_p.size = Vector2(156, 76)
	art_p.add_theme_stylebox_override("panel", Kit.box(rc.darkened(0.75), Kit.INK, 2))
	var al := Kit.label(art, 14, Kit.TEXT, true)
	al.set_anchors_preset(Control.PRESET_FULL_RECT)
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	art_p.add_child(al)
	b.add_child(art_p)
	var plate := Panel.new()
	plate.position = Vector2(4, 110)
	plate.size = Vector2(168, 24)
	plate.add_theme_stylebox_override("panel", Kit.box(Color("#3a2f24"), Kit.INK, 2))
	var pl := Kit.label(name, 13, Kit.MUTED if unknown else Kit.TEXT, true)
	pl.set_anchors_preset(Control.PRESET_FULL_RECT)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(pl)
	b.add_child(plate)
	var ds := Kit.para(desc, 0, 12, Color("#e9dfc8"))
	ds.position = Vector2(10, 140)
	ds.size = Vector2(156, 96)
	ds.clip_text = true
	b.add_child(ds)
	for ch in b.get_children():
		if ch is Control: ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in [art_p, plate]:
		for g in ch.get_children(): g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b
