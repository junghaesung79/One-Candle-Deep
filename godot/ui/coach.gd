# 첫 계약 강제 튜토리얼(곽 씨 안내, R142·R143·R145·R146·R148). 웹 prototype/src/ui.js 의 '첫 판 강제 튜토리얼'
# (coachState, coachTutState, coachChord, coachAdvance, coachSync, coachTourPlace, coachTourNext, coachNudge, coachSkip,
# screenTutCoach, bubble, 낙서 쪽지 graffitiVisible·teachRock·teachHere)을 옮긴 것.
# 판 위 안내(이 Control): main 이 hud 위, 장면(overlay)·보기 창(look) 아래에 얹어요. 판 밖을 어둡게 막고 안내 상자를 띄워요.
# 판 칸 어둡게 하기(drawCoach)는 board_view 가 cell() 을 보고 그려요. 판 클릭은 board_view 가 board_allows() 로 물어요.
# 밤 화면(상점·도장 날·도장 선물) 안내는 screen_tut() / gate() 를 각 화면이 불러 곽 씨 상자와 단추 막기를 붙여요.
class_name Coach
extends Control

const BOARD_WRAP := Rect2(40, 60, 728, 536)   # 웹 #boardWrap(판 + 테두리)
const DIM := Color(8 / 255.0, 6 / 255.0, 12 / 255.0, 0.72)
const BOX_BG := Color("#2a2418")
const INNER := Color("#3a2608")               # #coachBox 안쪽 테
const SHADOW := Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.6)
const PREV := Color("#7fd17f")
const PAPER := Color("#efe7d6")
const PAPER_INK := Color("#1a120b")
const PAPER_WHO := Color("#6b4a2a")
const DONE_MS := 3200
# 화면 둘러보기 자리 이름(웹 요소 id) → hud.coach_rect 가 자리를 돌려줘요
const TOUR_EL := ["candleBox", "sign", "stairSt", "streakBox", "pocketBox", "vaultBox", "toolsBox", "charBox", "descBox", "runBar"]

var m = null
var cur = null          # 이번에 다시 그릴 때의 안내 상태(coachState)
var _key := ""          # 지금 그려 둔 안내(바뀔 때만 다시 만들어요)
var _place = null       # 둘러보기·처음 만나는 장면: 밝힐 자리 {kind:"el"|"cell"|"board", id, cell}
var _box: Control = null
var _dims: Array = []
var _frame: Control = null
var _gr_retry := 0      # 낙서가 열림 연출을 기다리면 이 시각에 다시 봐요
var _box_x := 0.0       # 흔들기 전 상자 자리

func setup(main) -> void:
	m = main
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

# ================= 상태(JS coachState) =================
# 첫 판의 정해진 단계 → 처음 만나는 장면(낙서 쪽지·옛 말풍선 자리) → 주변 한꺼번에 열기 차례.
# 도 씨 평상 첫 만남(pqMeetState)은 상점 화면(shop.gd)이 맡아요.
func state():
	if m == null: return null
	var run = m.run
	if run == null or J.t(m.ui.get("title")) or run.phase != "mine" or run.get("d") == null or run.d.get("floor") == null: return null
	_scan(run)
	var t = _tut_state(run)
	if t != null: return t
	var ui = m.ui
	if J.t(run.get("skipTips")):
		ui.evQ = []
		ui.evCur = null
	if ui.get("evQ") == null: ui.evQ = []
	if ui.get("evCur") == null and ui.evQ.size() > 0: ui.evCur = ui.evQ.pop_front()
	if ui.get("evCur") != null: return {"step": "event", "ev": ui.evCur}
	return _chord(run)

func _cell(f, q):
	return m.core.cellAt(f, q[0], q[1]) if q != null else null

func _advance(run, step: String, done_text) -> void:   # JS coachAdvance
	run.coachStep = step
	m.ui.coachPrev = done_text
	m.ui.coachNudge = null
	if done_text != null:
		run.logSeq = int(J.or2(run.get("logSeq"), 0)) + 1
		run.log.append({"text": String(done_text), "id": run.logSeq, "kind": "good"})

