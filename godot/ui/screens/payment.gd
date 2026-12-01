# 도장 찍는 날(밤): 금고에서 도장 값을 내요. 모자라면 오늘 밤 안에 도구를 팔거나 심 씨에게 빌려 채우고, 못 채우면 계약 해지.
# 웹 ui.js paymentHtml / payNext / deedHtml 과 첫 판 강제 안내(screenTutCoach 'pay')를 옮긴 것.
# 연출(웹과 같은 때): 낸 도장은 1.4초 뒤 권리증에 떨어지고(0.38초), 못 내면 권리증에 붉은 줄 셋(1.1·1.25·1.4초, 0.15초),
# 다음 도장 안내는 2.1초 뒤 떠올라요. 시작 시각은 m.ui.payT0. 권리증 그림(deed_card)은 deed_late 도 써요.
extends RefCounted

const U = preload("res://ui/screens/settle.gd")

static func build(m) -> Control:
	var run = m.run
	var core = m.core
	var P = run.payment
	var nm := Meta.stampNm(m, run.day)
	var key := "%s:%s:%s:%s" % [J.str_(run.seed), J.str_(run.day), J.str_(run.stamps), "p" if J.t(P.get("pending")) else ("o" if J.t(P.get("ok")) else "x")]
	if m.ui.get("payKey") != key:   # 이 도장 화면을 처음 그릴 때만 시계를 맞춰요
		m.ui.payKey = key
		m.ui.payT0 = U.now()
	var t0: float = float(m.ui.payT0)
	var dl := U.scene_dialog(U.h2sub(U.n(run.day) + "일째 밤 · ") + nm + " 찍는 날", 680, true, Color("#14121a"))
	var c: VBoxContainer = dl.content
	var sc = Coach.screen_tut(m)   # 첫 판: 곽 씨 안내를 제목 아래에. '처음' 한 줄은 띄우지 않아요
	if sc != null: c.add_child(Coach.screen_box(m, sc))
	c.add_child(U.quote("중개인 구 실장: \"" + str(P.quote) + "\""))
	if J.t(P.get("pending")):   # 오늘 밤 안에 채우면 도장을 찍어요: 도구를 팔거나 심 씨에게 빌려요
		var short_now = max(0, P.amount - run.cash)
		var L = core.loanInfo(run)
		var head := "[font_size=20]" + U.px(Kit.fmt(run.cash)) + " / " + nm + " " + Kit.fmt(P.amount) + " · [/font_size]"
		head += ("[font_size=26][b][color=#e5484d]" + Kit.fmt(short_now) + " 모자랍니다[/color][/b][/font_size]") if short_now > 0 else "[font_size=20][b][color=#ffd25a]채웠습니다[/color][/b][/font_size]"
		c.add_child(_money(head))
		if J.t(core.CONFIG.features.get("toolSell")) and run.owned.size() > 0:
			var sub := "심 씨가 상점 값 그대로 삽니다" if core.owns(run, "regular") else "심 씨가 상점 값의 절반에 삽니다"
			c.add_child(Kit.rich("[b][color=#a59fb3]" + str(core.TEXT.short.sell) + "[/color][/b] [font_size=12][color=#a59fb3]" + sub + "[/color][/font_size]", 620, 14))
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 6)
			flow.add_theme_constant_override("v_separation", 6)
			for id in run.owned:
				flow.add_child(_sell_button(m, id))
			c.add_child(flow)
		if L != null and (J.t(L.ok) or J.t(L.last) or J.t(L.used)):
			var inner: Array = []
			if J.t(L.ok):
				inner.append(U.quote("상인 심 씨: \"" + J.replace1(J.replace1(core.TEXT.short.loanAsk, "{short}", Kit.fmt(L.short)), "{repay}", Kit.fmt(L.repay)) + "\"", 15))
				var lb := Kit.button(J.replace1(J.replace1(core.TEXT.short.loan, "{short}", Kit.fmt(L.short)), "{repay}", Kit.fmt(L.repay)), Coach.gate(m, "loan", func():
					m.ui.payT0 = U.now()
					m.act("takeLoan")))
				inner.append(U.right_row([lb]))
			else:
				inner.append(U.note(str(core.TEXT.short.lastNo if J.t(L.last) else core.TEXT.short.loanUsed)))
			c.add_child(U.gap(0, 4))
			c.add_child(U.panel_box(inner))
		var give := Kit.button(str(core.TEXT.short.giveUp), Coach.gate(m, "pay", func(): pay_next(m)))
		var pay := Kit.button(str(core.TEXT.short.payNow), Coach.gate(m, "paynow", func(): m.act("payNow")), true, short_now > 0)
		if Coach.screen_marked(sc, "pay"): Coach.mark(give)
		if Coach.screen_marked(sc, "paynow"): Coach.mark(pay)
		c.add_child(U.gap(0, 6))
		c.add_child(U.right_row([give, pay]))
		if L != null and J.t(L.ok) and sc == null:
			var tip = Meta.tipNote(m, "loan")
			if tip != null: dl.root.add_child(tip)
		return dl.root
	if J.t(P.ok):
		c.add_child(_money("[font_size=20]" + U.px(Kit.fmt(P.before)) + " − " + nm + " " + Kit.fmt(P.amount) + " = [color=#ffd25a]" + U.px(Kit.fmt(P.after)) + "[/color][/font_size]"))
	else:
		c.add_child(_money("[font_size=20]" + U.px(Kit.fmt(P.before)) + " / " + nm + " " + Kit.fmt(P.amount) + " · [/font_size][font_size=28][b][color=#e5484d]" + Kit.fmt(P.short) + " 모자랍니다[/color][/b][/font_size]"))
	var fades: Array = []
	c.add_child(deed_card(m, int(run.stamps), J.t(P.ok), false, true, t0, not J.t(P.ok)))
	if J.t(P.ok) and P.get("next") != null:
		var fx: Array = P.fixed
		var bb := "[b][color=#ffd25a]" + str(fx[0]) + "[/color][/b]\n" + str(fx[1]) + " [color=#a59fb3](" + U.n(P.next.day - run.day) + "일 뒤)[/color]"
		if fx.size() > 2 and J.t(fx[2]): bb += "\n[color=#e5484d]" + str(fx[2]) + "[/color]"
		var fl := Kit.rich(bb, 620, 16)
		Kit.line_h(fl, 16, 24)
		c.add_child(U.gap(0, 6)); c.add_child(fl); fades.append([fl, 2100])
		var muts: Array = J.or2(P.next.get("mutations"), [])
		if muts.size() > 0:
			var mh := Kit.label(U.n(P.next.day) + "일째 광산 변덕 " + ("하나" if muts.size() == 1 else "두 가지"), 14)
			c.add_child(mh); fades.append([mh, 2300])
			for i in muts.size():
				var M = core.MUTATIONS[muts[i]]
				var mp := U.panel_box([Kit.hbox([Kit.icon("muts." + str(muts[i]), 16), Kit.rich("[b]" + str(M.name) + "[/b] · [color=#a59fb3]구 실장:[/color] \"" + str(M.warn) + "\"", 560, 14)], 6)])
				c.add_child(mp); fades.append([mp, 2400 + i * 200])
	var label := "다음"
	if J.t(P.ok):
		if not J.t(run.get("endless")) and run.day >= core.CONFIG.days: label = "권리증 받기"
		elif J.t(core.CONFIG.features.get("stampReward")): label = "도장 선물 고르기"
		else: label = "상점으로"
	var go := Kit.button(label, Coach.gate(m, "pay", func(): pay_next(m)), true)
	if Coach.screen_marked(sc, "pay"): Coach.mark(go)
	c.add_child(U.gap(0, 6))
	c.add_child(U.right_row([go]))
	if not fades.is_empty():
		dl.root.add_child(U.anim(func(t: float):
			for f in fades:
				if is_instance_valid(f[0]): f[0].modulate.a = clampf((t - t0 - f[1]) / 150.0, 0.0, 1.0)))
	if sc == null:   # 첫 판 강제 안내 동안은 단추로만(웹 screenCoach)
		dl.root.add_child(U.keys(m, func(e: InputEventKey):
			if e.echo or not (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER or e.keycode == KEY_SPACE): return false
			pay_next(m)
			return true))
		U.click_through(dl.root, func(): pay_next(m))   # 창이나 바탕을 눌러도 넘어가요(웹 OV 클릭). 모자란 밤(채우는 중)에는 하지 않아요
	return dl.root

