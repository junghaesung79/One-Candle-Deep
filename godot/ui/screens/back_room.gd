# 도 씨 평상(R169~R173). 웹 prototype/src/ui.js 의 backRoomHtml·envBoard·envKeyframes·matchBoard·matchShakeCss·mStick·mCoverHtml·bjBoard·
# backTalkKey·openBack·closeBack·backAct 와 index.html 의 .backDlg·.brEnv·.brMatch·.brBj(키프레임 포함)를 옮긴 것.
# 밤 상점 위에 뜨는 보기 창(탭 '도 씨 평상'). 하룻밤 한 판, 판돈 100·200·400(도 씨 단골 패면 더하는 단추), 건 판은 끝까지.
# 놀이는 시드로 하나: 사발 야바위(env), 부러진 성냥 뽑기(match), 스물하나(bj).
# 연출 시각은 웹처럼 m.ui 에 둬요: backAnim(걸고 나서 섞기, {day, t0, game}), backFx(방금 한 걸음, {day, step, t0, kind}).
# 화면은 다시 그릴 때마다 통째로 새로 만들고, 움직이는 조각(Kf)이 그 시각으로 제 자리를 셈해요. 단계가 바뀌는 때에 Waker 가 다시 그려요.
extends RefCounted

const Shop = preload("res://ui/screens/shop.gd")

const W := 980.0
const H := 566.0
const BOARD := Vector2(704, 280)
const BACK_SLOT := [36, 214, 392]                     # 사발 셋 자리(.brEnv 안)
const ENV_MS := {"show": 800, "flip": 200, "shuffle": 1000}
const MATCH_MS := {"show": 450, "snap": 800, "close": 300, "shake": 1000}
const MATCH_OPEN_MS := 1100
const M_LEN := {"whole": 176, "broke": 156}
const M_HEAD := 64                                    # 성한 성냥 머리 윗끝(.mHand 안 y)
const M_PULL := 112                                   # 뽑으면 아래로 내려오는 거리
const M_HAND := Vector2(0, 20)                        # 덮는 손 그림의 왼쪽 위(.mHand 안)
const INK := Color("#0b0a10")
const DARK := Color("#15110d")
const RIM := Color("#3a2618")
const GOOD_T := Color("#9be37a")
const BAD_T := Color("#ff8a7a")
const CREAM := Color("#efe7d6")

# ================= 움직이는 조각 =================
# CSS 키프레임 한 벌: t0(ms)부터 dur 동안 frames 를 따라 자리(base + 옮김)·투명도·돌림을 정해요. 끝난 뒤에는 마지막 모양(fill both)
# frames: [[0~1, Vector2 옮김, 투명도, 돌림(도)], …]. steps: 구간마다 계단 수(웹 steps(n), 0 이면 매끈)
class Kf extends Control:
	var t0 := 0
	var dur := 1000.0
	var frames: Array = []
	var steps := 0
	var base := Vector2.ZERO
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void:
		base = position
		tick()
	func _process(_d: float) -> void:
		tick()
	func tick() -> void:
		if frames.is_empty(): return
		var p: float = clampf((Time.get_ticks_msec() - t0) / dur, 0.0, 1.0)
		var a: Array = frames[0]
		var b: Array = frames[frames.size() - 1]
		for i in frames.size() - 1:
			if p >= frames[i][0] and p <= frames[i + 1][0]:
				a = frames[i]
				b = frames[i + 1]
				break
		var span: float = b[0] - a[0]
		var q: float = 0.0 if span <= 0.0 else (p - a[0]) / span
		if steps > 0: q = floorf(q * steps) / steps
		position = base + (a[1] as Vector2).lerp(b[1], q)
		modulate.a = lerpf(a[2], b[2], q)
		rotation_degrees = lerpf(a[3], b[3], q)
		if p >= 1.0: set_process(false)

# 연출 단계가 바뀌는 때에 화면을 다시 그려요(웹 ui.backTimer)
class Waker extends Node:
	var at := 0
	var m = null
	func _process(_d: float) -> void:
		if Time.get_ticks_msec() < at: return
		set_process(false)
		if m != null and m.run != null and m.ui.get("sub") == "back": m.call_deferred("refresh")

# 성냥 한 개(웹 .mt): 머리가 위. kind: whole(머리까지 성함) | broke(머리 끝이 부러짐) | head(부러져 나간 머리 토막)
# ring: 둘레 고리 색(뽑은 부러진 것은 붉게, 마우스를 올린 꼬리는 금빛)
class Stick extends Control:
	var kind := "whole"
	var len := 176
	var ring := Color(0, 0, 0, 0)
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var top := 8 if kind == "head" else 0
		var L := len
		if ring.a > 0: draw_rect(Rect2(-4, top - 8, 24, L - top + 16), ring)
		draw_rect(Rect2(0, top - 4, 16, L - top + 8), Color("#0b0a10"))   # 나무 둘레 먹선
		draw_rect(Rect2(4, top, 8, L - top), Color("#e9cf9a"))
		draw_rect(Rect2(4, L - 4, 8, 4), Color("#c9a46a"))
		draw_rect(Rect2(8, top, 4, L - top), Color("#b8955a"))
		if kind == "broke":   # 부러진 끝: 들쭉날쭉
			draw_rect(Rect2(4, -4, 4, 4), Color("#e9cf9a"))
			return
		draw_rect(Rect2(-4, -4, 24, 20), Color("#0b0a10"))   # 붉은 머리
		draw_rect(Rect2(0, 0, 16, 12), Color("#c4432b"))
		draw_rect(Rect2(0, 0, 16, 4), Color("#e8826a"))
		draw_rect(Rect2(0, 0, 4, 12), Color("#e8826a"))
		draw_rect(Rect2(12, 0, 4, 12), Color("#7a2f28"))
		draw_rect(Rect2(0, 8, 16, 4), Color("#7a2f28"))