func _tut_state(run):   # JS coachTutState: 첫 판 1일째 지하 1층
	if not J.t(run.get("tutorial")) or int(run.day) != 1: return null
	var f = run.d.floor
	if int(f.depth) != 1 or not J.t(f.get("coach")): return null
	var core = m.core
	var T = core.TEXT.coach
	var C = f.coach
	var st := String(J.or2(run.get("coachStep"), "tour0"))
	if st.begins_with("tour"):
		var ti := int(st.substr(4))
		if ti < T.tour.size(): return {"step": "tour", "i": ti}
		st = "treasure"
		run.coachStep = st
	if st == "treasure":
		var tc = _cell(f, C.get("treasure"))
		if tc == null or tc.cover == "open":
			_advance(run, "mine", T.treasureDone)
			st = "mine"
	if st == "mine":
		var mc = _cell(f, C.get("mine"))
		if mc == null or mc.cover == "open":
			core.tutorialHeal(run)
			_advance(run, "markO", T.mineDone)
			st = "markO"
	if st == "markO":
		var oc = _cell(f, C.get("oCell"))
		if oc == null or oc.cover == "open":
			st = "mark"
			run.coachStep = st
		elif oc.mark == 2:
			_advance(run, "digO", null)
			st = "digO"
	if st == "digO":
		var od = _cell(f, C.get("oCell"))
		if od == null or od.cover == "open":
			_advance(run, "mark", null)
			st = "mark"
	if st == "mark":
		var mk = _cell(f, C.get("blast"))
		if mk == null or mk.cover == "open": st = "stair"
		elif mk.mark == 1:
			_advance(run, "blast", null)
			st = "blast"
	if st == "blast":
		var bl = _cell(f, C.get("blast"))
		if bl == null or bl.cover == "open":
			_advance(run, "stair", T.blastDone)
			st = "stair"
	if st == "stair" and m.ui.get("sub") == "fork":
		_advance(run, "fork", null)
		st = "fork"
	if st == "fork" and m.ui.get("sub") != "fork":
		_advance(run, "done", T.forkDone)
		m.ui.coachDoneAt = Time.get_ticks_msec()
		st = "done"
	if st == "done": return null
	if st == "fork": return {"step": "fork"}
	var q = null
	match st:
		"treasure": q = C.get("treasure")
		"mine": q = C.get("mine")
		"markO", "digO": q = C.get("oCell")
		"mark", "blast": q = C.get("blast")
		_:
			var fs = f.get("stair")
			if fs != null: q = [fs.x, fs.y]
	if q == null: return null
	return {"step": st, "cell": core.cellAt(f, q[0], q[1])}

# 주변 한꺼번에 열기(R146): 처음 그럴 수 있는 숫자 위에 섰을 때 한 번. 첫 판에서 못 만났으면 다음 판에서(R156)
func _chord(run):
	var d = run.d
	var T = run.get("taught")
	if (T is Dictionary and J.t(T.get("chord"))) or Meta.tipSeen(m, "chord"): return null
	var ci = m.core.chordInfo(run, d.px, d.py)
	if ci == null or not J.t(ci.ready): return null
	return {"step": "chord", "cell": m.core.cellAt(d.floor, d.px, d.py)}

# 판 칸 어둡게 하기에 쓰는 칸(JS coachCell)
func cell():
	if m != null and m.ui.get("sub") == "fork": return null
	return cur.get("cell") if cur is Dictionary else null

# ================= 판 클릭(JS board mousedown 의 강제 튜토리얼 부분) =================
# 강제 튜토리얼: 할 칸에 할 일(캐기·X 긋기·발파)과 걸어가는 것만 돼요. 안 되면 곽 씨가 다시 말하고 false
func board_allows(x: int, y: int, right: bool) -> bool:
	var cs = state()
	if cs == null: return true
	if cs.step == "tour" or cs.step == "event": return false   # 화면 둘러보기·처음 만나는 장면 동안 판은 쉬어요
	var cc = cs.get("cell")
	if cc == null: return true
	var tc = m.core.cellAt(m.run.d.floor, x, y)
	var on_t: bool = x == int(cc.x) and y == int(cc.y)
	var ok: bool
	match String(cs.step):
		"mark", "markO": ok = on_t if right else tc.cover == "open"
		"chord": ok = (not right) and on_t
		_: ok = (not right) and (tc.cover == "open" or on_t)
	if not ok:
		nudge(cs.step)
		return false
	if cs.step == "chord":
		if m.run.get("taught") == null: m.run.taught = {}
		m.run.taught.chord = true
		Meta.markTip(m, "chord")
	return true

func nudge(step) -> void:   # JS coachNudge(판 위). 갈림길은 hud 가 ui.forkNudge 로
	var T = m.core.TEXT.coach
	var t: String
	match String(step):
		"chord": t = T.chordNudge
		"markO": t = T.markONudge
		"digO": t = T.digONudge
		"mark": t = T.markNudge
		"blast": t = T.blastNudge
		_: t = T.nudge
	m.ui.coachNudge = t
	m.ui.coachShakeAt = Time.get_ticks_msec()
	sync()

func tour_next() -> void:   # JS coachTourNext
	var s = state()
	if s == null or s.step != "tour": return
	m.run.coachStep = "tour" + str(int(s.i) + 1)
	m.after_action()

func skip() -> void:   # JS coachSkip: 첫 층 따라 하기와 이번 판의 '처음' 안내를 끝내요. 내용은 안내서에 있어요
	var T = m.core.TEXT.coach
	m.ask_confirm(String(T.skipAsk), String(T.skipYes), func():
		var run = m.run
		if run == null: return
		run.coachStep = "done"
		run.skipTips = true
		m.ui.evCur = null
		m.ui.evQ = []
		m.ui.coachDoneAt = 0
		m.ui.coachPrev = null
		m.ui.coachNudge = null
		if run.get("taught") != null: run.taught.chord = true
		m.after_action(), String(T.skipNo))