# 금고 줄(웹: 동전 그림 32 + 글 20 px)
static func _money(bb: String) -> Control:
	var r := Kit.rich(bb, 0, 20)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := Kit.hbox([Kit.icon("coins", 32), r], 10)
	return Kit.vbox([U.gap(0, 6), h, U.gap(0, 6)], 0)

# 웹 payNext: 화면이 뜬 직후(0.3초, 못 냈으면 0.6초)는 받지 않아요
static func pay_next(m) -> void:
	var run = m.run
	if run == null or run.phase != "payment": return
	if U.now() - float(J.or2(m.ui.get("payT0"), -1e9)) < (600 if (run.payment != null and not J.t(run.payment.get("ok")) and not J.t(run.payment.get("pending"))) else 300): return
	m.core.afterPayment(run)
	if run.phase == "final" and J.t(run.get("tutorial")):
		m.settings.tutorialDone = true
		m.save_settings()
	m.after_action()

# 도장 날 모자랄 때 도구를 팔아 채우기(확인 창을 거쳐요)
static func _sell_button(m, id) -> Button:
	var run = m.run
	var core = m.core
	var t = core.TOOL_BY_ID[id]
	var price = core.sellPrice(run, id)
	var rm: bool = core.canRemove(run, id, false)
	var on := func():
		m.ask_confirm(str(core.josa(t.name, "을", "를")) + " 파시겠습니까? 금고 +" + U.n(price), "네", func(): m.act("sellBack", [id]), "아니요")
	var b := Kit.button(str(t.short) + "  +" + Kit.fmt(price), Coach.gate(m, "psell", on), false, not rm)
	Kit.style_button(b, "normal", Vector2(8, 4))
	b.icon = Spr.tex("icons." + str(t.icon))
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_constant_override("h_separation", 4)
	if not rm: b.tooltip_text = "이 도구를 빼면 칸이 모자랍니다"
	return b

