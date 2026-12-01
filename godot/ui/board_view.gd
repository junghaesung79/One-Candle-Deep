# 판 그림과 판 위 마우스 입력. 웹 prototype/src/ui.js 의 drawBoard 와 그것이 부르는 것(cellVisual, drawStairRock, drawToolMarks,
# drawBrackets, drawKey·drawCellLabel, drawStairHint, drawProbe, drawDebug, drawPickFlame, drawTally, drawCoach, 답 공개 startSweep·endSweep·drawSweep),
# 행동 래퍼(clickCell, modeClick, openFork, say)와 판 마우스 입력을 옮긴 것. 그림은 sprites.js 를 뽑은 PNG(Spr)를 점 크기 그대로 두 배로.
# 연출 시각(흔들림, 열림 페이드, 튀어 오름, 번쩍임, 숫자 깜빡임)은 fx.gd 가 m.ui.anim 에 남기고, 여기서는 그 시각으로 매 프레임 그려요.
# 첫 판 강제 튜토리얼은 coach.gd 가 맡고, 여기서는 칸 어둡게 하기와 클릭 막기만.
# 판 조작은 마우스만: 왼쪽 클릭 = 걸어가기·조준·캐기·발파·주변 한꺼번에 열기, 오른쪽 클릭 = 분필(X → O → 지움) 또는 고르기 취소.
extends Control

const T := 48
const NUMC := {1: Color("#8fd3ff"), 2: Color("#9be37a"), 3: Color("#ffd25a"), 4: Color("#ff9a4d"), 5: Color("#ff6b6b"), 6: Color("#d58cff"), 7: Color("#f1ece2"), 8: Color("#a59fb3")}
const FLAME_COL := [null, "#f2c14e", "#ffb347", "#ff8a3d", "#ff8a3d", "#ff8a3d", "#ff6b6b", "#ff6b6b", "#ff6b6b"]
const SWEEP := {"col": 55, "hold": 350}   # 답 공개: 줄마다 55 ms + 다 열린 뒤 0.35초
const NUM_FONT_PATH := "res://assets/fonts/PressStart2P-Regular.ttf"   # 웹 판 숫자 글꼴. 없으면 굵은 글꼴로(웹도 못 불러오면 굵은 고정폭)
const X_VERB := {"defuser": "해체합니다", "blaster": "크게 터뜨립니다", "carpenter": "버팀목을 댑니다", "powderman": "화약을 캐냅니다"}
const O_VERB := {"gambler": "걸고 캡니다", "jeweler": "살살 캡니다", "veiner": "이어 캡니다", "foreman": "일꾼에게 맡깁니다"}

var m = null
var BW := 15
var BH := 11
var _num_font: Font = null
var _cv: Control = null      # 판 속을 그리는 캔버스(판 크기로 잘려요)
var g: CanvasItem = null     # 지금 그리는 곳(_draw_content 동안 _cv)
var _num_px := false

func setup(main) -> void:
	m = main
	BW = int(m.core.CONFIG.W)
	BH = int(m.core.CONFIG.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(_on_mouse_exited)
	if ResourceLoader.exists(NUM_FONT_PATH):
		_num_font = load(NUM_FONT_PATH)
		_num_px = true
	else: _num_font = Kit.bold_font()
	_cv = BoardCanvas.new()
	_cv.bv = self
	_cv.position = Vector2.ZERO
	_cv.size = Vector2(720, 528)
	_cv.clip_contents = true
	_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_cv)
	set_process(true)

class BoardCanvas extends Control:
	var bv = null
	func _draw() -> void:
		if bv != null: bv._draw_content(self)

func _on_mouse_exited() -> void:
	if m.ui.get("hover") != null:
		m.ui.hover = null
		_hover_changed()

func _process(_dt: float) -> void:
	if m == null: return
	var sw = m.ui.get("sweep")
	if sw != null and Time.get_ticks_msec() - float(sw.t0) > sweep_total(): end_sweep()
	queue_redraw()   # 웹처럼 매 프레임(빛 번짐·반짝임·연출)
	_cv.queue_redraw()

# ---------- 작은 그리기 도움 ----------
func _spr(name: String, r: Rect2, a: float = 1.0) -> void:
	var t := Spr.tex(name)
	if t != null: g.draw_texture_rect(t, r, false, Color(1, 1, 1, a))

func _cell_spr(name: String, X: float, Y: float, a: float = 1.0) -> void:
	_spr(name, Rect2(X, Y, T, T), a)

func _rgba(r: int, g: int, b: int, a: float) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)