# ================= 평상 창 =================
static func build(m) -> Control:
	var run = m.run
	var C = m.core
	var BI = C.backInfo(run)
	if not (run.phase == "shop" and J.t(BI.open)):   # 평상이 닫힌 밤이면 상점으로
		m.ui.sub = null
		return Shop.build(m)
	var T = C.TEXT.backRoom
	var G = T.games[BI.game]
	var B = BI.state
	var S: Array = C.CONFIG.backRoom.stakes
	if m.ui.get("backStake") == null: m.ui.backStake = 0
	var stake: int = int(m.ui.backStake)
	var root := Shop.page_root()
	root.add_child(Shop.build_page(m, true))   # 상점을 그대로 깔고 그 위를 어둡게(웹: 보기 창)
	root.add_child(Kit.dim(Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.72)))
	var frame := Shop.dlg_frame(Rect2((1280 - W) / 2.0, 107.0, W, H), INK, true)
	root.add_child(frame)
	var v := Kit.vbox([], 0)
	v.position = Vector2(24, 16)
	v.size = Vector2(W - 48, H - 34)
	frame.add_child(v)
	var tabs = Shop.tabs_row(m, "pq")
	if tabs != null:
		v.position.y -= 4
		v.add_child(tabs)
	# 머리: 제목 · 도 씨 · 놀이 이름 / 규칙 한 줄 | 금고
	var rule := Kit.para(G.rule, 720, 14, CREAM)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head_l := Kit.vbox([Shop.h2_row("", T.title), rule], 2)
	var tl: HBoxContainer = head_l.get_child(0)
	var sub := Shop.lab(" · " + T.who + " · " + G.name, 16, Kit.SUB)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	sub.add_theme_color_override("font_shadow_color", Color("#3a2608"))
	sub.add_theme_constant_override("shadow_offset_x", 2)
	sub.add_theme_constant_override("shadow_offset_y", 2)
	tl.add_child(sub)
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
	sr.alignment = BoxContainer.ALIGNMENT_BEGIN
	var sl := Shop.lab(T.stakeH, 14, Kit.SUB)
	sl.custom_minimum_size.x = 40
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sr.add_child(sl)
	if B == null:
		var sign: bool = J.t(BI.sign)
		for sv in S:
			var can: bool = run.cash > stake if sign else sv <= run.cash
			var b := Shop.btn(("+" if sign else "") + J.str_(sv), func(): _stake(m, sv), false, not can, 12, Vector2(14, 8))
			Shop.px(b)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if (not sign) and stake == sv: Shop.btn_on(b)
			sr.add_child(b)
		if sign:
			var rb := Shop.btn(T.reset, func(): _reset(m), false, stake == 0)
			rb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sr.add_child(rb)
		sr.add_child(amount_label(Kit.fmt(stake) if stake > 0 else ""))
		var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sr.add_child(fill)
		var bet := Shop.btn(T.bet, func(): _bet(m), true, not C.backStakeOk(run, stake))
		bet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sr.add_child(bet)
	else:
		sr.add_child(amount_label(Kit.fmt(B.stake)))
	right.add_child(sr)
	var g8 := Control.new(); g8.custom_minimum_size.y = 8
	right.add_child(g8)
	var board := board_box()
	right.add_child(board)
	var wake := 0
	var watch := false
	var next_at := 0
	match BI.game:
		"env":
			var r := env_board(m, board, B)
			watch = r.anim
			wake = r.left if r.anim else 0
		"match":
			var r := match_board(m, board, B, stake)
			watch = r.anim
			next_at = r.next_at
			wake = r.next_at
		_: bj_board(m, board, B)
	# 결과 줄
	var note := ""
	if B == null:
		if J.t(BI.sign): note = T.stakeNone if run.cash > 0 else T.poor
		else: note = T.poor if run.cash < S[0] else T.stakeNone
	elif J.t(B.done): note = "" if (BI.game == "match" and next_at > 0) else C.backResultText(run)
	elif BI.game == "env" or BI.game == "match": note = G.watch if watch else G.pick
	var nc := CREAM
	if B != null and J.t(B.done) and note != "":
		if B.payout > B.stake: nc = GOOD_T
		elif B.payout < B.stake: nc = BAD_T
	var g10 := Control.new(); g10.custom_minimum_size.y = 10
	right.add_child(g10)
	var res := Shop.lab(note, 15, nc, true)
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
		btns.add_child(big(J.replace1(G.take, "{n}", Kit.fmt(floori(B.stake * mm + 1e-6))) if J.t(mm) else String(G.takeNone), func(): _act(m, "backMatchTake", [], "take"), true, not J.t(mm) or watch))
		if nd < L.size():
			var nx := Shop.lab(J.replace1(G.next if nd > 0 else G.first, "{n}", Kit.fmt(floori(B.stake * L[nd] + 1e-6))), 14, Kit.ACC, true)
			nx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			btns.add_child(nx)
	if B != null and not J.t(B.done) and BI.game == "bj":
		btns.add_child(big(G.hit, func(): _act(m, "backBjHit")))
		btns.add_child(big(G.stand + " +" + Kit.fmt(floori(B.stake * C.bjMult(C.bjSum(B)) + 1e-6)), func(): _act(m, "backBjStand"), true))
	var fill2 := Control.new(); fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(fill2)
	var lv := big(T.leave, func(): Shop.close_back(m), B != null and J.t(B.done), J.t(BI.live))
	if J.t(BI.live): lv.tooltip_text = T.live
	btns.add_child(lv)
	right.add_child(btns)
	if tip != null: frame.add_child(Shop.tip_overlay(m, tip, frame.size))
	if wake > 0:
		var wk := Waker.new()
		wk.m = m
		wk.at = Time.get_ticks_msec() + wake + 30
		root.add_child(wk)
	return root

# 노름판(웹 .brBoard): 초록 천, 가로 결, 나무 테 두 겹, 안쪽 그늘
static func board_box() -> Control:
	var p := Shop.Pix.new()
	p.custom_minimum_size = BOARD
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var z := Rect2(Vector2.ZERO, BOARD)
	p.ops.append(["r", z, Color("#2b3d2a")])
	var y: float = BOARD.y - 2 - 24
	while y > 0:
		p.ops.append(["r", Rect2(0, y, BOARD.x, 2), Color(0, 0, 0, 0.12)])
		y -= 24
	for i in 18:   # inset 0 0 40px 그늘
		var a: float = 0.45 * pow(1.0 - i / 18.0, 2.0) * 0.35
		p.ops.append(["ring", z.grow(-8 - i * 2), 2, Color(0, 0, 0, a)])
	p.ops.append(["ring", z.grow(-2), 4, Color("#5a3d28")])
	p.ops.append(["ring", z.grow(-6), 2, RIM])
	p.ops.append(["ring", z, 2, INK])
	return p

