# 도 씨 평상(R169~R173, 회색 상자 단계). 웹 prototype/src/ui.js 의 backRoomHtml·envBoard·matchBoard·bjBoard·backTalkKey·openBack·closeBack 을 옮긴 것.
# 밤 상점 위 탭 '도 씨 평상'. 하룻밤 한 판, 판돈 100·200·400(도 씨 단골 패면 더하는 단추), 건 판은 끝까지.
# 놀이는 시드로 하나: 사발 야바위(env), 성냥개비 뽑기(match), 스물하나(bj). 웹의 섞기·부러뜨리기 연출은 빼고 상태만 상자와 글자로 보여요.
# 임시 연습 판(run.practice, 타이틀의 '임시:' 단추)도 이 장면을 써요: 탭 없음, 한 판 더, 나가면 타이틀로.
extends RefCounted

const Shop = preload("res://ui/screens/shop.gd")

const W := 980.0
const H := 566.0
const BOARD := Vector2(708, 280)
const BACK_SLOT := [36, 214, 392]                     # 사발 셋 자리(.brEnv 안)
const M_HEAD := 64                                    # 성한 성냥 머리 윗끝
const M_LEN := {"whole": 176, "broke": 156}
const FELT := Color("#2b3d2a")
const DARK := Color("#15110d")
const RIM := Color("#3a2618")
const GOOD_T := Color("#9be37a")
const BAD_T := Color("#ff8a7a")
const ON_BG := Color("#6b4a12")
const ON_LINE := Color("#c9a227")