func _event_ok(ev) -> void:
	if ev.get("onOk") is Callable: ev.onOk.call()
	m.ui.evCur = null
	m.refresh()

# ================= 처음 만나는 장면(옛 말풍선, R148)과 낙서 쪽지(R150) =================
func _push(ev: Dictionary) -> void:
	if m.ui.get("evQ") == null: m.ui.evQ = []
	m.ui.evQ.append(ev)

func bubble(key: String, text, anchor: Dictionary) -> void:   # JS bubble: 말풍선 대신 강제 튜토리얼(밝히고 확인)
	var ui = m.ui
	var run = m.run
	if ui.get("bubblesSeen") == null: ui.bubblesSeen = {}
	if J.t(ui.bubblesSeen.get(key)): return
	var any_run: bool = key in ["ember", "gold", "faded", "boxHere", "probe"]
	var tip_of := {"gold": "chunk", "faded": "faded", "boxHere": "box"}
	if tip_of.has(key): Meta.markTip(m, tip_of[key])   # 첫 판 밖에서도 나오는 말풍선은 이 기기에 한 번만(R87)
	var tut: bool = run != null and J.t(run.get("tutorial"))
	if not any_run and not tut: return
	if any_run and not tut:
		if m.settings.get("bubblesOnce") == null: m.settings.bubblesOnce = {}
		if J.t(m.settings.bubblesOnce.get(key)): return
		m.settings.bubblesOnce[key] = true
		m.save_settings()
	ui.bubblesSeen[key] = true
	_push({"key": key, "text": text, "anchor": anchor})

# 규칙이 남긴 일(run.fx) 가운데 처음 만나는 장면을 띄우는 것(hud._drain_fx 가 하나씩 넘겨요)
func on_fx(e) -> void:
	if m.fx != null and m.fx.has_method("push"): m.fx.push(e)   # 연출(날아가는 글·흔들림)은 fx.gd 가 띄워요
	var run = m.run
	if run == null or run.get("d") == null: return
	var core = m.core
	var f = run.d.get("floor")
	match String(e.get("t", "")):
		"open":
			if not J.t(e.get("floorStart")) or f == null: return
			var fk = f.get("chunk")
			if fk != null and not J.t(fk.get("done")) and not Meta.tipSeen(m, "chunk"):   # 큰 덩이를 처음 만난 층(R150)
				Meta.markTip(m, "chunk")
				_push({"key": "chunk", "text": core.TEXT.guide.meet.chunk[1], "who": core.TEXT.coach.tipWho, "anchor": {"cell": {"x": fk.x, "y": fk.y, "w": fk.w, "h": fk.h}}})
			for q in f.cells:   # 바랜 분필 자국: 처음 본 자리에서 한 번(층이 열리는 걸 본 뒤 2.1초)
				if J.t(q.get("faded")) and q.cover != "open":
					var at := {"cell": {"x": q.x, "y": q.y}}
					_later(2100, func(): bubble("faded", core.TEXT.firstRun.fadedBubble, at))
					break
		"gravel":   # 첫 판에서 처음 자갈이 나온 때: 자갈이 주머니로 날아간 뒤(층 시작 1.8초, 아니면 0.6초)
			if J.t(run.get("tutorial")): _later(1800 if J.t(e.get("floorStart")) else 600, func(): bubble("gravel", core.TEXT.bubbles.gravel, {"el": "pocketBox"}))
		"boxHere":   # 촛불 칸이 깜빡인 뒤 0.7초
			_later(700, func(): bubble("boxHere", core.TEXT.firstRun.boxBubble, {"el": "candleBox"}))
		"embers":
			if J.t(run.get("tutorial")) or not J.t(J.or2(m.ui.get("bubblesSeen"), {}).get("ember")): _later(1500, func(): bubble("ember", core.TEXT.bubbles.ember, {"el": "candleBox"}))
			if J.t(run.get("tutorial")) and int(run.day) <= 3 and J.t(core.CONFIG.features.get("embers")): _teach_here("ember", core.TUTORIAL.b3Graffiti.o, {"x": run.d.px, "y": run.d.py})

# 웹 after(ms, fn): 연출 층의 예약 실행으로 늦춰요(판이 바뀌면 함께 비워져요). 연출 층이 없으면 바로
func _later(ms: int, fn: Callable) -> void:
	if m.fx != null and m.fx.has_method("after"):
		m.fx.after(ms, func():
			if m.run != null and m.run.get("d") != null:
				fn.call()
				m.refresh())
	else: fn.call()

