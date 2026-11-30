# 판 그림과 판 위 마우스 입력(회색 상자 단계). 웹 prototype/src/ui.js 의 drawBoard·drawToolMarks·drawProbe·drawTally·drawPickFlame,
# 행동 래퍼(clickCell, modeClick, openFork)와 판 마우스 입력을 옮긴 것. 그림(sprites.js) 대신 색 사각형과 도형으로 그려요.
# 연출(흔들림, 열림 페이드, 날아가는 글, 답 공개 쓸기)은 넣지 않았어요. 첫 판 강제 튜토리얼은 coach.gd 가 맡고, 여기서는 칸 어둡게 하기와 클릭 막기만.
# 판 조작은 마우스만: 왼쪽 클릭 = 걸어가기·조준·캐기·발파·주변 한꺼번에 열기, 오른쪽 클릭 = 분필(X → O → 지움) 또는 고르기 취소.
extends Control

const T := 48
const NUMC := {1: Color("#8fd3ff"), 2: Color("#9be37a"), 3: Color("#ffd25a"), 4: Color("#ff9a4d"), 5: Color("#ff6b6b"), 6: Color("#d58cff"), 7: Color("#f1ece2"), 8: Color("#a59fb3")}
const FLAME_COL := [null, "#f2c14e", "#ffb347", "#ff8a3d", "#ff8a3d", "#ff8a3d", "#ff6b6b", "#ff6b6b", "#ff6b6b"]
const ROCK := [Color("#5a4a3c"), Color("#554536"), Color("#5e4c3d"), Color("#524338")]
const GROUND := [Color("#2b2420"), Color("#29221e"), Color("#2d2622"), Color("#28211d")]
const TIER_COL := {1: Color("#ffd25a"), 2: Color("#5fe0e8"), 3: Color("#ffb3a1")}
const X_VERB := {"defuser": "해체합니다", "blaster": "크게 터뜨립니다", "carpenter": "버팀목을 댑니다", "powderman": "화약을 캐냅니다"}
const O_VERB := {"gambler": "걸고 캡니다", "jeweler": "살살 캡니다", "veiner": "이어 캡니다", "foreman": "일꾼에게 맡깁니다"}

var m = null
var BW := 15
var BH := 11