static func build(m) -> Control:
	var run = m.run
	var C = m.core
	var BI = C.backInfo(run)
	var T = C.TEXT.backRoom
	var G = T.games[BI.game]
	var B = BI.state
	var practice: bool = J.t(run.get("practice"))
	var S: Array = C.CONFIG.backRoom.stakes
	if m.ui.get("backStake") == null: m.ui.backStake = 0
	var stake: int = int(m.ui.backStake)
	var root := Shop.page_root()
	Shop.page_dim(root, Color(0.043, 0.04, 0.063, 0.0 if practice else 0.72))
	var frame := Kit.panel(Rect2((1280 - W) / 2.0, 77.0 if practice else 107.0, W, H), Kit.PANEL, Kit.INK)
	root.add_child(frame)
	var v := Kit.vbox([], 0)
	v.position = Vector2(22, 14)
	v.size = Vector2(W - 44, H - 30)
	frame.add_child(v)
	var tabs = Shop.tabs_row(m, "pq")
	if tabs != null: v.add_child(tabs)
	# 머리: 제목 · 도 씨 · 놀이 이름 (+임시 연습) / 규칙 한 줄 | 금고
	var title := "[b]" + Shop.esc(T.title) + " [color=#c9c3d6][font_size=16]· " + Shop.esc(T.who) + " · " + Shop.esc(G.name) + "[/font_size][/color][/b]"
	if practice: title += " [font_size=12][bgcolor=#3a0f14][color=#f1ece2] 임시 연습 [/color][/bgcolor][/font_size]"
	var head_l := Kit.vbox([Kit.rich(title, 0, 24), Kit.para(G.rule, 720, 14, Color("#efe7d6"))], 2)
	head_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Kit.hbox([head_l, Shop.vault_box(T.vault, run.cash)], 8))
	var tip = Shop.tip_note(m, "backroom")
	if tip == null and BI.game == "match": tip = Shop.tip_note(m, "backmatch")
	var gap := Control.new(); gap.custom_minimum_size.y = 10
	v.add_child(gap)
	var body := Kit.hbox([], 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	body.add_child(left_side(m, BI))
	var right := Kit.vbox([], 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	# 판돈 줄: 걸기 전에는 단추, 건 뒤에는 건 돈만(줄 높이는 그대로)
	var sr := Kit.hbox([], 8)
	sr.custom_minimum_size.y = 40
	var sl := Kit.label(T.stakeH, 14, Kit.SUB)
	sl.custom_minimum_size.x = 40
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sr.add_child(sl)
	if B == null:
		var sign: bool = J.t(BI.sign)
		for sv in S:
			var can: bool = run.cash > stake if sign else sv <= run.cash
			var b := Kit.button(("+" if sign else "") + J.str_(sv), func(): _stake(m, sv), (not sign) and stake == sv, not can)
			b.custom_minimum_size.y = 32
			sr.add_child(b)
		if sign: sr.add_child(Kit.button(T.reset, func(): _reset(m), false, stake == 0))
		sr.add_child(amount_label(Kit.fmt(stake) if stake > 0 else ""))
		var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sr.add_child(fill)
		sr.add_child(Kit.button(T.bet, func(): _bet(m), true, not C.backStakeOk(run, stake)))
	else:
		sr.add_child(amount_label(Kit.fmt(B.stake)))
	right.add_child(sr)
	var g8 := Control.new(); g8.custom_minimum_size.y = 8
	right.add_child(g8)
	var board := Kit.panel(Rect2(Vector2.ZERO, BOARD), FELT, Color("#5a3d28"))
	board.get_theme_stylebox("panel").set_border_width_all(4)
	board.custom_minimum_size = BOARD
	board.clip_contents = true
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	match BI.game:
		"env": env_board(m, board, B)
		"match": match_board(m, board, B, stake)
		_: bj_board(m, board, B)
	right.add_child(board)
	# 결과 줄
	var note := ""
	if B == null:
		if J.t(BI.sign): note = T.stakeNone if run.cash > 0 else T.poor
		else: note = T.poor if run.cash < S[0] else T.stakeNone
	elif J.t(B.done): note = C.backResultText(run)
	elif BI.game == "env" or BI.game == "match": note = G.pick
	var nc := Color("#efe7d6")
	if B != null and J.t(B.done) and note != "":
		if B.payout > B.stake: nc = GOOD_T
		elif B.payout < B.stake: nc = BAD_T
	var g10 := Control.new(); g10.custom_minimum_size.y = 10
	right.add_child(g10)
	var res := Kit.label(note, 15, nc, true)
	res.custom_minimum_size.y = 24
	right.add_child(res)
	var push := Control.new(); push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(push)
	# 단추 줄
	var btns := Kit.hbox([], 10)
	if B != null and not J.t(B.done) and BI.game == "match":
		var mm = C.backMatchMult(B)
		var L: Array = C.CONFIG.backRoom.match.ladder
		var nd: int = B.drawn.size()
		btns.add_child(big(Kit.button(J.replace1(G.take, "{n}", Kit.fmt(floori(B.stake * mm + 1e-6))) if J.t(mm) else String(G.takeNone), func(): _act(m, "backMatchTake"), true, not J.t(mm))))
		if nd < L.size():
			var nx := Kit.label(J.replace1(G.next if nd > 0 else G.first, "{n}", Kit.fmt(floori(B.stake * L[nd] + 1e-6))), 14, Kit.SUB)
			nx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			btns.add_child(nx)
	if B != null and not J.t(B.done) and BI.game == "bj":
		btns.add_child(big(Kit.button(G.hit, func(): _act(m, "backBjHit"))))
		btns.add_child(big(Kit.button(G.stand + " +" + Kit.fmt(floori(B.stake * C.bjMult(C.bjSum(B)) + 1e-6)), func(): _act(m, "backBjStand"), true)))
	var fill2 := Control.new(); fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(fill2)
	if practice and B != null and J.t(B.done): btns.add_child(big(Kit.button(T.again, func(): practice_again(m), true)))   # 임시 연습 판: 한 판 더(나중에 뺌)
	var lv := big(Kit.button(T.leave, func(): Shop.close_back(m), B != null and J.t(B.done) and not practice, J.t(BI.live)))
	if J.t(BI.live): lv.tooltip_text = T.live
	btns.add_child(lv)
	right.add_child(btns)
	if tip != null: frame.add_child(Shop.tip_overlay(m, tip, frame.size))
	return root

# 왼쪽: 등불 아래 도 씨와 말풍선, 노름판 탁자
static func left_side(m, BI) -> Control:
	var T = m.core.TEXT.backRoom
	var p := Kit.panel(Rect2(0, 0, 210, 0), Color("#1f1812"), Kit.INK)
	p.custom_minimum_size.x = 210
	p.clip_contents = true
	var fig := Kit.panel(Rect2(45, 0, 120, 120), Kit.WOOD, Kit.INK)
	var dl := Kit.label(T.who, 14, Kit.TEXT, true)
	dl.position = Vector2(40, 50)
	fig.add_child(dl)
	p.add_child(fig)
	var table := ColorRect.new()
	table.color = Color("#5a3d28")
	p.add_child(table)
	var bub := Shop.paper_bubble(T.who, m.core.backLine(m.run, talk_key(m, BI)), 190)
	p.add_child(bub)
	p.resized.connect(func(): _place_left(p, fig, table, bub))
	return p

static func _place_left(p: Control, fig: Control, table: ColorRect, bub: Control) -> void:
	fig.position = Vector2(45, p.size.y - 8 - 120)
	table.position = Vector2(0, p.size.y - 30)
	table.size = Vector2(p.size.x, 30)
	bub.position = Vector2(10, p.size.y - 150 - bub.size.y)

static func talk_key(m, BI) -> String:   # 도 씨 말 상황
	var run = m.run
	if BI.state != null: return String(BI.state.talk)
	var poor: bool = run.cash <= 0 if J.t(BI.sign) else run.cash < m.core.CONFIG.backRoom.stakes[0]
	if poor: return "poor"
	return "openSign" if run.char != "gambler" and J.t(BI.sign) else "open"

# ---------- 사발 야바위: 걸기 전엔 무엇이 들었는지 앞면, 건 뒤엔 덮인 사발 셋(누르면 고름), 끝나면 고른 것이 밝게 ----------
static func env_board(m, board: Control, B) -> void:
	var C = m.core
	var E = C.TEXT.backRoom.games.env
	var faces: Array = C.CONFIG.backRoom.env
	for vi in faces.size():
		var mv = faces[vi]
		var slot: int = vi if B == null else J.indexOf(B.layout, mv)
		var pos := Vector2(74 + BACK_SLOT[slot], 96)
		if B != null and not J.t(B.done):   # 덮인 사발: 자리마다 단추 하나(무엇이 들었는지는 안 보임)
			var s: int = vi
			var bw := Kit.button("사발 " + str(s + 1), func(): _act(m, "backEnvPick", [s]))
			bw.position = Vector2(74 + BACK_SLOT[s], 96)
			bw.size = Vector2(130, 96)
			board.add_child(bw)
			continue
		var picked: bool = B != null and J.t(B.done) and J.eq(B.layout[int(B.pick)], mv)
		var line := ON_LINE if picked else RIM
		var f := Kit.panel(Rect2(pos, Vector2(130, 96)), DARK, line)
		f.get_theme_stylebox("panel").set_border_width_all(3 if picked else 2)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if B != null and J.t(B.done) and not picked: f.modulate = Color(0.55, 0.55, 0.6)
		var k: int = J.indexOf(faces, mv)
		var nm := Kit.label(E.labels[k], 14, Kit.TEXT, true)
		var mc := Color("#8a8496") if J.eq(mv, 0) else (Kit.ACC if J.eq(mv, 3) else Kit.SUB)
		var mx := Kit.label("×" + J.str_(mv), 12, mc, true)
		var fc := Kit.label(E.faces[k], 12, Kit.MUTED)
		var col := Kit.vbox([fc, nm, mx], 2)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		for c in [nm, mx, fc]: c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.position = Vector2(4, 10)
		col.size = Vector2(122, 76)
		f.add_child(col)
		board.add_child(f)

# ---------- 성냥개비 뽑기: 성냥 다섯, 건 뒤엔 도 씨 손이 머리 쪽을 덮고 꼬리만 보여요. 꼬리를 눌러 하나씩 뽑아요 ----------
static func match_board(m, board: Control, B, ui_stake: int) -> void:
	var C = m.core
	var M = C.CONFIG.backRoom.match
	var n: int = int(M.n)
	var G = C.TEXT.backRoom.games.match
	var drawn: Array = B.drawn if B != null else []
	var done: bool = B != null and J.t(B.done)
	var lost: bool = done and J.eq(B.mult, 0)
	var phase := "palm" if B == null else ("open" if done else "fist")
	# 남은 성냥 줄(확률 숫자는 쓰지 않아요)
	var cnt: String
	if phase == "palm": cnt = J.replace1(G.countPre, "{n}", J.str_(n))
	else: cnt = J.replace1(J.replace1(G.count, "{n}", J.str_(n - drawn.size())), "{b}", "0" if J.has(drawn, B.burnt) else "1")
	board.add_child(chip(cnt, Vector2(16, 14)))
	var hx := 222   # 성냥 줄(.mHand) 왼쪽
	for i in n:
		var x: int = hx + 52 + i * 20
		var kind := "broke" if B != null and J.eq(i, B.burnt) else "whole"
		var is_d: bool = J.has(drawn, i)
		if phase == "palm":
			stick(board, x, M_HEAD, "whole")
		elif phase == "fist":
			if is_d: continue   # 뽑은 것은 손 위에 따로(아래)
			stick(board, x, M_HEAD + M_LEN.whole - M_LEN[kind], kind)
		else:
			if is_d: continue
			var top: int = M_HEAD + M_LEN.whole - M_LEN[kind]
			stick(board, x, top, kind)
			if kind == "broke":
				var tg := chip(G.burnt, Vector2(x - 36, top - 32))
				board.add_child(tg)
	if phase == "fist":   # 덮은 손: 머리 쪽을 가리고 꼬리 다섯만 같은 길이로 보여요
		var hand := ColorRect.new()
		hand.color = Color("#8a6a4a")
		hand.position = Vector2(hx + 20, 20)
		hand.size = Vector2(130, 180)
		hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(hand)
		for i in n:
			var x: int = hx + 52 + i * 20
			if J.has(drawn, i):   # 뽑은 성냥: 아래로 끌려 나와 길이가 드러나요
				var kd := "broke" if J.eq(i, B.burnt) else "whole"
				stick(board, x, M_HEAD + M_LEN.whole - M_LEN[kd] + 40, kd, true)
			else:
				var ii: int = i
				var tb := Kit.button("", func(): _act(m, "backMatchDraw", [ii]))
				tb.tooltip_text = "성냥 꼬리 " + str(i + 1)
				tb.position = Vector2(x - 8, 200)
				tb.size = Vector2(16, 44)
				board.add_child(tb)
	if phase == "open":   # 뽑은 성냥은 왼쪽 자리에 눕혀요
		var tray := Kit.vbox([Kit.label("뽑은 성냥", 12, Kit.MUTED)], 6)
		for d in drawn:
			var kd := "broke" if J.eq(d, B.burnt) else "whole"
			var bar := ColorRect.new()
			bar.color = Color("#d8c9a8")
			bar.custom_minimum_size = Vector2(roundi(M_LEN[kd] * 0.5 / 4.0) * 4, 6)
			var row := Kit.hbox([bar], 4)
			if kd == "whole":
				var hd := ColorRect.new(); hd.color = Color("#c4432b"); hd.custom_minimum_size = Vector2(8, 8)
				row.add_child(hd)
			else:
				row.add_child(Kit.label(G.burnt, 12, BAD_T))
			row.alignment = BoxContainer.ALIGNMENT_BEGIN
			tray.add_child(row)
		tray.position = Vector2(16, 54)
		tray.size = Vector2(190, 0)
		board.add_child(tray)
	# 받을 돈 사다리(위가 넷). 판돈 × 배수 = 실제 금액
	var stake: int = int(B.stake) if B != null else ui_stake
	var L: Array = M.ladder
	var lad := Kit.panel(Rect2(BOARD.x - 16 - 196, 14, 196, 26 + 44 * L.size()), DARK, Kit.INK)
	lad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lh := Kit.label(G.ladderH, 12, Kit.MUTED)
	lh.position = Vector2(8, 4)
	lad.add_child(lh)
	var y := 24
	for k in range(L.size() - 1, -1, -1):
		var mv = L[k]
		var st := ""
		if B != null and not lost and drawn.size() == k + 1: st = "on"
		elif B != null and not done and phase == "fist" and drawn.size() == k: st = "next"
		elif lost or (B != null and drawn.size() > k + 1): st = "past"
		var bg := ON_BG if st == "on" else DARK
		var ln := ON_LINE if st == "on" else (ON_BG if st == "next" else RIM)
		var r := Kit.panel(Rect2(4, y, 188, 42), bg, ln)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tc := Color("#fff4c2") if st == "on" else (Kit.ACC if st == "next" else (Color("#6f6880") if st == "past" else Kit.SUB))
		var kl := Kit.label(J.replace1(G.unit, "{k}", str(k + 1)), 14, tc, true)
		kl.position = Vector2(8, 10)
		var amt := Kit.label(Kit.fmt(floori(stake * mv + 1e-6)) if stake > 0 else "-", 18, tc, true)
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amt.position = Vector2(40, 7)
		amt.size = Vector2(100, 24)
		var xl := Kit.label("×" + J.str_(mv), 10, Color("#8a8496"))
		xl.position = Vector2(146, 14)
		for c in [kl, amt, xl]: r.add_child(c)
		lad.add_child(r)
		y += 44
	board.add_child(lad)

static func stick(board: Control, x: int, top: int, kind: String, pulled: bool = false) -> void:
	var L: int = M_LEN[kind]
	var w := ColorRect.new()
	w.color = Color("#d8c9a8") if not pulled or kind == "whole" else Color("#c98a7a")
	w.position = Vector2(x - 3, top)
	w.size = Vector2(6, L)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(w)
	var h := ColorRect.new()   # 성한 것은 붉은 머리, 부러진 것은 검게 끊긴 끝
	h.color = Color("#c4432b") if kind == "whole" else Kit.INK
	h.position = Vector2(x - 4, top - (2 if kind == "whole" else 0))
	h.size = Vector2(8, 12 if kind == "whole" else 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(h)

# ---------- 스물하나: 받은 놋쇠 패와 합, 오른쪽에 멈추면 받는 배수표 ----------
static func bj_board(m, board: Control, B) -> void:
	var C = m.core
	var Jb = C.CONFIG.backRoom.bj
	var G = C.TEXT.backRoom.games.bj
	var cards: Array = B.cards if B != null else []
	var sum: int = int(C.bjSum(B)) if B != null else 0
	var row := Kit.hbox([], 8)
	var tw := 56 if cards.size() <= 6 else 44
	if cards.is_empty():
		for k in int(Jb.start): row.add_child(tile("", tw, true))
	for c in cards: row.add_child(tile(J.str_(c), tw, false))
	row.position = Vector2(40, 70)
	board.add_child(row)
	var sh := Kit.label(G.sumH, 14, Kit.SUB)
	var sv := Kit.label(J.str_(sum) if B != null else "-", 28, BAD_T if sum > int(Jb.bust) else Kit.ACC, true)
	var srow := Kit.hbox([sh, sv], 10)
	srow.alignment = BoxContainer.ALIGNMENT_BEGIN
	srow.position = Vector2(40, 170)
	board.add_child(srow)
	var rows := [21, 20, 19, 18, 17, "low", "over"]
	var tb := Kit.panel(Rect2(BOARD.x - 18 - 140, 18, 140, 30 + 22 * rows.size()), DARK, Kit.INK)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Kit.label(G.tableH, 12, Kit.MUTED)
	th.position = Vector2(8, 4)
	tb.add_child(th)
	var y := 26
	for k in rows:
		var mv
		var on: bool
		var txt: String
		if k is String and k == "low":
			mv = Jb.low; on = B != null and sum < 17; txt = G.low
		elif k is String and k == "over":
			mv = 0; on = B != null and sum > int(Jb.bust); txt = G.over
		else:
			mv = C.bjMult(k); on = B != null and sum == k; txt = str(k)
		var r := Kit.panel(Rect2(4, y, 132, 20), ON_BG if on else DARK, ON_LINE if on else DARK)
		r.get_theme_stylebox("panel").set_content_margin_all(0)
		var tc := Color("#fff4c2") if on else Kit.SUB
		var a := Kit.label(txt, 13, tc)
		a.position = Vector2(6, 0)
		var b := Kit.label("×" + J.str_(mv), 11, tc, true)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.position = Vector2(60, 2)
		b.size = Vector2(66, 16)
		r.add_child(a)
		r.add_child(b)
		tb.add_child(r)
		y += 22
	board.add_child(tb)

static func tile(text: String, w: int, empty: bool) -> Control:
	var p := Kit.panel(Rect2(0, 0, w, 76), Color("#1a1620") if empty else Color("#b8923a"), Kit.INK)
	p.custom_minimum_size = Vector2(w, 76)
	if not empty:
		var l := Kit.label(text, 24, Kit.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(w, 76)
		p.add_child(l)
	return p

static func chip(text: String, pos: Vector2) -> Control:
	var p := PanelContainer.new()
	var s := Kit.box(DARK, Kit.INK)
	s.content_margin_left = 10; s.content_margin_right = 10; s.content_margin_top = 3; s.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.add_child(Kit.label(text, 13, Color("#efe7d6"), true))
	p.position = pos
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func amount_label(text: String) -> Label:
	var l := Kit.label(text, 16, Kit.ACC, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 60
	return l

static func big(b: Button) -> Button:
	b.add_theme_font_size_override("font_size", 15)
	b.custom_minimum_size.y = 38
	return b

# ---------- 행동 ----------
static func _stake(m, v) -> void:
	m.ui.backStake = m.core.backStakeAdd(m.run, J.or2(m.ui.get("backStake"), 0), v)
	m.refresh()

static func _reset(m) -> void:
	m.ui.backStake = 0
	m.refresh()

static func _bet(m) -> void:
	var r = m.core.backStart(m.run, J.or2(m.ui.get("backStake"), 0))
	if not J.t(r.get("ok")): return
	m.ui.backStake = 0
	m.after_action()

static func _act(m, fn: String, args: Array = []) -> void:   # 놀이 한 걸음(판 상태가 run.backRoom 에 남아 저장돼요)
	m.act(fn, args)

static func practice_again(m) -> void:   # 임시 연습 판: 한 판 더(같은 밤이라도 판마다 다르게)
	var run = m.run
	if run == null or not J.t(run.get("practice")): return
	var game = run.backRoom.game if run.get("backRoom") != null else null
	run.seed = (int(run.seed) + 7919) % 1000000007
	if run.cash < m.core.CONFIG.backRoom.stakes[0]: run.cash = 1000
	m.core.debugBackGame(run, game)
	m.ui.backStake = 0
	m.refresh()