# 판을 볼 때마다: 보일 때가 된 낙서는 쪽지로 한 번(JS drawBoard 2), 계단 바위 낙서(teachRock), 촛불 20 낙서(afterAction), 금빛 점 말풍선
func _scan(run) -> void:
	var core = m.core
	var CONFIG = core.CONFIG
	var d = run.d
	var f = d.floor
	var tut: bool = J.t(run.get("tutorial"))
	if tut and int(run.day) <= 3 and not J.t(CONFIG.get("stairShown")):   # 계단 바위를 처음 볼 때 낙서(R40)
		var st = f.get("stair")
		if st != null and not J.t(st.get("blocked")) and not core.mut(run, "sleepy"):
			var sc = core.cellAt(f, st.x, st.y)
			if sc != null and sc.cover != "open" and not J.t(sc.get("sealed")) and core.neighbors(f, st.x, st.y).any(func(n): return n.cover == "open"):
				if run.get("taught") == null: run.taught = {}
				if not J.t(run.taught.get("rock")):
					run.taught.rock = true
					core.placeGraffiti(f, core.TEXT.light.rock, {"x": st.x, "y": st.y}, {"taught": "rock", "w": 3}, f)
	if tut and int(run.day) <= 3 and d.candle <= 20 and d.candle > 0 and J.t(CONFIG.features.get("embers")):   # 촛불이 처음 20 이하가 된 자리
		_teach_here("ember", core.TUTORIAL.b3Graffiti.o, {"x": d.px, "y": d.py})
	for gr in J.or2(f.get("graffiti"), []):
		if J.t(gr.get("logged")) or not _gr_visible(f, gr): continue
		gr.logged = true
		if not J.t(gr.get("text")): continue
		_push({"key": "gr:%s:%s,%s" % [J.str_(f.depth), J.str_(gr.x), J.str_(gr.y)], "text": gr.text, "who": core.TEXT.coach.note, "paper": true})
	if not J.t(CONFIG.features.get("chunkShown")) and not J.t(J.or2(m.ui.get("bubblesSeen"), {}).get("gold")):   # v2.1: 금빛 점이 찍힌 숫자
		var CK = f.get("chunk")
		if CK != null and not J.t(CK.get("done")):
			for c in f.cells:
				if c.cover != "open" or (J.t(c.get("haz")) and not J.t(c.get("removed"))) or J.t(c.get("chunk")): continue
				if not J.t(c.get("seen")) or core.numAt(f, c) <= 0: continue
				if core.neighbors(f, c.x, c.y).any(func(q): return q.get("haz") == "chunk" and not J.t(q.get("removed"))):
					bubble("gold", core.TEXT.bubbles.gold, {"el": "sign"})
					break

func _gr_visible(f, gr) -> bool:   # JS graffitiVisible(01 16.3). 연쇄 열림이 그 자리에 닿은 뒤에 보여요
	var core = m.core
	var pend: Dictionary = Fx.anim(m).pend
	var BW: int = int(core.CONFIG.W)
	var now := Time.get_ticks_msec()
	if gr.get("after") == "mine":
		var gm = gr.get("mine")
		if gm != null:
			if core.cellAt(f, gm[0], gm[1]).cover != "open": return false
		elif not J.t(m.ui.get("seenMine")): return false
	if gr.get("after") == "treasure" and not J.t(f.get("treasuresDug")): return false
	var w = gr.get("watch")
	if w != null:
		for q in w:
			if not core.neighbors(f, q[0], q[1]).any(func(n): return n.cover == "open" and not (pend.has(int(n.y) * BW + int(n.x)) and now < float(pend[int(n.y) * BW + int(n.x)].t) + float(core.CONFIG.fx.openAnimMs))):
				_wait_pend(pend)
				return false
	if J.t(gr.get("stairWall")):
		var st = f.get("stair")
		if not (st != null and (J.t(st.get("found")) or J.t(core.CONFIG.get("stairShown")))): return false
	var p = pend.get(int(gr.y) * BW + int(gr.x))
	if p != null and now < float(p.t):
		_wait_pend(pend)
		return false
	return true

# 낙서가 연쇄 열림을 기다리는 중: 열림이 끝나면 다시 봐요(웹은 매 프레임 봐요)
func _wait_pend(pend: Dictionary) -> void:
	var last := 0.0
	for k in pend: last = max(last, float(pend[k].t))
	_gr_retry = max(_gr_retry, int(last) + int(m.core.CONFIG.fx.openAnimMs) + 20)

func _teach_here(key: String, text, near: Dictionary) -> void:   # JS teachHere
	var run = m.run
	if run.get("taught") == null: run.taught = {}
	if J.t(run.taught.get(key)): return
	run.taught[key] = true
	var f = run.d.floor
	if J.or2(f.get("graffiti"), []).any(func(g): return g.get("taught") == key): return
	m.core.placeGraffiti(f, text, near, {"taught": key}, f)

# ================= 그리기(JS coachSync) =================
func update() -> void:   # main.refresh 맨 앞: 단계를 먼저 넘겨 기록 줄·갈림길이 같은 그림에 맞게
	cur = state() if _active() else null

func _active() -> bool:   # 일시 정지·설정·안내서·도감·보기 창이 떠 있거나 장면이 덮으면 안내를 잠깐 걷어요
	return m != null and m.run != null and m.ui.get("look") == null and m.scene_name() == ""

func sync() -> void:   # main.refresh 맨 뒤
	cur = state() if _active() else null
	var key := _make_key()
	if key != _key:
		_key = key
		_build()
	_place_now()