# 글자 가운데 맞춤(캔버스 textAlign center + textBaseline middle)
func _text_mid(font: Font, cx: float, cy: float, txt: String, size: int, col: Color) -> void:
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var base := cy + (font.get_ascent(size) - font.get_descent(size)) / 2.0
	g.draw_string(font, Vector2(cx - w / 2.0, base), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _num_size(txt: String) -> int:   # 웹 numFont: 픽셀 글꼴이면 0.8배
	var px := 20 if txt.length() > 1 else 24
	return int(round(px * 0.8)) if _num_px else px

func _stroke(r: Rect2, col: Color, w: float) -> void:   # 캔버스 strokeRect(선이 테두리 가운데)
	g.draw_rect(Rect2(r.position.x - w / 2.0, r.position.y - w / 2.0, r.size.x + w, w), col)
	g.draw_rect(Rect2(r.position.x - w / 2.0, r.end.y - w / 2.0, r.size.x + w, w), col)
	g.draw_rect(Rect2(r.position.x - w / 2.0, r.position.y + w / 2.0, w, r.size.y - w), col)
	g.draw_rect(Rect2(r.end.x - w / 2.0, r.position.y + w / 2.0, w, r.size.y - w), col)

func _dash_rect(r: Rect2, col: Color, w: float = 2.0) -> void:   # 점선 테(setLineDash([6, 4]))
	var hw := w / 2.0
	var edges := [[r.position, Vector2(1, 0), r.size.x], [r.position + Vector2(r.size.x, 0), Vector2(0, 1), r.size.y],
		[r.end, Vector2(-1, 0), r.size.x], [r.position + Vector2(0, r.size.y), Vector2(0, -1), r.size.y]]
	for ed in edges:
		var p0: Vector2 = ed[0]
		var dir: Vector2 = ed[1]
		var L: float = ed[2]
		var s := 0.0
		while s < L:
			var e: float = min(L, s + 6.0)
			var a := p0 + dir * s
			var b := p0 + dir * e
			var lo := Vector2(min(a.x, b.x), min(a.y, b.y)) - Vector2(hw, hw)
			var hi := Vector2(max(a.x, b.x), max(a.y, b.y)) + Vector2(hw, hw)
			g.draw_rect(Rect2(lo, hi - lo), col)
			s += 10.0

# ---------- 칸 열림(JS cellVisual) ----------
func _vis(c, now: int) -> Array:   # [덮였나, 페이드(0~1), 숫자 시각(0~1)]
	var A := Fx.anim(m)
	var key: int = int(c.y) * BW + int(c.x)
	var p = A.pend.get(key)
	if p != null:
		if now < p.t: return [true, 0.0, 0.0]
		var k: float = (now - p.t) / float(m.core.CONFIG.fx.openAnimMs)
		if k >= 1:
			A.pend.erase(key)
			return [false, 1.0, 1.0]
		return [false, k, max(0.0, (now - p.t - 60) / 90.0)]
	return [c.cover != "open", 1.0, 1.0]

func _pending(c, now: int) -> bool:
	var p = Fx.anim(m).pend.get(int(c.y) * BW + int(c.x))
	return p != null

func _stair_hinted(f, x: int, y: int) -> bool:
	var st = f.get("stair")
	if J.t(m.core.CONFIG.get("stairShown")) or st == null or J.t(st.get("found")) or m.core.mut(m.run, "sleepy"): return false   # 계단이 보이면 밑줄을 쓰지 않아요
	return m.core.cheb(st.x, st.y, x, y) == 1

# ---------- 판 그리기(JS drawBoard) ----------
# 판 테두리와 눈금은 이 Control 이, 판 속은 자식 캔버스(_cv, 판 크기로 잘림: 웹 canvas 처럼 흔들림·튀어 오름이 판 밖으로 새지 않게)가 그려요
func _draw() -> void:
	if m == null: return
	var run = m.run
	var d = run.get("d") if run != null else null
	var f = d.get("floor") if d != null else null
	if run != null: _draw_tally(f)
	var fcol := Color("#2a2633")   # 웹 #boardWrap: 지반 흔들림이면 붉게 맥동(1,200 ms 주기), 불씨면 흐리게
	if f != null:
		var CK = f.get("chunk")
		if J.t(f.get("awake")) and not (CK != null and J.t(CK.get("done"))): fcol = Color("#c4432b") if sin(Time.get_ticks_msec() / 1200.0 * PI * 2) > 0 else Color("#3a0f14")
		elif J.t(d.get("embersOn")) and run.phase == "mine": fcol = Color("#3a3542")
	_draw_frame(fcol)

func _draw_content(cv: CanvasItem) -> void:
	g = cv
	g.draw_rect(Rect2(0, 0, 720, 528), Kit.INK)
	if m == null or m.run == null: return
	var run = m.run
	var d = run.get("d")
	var f = d.get("floor") if d != null else null
	if f == null: return
	var now := Time.get_ticks_msec()
	var A := Fx.anim(m)
	var core = m.core
	var CONFIG = core.CONFIG
	var ui = m.ui
	# 흔들림: 판 그림만 흔들고 테두리는 그대로
	var sum := 0.0
	var keep := []
	for s in A.shake:
		if now - int(s.t0) >= int(s.ms): continue
		keep.append(s)
		var kk: float = float(now - int(s.t0)) / float(s.ms)
		sum += float(s.a) * pow(0.02, kk) if J.t(s.get("exp")) else float(s.a) * (1.0 - kk)
	A.shake = keep
	sum = min(6.0, sum)
	if sum > 0: g.draw_set_transform(Vector2(round(randf_range(-1, 1) * sum), round(randf_range(-1, 1) * sum)))
	var embers: bool = J.t(d.get("embersOn")) and run.phase == "mine"
	var low: bool = J.t(CONFIG.features.get("lowLight")) and not embers and d.candle <= CONFIG.lowLight and run.phase == "mine"
	var blur: bool = core.mut(run, "blur")
	var stair = f.get("stair")
	var stair_blocked: bool = stair != null and J.t(stair.get("blocked"))
	var font := Kit.bold_font()
	var vis := []
	vis.resize(BW * BH)
	# 1) 바닥·바위
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			var X := x * T
			var Y := y * T
			var v := _vis(c, now)
			vis[y * BW + x] = v
			var vi := (x + y * 7) & 3
			if not v[0]:
				_cell_spr("ground." + str(vi), X, Y)
				var up = core.cellAt(f, x, y - 1)
				var lf = core.cellAt(f, x - 1, y)
				if up != null and up.cover != "open": _cell_spr("shTop", X, Y)
				if lf != null and lf.cover != "open": _cell_spr("shLeft", X, Y)
				if J.t(c.get("scorch")): _cell_spr("scorch" if (c.get("haz") == "mine" and J.t(c.get("removed"))) else "scorchDust", X, Y)
				if J.t(c.get("stair")) and not stair_blocked: _cell_spr("stair", X, Y)
				elif J.t(c.get("stair")):   # 첫날 지하 3층: 막힌 계단 자리
					_cell_spr("rock." + str(vi), X, Y)
					g.draw_rect(Rect2(X, Y, T, T), _rgba(29, 20, 14, 0.55))
				if J.t(c.get("chunk")) and J.t(c.get("removed")) and f.get("chunk") != null and not J.t(f.chunk.get("done")): _cell_spr("chunk", X, Y)
				if v[1] < 1: _cell_spr("rock." + str(vi), X, Y, 1.0 - v[1])
			else:
				# 열린 땅에 닿은 계단 바위는 틈새 빛 + 지그재그 계단 단면. 계단이 처음부터 보이면(stairShown) 늘
				var stair_lit: bool = J.t(c.get("stair")) and not stair_blocked and (J.t(CONFIG.get("stairShown")) or (not core.mut(run, "sleepy") and core.neighbors(f, x, y).any(func(n): return n.cover == "open" and not _pending(n, now))))
				if J.t(c.get("sealed")):   # 목수의 기둥: 땅처럼 지나가요
					_cell_spr("ground." + str(vi), X, Y)
					_cell_spr("pillar", X, Y)
				elif stair_lit: _draw_stair_rock(X, Y, vi, now)
				else: _cell_spr("rock." + str(vi), X, Y)
				var glow = f.get("glow")
				if glow is Array and glow.any(func(q): return int(q[0]) == x and int(q[1]) == y):
					var gl := 0.6 + 0.4 * sin(now / 200.0)
					_stroke(Rect2(X + 3, Y + 3, T - 6, T - 6), Color(1, 210 / 255.0, 90 / 255.0, gl), 3)
	# 1b) 계단 빛 번짐(R56·R60): 숫자보다 먼저 그려 숫자를 가리지 않아요
	var light = f.get("light")
	if light != null and stair != null and not stair_blocked and not core.mut(run, "sleepy"):
		var LX := int(light.x)
		var LY := int(light.y)
		var fl := 0.92 + 0.08 * sin(now / 700.0)
		for y in range(max(0, LY - 2), min(BH - 1, LY + 2) + 1):
			for x in range(max(0, LX - 2), min(BW - 1, LX + 2) + 1):
				var ld: int = max(abs(x - LX), abs(y - LY))
				var le := sqrt(float((x - LX) * (x - LX) + (y - LY) * (y - LY)))
				var la: float = (0.22 if ld == 0 else 0.16 if ld == 1 else 0.08) * fl * (0.6 if le > 2.5 else 1.0)
				g.draw_rect(Rect2(x * T, y * T, T, T), _rgba(255, 200, 120, la))
	# 1c) 큰 덩이 자리(층 도착 때부터 금빛 점선 테두리)
	var CK = f.get("chunk")
	var chunk_live: bool = CK != null and not J.t(CK.get("done"))
	if J.t(CONFIG.features.get("chunkShown")) and chunk_live:
		var ga := 0.8 + 0.2 * sin(now / 400.0)
		_dash_rect(Rect2(CK.x * T + 2, CK.y * T + 2, CK.w * T - 4, CK.h * T - 4), Color(1, 210 / 255.0, 90 / 255.0, ga), 3)
	# 2) 벽 낙서는 coach.gd 가 쪽지로 띄워요
	# 3) 숫자(평소 전체, 좁은 빛 바깥은 흐리게, 불씨는 전부 가림)
	var nfont := _num_font
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			var v: Array = vis[y * BW + x]
			if v[0] or (J.t(c.get("haz")) and not J.t(c.get("removed"))): continue
			if J.t(c.get("chunk")) and chunk_live: continue
			var n: int = core.numAt(f, c)
			var dist := sqrt(float((x - d.px) * (x - d.px) + (y - d.py) * (y - d.py)))
			var inside: bool = not low or dist <= CONFIG.lowLightRadius
			if inside and not embers: c.seen = true
			if n <= 0 or embers or (x == d.px and y == d.py) or v[2] <= 0: continue
			if not inside and not J.t(c.get("seen")): continue
			var X := x * T
			var Y := y * T
			var dy: float = round((1.0 - min(1.0, v[2])) * -6.0)
			var txt := "4+" if blur and n >= 4 else str(n)
			var bl = A.numBlink.get(y * BW + x)
			if bl != null and now < bl and now > bl - 360 and int(floor((bl - now) / 80.0)) % 2 == 0: continue
			if inside:
				var ns := _num_size(txt)
				_text_mid(nfont, X + 27, Y + 28 + dy, txt, ns, Color("#1a120b"))
				_text_mid(nfont, X + 24, Y + 25 + dy, txt, ns, NUMC[mini(n, 8)])
			if _stair_hinted(f, x, y) and (inside or J.t(c.get("seen"))): _draw_stair_hint(X, Y)
			if not J.t(CONFIG.features.get("chunkShown")) and chunk_live and (inside or J.t(c.get("seen"))) and core.neighbors(f, x, y).any(func(q): return q.get("haz") == "chunk" and not J.t(q.get("removed"))):   # 큰 덩이에 닿은 숫자 옆 금빛 점(v2.1만)
				g.draw_rect(Rect2(X + 4, Y + 4, 9, 9), Color("#1a120b"))
				g.draw_rect(Rect2(X + 5, Y + 5, 7, 7), Kit.ACC)
			if J.t(c.get("lens")) and core.neighbors(f, x, y).any(func(q): return core.liveHaz(q) and q.haz == "treasure"):
				g.draw_rect(Rect2(X + 35, Y + 5, 9, 9), Color("#0f4a52"))
				g.draw_rect(Rect2(X + 37, Y + 7, 5, 5), Color("#5fe0e8"))
	# 4) 어둠
	if embers: g.draw_rect(Rect2(0, 0, 720, 528), _rgba(11, 10, 16, 0.55))
	elif low:
		for y in BH:
			for x in BW:
				var dd := sqrt(float((x - d.px) * (x - d.px) + (y - d.py) * (y - d.py)))
				if dd <= CONFIG.lowLightRadius: continue
				g.draw_rect(Rect2(x * T, y * T, T, T), _rgba(11, 10, 16, 0.45 if dd <= 3.5 else 0.75))
				var c = f.cells[y * BW + x]
				if c.cover == "open" and J.t(c.get("seen")) and not (J.t(c.get("haz")) and not J.t(c.get("removed"))):   # 흐린 숫자(현재 값, R25)
					var nn: int = core.numAt(f, c)
					if nn > 0 and not (x == d.px and y == d.py):
						var tx2 := "4+" if blur and nn >= 4 else str(nn)
						var col: Color = NUMC[mini(nn, 8)]
						col.a = 0.6
						_text_mid(nfont, x * T + 24, y * T + 25, tx2, _num_size(tx2), col)
	# 5) 분필·두드려 보기·덩이 표시(어둠 위에 원래 밝기)
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			var X := x * T
			var Y := y * T
			var v: Array = vis[y * BW + x]
			if v[0]:
				var faded: bool = J.t(c.get("faded"))   # 바랜 자국은 흐리고 군데군데 지워진 분필
				if c.mark == 1: _cell_spr("chalkXFaded" if faded else "chalkX", X, Y)
				elif c.mark == 2: _cell_spr("chalkOFaded" if faded else "chalkO", X, Y)
				if c.get("probe") == "mine" and c.mark == 1: _stroke(Rect2(X + 2, Y + 2, T - 4, T - 4), Kit.WARN, 2)   # 두드려 보기로 확인된 X
				if J.t(c.get("probe")): _draw_probe(X, Y, c.probe)
				elif J.t(c.get("fizzle")): _draw_probe(X, Y, "safe")
				if J.t(ui.get("reveal")): _draw_debug(X, Y, c)
			elif J.t(c.get("chunk")) and J.t(c.get("removed")) and chunk_live:
				g.draw_rect(Rect2(X + 8, Y + 2, 32, 13), Color("#1a120b"))
				var lt := "%d/%d" % [int(CK.dug), int(CK.total)]
				var lw := font.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				g.draw_string(font, Vector2(X + 24 - lw / 2.0, Y + 3 + font.get_ascent(12)), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Kit.ACC)
	_draw_tool_marks(f, font, now)
	var ph = A.get("pairHint")
	if ph != null and now - int(ph.t0) < 3500:
		for q in ph.cells:
			var cc = core.cellAt(f, q.x, q.y)
			if cc != null and cc.cover != "open": _dash_rect(Rect2(q.x * T + 4, q.y * T + 4, T - 8, T - 8), _rgba(230, 225, 214, 0.7), 2)
	var bm = A.get("blame")
	if bm != null and now > int(bm.t0) and now - int(bm.t0) < 1000:
		if int(floor((now - int(bm.t0)) / 250.0)) % 2 == 0:
			for q in bm.cells: _stroke(Rect2(int(q.x) * T + 3, int(q.y) * T + 3, T - 6, T - 6), Kit.TEXT, 3)
	_draw_sweep(f, now)
	# 조준 꺾쇠(R54: 클릭으로 조준한 바위에만)와 마우스 테두리, 고르기 상태의 대상 칸(R53)
	var key_labels := []
	var hover = ui.get("hover")
	if run.phase == "mine" and ui.get("sub") == null:
		var mode = ui.get("mode")
		if mode != null:
			var mk = mode.kind
			var pulse := 0.55 + 0.35 * sin(now / 220.0)
			var tdef = core.TOOL_BY_ID.get(mode.get("id")) if mk == "tuse" else null
			if mk != "probe" and tdef == null:
				for q in f.cells:
					if q.cover != "open" and q.mark == 1: _stroke(Rect2(q.x * T + 2, q.y * T + 2, T - 4, T - 4), Color(1, 210 / 255.0, 90 / 255.0, pulse), 3)
			if hover != null:
				var mh = core.cellAt(f, hover.x, hover.y)
				var okT := false
				if tdef != null: okT = mh != null and (tdef.active.get("target") != "number" or (mh.cover == "open" and not (J.t(mh.get("haz")) and not J.t(mh.get("removed"))) and core.numAt(f, mh) > 0))
				else: okT = mh != null and mh.cover != "open" and (mk == "probe" or mh.mark == 1)
				if tdef != null and tdef.id == "dowse" and mh != null: _dash_rect(Rect2((hover.x - 2) * T + 2, (hover.y - 2) * T + 2, 5 * T - 4, 5 * T - 4), _rgba(143, 224, 232, 0.7), 2)   # 수맥 추: 볼 5×5
				_stroke(Rect2(hover.x * T + 1, hover.y * T + 1, T - 2, T - 2), Kit.ACC if okT else _rgba(165, 159, 179, 0.5), 2)
				if okT: _draw_brackets(hover.x * T, hover.y * T, Kit.ACC)
		else:
			var aim = ui.get("aim")
			if aim != null:
				var ac = core.cellAt(f, aim.x, aim.y)
				if ac != null and ac.cover != "open":
					_draw_brackets(aim.x * T, aim.y * T, Color("#ff8a3d") if ac.mark == 1 else Kit.TEXT)
					if J.t(run.get("tutorial")) and run.day == 1 and not J.t(ui.get("firstBreakDone")): key_labels.append([aim.x, aim.y, "한 번 더 누르기"])
			if hover != null and not (aim != null and aim.x == hover.x and aim.y == hover.y):
				var hc = core.cellAt(f, hover.x, hover.y)
				if hc != null:
					var hcol := _rgba(229, 72, 77, 0.7) if hc.mark == 1 and hc.cover != "open" else _rgba(241, 236, 226, 0.55)
					_stroke(Rect2(hc.x * T + 1.5, hc.y * T + 1.5, T - 3, T - 3), hcol, 1)
	# 광부 + 곡괭이 불꽃(콤보 단계). 다치면 0.6초 깜빡여요
	var hurt_t := int(J.or2(A.get("hurtT"), 0))
	var hurt: bool = hurt_t > 0 and now > hurt_t and now - hurt_t < 600
	if not (hurt and int(floor(now / 80.0)) % 2 == 1):
		var who := "minerBy." + String(J.or2(run.get("char"), "miner"))
		_cell_spr(who if Spr.has(who) else "miner", d.px * T, d.py * T)
	_draw_pick_flame(d.px * T + 34, d.py * T + 2, J.round_((core.streakMult(run) - 1) * 2), now)   # 불꽃 크기는 배수로(×1.5마다 한 칸)
	for k in key_labels: _draw_cell_label(f, k[0], k[1], k[2], font)
	_draw_pops(now, d)
	var fu := int(J.or2(A.get("flashUntil"), 0))
	if now < fu and now > fu - 33: g.draw_rect(Rect2(-10, -10, 740, 548), _rgba(241, 236, 226, 0.85))
	_draw_coach(d, now)
	g.draw_set_transform(Vector2.ZERO)

# 튀어 오르는 것들(웹 anim.pops)
func _draw_pops(now: int, d) -> void:
	var A := Fx.anim(m)
	var keep := []
	for p in A.pops:
		if now - int(p.t0) < 1000: keep.append(p)   # 옛 연장함 빛기둥(950 ms)도 이 안에 끝나요
	A.pops = keep
	for p in keep:
		var k: float = now - int(p.t0)
		if k < 0: continue
		var PX: float = int(p.x) * T
		var PY: float = int(p.y) * T
		match String(p.kind):
			"boom":   # 밟은 지뢰: 날카로운 별
				if k < 360:
					var r := 10 + k / 360.0 * 30
					var c := Color("#fff4c2") if k < 120 else Color("#ffb347") if k < 240 else Color("#c4432b")
					c.a = 1 - k / 360.0
					_star(PX + 24, PY + 24, r, r * 0.45, 8, c)
			"dust":   # 발파: 둥근 흙먼지
				if k < 300:
					var r2 := 12 + k / 300.0 * 30
					var al := 1 - k / 300.0
					var c2 := Color("#fff4c2") if k < 80 else Color("#f2c14e") if k < 160 else Color("#80583a")
					c2.a = al
					g.draw_circle(Vector2(PX + 24, PY + 24), r2, c2)
					var c3 := Color("#4a3222")
					c3.a = al
					g.draw_circle(Vector2(PX + 24 - r2 / 3, PY + 24 + r2 / 4), r2 / 2, c3)
			"fizzle":
				if k < 240:
					var c4 := Color("#a59fb3")
					c4.a = 1 - k / 240.0
					g.draw_circle(Vector2(PX + 24, PY + 16 - k / 20), 6 + k / 40, c4)
			"smoke":
				if k < 240:
					var c5 := Color("#5d5868")
					c5.a = 1 - k / 240.0
					g.draw_circle(Vector2(d.px * T + 38, d.py * T + 4 - k / 12), 4 + k / 30, c5)
			"stair":
				if k < 280:
					var c6 := Color("#fff4c2")
					c6.a = 1 - k / 280.0
					_stroke(Rect2(PX - k / 20, PY - k / 20, T + k / 10, T + k / 10), c6, 3)
			"probe":
				if k < 200:
					var c7 := Color("#e6e1d6")
					c7.a = 1 - k / 200.0
					g.draw_arc(Vector2(PX + 24, PY + 24), 8 + k / 8, 0, TAU, 32, c7, 2)
			"nope":   # 숫자 칸이 좌우로 흔들림
				if k < 260:
					var dxs := [3, -3, 2, -2, 1, 0]
					var i := int(floor(k / 45))
					var dx: int = dxs[i] if i < dxs.size() else 0
					_stroke(Rect2(PX + 3 + dx, PY + 3, T - 6, T - 6), _rgba(241, 236, 226, 0.8), 2)
			"lift":   # 캔 보물이 칸에서 크게 솟아올라 무엇을 캤는지 보여 줘요
				if k < 850:
					var up: float = min(1.0, k / 160.0)
					var sz := 48 + 24 * up
					var cy := PY + 24 - 18 * up
					var al2 := 1.0 if k < 650 else 1 - (k - 650) / 200.0
					var gc := Color("#5fe0e8") if int(J.or2(p.get("tier"), 1)) == 2 else Color("#ffd25a")
					gc.a = al2 * 0.35
					g.draw_circle(Vector2(PX + 24, cy), sz * 0.42, gc)
					_spr("tier." + str(int(J.or2(p.get("tier"), 1))), Rect2(PX + 24 - sz / 2, cy - sz / 2, sz, sz), al2)
			"boxLift":   # 옛 연장함: 칸에서 위로 빛기둥, 상자가 솟아요
				if k < 950:
					var al3 := 1.0 if k < 700 else 1 - (k - 700) / 250.0
					var hgt: float = min(1.0, k / 180.0) * PY + T
					var c0 := _rgba(165, 159, 179, 0.55) if J.t(p.get("scorch")) else _rgba(255, 210, 90, 0.6)
					c0.a *= al3
					var c1 := _rgba(255, 210, 90, 0)
					var x0 := PX + 8
					var x1 := PX + T - 8
					var yb := PY + T
					var yt := PY + T - hgt
					g.draw_polygon(PackedVector2Array([Vector2(x0, yb), Vector2(x1, yb), Vector2(x1, yt), Vector2(x0, yt)]), PackedColorArray([c0, c0, c1, c1]))
					var up2: float = min(1.0, k / 200.0)
					var sz2 := 32 + 32 * up2
					_spr("icons.box", Rect2(PX + 24 - sz2 / 2, PY + 24 - 22 * up2 - sz2 / 2, sz2, sz2), al3)
			"chalkDust":   # 바랜 자국을 문지르면 분필 가루만 날려요
				if k < 500:
					var da := 1 - k / 500.0
					var cd := _rgba(200, 192, 176, 0.8 * da)
					for di in 7:
						var ddx := ((di * 37) % 13) - 6
						var ddy := -k / 40 - ((di * 23) % 7)
						g.draw_rect(Rect2(PX + T / 2.0 + ddx * (1 + k / 250), PY + T / 2.0 + ddy, 2, 2), cd)
			"locked":
				if k < 120: _stroke(Rect2(PX + 2 + (2 if int(floor(k / 30)) % 2 == 1 else -2), PY + 2, T - 4, T - 4), Kit.WARN, 2)

func _star(cx: float, cy: float, r1: float, r2: float, n: int, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in n * 2:
		var r := r2 if i % 2 == 1 else r1
		var a := float(i) / (n * 2) * PI * 2
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	g.draw_colored_polygon(pts, col)

# 첫 판 강제 튜토리얼(JS drawCoach): 할 칸과 그 주변 8칸(숫자가 보여야 해요), 광부 자리만 밝게 남겨요
func _draw_coach(d, now: int) -> void:
	var c = m.coach.cell() if m.coach != null else null
	if c == null: return
	var dim := _rgba(8, 6, 12, 0.72)
	for y in BH:
		for x in BW:
			if m.core.cheb(x, y, c.x, c.y) <= 1 or (x == d.px and y == d.py): continue
			g.draw_rect(Rect2(x * T, y * T, T, T), dim)
	var gl := 0.6 + 0.4 * sin(now / 200.0)
	_stroke(Rect2(c.x * T + 1.5, c.y * T + 1.5, T - 3, T - 3), Color(1, 210 / 255.0, 90 / 255.0, gl), 3)

func _draw_frame(col: Color) -> void:   # 웹 #boardWrap: 4px 테(판 밖) + 바깥 2px 돌 테
	draw_rect(Rect2(-2, -2, 724, 532), col, false, 4)
	draw_rect(Rect2(-5, -5, 730, 538), Color("#2a2633"), false, 2)

func _draw_stair_rock(X: int, Y: int, vi: int, now: int) -> void:   # 바위 네 모서리 틈으로 새는 빛 + 지그재그 계단 단면
	_cell_spr("rock." + str(vi), X, Y)
	var a := 0.55 + 0.25 * sin(now / 420.0)
	var lc := _rgba(255, 214, 140, a)
	g.draw_rect(Rect2(X + 2, Y + 2, 7, 2), lc); g.draw_rect(Rect2(X + 2, Y + 2, 2, 7), lc)
	g.draw_rect(Rect2(X + T - 9, Y + 2, 7, 2), lc); g.draw_rect(Rect2(X + T - 4, Y + 2, 2, 7), lc)
	g.draw_rect(Rect2(X + 2, Y + T - 4, 7, 2), lc); g.draw_rect(Rect2(X + 2, Y + T - 9, 2, 7), lc)
	g.draw_rect(Rect2(X + T - 9, Y + T - 4, 7, 2), lc); g.draw_rect(Rect2(X + T - 4, Y + T - 9, 2, 7), lc)
	var dk := _rgba(18, 12, 8, 0.9)
	g.draw_rect(Rect2(X + 11, Y + 12, 9, 26), dk); g.draw_rect(Rect2(X + 20, Y + 19, 8, 19), dk); g.draw_rect(Rect2(X + 28, Y + 26, 9, 12), dk)
	var lc2 := _rgba(255, 214, 140, min(1.0, a + 0.15))
	g.draw_rect(Rect2(X + 11, Y + 12, 9, 2), lc2); g.draw_rect(Rect2(X + 20, Y + 19, 8, 2), lc2); g.draw_rect(Rect2(X + 28, Y + 26, 9, 2), lc2)

func _draw_stair_hint(X: int, Y: int) -> void:   # 숫자 아래 밑줄 + 칸 왼쪽 아래 작은 계단 그림
	var c := Color("#c9b49c")
	g.draw_rect(Rect2(X + 15, Y + 38, 18, 3), c)
	g.draw_rect(Rect2(X + 3, Y + 42, 3, 3), c); g.draw_rect(Rect2(X + 3, Y + 39, 6, 3), c); g.draw_rect(Rect2(X + 3, Y + 36, 9, 3), c)

func _draw_probe(X: int, Y: int, r) -> void:
	if r == "mine":
		g.draw_rect(Rect2(X + 10, Y + 34, 28, 10), Color("#3a0f14"))
		for dx in [14, 21, 28]: g.draw_rect(Rect2(X + dx + 1, Y + 36, 6, 6), Kit.WARN)
	else:
		g.draw_arc(Vector2(X + 24, Y + 24), 11, 0, TAU, 32, Color("#f2c14e"), 3)

func _draw_debug(X: int, Y: int, c) -> void:   # 덮인 칸 속(디버그 판 공개, 답 공개). 판 그림은 24 px라 24로 그대로
	var hz = c.get("haz")
	var r := Rect2(X + 12, Y + 12, 24, 24)
	if hz == "mine": _spr("mine", r, 0.85)
	elif hz == "treasure": _spr("tier." + str(int(J.or2(c.get("tier"), 1))), r, 0.85)
	elif hz == "chunk": _spr("chunk", r, 0.85)
	elif J.t(c.get("stair")): _spr("stair", r, 0.85)
	elif J.t(c.get("res")): _spr("pebble", r, 0.85)

# 정보 도구가 판에 남기는 것: 짝 눈 반짝임(덮인 칸), 보물 저울(숫자 아래 지뢰·보물 수), 수맥 추(5×5 점선과 보물 수)
func _draw_tool_marks(f, font: Font, now: int) -> void:
	var core = m.core
	var d = m.run.d
	var tw := 0.55 + 0.45 * sin(now / 260.0)
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			var X := x * T
			var Y := y * T
			if J.t(c.get("glint")) and c.cover != "open":
				var c1 := Color("#fff4c2"); c1.a = tw
				var c2 := Kit.ACC; c2.a = tw
				g.draw_rect(Rect2(X + 36, Y + 5, 2, 8), c1); g.draw_rect(Rect2(X + 33, Y + 8, 8, 2), c1); g.draw_rect(Rect2(X + 36, Y + 8, 2, 2), c2)
			if J.t(c.get("scaled")) and c.cover == "open" and core.numAt(f, c) > 0 and not (x == d.px and y == d.py):
				var S = core.scaleSplit(f, c)
				g.draw_rect(Rect2(X + 2, Y + 36, 14, 11), Color("#1a120b")); g.draw_rect(Rect2(X + T - 16, Y + 36, 14, 11), Color("#1a120b"))
				_text_mid(font, X + 9, Y + 42, str(S.m), 12, Color("#ff7a6b"))
				_text_mid(font, X + T - 9, Y + 42, str(int(S.t) + int(S.k)), 12, Kit.ACC)
	var D = f.get("dowse")
	if D != null:
		var n: int = core.dowseCount(f, D.x, D.y)
		var x0: int = max(0, D.x - 2)
		var y0: int = max(0, D.y - 2)
		var x1: int = min(BW - 1, D.x + 2)
		var y1: int = min(BH - 1, D.y + 2)
		_dash_rect(Rect2(x0 * T + 2, y0 * T + 2, (x1 - x0 + 1) * T - 4, (y1 - y0 + 1) * T - 4), _rgba(143, 224, 232, 0.45), 2)
		g.draw_rect(Rect2(D.x * T + T - 18, D.y * T + 2, 16, 14), Color("#0f2e33"))
		_text_mid(font, D.x * T + T - 10, D.y * T + 9, str(n), 12, Color("#8fe0e8"))

func _draw_brackets(X: float, Y: float, col: Color) -> void:
	var L := 10
	var w := 3
	g.draw_rect(Rect2(X + 1, Y + 1, L, w), col); g.draw_rect(Rect2(X + 1, Y + 1, w, L), col)
	g.draw_rect(Rect2(X + T - 1 - L, Y + 1, L, w), col); g.draw_rect(Rect2(X + T - 1 - w, Y + 1, w, L), col)
	g.draw_rect(Rect2(X + 1, Y + T - 1 - w, L, w), col); g.draw_rect(Rect2(X + 1, Y + T - 1 - L, w, L), col)
	g.draw_rect(Rect2(X + T - 1 - L, Y + T - 1 - w, L, w), col); g.draw_rect(Rect2(X + T - 1 - w, Y + T - 1 - L, w, L), col)

func _draw_key(cx: float, y: float, label: String, font: Font) -> void:   # 웹 drawKey
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10
	var x: float = clamp(cx - w / 2.0, 2.0, 718.0 - w)
	if y > 510: y -= T + 20
	g.draw_rect(Rect2(x, y, w, 17), Color("#2a2633"))
	_stroke(Rect2(x + 0.5, y + 0.5, w - 1, 16), Kit.MUTED, 1)
	g.draw_string(font, Vector2(x + 5, y + 9 + (font.get_ascent(12) - font.get_descent(12)) / 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Kit.TEXT)

# 칸 이름표: 아래 칸이 정보(숫자·분필)를 가리면 위에 둬요
func _draw_cell_label(f, x: int, y: int, label: String, font: Font) -> void:
	var busy := func(cx: int, cy: int) -> bool:
		var c = m.core.cellAt(f, cx, cy)
		if c == null: return cy < 0 or cy >= BH
		if cx == m.run.d.px and cy == m.run.d.py: return false
		if c.cover != "open": return J.t(c.mark) or J.t(c.get("probe"))
		return m.core.numAt(f, c) > 0
	var row_busy := func(cy: int) -> bool: return busy.call(x - 1, cy) or busy.call(x, cy) or busy.call(x + 1, cy)   # 이름표는 세 칸 너비
	var below: bool = not row_busy.call(y + 1) or row_busy.call(y - 1)
	_draw_key(x * T + 24, y * T + T + 2 if below else y * T - 19, label, font)

func _draw_pick_flame(X: int, Y: int, lvl: int, now: int) -> void:
	if lvl <= 0: return
	var s := 3
	var h: int = min(5, 1 + lvl)
	var w: int = min(3, 1 + (lvl >> 1))
	var fl := int(floor(now / 140.0)) % 2
	var col := Color(String(FLAME_COL[mini(lvl, 8)]))
	for i in h:
		var ww: int = max(1, w - (1 if i > h - 2 else 0))
		g.draw_rect(Rect2(X + (3 - ww) * s / 2.0 + (s if i == h - 1 and fl == 1 else 0), Y + (5 - i) * s, ww * s, s), col)
	if lvl >= 4: g.draw_rect(Rect2(X + s, Y + 4 * s, s, s), Color("#fff4c2"))

func _draw_tally(f) -> void:   # 눈금 광맥: 판 왼쪽(무대 x=20) 줄마다 그 줄 보물 수
	if f == null or f.get("rule") != "tally" or m.run.phase == "deed": return
	var X0 := -24
	for y in BH:
		var k: int = m.core.tallyRow(f, y)
		draw_rect(Rect2(X0, y * T + 2, 16, T - 4), Color("#3d2a1c"))
		var col := Color("#e6e1d6") if k > 0 else Color("#5d5868")
		for i in mini(k, 6): draw_rect(Rect2(X0 + 3 + (i % 2) * 6, y * T + 6 + int(i / 2) * 9, 4, 6), col)
		if k == 0: draw_rect(Rect2(X0 + 4, y * T + 22, 8, 3), col)

# ---------- 층을 떠날 때 답 공개(R90): 왼쪽 줄부터 오른쪽으로 한 줄씩 ----------
# 덮인 지뢰·보물을 보여 주고 틀린 분필은 붉은 테. 다 열리면 then 을 불러요. 판을 누르면 건너뛰어요
func start_sweep(then: Callable, delay: int = 0) -> void:
	var f = m.run.d.get("floor") if m.run != null and m.run.get("d") != null else null
	if f == null or not f.cells.any(func(c): return c.cover != "open" and (J.t(c.get("haz")) or J.t(c.get("mark")))):
		then.call()
		return
	m.ui.sweep = {"t0": Time.get_ticks_msec() + delay, "f": f, "then": then}
	m.ui.mode = null
	m.ui.aim = null

func sweep_total() -> int:
	return BW * int(SWEEP.col) + int(SWEEP.hold)

func end_sweep() -> void:
	var s = m.ui.get("sweep")
	if s == null: return
	m.ui.sweep = null
	s.then.call()

func _draw_sweep(f, now: int) -> void:
	var s = m.ui.get("sweep")
	if s == null or not is_same(s.f, f): return
	var col := int(floor((now - float(s.t0)) / float(SWEEP.col)))
	if col < 0: return
	for y in BH:
		for x in range(0, min(col, BW - 1) + 1):
			var c = f.cells[y * BW + x]
			var X := x * T
			var Y := y * T
			if c.cover == "open": continue
			var hz = c.get("haz")
			if hz == "mine" or hz == "treasure" or hz == "chunk": _draw_debug(X, Y, c)
			var wrong: bool = (c.mark == 1 and hz != "mine") or (c.mark == 2 and hz != "treasure" and hz != "chunk")
			if wrong: _stroke(Rect2(X + 3, Y + 3, T - 6, T - 6), Kit.WARN, 3)
	if col < BW: g.draw_rect(Rect2(col * T, 0, T, BH * T), _rgba(255, 210, 90, 0.22))

func cell_from(pos: Vector2):
	var x := floori(pos.x / T)
	var y := floori(pos.y / T)
	return {"x": x, "y": y} if x >= 0 and y >= 0 and x < BW and y < BH else null

func _gui_input(e: InputEvent) -> void:
	if m == null: return
	if e is InputEventMouseMotion:
		var h = cell_from(e.position)
		var old = m.ui.get("hover")
		if (h == null) != (old == null) or (h != null and (h.x != old.x or h.y != old.y)):
			m.ui.hover = h
			_hover_changed()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT or e.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			if m.ui.get("sweep") != null:   # 답 공개 중: 누르면 건너뛰어요
				end_sweep()
				return
			if _can_play() and m.fx != null and m.fx.has_method("flush_all"): m.fx.flush_all()   # 연출 건너뛰기(웹 flushAll)
			var p = cell_from(e.position)
			if p != null: press(p.x, p.y, e.button_index == MOUSE_BUTTON_RIGHT)

func _hover_changed() -> void:
	_cv.queue_redraw()
	if m.hud != null and m.hud.has_method("refresh_desc"): m.hud.refresh_desc()

func _can_play() -> bool:
	if m.run == null or m.run.phase != "mine" or m.run.get("d") == null: return false
	if m.ui.get("sub") != null or m.ui.get("look") != null or m.ui.get("sweep") != null or m.confirm_state() != null: return false
	return m.scene_name() == ""

# 판 칸 하나를 누름(왼쪽 또는 오른쪽). 시험 스크립트도 이것을 불러요
func press(x: int, y: int, right: bool = false) -> void:
	if not _can_play(): return
	if m.coach != null and not m.coach.board_allows(x, y, right): return   # 첫 판 강제 튜토리얼: 할 칸에 할 일과 걸어가기만
	var p := {"x": x, "y": y}
	var ui = m.ui
	if right:   # 오른쪽 클릭: 고르기 상태면 취소, 아니면 분필 순환(거리 제한 없음)
		if ui.get("mode") != null:
			ui.mode = null
			m.refresh()
			return
		ui.dayClicks = int(J.or2(ui.get("dayClicks"), 0)) + 1
		var c = m.core.cellAt(m.run.d.floor, x, y)
		if c.cover != "open":
			var mk = m.core.mark(m.run, x, y)
			if J.t(mk.get("faded")) and m.fx != null:   # 바랜 자국은 지워지지 않아요: 칸 위에 한 줄
				m.fx.say_at(String(m.core.TEXT.faded.lockedGiven if J.t(mk.get("given")) else m.core.TEXT.faded.locked), p, Color("#c8c0b0"), 1400)
			else: ui.chalkHintDone = true
		m.after_action()
		return
	ui.dayClicks = int(J.or2(ui.get("dayClicks"), 0)) + 1
	click_cell(p)

# 왼쪽 클릭(JS clickCell): 떨어진 바위·X → 옆으로 가서 조준, 옆 칸 → 바위는 캐기, X는 발파. 설정 '조준'을 켜면 옆 칸도 한 번은 조준
func click_cell(p: Dictionary) -> void:
	var run = m.run
	var core = m.core
	var ui = m.ui
	var d = run.d
	var f = d.floor
	var c = core.cellAt(f, p.x, p.y)
	var aim_on: bool = J.t(m.settings.get("aim"))
	if ui.get("mode") != null:
		mode_click(p)
		return
	if J.t(c.get("stair")) and f.get("stair") != null and J.t(f.stair.get("blocked")):   # 막힌 계단: 까닭을 말해요
		say(core.TEXT.ops.stairBlocked, p)
		return
	if c.cover != "open":
		var adj: bool = core.cheb(d.px, d.py, p.x, p.y) == 1
		var aim = ui.get("aim")
		var aimed_here: bool = aim != null and aim.x == p.x and aim.y == p.y
		if not adj and not aim_on:   # 조준이 꺼져 있으면 떨어진 칸도 걸어가서 바로
			if not J.t(core.approach(run, p.x, p.y).get("ok")):
				no_path(p)
				return
			adj = true
		if adj and (aimed_here or not aim_on):   # 바위는 캐고, X 칸은 터뜨려요
			d.face = {"dx": p.x - d.px, "dy": p.y - d.py}
			var r = core.ignite(run, p.x, p.y) if c.mark == 1 else core.hit(run, p.x, p.y)
			if J.t(r.get("ok")): ui.aim = null
			m.after_action()
			return
		if not adj:
			if not J.t(core.approach(run, p.x, p.y).get("ok")):
				no_path(p)
				return
		else: d.face = {"dx": p.x - d.px, "dy": p.y - d.py}
		ui.aim = {"x": p.x, "y": p.y}
		m.after_action()
		return
	ui.aim = null
	var st = f.get("stair")
	if p.x == d.px and p.y == d.py:
		if st != null and J.t(st.get("found")) and st.x == p.x and st.y == p.y:
			open_fork()
			return
		var ci = core.chordInfo(run, p.x, p.y)
		if ci != null:
			if J.t(ci.ready):
				core.chord(run, p.x, p.y)
				m.after_action()
			elif m.fx != null: m.fx.pop(p.x, p.y, "nope")   # 안 열리면 글 없이 칸만 흔들려요(R89)
		return
	if not core.walkable(f, c):
		no_path(p)
		return
	var is_stair: bool = st != null and J.t(st.get("found")) and st.x == p.x and st.y == p.y
	var ci2 = core.chordInfo(run, p.x, p.y)
	if not J.t(core.travelTo(run, p.x, p.y).get("ok")):
		no_path(p)
		return
	if not aim_on and d.px == p.x and d.py == p.y:   # 조준이 꺼져 있으면 걸어간 김에 바로
		if is_stair:
			m.after_action()
			open_fork()
			return
		if ci2 != null and J.t(ci2.ready):
			core.chord(run, p.x, p.y)
			m.after_action()
			return
	m.after_action()

# 고르기 상태(JS modeClick): 누르는 도구, 성냥, 두드려 보기, v2.1 소모품
func mode_click(p: Dictionary) -> void:
	var run = m.run
	var core = m.core
	var ui = m.ui
	var d = run.d
	var f = d.floor
	var c = core.cellAt(f, p.x, p.y)
	var md = ui.mode
	if md.kind == "tuse":   # 누르는 도구: 고른 칸에 바로 써요(걸어가지 않아요)
		var tr = core.useTool(run, md.id, p.x, p.y)
		if J.t(tr.get("ok")):
			ui.mode = null
			if ui.get("slotPop") == null: ui.slotPop = {}
			ui.slotPop[md.id] = Time.get_ticks_msec()
		elif J.t(tr.get("bad")): _say_only(String(core.TOOL_BY_ID[md.id].active.need), p)
		else: ui.mode = null
		m.after_action()
		return
	if md.kind == "cuse":   # 성냥을 켠 채 X 칸을 누름: 멀면 옆까지 걸어가서 촛불 없이
		if c.cover == "open" or c.mark != 1:
			say(core.TEXT.ops.needX, p)
			return
		var rc = core.useConsumable(run, md.id, {"x": p.x, "y": p.y})
		if J.t(rc.get("ok")) or not J.t(core.consumableCount(run, md.id)): ui.mode = null
		if not J.t(rc.get("ok")) and not J.t(rc.get("refused")) and not J.t(rc.get("noX")): _say_only(String(core.TEXT.ops.noPath), p)
		m.after_action()
		return
	if c.cover == "open":
		say("덮인 칸을 누르십시오." if md.kind == "probe" else core.TEXT.ops.needX, p)
		return
	if md.kind != "probe" and c.mark != 1:
		say(core.TEXT.ops.needX, p)
		return
	if core.cheb(d.px, d.py, p.x, p.y) != 1:   # 떨어진 칸이면 옆까지 걸어가서 쓴다
		if not J.t(core.approach(run, p.x, p.y).get("ok")):
			no_path(p)
			return
	var r = core.probe(run, p.x, p.y) if md.kind == "probe" else core.useCons(run, md.slot, p.x, p.y)
	if J.t(r.get("ok")): ui.mode = null
	m.after_action()

# 계단 위에서 계단을 한 번 더 누름(JS openFork): 갈림길(내려갈 층 고르기). 그림은 hud.gd 가 그려요
func open_fork() -> void:
	var run = m.run
	if run.phase != "mine" or m.ui.get("sweep") != null: return
	var fs = run.d.floor.get("stair")
	if fs != null and J.t(fs.get("blocked")) and J.t(fs.get("found")):
		say("계단이 막혀 있어 오늘은 더 내려갈 수 없습니다.")
		return
	if not m.core.onStair(run):
		say("계단 위에 올라서서 계단을 한 번 더 누르십시오.")
		return
	if J.t(run.d.get("embersOn")):
		say("불씨로는 계단을 내려갈 수 없습니다.")
		return
	m.ui.mode = null
	m.ui.sub = "fork"
	m.ui.sel = 0
	m.refresh()

# 짧은 안내 + 기록 줄(JS say). 칸을 주면 그 칸 위에 날아가는 글과 붉은 테 흔들림
func say(text: String, p = null) -> void:
	_say_only(text, p)
	m.refresh()

func _say_only(text: String, p) -> void:
	_log(text)
	if p != null and m.fx != null:
		m.fx.say_at(text, p)
		m.fx.pop(p.x, p.y, "locked")

func no_path(p = null) -> void:
	say(m.core.TEXT.ops.noPath, p)

func _log(text: String) -> void:
	var run = m.run
	run.logSeq = int(J.or2(run.get("logSeq"), 0)) + 1
	run.log.append({"text": text, "id": run.logSeq})

static func Kit_esc(s) -> String:   # BBCode 글자 막기
	return String(s).replace("[", "[lb]")