# ================= 권리증(웹 deedHtml + .deedCard.worn) =================
# 오래 접어 다닌 종이: 가운데 접힌 자국, 오른쪽 위 접힌 귀퉁이, 찻잔 자국 하나. shown: 찍힌 도장 수.
# anim: 마지막 도장이 t0+1.4초에 떨어져요. focus_first: 첫 판은 첫 도장만 또렷하게. compact: 도장 날 창(낮은 줄).
# void_lines: 못 냈으면 붉은 줄 셋을 그어요
static func deed_card(m, shown: int, anim: bool, focus_first: bool, compact: bool, t0: float, void_lines: bool = false) -> Control:
	var run = m.run
	var C = m.core
	var P = C.pays(run)
	var names = C.stampNames(run)
	var card := Paper.new()
	var v := Kit.vbox([], 0)
	var ttl := Kit.label(Meta.gradeName(m, run.grade) + " 권리증 (가)" + ((" · " + String(C.TEXT.daily) + " " + String(run.daily)) if J.t(run.get("daily")) else ""), 18, Color("#3a3542"), true)
	v.add_child(ttl)
	v.add_child(U.gap(0, 6))
	var n_ko := String(Meta.NUM_KO[P.size()]) if P.size() < Meta.NUM_KO.size() else str(P.size())
	v.add_child(Kit.para("광산 값은 %s 번에 나눠 냅니다. 낼 때마다 도장을 하나 찍습니다." % n_ko, 0, 14, Color("#3a3542")))
	v.add_child(U.gap(0, 6))
	var slot_px := 38 if compact else 46
	var margin := 2 if compact else 6
	for i in P.size():
		var p = P[i]
		var row := Kit.hbox([], 12)
		var slot := StampSlot.new()
		slot.custom_minimum_size = Vector2(slot_px, slot_px)
		slot.stamped = i < shown
		slot.compact = compact
		if anim and i == shown - 1: slot.fall_at = t0 + 1400.0
		row.add_child(slot)
		var nm := Kit.label(String(names[i]) if i < names.size() else "", 16, Color("#3a3542"), true)
		nm.custom_minimum_size.x = 110
		row.add_child(nm)
		row.add_child(Kit.icon("coins", 16))
		var amt := Kit.label(Kit.fmt(p.amount), 15, Color("#3a3542"))
		amt.add_theme_font_override("font", U.px_font())
		amt.custom_minimum_size.x = 80
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(amt)
		row.add_child(Kit.label("  · %s일째" % J.str_(p.day), 16, Color("#3a3542")))
		if focus_first and i > 0: row.modulate.a = 0.3
		v.add_child(U.gap(0, margin))
		v.add_child(row)
		v.add_child(U.gap(0, margin))
	card.add_child(v)
	if not void_lines: return card
	var lines := VoidLines.new()
	lines.t0 = t0
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mc := MarginContainer.new()   # 웹 .payDeed: 권리증 위에 붉은 줄(왼쪽부터 그어요)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_child(card)
	mc.add_child(lines)
	return mc

