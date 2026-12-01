# 판·띠 위 연출 층. 웹 prototype/src/ui.js 의 날아가는 글(addFly·finishFly·updateFlys), 예약 실행(after·runSched·flushAll),
# 연출 큐(addShake·drainFx·candleFloat·mergeProcs·multTxt·blinkEl)와 index.html 의 .pop 모양을 옮긴 것.
# main 이 판(board_view)과 띠(hud) 위에 얹고, 행동마다 drain() 을 불러요. 규칙이 남긴 일(run.fx)은 hud(또는 drain)가 먼저 비우며
# coach.on_fx 로 하나씩 넘기고, coach 가 여기 push() 로 다시 넘겨요(같은 일을 두 번 띄우지 않게 길은 하나).
# 사건 처리는 모두 여기서: 연출, 지뢰 판정 한 줄(ui.judge), 층 시작 광맥 기록(ruleSeen), 계산 연출 요약 기록 줄.
# 판 위에 그리는 연출(흔들림, 번쩍임, 튀어 오르는 것, 열림 페이드, 숫자 깜빡임)은 시각만 m.ui.anim 에 남기고 board_view 가 그려요.
# 시각은 웹의 performance.now() 대신 Time.get_ticks_msec(). 시간 값은 웹과 같아요.
class_name Fx
extends Control

const BOX := 44            # 판 왼쪽 위(무대 좌표)
const BOY := 64
const T := 48
const POCKET_XY := Vector2(1200, 36)
const CANDLE_XY := Vector2(930, 140)
const SHADOW := Color("#1a120b")
const TIER_NAME_COL := {2: Color("#7fe9ef"), 3: Color("#ffb3a1")}   # .pop .tname.t2 / .t3

var m = null
var _q := []               # 비우는 중인 연출 사건
var _run = null            # 판이 바뀌면 연출을 비워요(웹 resetView)
var _title := true
var _floor = null          # 층이 바뀌면 판 위 연출을 비워요(웹 forkGo 의 anim.pend = {})
var _last_phase = null
var _had_flys := false

func setup(main) -> void:
	m = main
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(true)

static func now_ms() -> int:
	return Time.get_ticks_msec()

# 판 위 연출 시각(웹 anim). board_view 와 coach 도 이것을 봐요
static func anim(main) -> Dictionary:
	var A = main.ui.get("anim")
	if not (A is Dictionary):
		A = {"pend": {}, "shake": [], "flashUntil": 0, "pops": [], "stopUntil": 0, "numBlink": {}, "blame": null, "pairHint": null, "hurtT": 0, "emberT": 0, "floorT": 0}
		main.ui.anim = A
	return A

func _ui_list(k: String) -> Array:
	var v = m.ui.get(k)
	if not (v is Array):
		v = []
		m.ui[k] = v
	return v

func _ui_dict(k: String) -> Dictionary:
	var v = m.ui.get(k)
	if not (v is Dictionary):
		v = {}
		m.ui[k] = v
	return v

# ---------- 판이 바뀌면 비우기(웹 resetView 의 연출 부분) ----------
func _check_run() -> void:
	var title: bool = J.t(m.ui.get("title")) or m.run == null
	if not is_same(m.run, _run) or (title and not _title):
		_reset()
	_run = m.run
	_title = title

func _reset() -> void:
	m.ui.sched = []
	m.ui.flys = []
	m.ui.pocketPending = 0
	m.ui.streakFx = null
	m.ui.pairHints = 0
	var A := anim(m)
	A.pend = {}
	A.pops = []
	A.shake = []
	A.numBlink = {}
	A.blame = null
	A.pairHint = null
	A.flashUntil = 0
	A.hurtT = 0
	_q = []
	_floor = null
	_last_phase = m.run.phase if m.run != null else null
	if m.ui.get("sweep") != null: m.ui.sweep = null
	if m.overlay != null: m.overlay.visible = true
	queue_redraw()

# ---------- 예약 실행(웹 after·runSched·flushAll) ----------
func after(ms: float, fn: Callable) -> void:
	_ui_list("sched").append({"t": now_ms() + ms, "fn": fn})