func _make_key() -> String:
	var s = cur
	if m != null and m.ui.get("sub") == "fork": return ""   # 갈림길 창이 떠 있으면 그 창이 안내를 맡아요
	var nd = m.ui.get("coachNudge") if m != null else null
	if s == null:
		var dt = m.ui.get("coachDoneAt") if m != null else null
		if dt != null and int(dt) > 0 and Time.get_ticks_msec() - int(dt) < DONE_MS: return "done"
		return ""
	match String(s.step):
		"event": return "ev:" + String(s.ev.get("key", ""))
		"tour": return "tour" + str(int(s.i))
		"fork": return ""
	var k := String(s.step) + "|" + str(m.ui.get("coachPrev"))
	if nd != null: k += "|n:" + String(nd)
	return k

func _clear() -> void:
	Kit.clear(self)
	_box = null
	_frame = null
	_dims = []
	_place = null

func _build() -> void:
	_clear()
	if _key == "": return
	var T = m.core.TEXT.coach
	if _key == "done":   # 갈림길을 닫은 뒤 3.2초: 초록 테 한 줄(누름을 막지 않아요)
		_box = _bottom_box(Kit.rich("[b]" + _e(T.forkDone) + "[/b]", 700, 16), PREV)
		_set_ignore(_box)
		add_child(_box)
		return
	var s = cur
	if s.step == "event":
		_build_event(s.ev)
		return
	if s.step == "tour":
		_build_tour(int(s.i))
		return
	# 칸 단계: 판 바깥(머리·오른쪽 띠·아래)을 어둡게 막고 판 아래에 곽 씨 상자
	for r in [Rect2(784, 0, 496, 720), Rect2(0, 600, 784, 120), Rect2(0, 0, 784, 56), Rect2(0, 56, 38, 544)]:
		_add_dim(r)
	var nd = m.ui.get("coachNudge")
	var v := Kit.vbox([], 4)
	var run = m.run
	if nd != null:
		v.add_child(Kit.rich(_who() + _e(nd) + "[/b]", 700, 16))
	else:
		var prev = m.ui.get("coachPrev")
		if prev != null and s.step != "chord": v.add_child(Kit.label(String(prev), 14, PREV))
		var line := Kit.rich(_who() + _e(T[s.step]) + "[/b]", 700, 16)
		if J.t(run.get("tutorial")) and s.step != "chord":
			var row := Kit.hbox([], 8)
			line.custom_minimum_size.x = 600
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(line)
			var sk := _link(String(T.skip), skip)
			sk.size_flags_vertical = Control.SIZE_SHRINK_END
			row.add_child(sk)
			v.add_child(row)
		else: v.add_child(line)
	_box = _bottom_box(v, Kit.ACC)
	add_child(_box)

func _build_tour(i: int) -> void:   # 화면 둘러보기(R145): 그 요소만 밝게, 주변 넷을 어둡게, 안내 상자는 옆에
	var T = m.core.TEXT.coach
	var N: int = T.tour.size()
	_place = {"kind": "el", "id": String(T.tour[i][0])}
	_make_spot()
	var v := Kit.vbox([], 10)
	v.add_child(Kit.rich(_who() + _e(T.tour[i][1]) + "[/b]", 432, 16))
	var foot := Kit.hbox([], 10)
	var cnt := Kit.label("%d / %d" % [i + 1, N], 12, Kit.MUTED)
	cnt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(cnt)
	var sk := _link(String(T.skip), skip)
	sk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(sk)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fill)
	var nx := Kit.button(String(T.next if i + 1 < N else T.last), tour_next, true)
	nx.name = "CoachNext"
	foot.add_child(nx)
	v.add_child(foot)
	_box = _side_box(v, 460)
	add_child(_box)

func _build_event(ev) -> void:   # 처음 만나는 장면: 그 요소나 칸만 밝히고 확인을 눌러야 넘어가요
	var T = m.core.TEXT.coach
	if J.t(ev.get("paper")):   # 곽 씨의 낙서: 화면 가운데 쪽지, 닫으면 끝
		_add_dim(Rect2(0, 0, 1280, 720))
		var txt := Kit.para(String(ev.text), 544, 20, PAPER_INK)   # .pnText: 20px, 줄 30px, 굵게
		txt.add_theme_font_override("font", Kit.bold_font())
		txt.add_theme_constant_override("line_spacing", 6)
		var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ok := Kit.button(String(T.close), func(): _event_ok(ev))
		ok.name = "CoachNext"
		var who := Kit.label(String(J.or2(ev.get("who"), T.note)), 14, PAPER_WHO, true)   # .pnWho
		var body := Kit.vbox([who, txt, Kit.hbox([fill, ok])], 0)
		body.add_theme_constant_override("separation", 10)
		var gap := Control.new(); gap.custom_minimum_size.y = 8   # .coachNext margin-top 18
		body.add_child(gap)
		body.move_child(gap, 2)
		# 종이 쪽지(#coachBox.paperNote): 3px 갈색 테, 안쪽 2px 밝은 테, 8px 먹색 그림자
		var p := framed(body, PAPER, Color("#5a3d28"), Color("#c9b49c"), Vector2(28, 22), Vector2(8, 8), Kit.INK, 3)
		p.position = Vector2(340, 190)
		p.custom_minimum_size.x = 600
		p.set_meta("paper", true)
		_box = p
		add_child(p)
		return
	var an = J.or2(ev.get("anchor"), {})
	if an.get("el") != null: _place = {"kind": "el", "id": String(an.el)}
	elif an.get("cell") != null: _place = {"kind": "cell", "cell": an.cell}
	else: _place = {"kind": "board"}
	_make_spot()
	var v := Kit.vbox([], 10)
	v.add_child(Kit.rich("[b][color=#ffd25a]" + _e(J.or2(ev.get("who"), T.tipWho)) + "[/color][/b]  [b]" + _e(ev.text) + "[/b]", 432, 16))
	var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ok := Kit.button(String(T.ok), func(): _event_ok(ev), true)
	ok.name = "CoachNext"
	v.add_child(Kit.hbox([fill, ok]))
	_box = _side_box(v, 460)
	add_child(_box)