# 왼쪽: 매단 등잔 아래 도 씨와 말풍선, 노름판 탁자
static func left_side(m, BI) -> Control:
	var T = m.core.TEXT.backRoom
	var p := Control.new()
	p.custom_minimum_size.x = 210
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := TextureRect.new()
	bg.texture = Shop.radial_tex([[0.0, Color("#4a3420")], [0.62, Color("#1f1812")], [1.0, DARK]], Vector2(0.5, 0.0), Vector2(0.5, 1.25))
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(bg)
	var lamp := Shop.Pix.new()   # 매단 등잔: 줄, 갓, 불, 받침
	lamp.ops = [["r", Rect2(10, 0, 2, 34), RIM], ["r", Rect2(0, 32, 22, 10), INK], ["r", Rect2(2, 34, 18, 6), Color("#5d5868")],
		["r", Rect2(4, 40, 14, 16), INK], ["r", Rect2(6, 42, 10, 12), Color("#ffd25a")], ["r", Rect2(14, 42, 2, 12), Color("#ffb347")], ["r", Rect2(6, 52, 10, 2), Color("#ffb347")],
		["r", Rect2(2, 54, 18, 8), INK], ["r", Rect2(4, 56, 14, 4), Color("#8a5f38")]]
	lamp.position = Vector2(2 + 92, 2)
	p.add_child(lamp)
	var fig := Shop.icon("dossi", 120)
	p.add_child(fig)
	var table := Shop.Pix.new()
	p.add_child(table)
	var bub := Shop.paper_bubble(T.who, m.core.backLine(m.run, talk_key(m, BI)), 186, "down")
	bub.custom_minimum_size.y = 64
	p.add_child(bub)
	var frm := Shop.Pix.new()
	p.add_child(frm)
	var place := func():
		var w: float = p.size.x
		var h: float = p.size.y
		bg.position = Vector2.ZERO
		bg.size = p.size
		fig.position = Vector2(2 + 45, h - 2 - 8 - 120)
		table.position = Vector2(2, h - 32)
		table.size = Vector2(w - 4, 30)
		table.ops = [["r", Rect2(0, 0, w - 4, 30), Color("#5a3d28")], ["r", Rect2(0, 0, w - 4, 2), INK], ["r", Rect2(0, 2, w - 4, 2), Color("#8a5f38")]]
		table.queue_redraw()
		bub.position = Vector2(2 + 10, h - 2 - 150 - bub.size.y)
		frm.size = p.size
		frm.ops = [["ring", Rect2(Vector2.ZERO, p.size).grow(-2), 2, RIM], ["ring", Rect2(Vector2.ZERO, p.size), 2, INK]]
		frm.queue_redraw()
	p.resized.connect(place)
	bub.resized.connect(place)
	return p

static func talk_key(m, BI) -> String:   # 도 씨 말 상황
	var run = m.run
	if BI.state != null: return String(BI.state.talk)
	var poor: bool = run.cash <= 0 if J.t(BI.sign) else run.cash < m.core.CONFIG.backRoom.stakes[0]
	if poor: return "poor"
	return "openSign" if run.char != "gambler" and J.t(BI.sign) else "open"

# 방금 생긴 것만 짧게 움직여요(다시 그려도 되풀이하지 않게)
static func fresh(m, step, ms: int = 600) -> bool:
	var F = m.ui.get("backFx")
	return F != null and J.eq(F.day, m.run.day) and J.eq(F.step, step) and Time.get_ticks_msec() - int(F.t0) < ms

# ================= 사발 야바위 =================
# 걸기 전: 사발을 들어 올려 아래 놓인 것(빈 자리·동전·금 알갱이)과 이름표를 보여 줘요.
# 걸면: 0.8초 보여 줌 → 사발을 덮음 → 1초 동안 빠르게 자리 바꾸기 → 정해진 자리. 그 뒤 사발을 눌러 골라요. 고르면 사발을 들어요
static func env_left(m) -> int:
	var A = m.ui.get("backAnim")
	if A == null or not J.eq(A.day, m.run.day) or (A.get("game") != null and A.game != "env"): return 0
	var tot: int = ENV_MS.show + ENV_MS.flip + ENV_MS.shuffle
	return max(0, tot - (Time.get_ticks_msec() - int(A.t0)))

static func env_frames(m, B) -> Array:   # 사발마다 옮김 키프레임(웹 envKeyframes). 돌려주는 것: [frames0, frames1, frames2]
	var C = m.core
	var run = m.run
	var faces: Array = C.CONFIG.backRoom.env
	var rng: Callable = C.rngFrom(C.hashSeed([run.seed, run.day, 0x53485546]))
	var K := 7
	var perms: Array = [[0, 1, 2]]
	for k in range(1, K):
		var p: Array = perms[k - 1].duplicate()
		var a: int = floori(rng.call() * 3)
		var b: int = (a + 1 + floori(rng.call() * 2)) % 3
		var t = p[a]; p[a] = p[b]; p[b] = t
		perms.append(p)
	var fin: Array = []
	for mv in faces: fin.append(J.indexOf(B.layout, mv))
	perms.append(fin)
	var tot: float = ENV_MS.show + ENV_MS.flip + ENV_MS.shuffle
	var out: Array = []
	for vi in faces.size():
		var f: Array = [[0.0, Vector2.ZERO, 1.0, 0.0], [(ENV_MS.show + ENV_MS.flip) / tot, Vector2.ZERO, 1.0, 0.0]]
		for k in range(1, K + 1):
			var x0: float = BACK_SLOT[perms[k - 1][vi]] - BACK_SLOT[vi]
			var x1: float = BACK_SLOT[perms[k][vi]] - BACK_SLOT[vi]
			var t0: float = ENV_MS.show + ENV_MS.flip + ENV_MS.shuffle * (k - 1) / float(K)
			var t1: float = ENV_MS.show + ENV_MS.flip + ENV_MS.shuffle * k / float(K)
			var dy := -14.0 if x1 > x0 else (14.0 if x1 < x0 else 0.0)
			f.append([(t0 + t1) / 2.0 / tot, Vector2((x0 + x1) / 2.0, dy), 1.0, 0.0])
			f.append([t1 / tot, Vector2(x1, 0), 1.0, 0.0])
		out.append(f)
	return out