func _run_sched(now: int) -> void:
	var S := _ui_list("sched")
	if S.is_empty(): return
	var due := []
	var rest := []
	for s in S:
		if s.t <= now: due.append(s)
		else: rest.append(s)
	if due.is_empty(): return
	m.ui.sched = rest
	due.sort_custom(func(a, b): return a.t < b.t)
	for s in due: s.fn.call()

# 아무 입력이나 받으면 남은 단계를 즉시 놓아요(03 6.0). 판을 누를 때 board_view 가 불러요
func flush_all() -> void:
	var guard := 0
	while _ui_list("sched").size() > 0 and guard < 50:
		guard += 1
		var list: Array = m.ui.sched
		m.ui.sched = []
		list.sort_custom(func(a, b): return a.t < b.t)
		for s in list: s.fn.call()
	for f in _ui_list("flys").duplicate(): finish_fly(f)
	var A := anim(m)
	A.pend = {}
	A.stopUntil = 0
	queue_redraw()

# ---------- 날아가는 글(웹 addFly·finishFly·updateFlys, CSS .pop) ----------
# steps 의 h 는 글 하나(String) 또는 조각 배열: {"t": 글, "c": 색, "k": 글자 크기 배율} / {"i": 그림 이름, "px": 크기}
func add_fly(o: Dictionary) -> Dictionary:
	var f := {"born": now_ms(), "showAt": 0, "flyAt": 660, "flyDur": 350, "rise": 24, "steps": [], "tx": POCKET_XY.x, "ty": POCKET_XY.y,
		"total": 0, "size": 16, "color": Kit.ACC, "fadeAt": null, "pocket": 0, "x": 0.0, "y": 0.0}
	f.merge(o, true)
	f.vis = false
	_ui_list("flys").append(f)
	return f

func finish_fly(f: Dictionary) -> void:
	if J.t(f.get("done")): return
	f.done = true
	_ui_list("flys").erase(f)
	if J.t(f.get("pocket")):
		m.ui.pocketPending = max(0, float(J.or2(m.ui.get("pocketPending"), 0)) - float(f.pocket))
		blink("pocketBox", "blink", 200)
	if f.get("onArrive") is Callable: f.onArrive.call()
	_hud_tick()
	queue_redraw()

func _update_flys(now: int) -> void:
	for f in _ui_list("flys").duplicate():
		var k: float = now - int(f.born)
		if k < float(f.showAt):
			f.vis = false
			continue
		f.vis = true
		var h = null
		for st in f.steps:
			if k >= float(st.t): h = st.h
		f.h = h
		if not J.t(f.get("clamped")) and f.steps.size() > 0:   # 판 가장자리에서 캔 값 글씨가 판 밖으로 넘치지 않게, 가장 긴 마지막 글로 재서 한 번만 옮겨요
			f.clamped = true
			if f.x >= BOX and f.x <= BOX + 15 * T:   # 촛불 칸 옆처럼 판 밖에서 뜨는 글씨는 그대로
				var hw: float = _measure(f.steps[f.steps.size() - 1].h, int(f.size)).x / 2.0
				var lo: float = BOX + hw + 4
				var hi: float = BOX + 15 * T - hw - 4
				if hi > lo: f.x = clamp(f.x, lo, hi)
		var x: float = f.x
		var y: float = f.y - min(1.0, (k - float(f.showAt)) / 200.0) * float(f.rise)
		var op := 1.0
		var sc := 1.0
		if f.flyAt != null and k >= float(f.flyAt):
			var p: float = min(1.0, (k - float(f.flyAt)) / float(f.flyDur))
			var e := p * p
			x = x + (f.tx - x) * e
			y = y + (f.ty - y) * e
			sc = 1.0 - 0.4 * p
			if p >= 1:
				finish_fly(f)
				continue
		elif f.fadeAt != null and k >= float(f.fadeAt):
			op = max(0.0, 1.0 - (k - float(f.fadeAt)) / 300.0)
			if op <= 0:
				finish_fly(f)
				continue
		f.px = x
		f.py = y
		f.op = op
		f.sc = sc