func _make_spot() -> void:   # 밝힐 자리 둘레 어둠 넷 + 금빛 테
	for i in 4: _add_dim(Rect2())
	_frame = SpotFrame.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

# 자리 맞추기(JS coachTourPlace). 머리 줄 같은 컨테이너는 한 박자 늦게 자리 잡아서 매 그림마다 다시 맞춰요
func _place_now() -> void:
	if _place == null or _dims.size() < 4 or _box == null: return
	var r := _place_rect()
	var L := r.position.x - 4
	var Tp := r.position.y - 4
	var R := r.end.x + 4
	var B := r.end.y + 4
	_set_rect(_dims[0], Rect2(0, 0, 1280, Tp))
	_set_rect(_dims[1], Rect2(0, B, 1280, 720 - B))
	_set_rect(_dims[2], Rect2(0, Tp, L, B - Tp))
	_set_rect(_dims[3], Rect2(R, Tp, 1280 - R, B - Tp))
	if _frame != null: _set_rect(_frame, Rect2(L, Tp, R - L, B - Tp))
	if (L + R) / 2.0 > 640: _box.position = Vector2(max(20.0, L - 476), min(600.0, max(20.0, Tp)))
	else: _box.position = Vector2(min(800.0, max(20.0, L)), min(600.0, B + 12))
	if _box.position.y + _box.size.y > 716: _box.position.y = max(4.0, 716 - _box.size.y)   # 화면 아래로 넘치지 않게
	_box_x = _box.position.x
	_box.position.x += _shake_now()

func _place_rect() -> Rect2:
	match String(_place.kind):
		"el":
			if m.hud != null and m.hud.has_method("coach_rect"): return m.hud.coach_rect(_place.id)
		"cell":
			var c = _place.cell
			var T := 48
			var o: Vector2 = m.board.position if m.board != null else Vector2(44, 64)
			return Rect2(o.x + int(c.x) * T, o.y + int(c.y) * T, T * int(J.or2(c.get("w"), 1)), T * int(J.or2(c.get("h"), 1)))
	return BOARD_WRAP