static func env_board(m, board: Control, B) -> Dictionary:
	var C = m.core
	var E = C.TEXT.backRoom.games.env
	var faces: Array = C.CONFIG.backRoom.env
	var left: int = env_left(m) if B != null else 0
	var anim: bool = B != null and not J.t(B.done) and left > 0
	var A = m.ui.get("backAnim")
	var FR: Array = env_frames(m, B) if anim else []
	var tot: float = ENV_MS.show + ENV_MS.flip + ENV_MS.shuffle
	for vi in faces.size():
		var mv = faces[vi]
		var slot: int = vi
		if B != null and not anim: slot = J.indexOf(B.layout, mv)
		var picked: bool = B != null and J.t(B.done) and J.eq(B.layout[int(B.pick)], mv)
		var w: Control
		if anim:
			var kf := Kf.new()
			kf.t0 = int(A.t0)
			kf.dur = tot
			kf.frames = FR[vi]
			w = kf
		else:
			w = Control.new()
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.position = Vector2(2 + 74 + BACK_SLOT[slot], 2 + 96)
		w.size = Vector2(130, 96)
		if B != null and J.t(B.done) and not picked: w.modulate.a = 0.6
		# 사발 아래 놓인 것 + 이름표
		var k: int = J.indexOf(faces, mv)
		var face := Kit.vbox([], 6)
		face.alignment = BoxContainer.ALIGNMENT_END
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var under := Shop.icon("bowlUnder." + J.str_(mv), 80)
		under.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face.add_child(under)
		var tag := PanelContainer.new()
		var on: bool = picked
		Shop.backed(tag, [10, 3, 10, 3], func(z: Rect2): return [["r", z, Color("#6b4a12") if on else DARK], ["ring", z.grow(-2), 2, Color("#c9a227") if on else RIM], ["ring", z, 2, INK]])
		var tc := Color("#fff4c2") if on else CREAM
		var mc := Color("#8a8496") if J.eq(mv, 0) else (Kit.ACC if J.eq(mv, 3) else tc)
		if on: mc = tc
		var th := Kit.hbox([Shop.lab(E.labels[k], 13, tc, true), Shop.px(Shop.lab("×" + J.str_(mv), 12, mc))], 6)
		tag.add_child(th)
		tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(tag)
		face.position = Vector2(0, 0)
		face.size = Vector2(130, 88)
		w.add_child(face)
		# 엎어 둔 막걸리 사발(그림자 포함). 걸기 전·끝난 뒤에는 들어 올려 둬요
		var bowl: Control
		if B == null:
			bowl = bowl_node(); bowl.position = Vector2(5, 20 - 64)
		elif J.t(B.done):
			if fresh(m, B.step):   # 방금 고른 사발: 0.3초에 네 번 끊어 들어 올려요
				var kb := Kf.new()
				kb.t0 = int(m.ui.backFx.t0); kb.dur = 300; kb.steps = 4
				kb.frames = [[0.0, Vector2.ZERO, 1.0, 0.0], [1.0, Vector2(0, -64), 1.0, 0.0]]
				_fill_bowl(kb)
				bowl = kb
			else:
				bowl = bowl_node(); bowl.position = Vector2(5, 20 - 64)
			if bowl is Kf: bowl.position = Vector2(5, 20)
		elif anim:   # 사발이 내려와 덮어요
			var kd := Kf.new()
			kd.t0 = int(A.t0); kd.dur = tot
			kd.frames = [[0.0, Vector2(0, -64), 1.0, 0.0], [ENV_MS.show / tot, Vector2(0, -64), 1.0, 0.0], [(ENV_MS.show + ENV_MS.flip) / tot, Vector2.ZERO, 1.0, 0.0], [1.0, Vector2.ZERO, 1.0, 0.0]]
			_fill_bowl(kd)
			kd.position = Vector2(5, 20)
			bowl = kd
		else:
			bowl = bowl_node(); bowl.position = Vector2(5, 20)
		w.add_child(bowl)
		if B != null and not J.t(B.done) and not anim:   # 덮인 사발: 눌러서 골라요(무엇이 들었는지는 안 보임)
			var s: int = slot
			w.mouse_filter = Control.MOUSE_FILTER_STOP
			w.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			w.tooltip_text = "사발 " + str(s + 1)
			var base_y: float = w.position.y
			w.mouse_entered.connect(func():
				w.position.y = base_y - 6
				bowl.modulate = Color(1.12, 1.12, 1.12))
			w.mouse_exited.connect(func():
				w.position.y = base_y
				bowl.modulate = Color.WHITE)
			w.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					w.accept_event()
					if env_left(m) > 0: return
					_act(m, "backEnvPick", [s]))
		board.add_child(w)
	return {"anim": anim, "left": left}

static func bowl_node() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_bowl(c)
	return c

static func _fill_bowl(c: Control) -> void:
	c.size = Vector2(120, 76)
	var sh := Shop.icon("bowl", 120)   # 그림 모양 그대로 진 그림자(drop-shadow 4 4)
	sh.modulate = Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.5)
	sh.self_modulate = Color(0, 0, 0, 1)
	sh.position = Vector2(4, 4)
	c.add_child(sh)
	c.add_child(Shop.icon("bowl", 120))

# ================= 부러진 성냥 뽑기 =================
# 평상 바닥에 성냥 다섯을 나란히 눕힘(머리가 위) → 걸면 하나의 머리 끝만 '똑' → 도 씨가 손을 턱 얹어 머리 쪽을 덮고 비벼 섞음
# (꼬리 다섯만 같은 길이로 보임) → 꼬리를 눌러 하나씩 아래로 뽑음 → 끝나면 손을 치워요
static func m_slot_x(i: int) -> int:
	return 52 + i * 20

static func m_top(kind: String) -> int:   # 꼬리 끝을 맞춰 두니 부러진 것은 윗끝이 내려와요
	return M_HEAD + M_LEN.whole - M_LEN[kind]

static func match_tot() -> int:
	return MATCH_MS.show + MATCH_MS.snap + MATCH_MS.close + MATCH_MS.shake

static func match_left(m, B) -> int:   # 걸고 나서 부러뜨리고 덮어 섞는 동안(남은 ms). 다시 불러온 판은 곧장 덮은 손부터
	var A = m.ui.get("backAnim")
	if A == null or not J.eq(A.day, m.run.day) or A.get("game") != "match" or B == null or J.t(B.done) or B.drawn.size() > 0: return 0
	return max(0, match_tot() - (Time.get_ticks_msec() - int(A.t0)))

