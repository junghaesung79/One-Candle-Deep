# 도장 찍는 날(밤): 금고에서 도장 값을 내요. 모자라면 오늘 밤 안에 도구를 팔거나 심 씨에게 빌려 채우고, 못 채우면 계약 해지.
# 웹 ui.js paymentHtml / payNext 와 첫 판 강제 안내(screenTutCoach 'pay')를 옮긴 것. 연출은 없어요.
extends RefCounted

const U = preload("res://ui/screens/settle.gd")

static func build(m) -> Control:
	var run = m.run
	var core = m.core
	var P = run.payment
	var nm := Meta.stampNm(m, run.day)
	var dl := U.scene_dialog(U.h2sub(U.n(run.day) + "일째 밤 · ") + nm + " 찍는 날", 680, true, Kit.BG)
	var c: VBoxContainer = dl.content
	var coach := _coach_on(m)
	if coach: c.add_child(_coach_box(m))   # 첫 판: 곽 씨 안내를 제목 아래에. '처음' 한 줄은 띄우지 않아요
	c.add_child(U.quote("중개인 구 실장: \"" + str(P.quote) + "\""))
	if J.t(P.get("pending")):   # 오늘 밤 안에 채우면 도장을 찍어요: 도구를 팔거나 심 씨에게 빌려요
		var short_now = max(0, P.amount - run.cash)
		var L = core.loanInfo(run)
		var head := Kit.fmt(run.cash) + " / " + nm + " " + Kit.fmt(P.amount) + " · "
		head += ("[font_size=26][b][color=#e5484d]" + Kit.fmt(short_now) + " 모자랍니다[/color][/b][/font_size]") if short_now > 0 else "[b][color=#ffd25a]채웠습니다[/color][/b]"
		c.add_child(Kit.rich(head, 632, 20))
		if J.t(core.CONFIG.features.get("toolSell")) and run.owned.size() > 0:
			var sub := "심 씨가 상점 값 그대로 삽니다" if core.owns(run, "regular") else "심 씨가 상점 값의 절반에 삽니다"
			c.add_child(Kit.rich("[b][color=#a59fb3]" + str(core.TEXT.short.sell) + "[/color][/b] [font_size=12][color=#a59fb3]" + sub + "[/color][/font_size]", 632, 14))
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
				var on_loan := func():
					_coach_done(m)
					m.act("takeLoan")
				var lb := Kit.button(J.replace1(J.replace1(core.TEXT.short.loan, "{short}", Kit.fmt(L.short)), "{repay}", Kit.fmt(L.repay)), on_loan)
				inner.append(U.right_row([lb]))
			else:
				inner.append(U.note(str(core.TEXT.short.lastNo if J.t(L.last) else core.TEXT.short.loanUsed)))
			c.add_child(U.panel_box(inner))
		var on_give := func():
			_coach_done(m)
			_pay_next(m)
		var on_pay := func():
			_coach_done(m)
			m.act("payNow")
		var give := Kit.button(str(core.TEXT.short.giveUp), on_give)
		var pay := Kit.button(str(core.TEXT.short.payNow), on_pay, true, short_now > 0)
		if coach:
			_mark(give); _mark(pay)
		c.add_child(U.right_row([give, pay]))
		if L != null and J.t(L.ok) and not coach:
			var tip = Meta.tipNote(m, "loan")
			if tip != null: dl.root.add_child(tip)
		return dl.root
	if J.t(P.ok):
		c.add_child(Kit.rich(Kit.fmt(P.before) + " − " + nm + " " + Kit.fmt(P.amount) + " = [b][color=#ffd25a]" + Kit.fmt(P.after) + "[/color][/b]", 632, 20))
	else:
		c.add_child(Kit.rich(Kit.fmt(P.before) + " / " + nm + " " + Kit.fmt(P.amount) + " · [font_size=28][b][color=#e5484d]" + Kit.fmt(P.short) + " 모자랍니다[/color][/b][/font_size]", 632, 20))
	c.add_child(deed_card(m, int(run.stamps), not J.t(P.ok)))
	if J.t(P.ok) and P.get("next") != null:
		var fx: Array = P.fixed
		var bb := "[b][color=#ffd25a]" + str(fx[0]) + "[/color][/b]\n" + str(fx[1]) + " [color=#a59fb3](" + U.n(P.next.day - run.day) + "일 뒤)[/color]"
		if fx.size() > 2 and J.t(fx[2]): bb += "\n[color=#e5484d]" + str(fx[2]) + "[/color]"
		c.add_child(Kit.rich(bb, 632, 16))
		var muts: Array = P.next.mutations
		if muts.size() > 0:
			c.add_child(Kit.label(U.n(P.next.day) + "일째 광산 변덕 " + ("하나" if muts.size() == 1 else "두 가지"), 14))
			for mu in muts:
				var M = core.MUTATIONS[mu]
				c.add_child(U.panel_box([Kit.rich("[b]" + str(M.name) + "[/b] · [color=#a59fb3]구 실장:[/color] \"" + str(M.warn) + "\"", 600, 14)]))
	var label := "다음"
	if J.t(P.ok):
		if not J.t(run.get("endless")) and run.day >= core.CONFIG.days: label = "권리증 받기"
		elif J.t(core.CONFIG.features.get("stampReward")): label = "도장 선물 고르기"
		else: label = "상점으로"
	var on_go := func():
		_coach_done(m)
		_pay_next(m)
	var go := Kit.button(label, on_go, true)
	if coach: _mark(go)
	c.add_child(U.right_row([go]))
	return dl.root