func _set_rect(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = Vector2(max(0.0, r.size.x), max(0.0, r.size.y))

func _process(_dt: float) -> void:
	if m == null: return
	if _gr_retry > 0 and Time.get_ticks_msec() >= _gr_retry:   # 연쇄 열림이 끝나 낙서가 보일 때가 됐어요
		_gr_retry = 0
		if m.run != null and m.run.phase == "mine":
			m.refresh()
			return
	if _key == "done" and Time.get_ticks_msec() - int(J.or2(m.ui.get("coachDoneAt"), 0)) >= DONE_MS: sync()
	elif _place != null: _place_now()
	elif _box != null and _box.get_parent() == self and not J.t(_box.get_meta("paper", false)): _box.position.x = _box_x + _shake_now()

func _shake_now() -> float:   # 잘못 누르면 상자가 좌우로(웹 coachShake 0.25s)
	var at = m.ui.get("coachShakeAt") if m != null else null
	if at == null: return 0.0
	return shake_dx((Time.get_ticks_msec() - int(at)) / 250.0)

# @keyframes coachShake { 25% { translateX(-4px) } 75% { translateX(4px) } }
static func shake_dx(k: float) -> float:
	if k <= 0.0 or k >= 1.0: return 0.0
	if k < 0.25: return -4.0 * k / 0.25
	if k < 0.75: return -4.0 + 8.0 * (k - 0.25) / 0.5
	return 4.0 - 4.0 * (k - 0.75) / 0.25

# ---------- 모양 ----------
func _add_dim(r: Rect2) -> void:   # 누름을 막는 어둠
	var d := ColorRect.new()
	d.color = DIM
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_rect(d, r)
	add_child(d)
	_dims.append(d)

func _bottom_box(content: Control, line: Color) -> PanelContainer:   # 웹 #coachBox: (40, 616) 728 너비
	var p := framed(content, BOX_BG, line, INNER, Vector2(14, 10), Vector2(6, 6), SHADOW)
	p.position = Vector2(40, 616)
	_box_x = 40.0
	p.custom_minimum_size.x = 728
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

# 테 두 겹 상자: 바깥 테(line) 안쪽에 한 겹 더(inner), 아래·오른쪽으로 딱 떨어지는 그림자(웹 box-shadow inset 2px + 6px 6px 0)
static func framed(content: Control, bg: Color, line: Color, inner: Color, pad: Vector2, shadow_off: Vector2, shadow_col: Color, line_w: int = 2) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = line
	s.set_border_width_all(line_w)
	s.set_content_margin_all(0)
	s.shadow_color = shadow_col
	s.shadow_offset = shadow_off
	s.shadow_size = 1
	p.add_theme_stylebox_override("panel", s)
	var q := PanelContainer.new()
	var s2 := StyleBoxFlat.new()
	s2.bg_color = Color(0, 0, 0, 0)
	s2.border_color = inner
	s2.set_border_width_all(2)
	s2.content_margin_left = pad.x; s2.content_margin_right = pad.x   # 웹 padding 은 바깥 테 안쪽부터(안쪽 테는 그 위에 겹쳐요)
	s2.content_margin_top = pad.y; s2.content_margin_bottom = pad.y
	q.add_theme_stylebox_override("panel", s2)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.add_child(content)
	p.add_child(q)
	return p

func _side_box(content: Control, w: float) -> PanelContainer:   # 둘러보기 상자(웹 #coachBox.tour)
	var p := _bottom_box(content, Kit.ACC)
	p.custom_minimum_size.x = w
	return p

func _link(text: String, cb: Callable) -> Button:   # 조용한 글 단추(안내 건너뛰기)
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Kit.MUTED)
	b.add_theme_color_override("font_hover_color", Kit.TEXT)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.name = "CoachSkip"
	b.pressed.connect(cb)
	return b

func _who() -> String:   # 곽 씨 이름(금빛)부터 굵게. 부르는 쪽이 글 뒤에 [/b] 로 닫아요(웹 #coachBox 굵은 글)
	return "[b][color=#ffd25a]" + _e(m.core.TEXT.coach.who) + "[/color]  "

static func _set_ignore(n: Node) -> void:
	if n is Control: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children(): _set_ignore(c)

static func _e(s) -> String:
	return String(s).replace("[", "[lb]")

# ================= 밤 화면 강제 튜토리얼(R146, JS screenTutCoach) =================
# 첫 판에서 처음 여는 상점·도장 날·도장 선물. 돌려주는 것: {key, allow:[...], mark:[...], next?, done?} 또는 null.
# 단추 이름: buy(카드·값표), next(곽 씨 '다음'), reroll, day, payoff, sell, drop, fuse, tab, pay, paynow, psell, loan, gift, giftcash, giftcard, gdrop
static func screen_tut(m):
	var run = m.run
	if run == null or not J.t(run.get("tutorial")) or J.t(m.ui.get("title")) or m.ui.get("sub") != null or m.ui.get("look") != null: return null
	if run.get("taught") == null: run.taught = {}
	var T = run.taught
	var p = run.phase
	var C = m.core
	if p == "shop" and not (J.t(run.get("deedLater")) and not J.t(run.get("deedHanded"))):
		var S = run.shop
		var can_buy := false
		var stock: Array = J.or2(S.get("stock"), [])
		for i in stock.size():
			var id = stock[i]
			if id != null and String(id) != "" and not (S.get("sold") != null and J.t(S.sold.get(J.k(i)))) and run.cash >= C.priceOf(run, id, false):
				can_buy = true
		var have: int = run.owned.size() + int(C.consumableTotal(run))
		if not J.t(T.get("shop")):   # 첫 상점: 상점 보기 → 다른 물건 → 다음 날
			var st = run.get("coachShop")
			if not J.t(st):
				st = "buy" if can_buy else "look"
				run.coachShop = st
				run.coachShopBase = have
			if st == "buy" and have > int(run.coachShopBase):
				st = "reroll"
				run.coachShop = st
				T.shopBuy = true
			match String(st):
				"buy": return {"key": "shopBuy", "allow": ["buy"], "mark": ["buy"]}
				"look": return {"key": "shopLook", "allow": ["next"], "mark": [], "next": "reroll"}
				"reroll": return {"key": "shopReroll", "allow": ["next"], "mark": ["reroll"], "next": "day"}
			return {"key": "shopDay", "allow": ["day"], "mark": ["day"], "done": "shop"}
		if not J.t(T.get("shopBuy")) and can_buy:   # 첫 상점에서 못 샀으면, 처음 살 수 있는 밤에 한 번 사 보게
			if run.get("coachShopBase") == null or not J.eq(run.get("coachShopDay"), run.day):
				run.coachShopDay = run.day
				run.coachShopBase = have
			if have > int(run.coachShopBase):
				T.shopBuy = true
				return null
			return {"key": "shopBuy", "allow": ["buy"], "mark": ["buy"]}
	if p == "payment" and not J.t(T.get("pay")): return {"key": "pay", "allow": ["pay", "paynow", "psell", "loan"], "mark": ["pay", "paynow"], "done": "pay"}
	if p == "gift" and not J.t(T.get("gift")): return {"key": "gift", "allow": ["gift", "giftcash", "giftcard", "psell", "gdrop"], "mark": [], "done": "gift"}
	return null