static func match_open_left(m, B) -> int:   # 마지막으로 뽑은 것이 판을 끝냈으면, 뽑힌 길이를 잠깐 보여 준 뒤 손을 치워요
	var F = m.ui.get("backFx")
	if B == null or not J.t(B.done) or F == null or not J.eq(F.day, m.run.day) or not J.eq(F.step, B.step) or F.get("kind") != "draw": return 0
	return max(0, MATCH_OPEN_MS - (Time.get_ticks_msec() - int(F.t0)))

static func shake_frames(m, B) -> Array:   # 섞기(웹 matchShakeCss): 부러뜨린 자리(brokeAt)에서 시작해 정해진 자리(burnt)로 끝나요
	var C = m.core
	var run = m.run
	var n: int = int(C.CONFIG.backRoom.match.n)
	var rng: Callable = C.rngFrom(C.hashSeed([run.seed, run.day, 0x4d415443]))
	var K := 14
	var pre: Array = []
	for i in n: pre.append(i)
	var at_: int = int(B.brokeAt) if B.get("brokeAt") != null else int(B.burnt)
	var j: int = pre.find(at_)
	var t = pre[int(B.burnt)]
	pre[int(B.burnt)] = at_
	pre[j] = t
	var perms: Array = [pre]
	for k in range(1, K):
		var p: Array = perms[k - 1].duplicate()
		var a: int = floori(rng.call() * n)
		var b: int = (a + 1 + floori(rng.call() * (n - 1))) % n
		var u = p[a]; p[a] = p[b]; p[b] = u
		perms.append(p)
	var fin: Array = []
	for s in n: fin.append(s)
	perms.append(fin)
	var out: Array = []
	for i in n:
		var f: Array = []
		for k in K + 1: f.append([k / float(K), Vector2(m_slot_x(perms[k][i]) - m_slot_x(i), 0), 1.0, 0.0])
		out.append(f)
	return out

# 성냥 한 개를 손 자리(hand)에 놓아요. o: {kf(키프레임 사전), ring, pulled, tail(누르는 꼬리 Callable)}
static func m_stick(hand: Control, kind: String, x: int, top: int, o: Dictionary = {}) -> Control:
	var L: int = M_LEN.whole - M_LEN.broke if kind == "head" else M_LEN[kind]
	var s := Stick.new()
	s.kind = kind
	s.len = L
	s.size = Vector2(16, L)
	s.ring = o.get("ring", Color(0, 0, 0, 0))
	var node: Control = s
	var kd = o.get("kf")
	if kd != null:
		var kf := Kf.new()
		kf.t0 = kd.t0; kf.dur = kd.dur; kf.steps = kd.get("steps", 0); kf.frames = kd.frames
		kf.size = s.size
		kf.pivot_offset = s.size / 2.0
		kf.add_child(s)
		node = kf
	node.position = Vector2(x - 8, top + (M_PULL if J.t(o.get("pulled")) else 0))
	var cb = o.get("tail")
	if cb is Callable and cb.is_valid():   # 누르는 꼬리: 마우스를 올리면 8 px 내려오고 금빛 고리
		s.mouse_filter = Control.MOUSE_FILTER_STOP
		s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var by: float = node.position.y
		s.mouse_entered.connect(func():
			node.position.y = by + 8
			s.ring = Color("#ffd25a")
			s.queue_redraw())
		s.mouse_exited.connect(func():
			node.position.y = by
			s.ring = Color(0, 0, 0, 0)
			s.queue_redraw())
		s.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				s.accept_event()
				cb.call())
	hand.add_child(node)
	return node

# 덮는 손(위에서 본 손등) + 왼쪽 놀이판 끝까지 이어진 팔(도 씨 옷: 셔츠 소매와 토시). 클릭은 손 밑 성냥으로 통과
static func m_cover(hand: Control, kd) -> Control:
	var wr = Spr.extra("handFlat", "wrist", [5, 20])
	var arm_t := Spr.tex("handArm")
	var hand_t := Spr.tex("handFlat")
	var ah: int = arm_t.get_height() if arm_t != null else 20
	var aw: int = arm_t.get_width() if arm_t != null else 64
	var am: int = roundi(((wr[0] + wr[1]) / 2.0 - ah / 2.0) * 4)   # 팔 가운데를 손목 가운데에 맞춰요
	var c: Control
	if kd != null:
		var kf := Kf.new()
		kf.t0 = kd.t0; kf.dur = kd.dur; kf.steps = kd.get("steps", 0); kf.frames = kd.frames
		c = kf
	else:
		c = Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(250, BOARD.y - 4)
	var arm := Shop.icon("handArm", aw * 4)
	arm.position = Vector2(M_HAND.x + 12 - aw * 4, M_HAND.y + am)
	c.add_child(arm)
	var hd := Shop.icon("handFlat", (hand_t.get_width() if hand_t != null else 48) * 4)
	hd.position = M_HAND
	c.add_child(hd)
	hand.add_child(c)
	return c