static func _pay_next(m) -> void:
	m.core.afterPayment(m.run)
	if m.run.phase == "final" and J.t(m.run.get("tutorial")):
		m.settings.tutorialDone = true
		m.save_settings()
	m.after_action()

# 도장 날 모자랄 때 도구를 팔아 채우기(확인 창을 거쳐요)
static func _sell_button(m, id) -> Button:
	var run = m.run
	var core = m.core
	var t = core.TOOL_BY_ID[id]
	var price = core.sellPrice(run, id)
	var on := func():
		m.ask_confirm(str(core.josa(t.name, "을", "를")) + " 파시겠습니까? 금고 +" + U.n(price), "네", func(): m.act("sellBack", [id]), "아니요")
	var b := Kit.button(str(t.short) + "  +" + Kit.fmt(price), on, false, not core.canRemove(run, id, false))
	if not core.canRemove(run, id, false): b.tooltip_text = "이 도구를 빼면 칸이 모자랍니다"
	return b

# 권리증(Meta.deedCard). 못 냈으면 빨간 줄 셋을 그어요
static func deed_card(m, stamps_shown: int, void_lines: bool) -> Control:
	var card: Control = Meta.deedCard(m, stamps_shown, false, 632)
	if void_lines:
		var cover := Control.new()
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for y in [0.39, 0.62, 0.85]:
			var r := ColorRect.new()
			r.color = Kit.WARN
			r.anchor_left = 0; r.anchor_right = 1; r.anchor_top = y; r.anchor_bottom = y
			r.offset_left = -4; r.offset_right = 4; r.offset_bottom = 4
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cover.add_child(r)
		card.add_child(cover)
	return card

# ---- 첫 판 강제 안내(R146): 처음 맞는 도장 날. 곽 씨 안내를 붙이고 넘어가는 단추를 빛내요 ----
static func _coach_on(m) -> bool:
	var run = m.run
	if not J.t(run.get("tutorial")) or m.ui.title or m.ui.look != null: return false
	var T = run.get("taught")
	return not (T is Dictionary and J.t(T.get("pay")))

static func _coach_done(m) -> void:   # 넘어가는 단추(도장 찍기·빌리기·계약 해지·다음)를 누르면 끝
	if not _coach_on(m): return
	if m.run.get("taught") == null: m.run.taught = {}
	m.run.taught.pay = true

static func _coach_box(m) -> Control:
	var p := PanelContainer.new()
	var s := Kit.box(Color("#2a2418"), Kit.ACC, 2)
	s.content_margin_left = 14; s.content_margin_right = 14; s.content_margin_top = 10; s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	var r := Kit.rich("[b][color=#ffd25a]" + str(m.core.TEXT.coach.who) + "[/color]  " + str(m.core.TEXT.coach.pay) + "[/b]", 600, 15)
	p.add_child(r)
	return p

static func _mark(b: Button) -> void:   # 웹 button.coachOn
	b.add_theme_stylebox_override("normal", Kit.box(Color("#3a3220"), Kit.ACC))
	b.add_theme_stylebox_override("hover", Kit.box(Color("#4a4028"), Kit.ACC))
	b.add_theme_color_override("font_color", Kit.ACC)