# 밤 화면 단추 막기(JS screenCoachClick): 허락한 것만 눌려요. 아니면 곽 씨 상자가 '빛나는 단추를 누르게.'
static func gate(m, kind: String, cb: Callable) -> Callable:
	return func():
		var sc = screen_tut(m)
		if sc != null:
			if not (kind in sc.allow):
				m.ui.screenNudge = true
				m.refresh()
				return
			if sc.get("done") != null and not (kind in ["psell", "gdrop", "buy", "giftcard", "sell", "drop"]):   # 넘어가는 단추를 누르면 끝
				m.run.taught[sc.done] = true
		cb.call()

static func screen_marked(sc, kind: String) -> bool:
	return sc != null and kind in sc.mark

# 화면 창 제목 아래 곽 씨 상자(JS screenCoachDecorate). sc.next 가 있으면 '다음' 단추
static func screen_box(m, sc) -> Control:
	var T = m.core.TEXT.coach
	var nudged: bool = J.t(m.ui.get("screenNudge"))
	m.ui.screenNudge = false   # 다음에 다시 그리면 본래 말로
	var v := Kit.hbox([], 12)   # 창 높이를 덜 먹게 '다음' 단추는 글 옆에
	var txt := Kit.rich("[b][color=#ffd25a]" + _e(T.who) + "[/color]  " + _e(T.screenNudge if nudged else T[sc.key]) + "[/b]", 560, 15)   # .forkCoach: 15px, 굵게
	txt.add_theme_constant_override("line_separation", 4)
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(txt)
	if sc.get("next") != null:
		var nb := Kit.button(String(T.next), func():
			var cur_sc = screen_tut(m)
			if cur_sc == null or cur_sc.get("next") == null: return
			m.run.coachShop = cur_sc.next
			m.after_action(), true)
		nb.name = "CoachNextS"
		nb.size_flags_vertical = Control.SIZE_SHRINK_END
		v.add_child(nb)
	var p := framed(v, BOX_BG, Kit.ACC, INNER, Vector2(14, 10), Vector2(6, 6), SHADOW)
	# 잘못 누르면 상자가 좌우로 흔들려요(웹 .forkCoach.shake). 창 안 줄 칸이 자리를 정하니 상자는 빈 틀 안에서 움직여요
	var wrap := Control.new()
	wrap.name = "ScreenCoach"
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(p)
	var fit := func():
		var ms := p.get_combined_minimum_size()
		if wrap.custom_minimum_size != ms: wrap.custom_minimum_size = ms
		p.size = Vector2(max(wrap.size.x, ms.x), ms.y)
	wrap.resized.connect(fit)
	p.minimum_size_changed.connect(fit)
	fit.call()
	if nudged:
		p.ready.connect(func():
			var tw := p.create_tween()
			tw.tween_property(p, "position:x", -4.0, 0.0625)
			tw.tween_property(p, "position:x", 4.0, 0.125)
			tw.tween_property(p, "position:x", 0.0, 0.0625))
	return wrap

# 웹 button.coachOn: 누를 단추를 주 단추 틀(위·왼쪽 #f2c14e)로, 0.8초마다 두 단계로 깜빡여요(@keyframes coachPulse steps(2): 바탕 #9a6e1c)
static func mark(b: Button) -> void:
	Kit.style_button(b, "primary")
	var lo := Kit.btn_style("primary", "normal")
	lo.layers = [["br", 2, Color("#3a2608")], ["tl", 2, Color("#f2c14e")]]
	var hi := lo.copy()
	hi.bg_color = Color("#9a6e1c")
	b.add_theme_stylebox_override("normal", lo)
	b.add_theme_stylebox_override("hover", hi)
	var tm := Timer.new()
	tm.wait_time = 0.4
	tm.autostart = true
	var on := [false]
	tm.timeout.connect(func():
		on[0] = not on[0]
		b.add_theme_stylebox_override("normal", hi if on[0] else lo))
	b.add_child(tm)

# 밝힌 자리 둘레 금빛 테(#coachFrame: 2px 테 + 바깥 3px 옅은 고리)
class SpotFrame extends Control:
	func _init() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var g := Color(1, 210 / 255.0, 90 / 255.0, 0.25)
		draw_rect(Rect2(-3, -3, w + 6, 3), g)
		draw_rect(Rect2(-3, h, w + 6, 3), g)
		draw_rect(Rect2(-3, 0, 3, h), g)
		draw_rect(Rect2(w, 0, 3, h), g)
		draw_rect(Rect2(1, 1, w - 2, h - 2), Kit.ACC, false, 2)