static func match_board(m, board: Control, B, ui_stake: int) -> Dictionary:
	var C = m.core
	var M = C.CONFIG.backRoom.match
	var n: int = int(M.n)
	var G = C.TEXT.backRoom.games.match
	var now := Time.get_ticks_msec()
	var left: int = match_left(m, B)
	var e: int = match_tot() - left
	var open_left: int = match_open_left(m, B)
	var phase := "palm"
	if B != null:
		if left > 0:
			if e < MATCH_MS.show: phase = "palm"
			elif e < MATCH_MS.show + MATCH_MS.snap: phase = "snap"
			elif e < MATCH_MS.show + MATCH_MS.snap + MATCH_MS.close: phase = "close"
			else: phase = "shake"
		else:
			phase = "open" if (J.t(B.done) and open_left == 0) else "fist"
	var A = m.ui.get("backAnim")
	var a0: int = int(A.t0) if A != null else now
	var drawn: Array = B.drawn if B != null else []
	var lost: bool = B != null and J.t(B.done) and J.eq(B.mult, 0)
	var kind_of := func(i: int) -> String: return "broke" if B != null and J.eq(i, B.burnt) else "whole"
	# 남은 성냥 줄(확률 숫자는 쓰지 않아요)
	var cnt: String
	if B == null or phase == "palm" or phase == "snap": cnt = J.replace1(G.countPre, "{n}", J.str_(n))
	else: cnt = J.replace1(J.replace1(G.count, "{n}", J.str_(n - drawn.size())), "{b}", "0" if J.has(drawn, B.burnt) else "1")
	var hand := Control.new()   # 웹 .mHand: 성냥과 손이 놓이는 자리
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.position = Vector2(2 + 222, 2)
	hand.size = Vector2(250, BOARD.y - 4)
	board.add_child(hand)
	if phase == "palm" or phase == "snap":   # 바닥에 나란히 누운 다섯
		for i in n:
			if phase == "snap" and J.eq(i, B.brokeAt):   # 똑: 머리 끝 토막이 옆으로 튀어 나가고, 남은 것은 그 자리에
				var st: int = a0 + MATCH_MS.show
				m_stick(hand, "broke", m_slot_x(i), m_top("broke"))
				var hk := m_stick(hand, "head", m_slot_x(i), M_HEAD, {"kf": {"t0": st, "dur": 800, "steps": 16, "frames": [
					[0.0, Vector2.ZERO, 1.0, 0.0], [0.3, Vector2.ZERO, 1.0, 0.0], [0.4, Vector2(8, -8), 1.0, 0.0], [0.6, Vector2(40, -20), 1.0, 90.0],
					[0.85, Vector2(64, -8), 1.0, 90.0], [1.0, Vector2(68, -4), 0.0, 90.0]]}})
				hk.z_index = 1
				var tx := Kf.new()
				tx.t0 = st; tx.dur = 800; tx.steps = 8
				tx.frames = [[0.0, Vector2.ZERO, 0.0, 0.0], [0.25, Vector2.ZERO, 0.0, 0.0], [0.3, Vector2(0, -4), 1.0, 0.0], [0.75, Vector2(0, -12), 1.0, 0.0], [1.0, Vector2(0, -16), 0.0, 0.0]]
				var tl := Shop.lab("똑", 18, Color("#fff4c2"), true)
				tl.add_theme_color_override("font_shadow_color", INK)
				tl.add_theme_constant_override("shadow_offset_x", 2)
				tl.add_theme_constant_override("shadow_offset_y", 2)
				tx.add_child(tl)
				tx.position = Vector2(m_slot_x(i) + 12, 40)
				tx.z_index = 2
				hand.add_child(tx)
			else:
				m_stick(hand, "whole", m_slot_x(i), M_HEAD)
	elif phase == "close" or phase == "shake":   # 손을 턱 얹어 덮고 비벼요. 손 밑으로 꼬리 다섯이 같은 길이로 보여요
		var s0: int = a0 + MATCH_MS.show + MATCH_MS.snap + MATCH_MS.close
		var SF: Array = shake_frames(m, B) if phase == "shake" else []
		for i in n:   # 섞는 동안 부러진 것은 brokeAt 자리에서 시작해 burnt 자리로 가는 그 성냥(i == burnt)
			var kk := "broke" if (J.eq(i, B.burnt) if phase == "shake" else J.eq(i, B.brokeAt)) else "whole"
			var o := {}
			if phase == "shake": o = {"kf": {"t0": s0, "dur": MATCH_MS.shake, "steps": 28, "frames": SF[i]}}
			m_stick(hand, kk, m_slot_x(i), m_top(kk), o)
		if phase == "close":
			m_cover(hand, {"t0": a0 + MATCH_MS.show + MATCH_MS.snap, "dur": MATCH_MS.close, "steps": 6, "frames": [[0.0, Vector2(-280, 0), 1.0, 0.0], [1.0, Vector2.ZERO, 1.0, 0.0]]})
		else:
			m_cover(hand, {"t0": s0, "dur": MATCH_MS.shake, "steps": 20, "frames": [[0.0, Vector2.ZERO, 1.0, 0.0], [0.12, Vector2(-8, 0), 1.0, 0.0], [0.25, Vector2(8, 4), 1.0, 0.0],
				[0.38, Vector2(-8, 0), 1.0, 0.0], [0.5, Vector2(8, -4), 1.0, 0.0], [0.62, Vector2(-8, 0), 1.0, 0.0], [0.75, Vector2(8, 4), 1.0, 0.0], [0.88, Vector2(-4, 0), 1.0, 0.0], [1.0, Vector2.ZERO, 1.0, 0.0]]})
	elif phase == "fist":   # 꼬리를 눌러 뽑아요. 뽑은 것은 아래로 끌려 나와 길이가 드러나요
		var last = drawn[drawn.size() - 1] if drawn.size() > 0 else null
		var fr: bool = fresh(m, B.step, 400)
		for i in n:
			var is_d: bool = J.has(drawn, i)
			var kd0: String = kind_of.call(i)
			if is_d:
				var o := {"pulled": true, "ring": Color("#c4432b") if kd0 == "broke" else Color(0, 0, 0, 0)}
				if J.eq(i, last) and fr:
					o = {"ring": o.ring, "kf": {"t0": int(m.ui.backFx.t0), "dur": 350, "steps": 7, "frames": [[0.0, Vector2.ZERO, 1.0, 0.0], [1.0, Vector2(0, M_PULL), 1.0, 0.0]]}}
				var nd := m_stick(hand, kd0, m_slot_x(i), m_top(kd0), o)
				nd.z_index = 2
			elif not J.t(B.done):
				var ii: int = i
				m_stick(hand, kd0, m_slot_x(i), m_top(kd0), {"tail": func():
					if match_left(m, m.run.backRoom) > 0: return
					_act(m, "backMatchDraw", [ii], "draw")})
			else:
				m_stick(hand, kd0, m_slot_x(i), m_top(kd0))
		var cv := m_cover(hand, null)
		cv.z_index = 1
	else:   # 손을 치움: 남은 것(부러진 것은 머리가 없음), 뽑은 것은 왼쪽 자리에 눕혀요
		var ot = m.ui.get("backOpenAt")   # 손 치우기는 이 판에서 한 번만(다시 그려도 되풀이하지 않게)
		if ot == null or not J.eq(ot.day, m.run.day) or not J.eq(ot.step, B.step):
			ot = {"day": m.run.day, "step": B.step, "t0": now}
			m.ui.backOpenAt = ot
		var o0: int = int(ot.t0)
		var cv := m_cover(hand, {"t0": o0, "dur": 400, "steps": 8, "frames": [[0.0, Vector2.ZERO, 1.0, 0.0], [1.0, Vector2(-280, -40), 1.0, 0.0]]})
		cv.z_index = 1
		for i in n:
			if J.has(drawn, i): continue
			var kd: String = kind_of.call(i)
			m_stick(hand, kd, m_slot_x(i), m_top(kd), {"kf": {"t0": o0, "dur": 300, "steps": 3, "frames": [[0.0, Vector2.ZERO, 0.0, 0.0], [1.0, Vector2.ZERO, 1.0, 0.0]]}})
			if kd == "broke":   # 꼬리표는 부러진 끝 바로 위에
				var tg := tag_box(G.burnt, 11, Color("#ff9a8a"), Color("#2a1414"), false)
				tg.custom_minimum_size.x = 72
				tg.position = Vector2(m_slot_x(i) - 36, m_top("broke") - 32)
				tg.z_index = 2
				hand.add_child(tg)
		var tray := Kit.vbox([Shop.lab("뽑은 성냥", 12, Kit.MUTED)], 12)
		for d in drawn:
			var kd2: String = kind_of.call(d)
			var lay := Shop.Pix.new()
			var lw: int = roundi(M_LEN[kd2] * 0.5 / 4.0) * 4
			lay.custom_minimum_size = Vector2(190, 16)
			lay.ops = [["r", Rect2(0, 0, lw + 8, 16), INK], ["r", Rect2(4, 4, lw, 8), Color("#e9cf9a")], ["r", Rect2(4, 8, lw, 4), Color("#b8955a")], ["r", Rect2(4, 4, 4, 8), Color("#c9a46a")]]
			if kd2 == "whole":
				lay.ops.append_array([["r", Rect2(lw + 4, -4, 20, 24), INK], ["r", Rect2(lw + 8, 0, 12, 16), Color("#c4432b")], ["r", Rect2(lw + 8, 0, 12, 4), Color("#e8826a")], ["r", Rect2(lw + 8, 0, 4, 16), Color("#e8826a")],
					["r", Rect2(lw + 16, 0, 4, 16), Color("#7a2f28")], ["r", Rect2(lw + 8, 12, 12, 4), Color("#7a2f28")]])
			else:
				var lt := Shop.lab(G.burnt, 11, Color("#ff9a8a"), true)
				lt.position = Vector2(lw + 18, 0)
				lay.add_child(lt)
			tray.add_child(lay)
		tray.position = Vector2(2 + 20, 2 + 54)
		tray.size = Vector2(190, 0)
		tray.z_index = 3
		board.add_child(tray)
	board.add_child(tag_box(cnt, 13, CREAM, DARK, true, Vector2(2 + 16, 2 + 14)))
	# 받을 돈 사다리: 주먹 옆에 세로로(위가 넷). 판돈 × 배수 = 실제 금액
	var stake: int = int(B.stake) if B != null else ui_stake
	var L: Array = M.ladder
	var lad := PanelContainer.new()
	Shop.backed(lad, [10, 8, 10, 8], func(z: Rect2): return [["r", z, DARK], ["ring", z.grow(-2), 2, RIM], ["ring", z, 2, INK]])
	var lv := Kit.vbox([Shop.lab(G.ladderH, 12, Kit.MUTED)], 4)
	var rows := Kit.vbox([], 0)
	for k in range(L.size() - 1, -1, -1):
		var mv = L[k]
		var st := ""
		if B != null and not lost and drawn.size() == k + 1: st = "on"
		elif B != null and not J.t(B.done) and phase == "fist" and drawn.size() == k: st = "next"
		elif lost or (B != null and drawn.size() > k + 1): st = "past"
		var tc := Color("#fff4c2") if st == "on" else (Kit.ACC if st == "next" else Kit.SUB)
		var r := Shop.Pix.new()
		r.custom_minimum_size = Vector2(196, 44)
		if st == "on": r.ops = [["r", Rect2(0, 0, 196, 44), Color("#6b4a12")], ["ring", Rect2(0, 0, 196, 44), 2, Color("#c9a227")]]
		else:
			r.ops = []
			for xx in range(0, 196, 6): r.ops.append(["r", Rect2(xx, 0, 3, 2), RIM])   # 점선 윗줄
			if st == "next": r.ops.append(["ring", Rect2(0, 0, 196, 44), 2, Color("#6b4a12")])
		var kl := Shop.lab(J.replace1(G.unit, "{k}", str(k + 1)), 14, tc, true)
		kl.position = Vector2(8, 12)
		var amt: Label = Shop.px(Shop.lab(Kit.fmt(floori(stake * mv + 1e-6)) if stake > 0 else "-", 18, tc))
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amt.position = Vector2(40, 10)
		amt.size = Vector2(100, 24)
		var xl: Label = Shop.px(Shop.lab("×" + J.str_(mv), 10, Color("#e9d9a8") if st == "on" else Color("#8a8496")))
		xl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		xl.position = Vector2(146, 15)
		xl.size = Vector2(44, 14)
		for cc in [kl, amt, xl]: r.add_child(cc)
		if st == "past": r.modulate.a = 0.45
		rows.add_child(r)
	lv.add_child(rows)
	lad.add_child(lv)
	lad.z_index = 3
	lad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(lad)
	lad.resized.connect(func(): lad.position = Vector2(BOARD.x - 2 - 16 - lad.size.x, 2 + 14))
	var next_at := 0
	if B != null and left > 0:
		for bd in [MATCH_MS.show, MATCH_MS.show + MATCH_MS.snap, MATCH_MS.show + MATCH_MS.snap + MATCH_MS.close, match_tot()]:
			if bd > e:
				next_at = bd - e
				break
	elif open_left > 0: next_at = open_left
	return {"anim": B != null and left > 0, "next_at": next_at}