func setup(main) -> void:
	m = main
	BW = int(m.core.CONFIG.W)
	BH = int(m.core.CONFIG.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(_on_mouse_exited)

func _on_mouse_exited() -> void:
	if m.ui.get("hover") != null:
		m.ui.hover = null
		_hover_changed()

# ---------- 판 그리기(JS drawBoard) ----------
func _draw() -> void:
	draw_rect(Rect2(0, 0, 720, 528), Kit.INK)
	if m == null or m.run == null: return
	var run = m.run
	var d = run.get("d")
	var f = d.get("floor") if d != null else null
	_draw_tally(f)
	if f == null:
		_draw_frame(Color("#2a2633"))
		return
	var core = m.core
	var CONFIG = core.CONFIG
	var embers: bool = J.t(d.get("embersOn")) and run.phase == "mine"
	var low: bool = J.t(CONFIG.features.get("lowLight")) and not embers and d.candle <= CONFIG.lowLight and run.phase == "mine"
	var blur: bool = core.mut(run, "blur")
	var stair = f.get("stair")
	var stair_blocked: bool = stair != null and J.t(stair.get("blocked"))
	var font := Kit.bold_font()
	# 1) 바닥·바위
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			var X := x * T
			var Y := y * T
			var vi := (x + y * 7) & 3
			if c.cover == "open":
				draw_rect(Rect2(X, Y, T, T), GROUND[vi])
				var up = core.cellAt(f, x, y - 1)
				var lf = core.cellAt(f, x - 1, y)
				if up != null and up.cover != "open": draw_rect(Rect2(X, Y, T, 5), Color(0.04, 0.03, 0.02, 0.55))
				if lf != null and lf.cover != "open": draw_rect(Rect2(X, Y, 5, T), Color(0.04, 0.03, 0.02, 0.45))
				if J.t(c.get("scorch")):
					if c.get("haz") == "mine" and J.t(c.get("removed")):   # 터진 지뢰 자리: 그을음과 깨진 지뢰
						draw_rect(Rect2(X + 2, Y + 2, T - 4, T - 4), Color("#1a1010"))
						draw_circle(Vector2(X + 24, Y + 24), 11, Color("#3a1a16"))
						draw_circle(Vector2(X + 24, Y + 24), 6, Color("#7a2a24"))
					else:
						draw_rect(Rect2(X + 4, Y + 4, T - 8, T - 8), Color(0.35, 0.33, 0.32, 0.35))
				if J.t(c.get("stair")) and not stair_blocked:
					_draw_stair_open(X, Y)
				elif J.t(c.get("stair")):   # 막힌 계단 자리
					_draw_rock(X, Y, vi)
					draw_rect(Rect2(X, Y, T, T), Color(0.11, 0.08, 0.05, 0.55))
				if J.t(c.get("chunk")) and J.t(c.get("removed")) and f.get("chunk") != null and not J.t(f.chunk.get("done")):
					draw_rect(Rect2(X + 3, Y + 3, T - 6, T - 6), Color("#5a4a1c"))
			else:
				var stair_lit: bool = J.t(c.get("stair")) and not stair_blocked and (J.t(CONFIG.get("stairShown")) or (not core.mut(run, "sleepy") and core.neighbors(f, x, y).any(func(n): return n.cover == "open")))
				if J.t(c.get("sealed")):   # 목수의 기둥: 땅처럼 지나가요
					draw_rect(Rect2(X, Y, T, T), GROUND[vi])
					draw_rect(Rect2(X + 8, Y + 4, 8, T - 8), Kit.WOOD)
					draw_rect(Rect2(X + T - 16, Y + 4, 8, T - 8), Kit.WOOD)
					draw_rect(Rect2(X + 6, Y + 4, T - 12, 6), Color("#8a6238"))
				elif stair_lit: _draw_stair_rock(X, Y, vi)
				else: _draw_rock(X, Y, vi)
				var glow = f.get("glow")
				if glow is Array and glow.any(func(q): return int(q[0]) == x and int(q[1]) == y):
					draw_rect(Rect2(X + 3, Y + 3, T - 6, T - 6), Color(1, 0.82, 0.35, 0.85), false, 3)
	# 1b) 계단 빛 번짐
	var light = f.get("light")
	if light != null and stair != null and not stair_blocked and not core.mut(run, "sleepy"):
		var LX := int(light.x)
		var LY := int(light.y)
		for y in range(max(0, LY - 2), min(BH - 1, LY + 2) + 1):
			for x in range(max(0, LX - 2), min(BW - 1, LX + 2) + 1):
				var ld: int = max(abs(x - LX), abs(y - LY))
				var le := sqrt(float((x - LX) * (x - LX) + (y - LY) * (y - LY)))
				var la: float = (0.22 if ld == 0 else 0.16 if ld == 1 else 0.08) * (0.6 if le > 2.5 else 1.0)
				draw_rect(Rect2(x * T, y * T, T, T), Color(1, 0.78, 0.47, la))
	# 1c) 큰 덩이 자리(층 도착 때부터 금빛 점선 테두리)
	var CK = f.get("chunk")
	if J.t(CONFIG.features.get("chunkShown")) and CK != null and not J.t(CK.get("done")):
		_dash_rect(Rect2(CK.x * T + 2, CK.y * T + 2, CK.w * T - 4, CK.h * T - 4), Color(1, 0.82, 0.35, 0.9), 3)
	# 3) 숫자
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			if c.cover != "open" or (J.t(c.get("haz")) and not J.t(c.get("removed"))): continue
			if J.t(c.get("chunk")) and CK != null and not J.t(CK.get("done")): continue
			var n: int = core.numAt(f, c)
			var dist := sqrt(float((x - d.px) * (x - d.px) + (y - d.py) * (y - d.py)))
			var inside: bool = not low or dist <= CONFIG.lowLightRadius
			if inside and not embers: c.seen = true
			if n <= 0 or embers or (x == d.px and y == d.py): continue
			if not inside and not J.t(c.get("seen")): continue
			var X := x * T
			var Y := y * T
			var txt := "4+" if blur and n >= 4 else str(n)
			if inside:
				_num(font, X + 3, Y + 3, txt, Color("#1a120b"))
				_num(font, X, Y, txt, NUMC[mini(n, 8)])
			if _stair_hinted(f, x, y) and (inside or J.t(c.get("seen"))): _draw_stair_hint(X, Y)
			if not J.t(CONFIG.features.get("chunkShown")) and CK != null and not J.t(CK.get("done")) and (inside or J.t(c.get("seen"))) and core.neighbors(f, x, y).any(func(q): return q.get("haz") == "chunk" and not J.t(q.get("removed"))):
				draw_rect(Rect2(X + 4, Y + 4, 9, 9), Color("#1a120b"))
				draw_rect(Rect2(X + 5, Y + 5, 7, 7), Kit.ACC)
			if J.t(c.get("lens")) and core.neighbors(f, x, y).any(func(q): return core.liveHaz(q) and q.haz == "treasure"):
				draw_rect(Rect2(X + 35, Y + 5, 9, 9), Color("#0f4a52"))
				draw_rect(Rect2(X + 37, Y + 7, 5, 5), Color("#5fe0e8"))
	# 4) 어둠(불씨, 좁은 빛)
	if embers: draw_rect(Rect2(0, 0, 720, 528), Color(0.043, 0.04, 0.063, 0.55))
	elif low:
		for y in BH:
			for x in BW:
				var dd := sqrt(float((x - d.px) * (x - d.px) + (y - d.py) * (y - d.py)))
				if dd <= CONFIG.lowLightRadius: continue
				draw_rect(Rect2(x * T, y * T, T, T), Color(0.043, 0.04, 0.063, 0.45 if dd <= 3.5 else 0.75))
				var c = f.cells[y * BW + x]
				if c.cover == "open" and J.t(c.get("seen")) and not (J.t(c.get("haz")) and not J.t(c.get("removed"))):
					var nn: int = core.numAt(f, c)
					if nn > 0 and not (x == d.px and y == d.py):
						var col: Color = NUMC[mini(nn, 8)]
						col.a = 0.6
						_num(font, x * T, y * T, "4+" if blur and nn >= 4 else str(nn), col)
	# 5) 분필·두드려 보기·덩이 표시
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			var X := x * T
			var Y := y * T
			if c.cover != "open":
				var faded: bool = J.t(c.get("faded"))
				if c.mark == 1: _draw_x(X, Y, faded)
				elif c.mark == 2: _draw_o(X, Y, faded)
				if c.get("probe") == "mine" and c.mark == 1: draw_rect(Rect2(X + 2, Y + 2, T - 4, T - 4), Kit.WARN, false, 2)
				if J.t(c.get("probe")): _draw_probe(X, Y, c.probe)
				elif J.t(c.get("fizzle")): _draw_probe(X, Y, "safe")
				if J.t(m.ui.get("reveal")): _draw_debug(X, Y, c)
			elif J.t(c.get("chunk")) and J.t(c.get("removed")) and CK != null and not J.t(CK.get("done")):
				draw_rect(Rect2(X + 8, Y + 2, 32, 13), Color("#1a120b"))
				draw_string(font, Vector2(X, Y + 13), "%d/%d" % [int(CK.dug), int(CK.total)], HORIZONTAL_ALIGNMENT_CENTER, T, 11, Kit.ACC)
	_draw_tool_marks(f, font)
	# 조준 꺾쇠, 마우스 테두리, 고르기 상태의 대상 칸
	var key_labels := []
	var ui = m.ui
	var hover = ui.get("hover")
	if run.phase == "mine" and ui.get("sub") == null:
		var mode = ui.get("mode")
		if mode != null:
			var mk = mode.kind
			var tdef = core.TOOL_BY_ID.get(mode.get("id")) if mk == "tuse" else null
			if mk != "probe" and tdef == null:
				for q in f.cells:
					if q.cover != "open" and q.mark == 1: draw_rect(Rect2(q.x * T + 2, q.y * T + 2, T - 4, T - 4), Color(1, 0.82, 0.35, 0.75), false, 3)
			if hover != null:
				var mh = core.cellAt(f, hover.x, hover.y)
				var okT := false
				if tdef != null: okT = mh != null and (tdef.active.get("target") != "number" or (mh.cover == "open" and not (J.t(mh.get("haz")) and not J.t(mh.get("removed"))) and core.numAt(f, mh) > 0))
				else: okT = mh != null and mh.cover != "open" and (mk == "probe" or mh.mark == 1)
				if tdef != null and tdef.id == "dowse" and mh != null: _dash_rect(Rect2((hover.x - 2) * T + 2, (hover.y - 2) * T + 2, 5 * T - 4, 5 * T - 4), Color(0.56, 0.88, 0.91, 0.7), 2)
				draw_rect(Rect2(hover.x * T + 1, hover.y * T + 1, T - 2, T - 2), Kit.ACC if okT else Color(0.65, 0.62, 0.7, 0.5), false, 2)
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
					var hcol := Color(0.9, 0.28, 0.3, 0.7) if hc.mark == 1 and hc.cover != "open" else Color(0.95, 0.93, 0.89, 0.55)
					draw_rect(Rect2(hc.x * T + 1.5, hc.y * T + 1.5, T - 3, T - 3), hcol, false, 1)
	# 광부 + 곡괭이 불꽃(콤보 단계)
	_draw_miner(d.px * T, d.py * T, core.charOf(run))
	_draw_pick_flame(d.px * T + 34, d.py * T + 2, J.round_((core.streakMult(run) - 1) * 2))
	for k in key_labels: _draw_cell_label(f, k[0], k[1], k[2], font)
	# 판 테두리(웹 #boardWrap): 지반 흔들림이면 붉게, 불씨면 흐리게
	var fcol := Color("#2a2633")
	if J.t(f.get("awake")) and not (CK != null and J.t(CK.get("done"))): fcol = Color("#c4432b")
	elif embers: fcol = Color("#3a3542")
	_draw_frame(fcol)
	_draw_coach(d)

# 첫 판 강제 튜토리얼(JS drawCoach): 할 칸과 그 주변 8칸(숫자가 보여야 해요), 광부 자리만 밝게 남겨요
func _draw_coach(d) -> void:
	var c = m.coach.cell() if m.coach != null else null
	if c == null: return
	var dim := Color(8 / 255.0, 6 / 255.0, 12 / 255.0, 0.72)
	for y in BH:
		for x in BW:
			if m.core.cheb(x, y, c.x, c.y) <= 1 or (x == d.px and y == d.py): continue
			draw_rect(Rect2(x * T, y * T, T, T), dim)
	draw_rect(Rect2(c.x * T + 1.5, c.y * T + 1.5, T - 3, T - 3), Color(1, 0.82, 0.35, 0.9), false, 3)

func _draw_frame(col: Color) -> void:
	draw_rect(Rect2(-2, -2, 724, 532), col, false, 4)

func _num(font: Font, X: float, Y: float, txt: String, col: Color) -> void:
	var sz := 20 if txt.length() > 1 else 26
	draw_string(font, Vector2(X, Y + 25 + sz * 0.36), txt, HORIZONTAL_ALIGNMENT_CENTER, T, sz, col)

func _draw_rock(X: int, Y: int, vi: int) -> void:
	draw_rect(Rect2(X, Y, T, T), ROCK[vi])
	draw_rect(Rect2(X, Y, T, 3), ROCK[vi].lightened(0.18))
	draw_rect(Rect2(X, Y, 3, T), ROCK[vi].lightened(0.1))
	draw_rect(Rect2(X, Y + T - 3, T, 3), ROCK[vi].darkened(0.35))
	draw_rect(Rect2(X + T - 3, Y, 3, T), ROCK[vi].darkened(0.3))
	draw_rect(Rect2(X + 12 + vi * 4, Y + 14, 6, 4), ROCK[vi].darkened(0.2))
	draw_rect(Rect2(X + 26 - vi * 3, Y + 30, 8, 4), ROCK[vi].darkened(0.2))

func _draw_stair_open(X: int, Y: int) -> void:
	draw_rect(Rect2(X + 4, Y + 4, T - 8, T - 8), Color("#120c08"))
	var lc := Color("#c9b49c")
	draw_rect(Rect2(X + 8, Y + 10, 14, 4), lc)
	draw_rect(Rect2(X + 18, Y + 20, 14, 4), lc)
	draw_rect(Rect2(X + 28, Y + 30, 12, 4), lc)

func _draw_stair_rock(X: int, Y: int, vi: int) -> void:   # 열린 땅에 닿은 계단 바위: 틈새 빛 + 지그재그 계단 단면
	_draw_rock(X, Y, vi)
	var lc := Color(1, 0.84, 0.55, 0.7)
	draw_rect(Rect2(X + 2, Y + 2, 7, 2), lc); draw_rect(Rect2(X + 2, Y + 2, 2, 7), lc)
	draw_rect(Rect2(X + T - 9, Y + 2, 7, 2), lc); draw_rect(Rect2(X + T - 4, Y + 2, 2, 7), lc)
	draw_rect(Rect2(X + 2, Y + T - 4, 7, 2), lc); draw_rect(Rect2(X + 2, Y + T - 9, 2, 7), lc)
	draw_rect(Rect2(X + T - 9, Y + T - 4, 7, 2), lc); draw_rect(Rect2(X + T - 4, Y + T - 9, 2, 7), lc)
	var dk := Color(0.07, 0.05, 0.03, 0.9)
	draw_rect(Rect2(X + 11, Y + 12, 9, 26), dk); draw_rect(Rect2(X + 20, Y + 19, 8, 19), dk); draw_rect(Rect2(X + 28, Y + 26, 9, 12), dk)
	var lc2 := Color(1, 0.84, 0.55, 0.85)
	draw_rect(Rect2(X + 11, Y + 12, 9, 2), lc2); draw_rect(Rect2(X + 20, Y + 19, 8, 2), lc2); draw_rect(Rect2(X + 28, Y + 26, 9, 2), lc2)

func _draw_x(X: int, Y: int, faded: bool) -> void:   # 분필 X. 바랜 자국은 흐리고 군데군데 지워진 분필
	var col := Color(0.94, 0.91, 0.84, 0.45 if faded else 0.95)
	draw_line(Vector2(X + 12, Y + 12), Vector2(X + 36, Y + 36), col, 4)
	draw_line(Vector2(X + 36, Y + 12), Vector2(X + 12, Y + 36), col, 4)
	if faded:
		draw_rect(Rect2(X + 20, Y + 18, 4, 4), ROCK[0])
		draw_rect(Rect2(X + 28, Y + 30, 4, 4), ROCK[0])

func _draw_o(X: int, Y: int, faded: bool) -> void:
	var col := Color(0.94, 0.91, 0.84, 0.45 if faded else 0.95)
	draw_arc(Vector2(X + 24, Y + 24), 12, 0, TAU, 24, col, 4)
	if faded: draw_rect(Rect2(X + 33, Y + 20, 4, 6), ROCK[0])

func _stair_hinted(f, x: int, y: int) -> bool:
	var st = f.get("stair")
	if J.t(m.core.CONFIG.get("stairShown")) or st == null or J.t(st.get("found")) or m.core.mut(m.run, "sleepy"): return false
	return m.core.cheb(st.x, st.y, x, y) == 1

func _draw_stair_hint(X: int, Y: int) -> void:   # 숫자 아래 밑줄 + 칸 왼쪽 아래 작은 계단
	var c := Color("#c9b49c")
	draw_rect(Rect2(X + 15, Y + 38, 18, 3), c)
	draw_rect(Rect2(X + 3, Y + 42, 3, 3), c); draw_rect(Rect2(X + 3, Y + 39, 6, 3), c); draw_rect(Rect2(X + 3, Y + 36, 9, 3), c)

func _draw_probe(X: int, Y: int, r) -> void:
	if r == "mine":
		draw_rect(Rect2(X + 10, Y + 34, 28, 10), Color("#3a0f14"))
		for dx in [14, 21, 28]: draw_rect(Rect2(X + dx + 1, Y + 36, 6, 6), Kit.WARN)
	else:
		draw_arc(Vector2(X + 24, Y + 24), 11, 0, TAU, 24, Color("#f2c14e"), 3)

func _draw_debug(X: int, Y: int, c) -> void:   # 판 공개(디버그): 덮인 칸 속
	var hz = c.get("haz")
	if hz == "mine":
		draw_circle(Vector2(X + 24, Y + 24), 9, Color(0.77, 0.26, 0.17, 0.85))
		draw_circle(Vector2(X + 24, Y + 24), 3, Color(0.1, 0.05, 0.05, 0.85))
	elif hz == "treasure":
		var col: Color = TIER_COL.get(int(J.or2(c.get("tier"), 1)), Kit.ACC)
		col.a = 0.85
		draw_colored_polygon(PackedVector2Array([Vector2(X + 24, Y + 13), Vector2(X + 35, Y + 24), Vector2(X + 24, Y + 35), Vector2(X + 13, Y + 24)]), col)
	elif hz == "chunk":
		draw_rect(Rect2(X + 13, Y + 13, 22, 22), Color(1, 0.82, 0.35, 0.85))
	elif J.t(c.get("stair")):
		draw_rect(Rect2(X + 14, Y + 16, 10, 3), Color(0.79, 0.7, 0.61, 0.85)); draw_rect(Rect2(X + 20, Y + 23, 10, 3), Color(0.79, 0.7, 0.61, 0.85)); draw_rect(Rect2(X + 26, Y + 30, 8, 3), Color(0.79, 0.7, 0.61, 0.85))
	elif J.t(c.get("res")):
		draw_circle(Vector2(X + 24, Y + 26), 6, Color(0.65, 0.62, 0.7, 0.85))

# 정보 도구가 판에 남기는 것: 짝 눈 반짝임, 보물 저울(지뢰·보물 수), 수맥 추(5×5 점선과 보물 수)
func _draw_tool_marks(f, font: Font) -> void:
	var core = m.core
	var d = m.run.d
	for y in BH:
		for x in BW:
			var c = f.cells[y * BW + x]
			var X := x * T
			var Y := y * T
			if J.t(c.get("glint")) and c.cover != "open":
				draw_rect(Rect2(X + 36, Y + 5, 2, 8), Color("#fff4c2")); draw_rect(Rect2(X + 33, Y + 8, 8, 2), Color("#fff4c2")); draw_rect(Rect2(X + 36, Y + 8, 2, 2), Kit.ACC)
			if J.t(c.get("scaled")) and c.cover == "open" and core.numAt(f, c) > 0 and not (x == d.px and y == d.py):
				var S = core.scaleSplit(f, c)
				draw_rect(Rect2(X + 2, Y + 36, 14, 11), Color("#1a120b")); draw_rect(Rect2(X + T - 16, Y + 36, 14, 11), Color("#1a120b"))
				draw_string(font, Vector2(X + 2, Y + 46), str(S.m), HORIZONTAL_ALIGNMENT_CENTER, 14, 11, Color("#ff7a6b"))
				draw_string(font, Vector2(X + T - 16, Y + 46), str(int(S.t) + int(S.k)), HORIZONTAL_ALIGNMENT_CENTER, 14, 11, Kit.ACC)
	var D = f.get("dowse")
	if D != null:
		var n: int = core.dowseCount(f, D.x, D.y)
		var x0: int = max(0, D.x - 2)
		var y0: int = max(0, D.y - 2)
		var x1: int = min(BW - 1, D.x + 2)
		var y1: int = min(BH - 1, D.y + 2)
		_dash_rect(Rect2(x0 * T + 2, y0 * T + 2, (x1 - x0 + 1) * T - 4, (y1 - y0 + 1) * T - 4), Color(0.56, 0.88, 0.91, 0.45), 2)
		draw_rect(Rect2(D.x * T + T - 18, D.y * T + 2, 16, 14), Color("#0f2e33"))
		draw_string(font, Vector2(D.x * T + T - 18, D.y * T + 14), str(n), HORIZONTAL_ALIGNMENT_CENTER, 16, 11, Color("#8fe0e8"))

func _dash_rect(r: Rect2, col: Color, w: float) -> void:
	var a := r.position
	var b := r.position + Vector2(r.size.x, 0)
	var c := r.position + r.size
	var dd := r.position + Vector2(0, r.size.y)
	draw_dashed_line(a, b, col, w, 6.0)
	draw_dashed_line(b, c, col, w, 6.0)
	draw_dashed_line(c, dd, col, w, 6.0)
	draw_dashed_line(dd, a, col, w, 6.0)

func _draw_brackets(X: float, Y: float, col: Color) -> void:
	var L := 10
	var w := 3
	draw_rect(Rect2(X + 1, Y + 1, L, w), col); draw_rect(Rect2(X + 1, Y + 1, w, L), col)
	draw_rect(Rect2(X + T - 1 - L, Y + 1, L, w), col); draw_rect(Rect2(X + T - 1 - w, Y + 1, w, L), col)
	draw_rect(Rect2(X + 1, Y + T - 1 - w, L, w), col); draw_rect(Rect2(X + 1, Y + T - 1 - L, w, L), col)
	draw_rect(Rect2(X + T - 1 - L, Y + T - 1 - w, L, w), col); draw_rect(Rect2(X + T - 1 - w, Y + T - 1 - L, w, L), col)

# 칸 이름표: 아래 칸이 정보(숫자·분필)를 가리면 위에 둔다
func _draw_cell_label(f, x: int, y: int, label: String, font: Font) -> void:
	var busy := func(cx: int, cy: int) -> bool:
		var c = m.core.cellAt(f, cx, cy)
		if c == null: return cy < 0 or cy >= BH
		if cx == m.run.d.px and cy == m.run.d.py: return false
		if c.cover != "open": return J.t(c.mark) or J.t(c.get("probe"))
		return m.core.numAt(f, c) > 0
	var row_busy := func(cy: int) -> bool: return busy.call(x - 1, cy) or busy.call(x, cy) or busy.call(x + 1, cy)
	var below: bool = not row_busy.call(y + 1) or row_busy.call(y - 1)
	var ly: float = y * T + T + 2 if below else y * T - 19
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10
	var lx: float = clamp(x * T + 24 - w / 2.0, 2.0, 718.0 - w)
	if ly > 510: ly -= T + 20
	draw_rect(Rect2(lx, ly, w, 17), Color("#2a2633"))
	draw_rect(Rect2(lx + 0.5, ly + 0.5, w - 1, 16), Kit.MUTED, false, 1)
	draw_string(font, Vector2(lx + 5, ly + 13), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Kit.TEXT)

func _draw_miner(X: int, Y: int, ch) -> void:   # 광부 그림 대신: 캐릭터 색 작업복, 얼굴, 금빛 안전모
	var body := Color(String(J.or2(ch.get("color"), "#c4432b")))
	draw_rect(Rect2(X + 14, Y + 22, 20, 20), body)
	draw_rect(Rect2(X + 14, Y + 22, 20, 20), Kit.INK, false, 2)
	draw_rect(Rect2(X + 16, Y + 10, 16, 13), Color("#f0c8a0"))
	draw_rect(Rect2(X + 13, Y + 6, 22, 6), Kit.ACC)
	draw_rect(Rect2(X + 22, Y + 3, 4, 4), Color("#fff4c2"))
	draw_rect(Rect2(X + 19, Y + 15, 2, 2), Kit.INK); draw_rect(Rect2(X + 27, Y + 15, 2, 2), Kit.INK)

func _draw_pick_flame(X: int, Y: int, lvl: int) -> void:
	if lvl <= 0: return
	var s := 3
	var h: int = min(5, 1 + lvl)
	var w: int = min(3, 1 + (lvl >> 1))
	var col := Color(String(FLAME_COL[mini(lvl, 8)]))
	for i in h:
		var ww: int = max(1, w - (1 if i > h - 2 else 0))
		draw_rect(Rect2(X + (3 - ww) * s / 2.0, Y + (5 - i) * s, ww * s, s), col)
	if lvl >= 4: draw_rect(Rect2(X + s, Y + 4 * s, s, s), Color("#fff4c2"))

func _draw_tally(f) -> void:   # 눈금 광맥: 판 왼쪽(무대 x=20) 줄마다 그 줄 보물 수
	if f == null or f.get("rule") != "tally" or m.run.phase == "deed": return
	var X0 := -24
	for y in BH:
		var k: int = m.core.tallyRow(f, y)
		draw_rect(Rect2(X0, y * T + 2, 16, T - 4), Color("#3d2a1c"))
		var col := Color("#e6e1d6") if k > 0 else Color("#5d5868")
		for i in mini(k, 6): draw_rect(Rect2(X0 + 3 + (i % 2) * 6, y * T + 6 + int(i / 2) * 9, 4, 6), col)
		if k == 0: draw_rect(Rect2(X0 + 4, y * T + 22, 8, 3), col)

# ---------- 입력(JS board mousedown, mousemove) ----------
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
			var p = cell_from(e.position)
			if p != null: press(p.x, p.y, e.button_index == MOUSE_BUTTON_RIGHT)
			accept_event()

func _hover_changed() -> void:
	queue_redraw()
	if m.hud != null and m.hud.has_method("refresh_desc"): m.hud.refresh_desc()

func _can_play() -> bool:
	if m.run == null or m.run.phase != "mine" or m.run.get("d") == null: return false
	if m.ui.get("sub") != null or m.ui.get("look") != null or m.confirm_state() != null: return false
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
			if J.t(mk.get("faded")):   # 날아가는 글 대신 설명 칸에 한 줄
				ui.desc = Kit_esc(m.core.TEXT.faded.lockedGiven if J.t(mk.get("given")) else m.core.TEXT.faded.locked)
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
		say(core.TEXT.ops.stairBlocked)
		return
	if c.cover != "open":
		var adj: bool = core.cheb(d.px, d.py, p.x, p.y) == 1
		var aim = ui.get("aim")
		var aimed_here: bool = aim != null and aim.x == p.x and aim.y == p.y
		if not adj and not aim_on:   # 조준이 꺼져 있으면 떨어진 칸도 걸어가서 바로
			if not J.t(core.approach(run, p.x, p.y).get("ok")):
				no_path()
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
				no_path()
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
		if ci != null and J.t(ci.ready):   # 안 열리면 글 없이 그대로(웹은 칸만 흔들려요)
			core.chord(run, p.x, p.y)
			m.after_action()
		return
	if not core.walkable(f, c):
		no_path()
		return
	var is_stair: bool = st != null and J.t(st.get("found")) and st.x == p.x and st.y == p.y
	var ci2 = core.chordInfo(run, p.x, p.y)
	if not J.t(core.travelTo(run, p.x, p.y).get("ok")):
		no_path()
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
		if J.t(tr.get("ok")): ui.mode = null
		elif J.t(tr.get("bad")): _log(core.TOOL_BY_ID[md.id].active.need)
		else: ui.mode = null
		m.after_action()
		return
	if md.kind == "cuse":   # 성냥을 켠 채 X 칸을 누름: 멀면 옆까지 걸어가서 촛불 없이
		if c.cover == "open" or c.mark != 1:
			say(core.TEXT.ops.needX)
			return
		var rc = core.useConsumable(run, md.id, {"x": p.x, "y": p.y})
		if J.t(rc.get("ok")) or not J.t(core.consumableCount(run, md.id)): ui.mode = null
		if not J.t(rc.get("ok")) and not J.t(rc.get("refused")) and not J.t(rc.get("noX")): _log(core.TEXT.ops.noPath)
		m.after_action()
		return
	if c.cover == "open":
		say("덮인 칸을 누르십시오." if md.kind == "probe" else core.TEXT.ops.needX)
		return
	if md.kind != "probe" and c.mark != 1:
		say(core.TEXT.ops.needX)
		return
	if core.cheb(d.px, d.py, p.x, p.y) != 1:   # 떨어진 칸이면 옆까지 걸어가서 쓴다
		if not J.t(core.approach(run, p.x, p.y).get("ok")):
			no_path()
			return
	var r = core.probe(run, p.x, p.y) if md.kind == "probe" else core.useCons(run, md.slot, p.x, p.y)
	if J.t(r.get("ok")): ui.mode = null
	m.after_action()

# 계단 위에서 계단을 한 번 더 누름(JS openFork): 갈림길(내려갈 층 고르기). 그림은 hud.gd 가 그려요
func open_fork() -> void:
	var run = m.run
	if run.phase != "mine": return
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

# 짧은 안내 + 기록 줄(JS say). 날아가는 글은 넣지 않아요
func say(text: String) -> void:
	_log(text)
	m.refresh()

func no_path() -> void:
	say(m.core.TEXT.ops.noPath)

func _log(text: String) -> void:
	var run = m.run
	run.logSeq = int(J.or2(run.get("logSeq"), 0)) + 1
	run.log.append({"text": text, "id": run.logSeq})

static func Kit_esc(s) -> String:   # BBCode 글자 막기
	return String(s).replace("[", "[lb]")