class Paper extends PanelContainer:
	func _init() -> void:
		var s := StyleBoxEmpty.new()
		s.content_margin_left = 21; s.content_margin_right = 21; s.content_margin_top = 17; s.content_margin_bottom = 17
		add_theme_stylebox_override("panel", s)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w - 24, 0), Vector2(w, 24), Vector2(w, h), Vector2(0, h)]), Color("#3a3542"))
		draw_colored_polygon(PackedVector2Array([Vector2(3, 3), Vector2(w - 21, 3), Vector2(w - 3, 21), Vector2(w - 3, h - 3), Vector2(3, h - 3)]), Color("#e9dfc8"))
		var my := floorf(h / 2.0)   # 가운데 접힌 자국
		draw_rect(Rect2(3, my - 2, w - 6, 2), Color(0.227, 0.208, 0.259, 0.09))
		draw_rect(Rect2(3, my, w - 6, 2), Color(1, 0.98, 0.922, 0.35))
		var stain := Spr.tex("deedStain")
		if stain != null: draw_texture_rect(stain, Rect2(w - 3 - 18 - 48, h - 3 - 10 - 48, 48, 48), false)
		var ear := Spr.tex("dogEar")
		if ear != null: draw_texture_rect(ear, Rect2(w - 24, 0, 24, 24), false)

# 도장 칸: 점선 동그라미. 찍혔으면 붉은 도장(-12도 기울임). fall_at 이 있으면 그때 위에서 떨어져요(웹 stampFall 0.38초 ease-in)
class StampSlot extends Control:
	var stamped := false
	var compact := false
	var fall_at := -1.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void:
		if fall_at < 0: return
		queue_redraw()
		if float(Time.get_ticks_msec()) > fall_at + 400: fall_at = -1.0
	func _draw() -> void:
		var cc := size / 2.0
		U.Draw.dashed_circle(self, cc, size.x / 2.0 - 1, Color("#a59fb3"), 2.0)
		if not stamped: return
		var dy := 0.0
		var sc := 1.0
		var a := 1.0
		if fall_at >= 0:
			var k := (float(Time.get_ticks_msec()) - fall_at) / 380.0
			if k < 0: return
			if k < 0.55:
				var e := _ease_in(k / 0.55)
				dy = -60.0 * (1 - e); sc = 1.6 - 0.6 * e; a = e
			elif k < 0.7: sc = 1.0 + 0.08 * _ease_in((k - 0.55) / 0.15)
			elif k < 1.0: sc = 1.08 - 0.08 * _ease_in((k - 0.7) / 0.3)
		var d := 36.0 if compact else 44.0
		var fs := 12 if compact else 14
		draw_set_transform(cc + Vector2(0, dy), deg_to_rad(-12), Vector2(sc, sc))
		var red := Color(0.722, 0.196, 0.165, a)
		draw_circle(Vector2.ZERO, d / 2.0 - 1.5, Color(0.722, 0.196, 0.165, 0.08 * a))
		draw_arc(Vector2.ZERO, d / 2.0 - 1.5, 0, TAU, 40, red, 3.0)
		var f := Kit.bold_font()
		var ts := f.get_string_size("도장", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(f, Vector2(-ts.x / 2.0, (f.get_ascent(fs) - f.get_descent(fs)) / 2.0), "도장", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, red)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	static func _ease_in(x: float) -> float:   # CSS ease-in = cubic-bezier(0.42, 0, 1, 1)
		var lo := 0.0
		var hi := 1.0
		var u := x
		for i in 16:
			u = (lo + hi) / 2.0
			var bx := 3 * (1 - u) * (1 - u) * u * 0.42 + 3 * (1 - u) * u * u + u * u * u
			if bx < x: lo = u
			else: hi = u
		return 3 * (1 - u) * u * u + u * u * u

# 못 낸 권리증 위 붉은 줄 셋(웹 .voidLine: 왼쪽 14·오른쪽 14, 높이 4, 39·62·85%, 1.1·1.25·1.4초에 0.15초 동안 그어요)
class VoidLines extends Control:
	var t0 := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void:
		if float(Time.get_ticks_msec()) < t0 + 1700: queue_redraw()
	func _draw() -> void:
		var now := float(Time.get_ticks_msec())
		var tops := [0.39, 0.62, 0.85]
		var delays := [1100.0, 1250.0, 1400.0]
		for i in 3:
			var k := clampf((now - t0 - delays[i]) / 150.0, 0.0, 1.0)
			if k <= 0: continue
			draw_rect(Rect2(14, floorf(size.y * tops[i]), (size.x - 28) * k, 4), Color("#e5484d"))