# 작은 이름표(웹 .mCount·.mTag): 짙은 바탕, 먹선, 나무 테
static func tag_box(text: String, sz: int, fg: Color, bg: Color, rim: bool, pos: Vector2 = Vector2.ZERO) -> Control:
	var p := PanelContainer.new()
	Shop.backed(p, [12 if rim else 4, 5 if rim else 3, 12 if rim else 4, 5 if rim else 3], func(z: Rect2):
		var o := [["r", z, bg]]
		if rim: o.append(["ring", z.grow(-2), 2, RIM])
		o.append(["ring", z, 2, INK])
		return o)
	var l := Shop.lab(text, sz, fg, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.position = pos
	p.z_index = 3
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# ================= 스물하나(놋쇠 패) =================
static func bj_board(m, board: Control, B) -> void:
	var C = m.core
	var Jb = C.CONFIG.backRoom.bj
	var G = C.TEXT.backRoom.games.bj
	var cards: Array = B.cards if B != null else []
	var sum: int = int(C.bjSum(B)) if B != null else 0
	var n: int = cards.size() if cards.size() > 0 else int(Jb.start)
	var tw: int = mini(56, floori((500 - 8 * (n - 1)) / float(n)))   # 패가 많으면 좁혀요
	var lx := 2 + 28
	for k in n:
		var tile := brass_tile(J.str_(cards[k]) if cards.size() > 0 else "", tw, cards.is_empty())
		var pos := Vector2(lx + k * (tw + 8), 2 + 40)
		if cards.size() > 0 and k == cards.size() - 1 and k >= int(Jb.start) and fresh(m, B.step):   # 새로 받은 패: 위에서 떨어지며 나타나요
			var kf := Kf.new()
			kf.t0 = int(m.ui.backFx.t0); kf.dur = 250; kf.steps = 4
			kf.frames = [[0.0, Vector2(0, -40), 0.0, 0.0], [1.0, Vector2.ZERO, 1.0, 0.0]]
			kf.size = tile.size
			kf.add_child(tile)
			kf.position = pos
			board.add_child(kf)
		else:
			tile.position = pos
			board.add_child(tile)
	var sh := Shop.lab(G.sumH, 16, Kit.SUB)
	var sv: Label = Shop.px(Shop.lab(J.str_(sum) if B != null else "-", 44, BAD_T if sum > int(Jb.bust) else Kit.ACC))
	sv.add_theme_color_override("font_shadow_color", Color("#3a2608"))
	sv.add_theme_constant_override("shadow_offset_x", 3)
	sv.add_theme_constant_override("shadow_offset_y", 3)
	sh.size_flags_vertical = Control.SIZE_SHRINK_END
	var srow := Kit.hbox([sh, sv], 14)
	srow.position = Vector2(lx, 2 + 40 + 82 + 26)
	board.add_child(srow)
	var rows := [21, 20, 19, 18, 17, "low", "over"]
	var tb := PanelContainer.new()
	Shop.backed(tb, [10, 8, 10, 8], func(z: Rect2): return [["r", z, DARK], ["ring", z.grow(-2), 2, RIM], ["ring", z, 2, INK]])
	var tv := Kit.vbox([Shop.lab(G.tableH, 12, Kit.MUTED)], 4)
	var rv := Kit.vbox([], 0)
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
		var r := Shop.Pix.new()
		r.custom_minimum_size = Vector2(140, 22)
		if on: r.ops = [["r", Rect2(0, 0, 140, 22), Color("#6b4a12")], ["ring", Rect2(0, 0, 140, 22), 2, Color("#c9a227")]]
		var tc := Color("#fff4c2") if on else Kit.SUB
		var a := Shop.lab(txt, 13, tc)
		a.position = Vector2(6, 2)
		var b: Label = Shop.px(Shop.lab("×" + J.str_(mv), 11, tc))
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.position = Vector2(60, 4)
		b.size = Vector2(74, 16)
		r.add_child(a)
		r.add_child(b)
		rv.add_child(r)
	tv.add_child(rv)
	tb.add_child(tv)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.z_index = 3
	board.add_child(tb)
	tb.resized.connect(func(): tb.position = Vector2(BOARD.x - 2 - 18 - tb.size.x, 2 + 18))

# 광부 출입 놋쇠 패(웹 .bjRow .tile): 끈 구멍, 새긴 줄, 오목한 숫자
static func brass_tile(text: String, w: int, empty: bool) -> Control:
	var p := Shop.Pix.new()
	p.size = Vector2(w, 78)
	var z := Rect2(0, 0, w, 78)
	if empty:
		for xx in range(0, w, 6):
			p.ops.append(["r", Rect2(xx, 0, 3, 2), Color("#4a5a46")])
			p.ops.append(["r", Rect2(xx, 76, 3, 2), Color("#4a5a46")])
		for yy in range(0, 78, 6):
			p.ops.append(["r", Rect2(0, yy, 2, 3), Color("#4a5a46")])
			p.ops.append(["r", Rect2(w - 2, yy, 2, 3), Color("#4a5a46")])
		return p
	p.ops = [["r", Rect2(3, 3, w, 78), Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.5)], ["r", z, Color("#c9a227")],
		["bev", z.grow(-2), 4, Color("#ffd25a"), Color("#a8821c")], ["bev", z.grow(-2), 2, Color("#ffe9a0"), Color("#8a6a14")], ["ring", z, 2, INK],
		["r", Rect2(w / 2.0 - 6, 6, 12, 10), Color("#5a4a10")], ["r", Rect2(w / 2.0 - 4, 8, 8, 6), Color("#2a1c12")],
		["r", Rect2(12, 78 - 12 - 2, w - 24, 2), Color("#8a6a14")]]
	var l: Label = Shop.px(Shop.lab(text, 22, Color("#4a3a0c")))
	l.add_theme_color_override("font_shadow_color", Color("#e0b83a"))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 6)
	l.size = Vector2(w, 72)
	p.add_child(l)
	return p

static func amount_label(text: String) -> Label:
	var l: Label = Shop.px(Shop.lab(text, 18, Kit.ACC))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 96
	return l

static func big(text: String, cb: Callable, primary: bool = false, disabled: bool = false) -> Button:   # 웹 .brBtns button: 8·18, 15 px
	return Shop.btn(text, cb, primary, disabled, 15, Vector2(18, 8))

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
	m.ui.backAnim = {"day": m.run.day, "t0": Time.get_ticks_msec(), "game": r.state.game}
	_after(m, r, "")

# 놀이 한 걸음(웹 backAct): 판 상태는 run.backRoom 에 남아 저장되고, 방금 한 걸음은 ui.backFx 에 시각을 둬요
static func _act(m, fn: String, args: Array = [], kind: String = "") -> void:
	var r = m.core.callv(fn, [m.run] + args)
	_after(m, r, kind)

static func _after(m, r, kind: String) -> void:
	if r == null or not J.t(r.get("ok")):
		m.refresh()
		return
	var st = r.get("state")
	m.ui.backFx = {"day": m.run.day, "step": st.step if st != null else 0, "t0": Time.get_ticks_msec(), "kind": kind}
	m.after_action()