func _segs(h) -> Array:
	if h == null: return []
	if h is Array: return h
	return [{"t": String(h)}]

func _measure(h, size: int) -> Vector2:
	var font := Kit.bold_font()
	var w := 0.0
	var hh := float(size)
	for s in _segs(h):
		if s.has("i"):
			w += float(s.px)
			hh = max(hh, float(s.px))
		else:
			var fs := int(round(size * float(s.get("k", 1.0))))
			w += font.get_string_size(String(s.t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return Vector2(w, hh)

func _draw() -> void:
	if m == null: return
	var font := Kit.bold_font()
	for f in _ui_list("flys"):
		if not J.t(f.get("vis")) or f.get("h") == null or f.get("px") == null: continue
		var size := int(f.size)
		var col: Color = f.color if f.color is Color else Color(String(f.color))
		var op: float = f.op
		var sz := _measure(f.h, size)
		draw_set_transform(Vector2(round(f.px), round(f.py)), 0.0, Vector2(f.sc, f.sc))
		var x := -sz.x / 2.0
		for s in _segs(f.h):
			if s.has("i"):
				var tex := Spr.tex(String(s.i))
				var px := float(s.px)
				if tex != null: draw_texture_rect(tex, Rect2(x, -px / 2.0, px, px), false, Color(1, 1, 1, op))
				x += px
			else:
				var fs := int(round(size * float(s.get("k", 1.0))))
				var t := String(s.t)
				var base := (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
				var c: Color = s.get("c", col)
				var sh := SHADOW
				sh.a = op
				c.a = op
				draw_string(font, Vector2(x + 2, base + 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, sh)   # text-shadow: 2px 2px 0 #1a120b
				draw_string(font, Vector2(x, base), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
				x += font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_set_transform(Vector2.ZERO)

func _process(_dt: float) -> void:
	if m == null: return
	_check_run()
	if _q.size() > 0: _run_events()
	var now := now_ms()
	_run_sched(now)
	_update_flys(now)
	var has: bool = _ui_list("flys").size() > 0
	if has or _had_flys: queue_redraw()
	_had_flys = has

# ---------- 작은 도움 ----------
static func stage_xy(cx, cy) -> Vector2:   # 웹 stageXY: 칸 가운데의 무대 좌표
	return Vector2(BOX + float(cx) * T + T / 2.0, BOY + float(cy) * T + T / 2.0)

static func mult_txt(v) -> String:   # 웹 multTxt: 콤보 한 단계 +0.25라 소수 둘째 자리까지
	var r: float = round(float(v) * 100.0) / 100.0
	if r == floor(r): return "×" + str(int(r))
	var s := "%.2f" % r
	while s.ends_with("0"): s = s.substr(0, s.length() - 1)
	return "×" + s

# 웹 blinkEl(id, cls, ms): 띠의 칸에 잠깐 붙는 모양. hud 가 m.ui.blinks[id] 를 보고 그려요
func blink(id: String, cls: String, ms: int) -> void:
	_ui_dict("blinks")[id] = {"cls": cls, "until": now_ms() + ms}
	_hud_tick()

func _hud_tick() -> void:   # 주머니 숫자·깜빡임을 띠에 다시 그리게
	if m.hud != null and m.hud.has_method("refresh_pocket"): m.hud.refresh_pocket()

func add_shake(px: float, ms: int, exp_: bool = false) -> void:   # 웹 addShake
	if m.settings.get("shake") == false: return
	anim(m).shake.append({"a": px, "ms": ms, "t0": now_ms(), "exp": exp_})

func _flash_on() -> bool:
	return m.settings.get("flash") != false

func pop(x, y, kind: String, delay: int = 0, extra: Dictionary = {}) -> void:   # 판 위에 튀어 오르는 것(board_view 가 그려요)
	var p := {"x": int(x), "y": int(y), "t0": now_ms() + delay, "kind": kind}
	p.merge(extra, true)
	anim(m).pops.append(p)

# 칸 위 짧은 안내(웹 say 의 날아가는 글 부분). board_view 가 불러요
func say_at(text: String, p, color: Color = Kit.TEXT, fade_at: int = 1600) -> void:
	var q := stage_xy(p.x, p.y)
	add_fly({"x": clamp(q.x, 160.0, 650.0), "y": q.y - 30, "showAt": 0, "flyAt": null, "fadeAt": fade_at, "size": 13, "rise": 8, "color": color, "steps": [{"t": 0, "h": text}]})

# ---------- 연출 큐(웹 drainFx) ----------
func push(e) -> void:   # coach.on_fx 가 하나씩 넘겨요
	_q.append(e)

func drain() -> void:   # main.after_action 맨 뒤
	if m == null: return
	_check_run()
	var run = m.run
	if run == null: return
	var list = run.get("fx")
	if list is Array and list.size() > 0:   # 띠가 비우지 않은 일이 남았으면 여기서(처음 만나는 장면 줄 세우기도 같은 길로)
		run.fx = []
		for e in list:
			if m.coach != null and m.coach.has_method("on_fx"): m.coach.on_fx(e)
			else: push(e)
	# 촛불이 다 타거나 쓰러져 하루가 끝남: 답 공개 뒤에 정산 창(웹 afterAction)
	var ph = run.phase
	var d = run.get("d")
	if _last_phase == "mine" and ph == "settle" and d != null and d.get("endReason") != "return" and m.ui.get("sweep") == null and m.board != null and m.board.has_method("start_sweep"):
		m.board.start_sweep(_after_day_sweep, 300)
		if m.ui.get("sweep") != null: m.refresh()   # 답 공개 동안 main.scene_name 이 판을 돌려줘요(정산 창은 그 뒤, 띠는 판 모양 그대로)
	_last_phase = ph
	_run_events()

func _after_day_sweep() -> void:
	m.ui.shownAt = now_ms()
	m.refresh()

func _run_events() -> void:
	var run = m.run
	var list := _q
	_q = []
	if run == null or list.is_empty(): return
	if run.get("d") == null: return
	var f = run.d.get("floor")
	var A := anim(m)
	if not is_same(f, _floor):   # 새 층: 앞 층의 열림·튀어 오름을 비워요
		_floor = f
		A.pend = {}
		A.pops = []
		A.numBlink = {}
		A.blame = null
		A.pairHint = null
	var core = m.core
	var CONFIG = core.CONFIG
	var BW: int = int(CONFIG.W)
	var now := now_ms()
	var procs := []
	var gain_idx := 0
	var had_gain := false
	var gain_anchor = null
	for e in list:
		match String(e.get("t", "")):
			"candle": candle_float(int(e.delta))
			"break":
				m.ui.firstBreakDone = true
				add_shake(2, 120)
				A.stopUntil = max(int(A.stopUntil), now + 70)
			"open":
				var start: float
				var total: float = float(CONFIG.fx.chainMaxMs)
				if J.t(e.get("floorStart")):
					start = now + 350
					A.floorT = now
					if f != null: Meta.ruleSeen(m, f.rule)
				else: start = now + float(J.or2(e.get("stop"), 0))
				var max_ring := 0
				for c in e.cells: max_ring = max(max_ring, int(J.or2(c.get("ring"), 0)))
				var gap: float = max(float(CONFIG.fx.ringMinMs), min(float(CONFIG.fx.ringMs), total / max_ring)) if max_ring > 0 else 0.0
				for c in e.cells: A.pend[int(c.y) * BW + int(c.x)] = {"t": start + int(J.or2(c.get("ring"), 0)) * gap, "was": c.get("was")}
			"gravel":
				var p := stage_xy(e.x, e.y)
				var t0: int = 950 if J.t(e.get("floorStart")) else 300
				m.ui.pocketPending = float(J.or2(m.ui.get("pocketPending"), 0)) + float(e.total)
				add_fly({"x": p.x, "y": p.y - 10, "showAt": t0, "flyAt": t0 + 300, "size": 15, "color": Color("#c9c3d6"), "pocket": e.total,
					"steps": [{"t": t0, "h": [{"i": "pebble", "px": 24}, {"t": "자갈 +" + J.str_(e.total)}]}]})
			"gain":
				var q := stage_xy(e.x, e.y)
				var d0 := gain_idx * 120
				gain_idx += 1
				had_gain = true
				var to_pocket = 0 if J.t(e.get("vault")) else e.total   # 광차: 금고로 바로 가서 주머니에 쌓이지 않아요
				m.ui.pocketPending = float(J.or2(m.ui.get("pocketPending"), 0)) + float(to_pocket)
				var tier: int = int(J.or2(e.get("tier"), 1))
				var lbl := String(J.or2(e.get("label"), ""))
				var base_t: String = (core.fmt(J.or2(e.get("full"), e.base * 2)) + " 반값") if J.t(e.get("scorch")) else core.fmt(e.base)   # 01 7.2 "20 반값 ×2 = 20"
				var small: bool = J.t(e.get("scorch")) or lbl == "사금 접시" or lbl == "화약"   # 화약 장수가 지뢰에서 캔 화약도 작게
				var plain_t: bool = not J.t(e.get("order")) and not J.t(e.get("chunk")) and not small   # 바로 캔 보물: 무엇을 캤는지 크게
				var s1 := []
				if not J.t(e.get("order")):
					var icn := "chunk" if J.t(e.get("chunk")) else "nugget" if lbl == "사금 접시" else "icons.powder" if lbl == "화약" else "tier." + str(tier)
					s1.append({"i": icn, "px": 48 if (J.t(e.get("chunk")) or plain_t) else 24})
				if plain_t:
					pop(e.x, e.y, "lift", gain_idx * 120 - 120, {"tier": tier})
					s1.append({"t": String(core.TREASURE_NAMES[J.k(tier)]), "k": 0.8, "c": TIER_NAME_COL.get(tier, Kit.ACC)})
					s1.append({"t": " " + base_t})
				else: s1.append({"t": base_t})
				var mult := float(J.or2(e.get("mult"), 1))
				var bonus := float(J.or2(e.get("bonus"), 0))
				var s2 := s1.duplicate()
				var add2 := ""
				if mult > 1: add2 += " " + mult_txt(mult)
				if bonus != 0: add2 += " +" + str(J.round_(bonus * 100)) + "%"
				if add2 != "": s2.append({"t": add2})
				var s3 := s2.duplicate()
				var add3 := ""
				if mult > 1 or bonus != 0 or J.t(e.get("scorch")) or J.t(e.get("vault")): add3 += " = " + core.fmt(e.total)
				if J.t(e.get("vault")): add3 += " " + String(core.TEXT.vaultTools.vaultNote)
				if add3 != "": s3.append({"t": add3})
				if J.t(e.get("order")):
					s1 = [{"t": "주문 +" + core.fmt(e.total)}]
					s2 = s1
					s3 = s1
				var gi := gain_idx - 1
				if small:   # 발파로 얻은 값: 그 칸 위에 작게, 바로 주머니로(판을 오래 가리지 않게. 03 6.0)
					add_fly({"x": clamp(q.x, 80.0, 730.0), "y": q.y - 6, "showAt": 200 + gi * 60, "flyAt": 650 + gi * 60, "flyDur": 300, "size": 13, "pocket": to_pocket, "rise": 10,
						"steps": [{"t": 200 + gi * 60, "h": s3}]})
					continue
				if gain_anchor == null: gain_anchor = {"x": clamp(q.x, 110.0, 700.0), "y": q.y - 16, "down": q.y - 16 - 3 * 24 < 84, "n": 0}
				var gn: int = gain_anchor.n
				gain_anchor.n += 1
				var gx: float = gain_anchor.x
				var gy: float = (gain_anchor.y + 60 + (gn % 6) * 40) if gain_anchor.down else (gain_anchor.y - 14 - (gn % 6) * 40)
				var ck: bool = J.t(e.get("chunk"))
				add_fly({"x": gx, "y": gy, "showAt": 120 + d0, "flyAt": (1300 if ck else 900) + d0, "flyDur": 500 if ck else 350, "size": 22 if ck else 17, "pocket": to_pocket, "rise": 40 if ck else 24,
					"steps": [{"t": 120 + d0, "h": s1}, {"t": 240 + d0, "h": s2}, {"t": 360 + d0, "h": s3}]})
				if ck: add_shake(4, 300)
				if J.t(run.get("tutorial")) and f != null and f.get("rule") == "pair" and not ck and not J.t(e.get("order")) and lbl != "사금 접시" and int(J.or2(m.ui.get("pairHints"), 0)) < 3:
					m.ui.pairHints = int(J.or2(m.ui.get("pairHints"), 0)) + 1
					var cells := []
					for c in core.orthN(f, e.x, e.y):
						if c.cover != "open": cells.append({"x": int(c.x), "y": int(c.y)})
					A.pairHint = {"cells": cells, "t0": now}
			"streak":
				m.ui.streakFx = {"t0": now + 1250, "kind": "up"}   # 보물 팝업이 주머니에 닿는 때(900 + 350)
			"streakBreak":
				m.ui.streakFx = {"t0": now + 350, "kind": "break", "from": e.get("from"), "to": e.get("to")}
				pop(run.d.px, run.d.py, "smoke", 350)
			"mine":
				if _flash_on(): A.flashUntil = now + 150 + 33
				add_shake(6, 300, true)
				A.stopUntil = max(int(A.stopUntil), now + 150)
				pop(e.x, e.y, "boom", 150)
				A.hurtT = now + 150
				m.ui.seenMine = true
			"hurt":   # 화약 장수가 틀린 X에서 다침(터지지 않아요)
				add_shake(4, 220, true)
				A.hurtT = now + 60
				pop(e.x, e.y, "fizzle", 60)
			"fee":   # 갱 반장 일꾼 일당: 주머니에서 빠져요
				var fq := stage_xy(e.x, e.y)
				add_fly({"x": clamp(fq.x, 80.0, 730.0), "y": fq.y - 6, "showAt": 150, "flyAt": null, "fadeAt": 1300, "size": 14, "rise": 10, "color": Color("#ff9a4d"), "steps": [{"t": 150, "h": "일당 −" + core.fmt(e.total)}]})
			"blame": A.blame = {"cells": e.cells, "t0": now + 200}
			"judge":   # 지뢰 판정 한 줄: 숫자를 가리지 않게 판 아래 범례 자리에 0.65초 뒤부터 4초(hud 가 until 이 지나면 지워요)
				var jk := {"text": e.text, "kind": e.get("kind"), "until": 0}
				after(650, func():
					jk.until = now_ms() + 4000
					m.ui.judge = jk
					m.ui.hudDirty = true)
			"boom":
				var dl: int = int(J.or2(e.get("delay"), 0))
				pop(e.x, e.y, "dust" if J.t(e.get("blast")) else "boom", 80 + dl)
				var first: bool = dl == 0
				after(80 + dl, func():
					add_shake(4, 250)
					if _flash_on() and first: anim(m).flashUntil = now_ms() + 33)
			"fizzle":
				pop(e.x, e.y, "fizzle", 150)
				if J.t(e.get("text")):
					var fp := stage_xy(e.x, e.y)
					add_fly({"x": clamp(fp.x, 120.0, 690.0), "y": fp.y - 30, "showAt": 150, "flyAt": null, "fadeAt": 1300, "size": 14, "rise": 10, "color": Color("#c9c3d6"), "steps": [{"t": 150, "h": String(e.text)}]})
			"probe": pop(e.x, e.y, "probe", 180)
			"box":   # 옛 연장함: 멈춤, 빛기둥, 칸 위 글자. 솟는 걸 본 뒤 고르는 창
				A.stopUntil = max(int(A.stopUntil), now + int(CONFIG.fx.boxStop))
				add_shake(3, 220)
				pop(e.x, e.y, "boxLift", 60, {"scorch": J.t(e.get("scorch"))})
				var bq := stage_xy(e.x, e.y)
				add_fly({"x": clamp(bq.x, 110.0, 700.0), "y": bq.y - 40, "showAt": 120, "flyAt": 900, "size": 18, "color": Kit.ACC,
					"steps": [{"t": 120, "h": [{"i": "icons.box", "px": 32}, {"t": "옛 연장함", "k": 0.8, "c": TIER_NAME_COL[3]}]}]})
				m.ui.boxAt = now + 700   # 고르는 창은 0.7초 뒤(main.scene_name 이 이 시각을 보면 웹과 같아요)
				after(700, func():
					if m.run != null and m.run.get("boxOffer") != null:
						m.ui.shownAt = now_ms()
						m.refresh())
			"boxHere": blink("candleBox", "flick", 900)
			"boxMelt": pop(e.x, e.y, "fizzle", 150)
			"stair": pop(e.x, e.y, "stair")
			"locked": pop(e.x, e.y, "locked")
			"chalkDust": pop(e.x, e.y, "chalkDust")
			"numChange": anim(m).numBlink[int(e.y) * BW + int(e.x)] = now + 360
			"awake":
				add_shake(3, 600)
				A.stopUntil = max(int(A.stopUntil), now + 200)
			"embers": A.emberT = now
			"proc": procs.append(e)
			"order": blink("orderLine", "acc", 1200)
	# 계산 연출: 도구 아이콘이 순서대로 튀어요(6.7). 원인 연출 포함 1.2초 안. 요약 기록 줄은 연출이 끝난 뒤
	if procs.size() > 0:
		var base_t2: int = 450 if had_gain else 200
		var gap2: float = max(60.0, min(150.0, (1200.0 - base_t2) / procs.size()))
		if gap2 == 60.0 and procs.size() * 60 + base_t2 > 1200: procs = _merge_procs(procs)
		for i in procs.size():
			var pr = procs[i]
			after(base_t2 + i * gap2, func():
				_ui_dict("slotPop")[pr.get("id")] = now_ms()
				var mp := stage_xy(m.run.d.px, m.run.d.py) if m.run != null and m.run.get("d") != null else Vector2(400, 300)
				var icn = pr.get("icon")
				add_fly({"x": mp.x + 22 + i * 10, "y": mp.y - 22, "showAt": 0, "flyAt": null, "fadeAt": 300, "size": 13, "rise": 14,
					"steps": [{"t": 0, "h": [{"i": "icons." + String(icn), "px": 32}] if icn != null else ""}]})
				_hud_tick())
		# 연출이 끝난 뒤 기록 줄 한 줄로 요약(6.7)
		var parts := []
		for pr in procs:
			var tt = core.TOOL_BY_ID.get(pr.get("id"))
			parts.append((String(tt.short) + " " + String(pr.label)) if tt != null else String(pr.label))
		var summary := " · ".join(parts)
		after(base_t2 + procs.size() * gap2 + 50, func():
			var r = m.run
			if r != null and r.get("d") != null:
				r.logSeq = int(J.or2(r.get("logSeq"), 0)) + 1
				r.log.append({"text": summary, "id": r.logSeq, "kind": "good"})
				m.ui.hudDirty = true)
	m.ui.hudDirty = true
	queue_redraw()

func _merge_procs(ps: Array) -> Array:
	var out := []
	var by := {}
	for p in ps:
		var id = p.get("id")
		if by.has(id):
			by[id].n += 1
			by[id].label = String(by[id].base) + " ×" + str(by[id].n)
		else:
			var q: Dictionary = p.duplicate()
			q.n = 1
			q.base = p.get("label", "")
			by[id] = q
			out.append(q)
	return out

# 촛불 칸 옆에 뜨는 촛불 증감(웹 candleFloat)
func candle_float(delta: int) -> void:
	var big: bool = abs(delta) >= 4 and delta < 0
	var run = m.run
	var awake: bool = delta == -2 and run != null and run.get("d") != null and run.d.get("floor") != null and J.t(run.d.floor.get("awake"))
	var col := Color("#9be37a") if delta > 0 else Color("#f1ece2") if awake else Color("#ff9a4d")
	add_fly({"x": CANDLE_XY.x + 30 + randf() * 6, "y": CANDLE_XY.y + (18 if delta > 0 else 0), "showAt": 0, "flyAt": null, "fadeAt": 300 if big else 100,
		"rise": -12 if delta > 0 else 12, "size": 24 if big else 16, "color": col, "steps": [{"t": 0, "h": ("+" if delta > 0 else "") + str(delta)}]})
