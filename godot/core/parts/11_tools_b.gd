# core.js TOOLS 뒤쪽 절반(493~838줄)의 함수: 분필·정보·보물·광맥, 깊이·하루·금고·칸, 소모품 도구, 합친 도구, v2.1 되살린 도구.
# 데이터(이름, 값 등)는 data_gen.gd 에 있고 여기서는 hooks, badge, use, left, iconNow, rowDone 만 붙여요(_attachToolFns).
# JS 훅 안의 this(그 도구)는 TOOL_BY_ID["id"]. 훅은 늘 (ctx, ev)로 불려요(JS에서 ev를 안 받는 훅도).

func _toolFnsB() -> Dictionary:
	return {
		"fadebrush": {"hooks": {"on_mark_hit": _h_fadebrush_on_mark_hit}},
		"sootmap": {"hooks": {"on_floor_enter": _h_sootmap_on_floor_enter, "on_blast_mine": _h_sootmap_on_blast_mine}},
		"nervemark": {"hooks": {"on_hit": _h_nervemark_on_hit, "on_mark_hit": _h_nervemark_on_mark_hit}},
		"countlamp": {"iconNow": _u_countlamp_iconNow},
		"scale": {"left": _u_scale_left, "badge": _b_scale, "use": _u_scale_use},
		"dowse": {"left": _u_dowse_left, "badge": _b_dowse, "use": _u_dowse_use},
		"paireye": {"hooks": {"on_treasure": _h_paireye_on_treasure}},
		"borderline": {"hooks": {"on_treasure": _h_borderline_on_treasure}},
		"tallyrule": {"rowDone": _u_tallyrule_rowDone, "hooks": {"on_treasure": _h_tallyrule_on_treasure, "on_break": _h_tallyrule_on_break}},
		"minepairbook": {"hooks": {"on_blast_mine": _h_minepairbook_on_blast_mine}},
		"veincollector": {"badge": _b_veincollector, "hooks": {"on_floor_enter": _h_veincollector_on_floor_enter, "on_treasure": _h_veincollector_on_treasure}},
		"jewelglass": {"hooks": {"on_treasure": _h_jewelglass_on_treasure}},
		"gobletstand": {"hooks": {"on_treasure": _h_gobletstand_on_treasure}},
		"chunkchisel": {"hooks": {"on_treasure": _h_chunkchisel_on_treasure}},
		"plumbline": {"hooks": {"on_treasure": _h_plumbline_on_treasure}},
		"crosspick": {"hooks": {"on_floor_enter": _h_crosspick_on_floor_enter, "on_treasure": _h_crosspick_on_treasure}},
		"triosack": {"hooks": {"on_treasure": _h_triosack_on_treasure}},
		"bandcharm": {"hooks": {"on_treasure": _h_bandcharm_on_treasure}},
		"lonechest": {"hooks": {"on_treasure": _h_lonechest_on_treasure}},
		"colsledger": {"hooks": {"on_treasure": _h_colsledger_on_treasure}},
		"stairchart": {"badge": _b_stairchart, "hooks": {"on_descend_cost": _h_stairchart_on_descend_cost, "on_descend": _h_stairchart_on_descend}},
		"deeppocket": {"badge": _b_deeppocket, "hooks": {"on_descend": _h_deeppocket_on_descend}},
		"deeppick": {"hooks": {"on_treasure": _h_deeppick_on_treasure}},
		"minecart": {"hooks": {"on_treasure": _h_minecart_on_treasure}},
		"kwakmark": {"badge": _b_kwakmark, "hooks": {"on_night": _h_kwakmark_on_night, "on_floor_enter": _h_kwakmark_on_floor_enter}},
		"goldtooth": {"hooks": {"on_treasure": _h_goldtooth_on_treasure, "on_hurt": _h_goldtooth_on_hurt}},
		"interest": {"badge": _b_interest, "hooks": {"on_night": _h_interest_on_night}},
		"piggy": {"badge": _b_piggy, "hooks": {"on_night": _h_piggy_on_night}},
		"emptycharm": {"badge": _b_emptycharm, "hooks": {"on_treasure": _h_emptycharm_on_treasure}},
		"fullset": {"badge": _b_fullset, "hooks": {"on_treasure": _h_fullset_on_treasure}},
		"herbbag": {"hooks": {"on_day_end": _h_herbbag_on_day_end}},
		"wickshears": {"hooks": {"on_day_end": _h_wickshears_on_day_end}},
		"atlas": {"hooks": {"on_floor_enter": _h_atlas_on_floor_enter}},
		"matchbundle": {"hooks": {"on_consumable_use": _h_matchbundle_on_consumable_use}},
		"bundle": {"hooks": {"on_treasure": _h_bundle_on_treasure}},
		"busyhand": {"hooks": {"on_consumable_used": _h_busyhand_on_consumable_used}},
		"firstknot": {"hooks": {"on_consumable_check": _h_firstknot_on_consumable_check, "on_consumable_used": _h_firstknot_on_consumable_used}},
		"tornsleeve": {"hooks": {"on_mine": _h_tornsleeve_on_mine, "on_break": _h_tornsleeve_on_break}},
		"stubjar": {"hooks": {"on_floor_leave": _h_stubjar_on_floor_leave}},
		"goblinbag": {"hooks": {"on_shop_open": _h_goblinbag_on_shop_open}},
		"junkbox": {"hooks": {"on_treasure": _h_junkbox_on_treasure}},
		"windguard": {"hooks": {"on_consumable_use": _h_windguard_on_consumable_use}},
		"kwakbox": {"hooks": {"on_consumable_used": _h_kwakbox_on_consumable_used}},
		"fadedfuse": {"hooks": {"on_ignite_cost": _h_fadedfuse_on_ignite_cost}},
		"deadcrown": {"hooks": {"on_treasure": _h_deadcrown_on_treasure}},
		"ledger": {"hooks": {"on_chain_open": _h_ledger_on_chain_open}},
		"moonsieve": {"badge": _b_moonsieve, "hooks": {"on_day_start": _h_moonsieve_on_day_start, "on_chain_open": _h_moonsieve_on_chain_open, "on_treasure": _h_moonsieve_on_treasure}},
		"sheet": {"hooks": {"on_floor_leave": _h_sheet_on_floor_leave}},
	}

# ==== 분필·정보·보물·광맥 (reviews/23 3.4~3.6) ====

# 바랜 자국 솔
func _h_fadebrush_on_mark_hit(ctx, ev):
	if J.eq(ev.get("mark"), 2) and J.eq(ev.get("faded"), 2) and J.eq(ev.get("content"), "treasure"):
		ev.streakStep += 1; ctx.proc("바랜 O 콤보 +2")

# 검댕 지도
func _h_sootmap_on_floor_enter(ctx, _ev):
	ctx.state.done = false

func _h_sootmap_on_blast_mine(ctx, ev):   # 발파 범위(주변 8칸)는 이미 열렸어요. 터진 지뢰에서 두 걸음인 덮인 보물 칸 하나에 O
	var f = ctx.floor()
	if J.t(ctx.state.get("done")) or f == null: return
	var list: Array = f.cells.filter(func(c): return c.cover != "open" and J.eq(c.haz, "treasure") and not J.t(c.get("removed")) and not J.eq(c.get("mark"), 2) and not J.t(c.get("faded")) and J.eq(cheb(c.x, c.y, ev.x, ev.y), 2))
	if list.size() == 0: return
	var r: Callable = J.rngFrom(J.hashSeed([ctx.run.seed, ctx.run.day, f.depth, ev.y * CONFIG.W + ev.x, 0x534f4f54]))
	var c = list[floori(r.call() * list.size())]
	c.mark = 2; c.givenX = false; ctx.state.done = true
	ctx.run.fx.append({"t": "probe", "x": c.x, "y": c.y}); ctx.proc("보물 칸에 O")

# 배짱 표
func _h_nervemark_on_hit(ctx, _ev):   # 곡괭이를 대기 직전 판(sureCells: 안전등과 같은 셈)
	ctx.state.gut = sureCells(ctx.run).size() == 0

func _h_nervemark_on_mark_hit(ctx, ev):
	var g = ctx.state.get("gut"); ctx.state.gut = false
	if J.t(g) and J.eq(ev.get("content"), "treasure"):
		ev.streakStep += 1; ctx.proc("콤보 +2")

# 안전등
func _u_countlamp_iconNow(run):
	var d = run.get("d")
	return "lanternOff" if (d != null and d.get("floor") != null and J.eq(run.phase, "mine") and sureCells(run).size() == 0) else "lantern"

# 보물 저울
func _u_scale_left(run):
	var d = run.get("d")
	var s = run.toolState.get("scale")
	if d != null and d.get("floor") != null:
		return 0 if (s != null and J.eq(s.get("floor"), d.floorIdx)) else 1
	return null

func _b_scale(ctx):   # 판 위에서만 남은 횟수(0이면 숫자 없이 흐리게)
	var run = ctx.run
	return TOOL_BY_ID["scale"].left.call(run) if J.eq(run.phase, "mine") else ""

func _u_scale_use(ctx, c):
	var S = scaleSplit(ctx.floor(), c); c.scaled = true; ctx.state.floor = ctx.run.d.floorIdx
	return {"ok": true, "split": S, "label": "지뢰 " + J.str_(S.m) + " · 보물 " + J.str_(S.t),
		"msg": "보물 저울: 이 숫자는 지뢰 " + J.str_(S.m) + "개와 보물 " + J.str_(S.t) + "개입니다" + ((". 큰 덩이 " + J.str_(S.k) + "칸도 셉니다") if J.t(S.k) else "") + "."}

# 수맥 추
func _u_dowse_left(run):
	var s = run.toolState.get("dowse")
	var d = run.get("d")
	if d != null and d.get("floor") != null:
		return 0 if (s != null and J.t(s.get("used"))) else 1
	return null

func _b_dowse(ctx):   # 판 위에서만 남은 횟수
	var run = ctx.run
	return TOOL_BY_ID["dowse"].left.call(run) if J.eq(run.phase, "mine") else ""

func _u_dowse_use(ctx, c):
	var f = ctx.floor()
	var n = dowseCount(f, c.x, c.y)
	f.dowse = {"x": c.x, "y": c.y}; ctx.state.used = true
	return {"ok": true, "n": n, "label": "보물 " + J.str_(n) + "개", "msg": "수맥 추: 주변 5×5 안에 보물이 " + J.str_(n) + "개 묻혀 있습니다."}

# 짝 눈
func _h_paireye_on_treasure(ctx, ev):   # 짝 광맥: 짝은 하나뿐. 그 칸이 열릴 때까지 반짝여요
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "pair"): return
	var L: Array = orthN(f, ev.x, ev.y).filter(func(n): return J.eq(n.haz, "treasure") and not J.t(n.get("removed")) and n.cover != "open")
	var m = J.g(L, 0)
	if m == null: return
	m.glint = true; ctx.run.fx.append({"t": "probe", "x": m.x, "y": m.y}); ctx.proc("짝 자리")

# 테두리 금줄
func _h_borderline_on_treasure(ctx, ev):
	var f = ctx.floor()
	if J.t(ev.chunk) or J.t(ev.tool) or f == null or not J.eq(f.rule, "border"): return
	ev.base += ctx.tool.bonus; ctx.proc("테두리 +" + J.str_(ctx.tool.bonus))

# 눈금 자
func _u_tallyrule_rowDone(ctx, y):   # 그 줄에 남은 보물이 0이 되면 한 번(층마다 줄마다)
	var f = ctx.floor()
	if f == null or not J.eq(f.rule, "tally") or tallyRow(f, y) > 0: return
	var k: String = J.str_(ctx.run.d.floorIdx) + ":" + J.str_(y)
	if ctx.state.get("rows") == null: ctx.state.rows = {}
	if J.t(ctx.state.rows.get(k)): return
	ctx.state.rows[k] = 1; ctx.addCandle(ctx.tool.rowCandle, "한 줄 완성")

func _h_tallyrule_on_treasure(ctx, ev):
	if not J.t(ev.chunk) and not J.t(ev.tool): ctx.tool.rowDone.call(ctx, ev.y)

func _h_tallyrule_on_break(ctx, ev):   # 옛 연장함 칸도 보물로 쳐요
	if J.eq(ev.get("content"), "treasure"): ctx.tool.rowDone.call(ctx, ev.y)

# 지뢰 짝 장부
func _h_minepairbook_on_blast_mine(ctx, ev):   # 같은 발파에서 짝의 둘째가 터질 때 그 자리에 금 알갱이 하나(콤보 안 오름)
	var f = ctx.floor()
	if f == null or not J.eq(f.rule, "minepair"): return
	var b = ctx.run.d.stats.blasts
	if not J.eq(ctx.state.get("blast"), b):
		ctx.state.blast = b; ctx.state["set"] = {}   # JS와 달리: 키 "set"은 Dictionary.set 메서드와 겹쳐 [] 로
	ctx.state["set"][J.k(ev.y * CONFIG.W + ev.x)] = 1
	var st: Dictionary = ctx.state["set"]
	if orthN(f, ev.x, ev.y).any(func(n): return J.eq(n.haz, "mine") and J.t(st.get(J.k(idx(n))))):
		ctx.treasure(ev.x, ev.y, CONFIG.treasureValue[J.k(1)], "지뢰 짝", {"noStreak": true})

# 광맥 수집가
func _b_veincollector(ctx):   # 쌓기: 오늘 들어간 광맥 가짓수
	var run = ctx.run
	var s = run.toolState.get("veincollector")
	if J.eq(run.phase, "mine"):
		return s.rules.size() if (s != null and s.get("rules") != null) else 0
	return ""

func _h_veincollector_on_floor_enter(ctx, ev):
	var s = ctx.state
	if s.get("rules") == null: s.rules = []
	if J.indexOf(s.rules, ev.rule) >= 0: return
	s.rules.append(ev.rule)
	ctx.proc("광맥 " + J.str_(s.rules.size()) + "가지 · 보물 값 +" + J.str_(J.round_(s.rules.size() * ctx.tool.per * 100)) + "%")

func _h_veincollector_on_treasure(ctx, ev):   # 큰 덩이는 빼고(큰 덩이 정이 따로)
	var rules = ctx.state.get("rules")
	var n: int = rules.size() if rules != null else 0
	if J.t(ev.chunk) or J.t(ev.tool) or n == 0: return
	ev.bonus += n * ctx.tool.per

# 보석상 돋보기
func _h_jewelglass_on_treasure(ctx, ev):
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.scorch) or not J.eq(ev.tier, 2): return
	ev.streakStep += 1; ctx.proc("청록 보석 콤보 +1")

# 금잔 받침
func _h_gobletstand_on_treasure(ctx, ev):   # 오름은 그날 상한에서 멈춰요
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.scorch) or not J.eq(ev.tier, 3): return
	ev.streakStep += CONFIG.streakLadder.size(); ctx.proc("콤보 끝까지")

# 큰 덩이 정
func _h_chunkchisel_on_treasure(ctx, ev):
	if not J.t(ev.chunk): return
	ev.bonus += ctx.tool.bonus; ctx.proc("큰 덩이 +50%")

# 다림줄
func _h_plumbline_on_treasure(ctx, ev):   # 양옆 줄의 덮인 지뢰에 늘 맞는 X(바랜 X처럼 지워지지 않음). 이미 그은 X는 그대로
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "cols"): return
	var n := 0
	for x in [ev.x - 1, ev.x + 1]:   # JS forEach 대신 반복문(n을 바깥에서 셈)
		for y in range(CONFIG.H):
			var c = cellAt(f, x, y)
			if c == null or c.cover == "open" or not J.eq(c.haz, "mine") or J.t(c.get("removed")) or J.eq(c.get("mark"), 1): continue
			c.mark = 1; c.faded = 1; c.givenX = true; n += 1; ctx.run.fx.append({"t": "probe", "x": c.x, "y": c.y})
	if n != 0: ctx.proc("양옆 줄 X " + J.str_(n) + "개")

# 엇갈린 곡괭이
func _h_crosspick_on_floor_enter(ctx, _ev):
	ctx.state.last = -1

func _h_crosspick_on_treasure(ctx, ev):   # 바로 앞에 캔 보물이 이 보물의 대각선 짝이면(f.diagPairs)
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "diag"): return
	var me = ev.y * CONFIG.W + ev.x
	var last = ctx.state.get("last")
	ctx.state.last = me
	if last == null or last < 0 or J.t(ev.scorch): return
	var pairs = f.get("diagPairs")
	if pairs == null: pairs = []
	if pairs.any(func(p): return (J.eq(p[0], me) and J.eq(p[1], last)) or (J.eq(p[1], me) and J.eq(p[0], last))):
		ev.streakStep += 1; ctx.state.last = -1; ctx.proc("대각선 짝 콤보 +1")

# 무리 자루
func _h_triosack_on_treasure(ctx, ev):   # 무리 셋(f.groups)이 모두 캐졌으면(녹은 것은 빼고) 지금 것이 셋째
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "trio"): return
	var me = ev.y * CONFIG.W + ev.x
	var groups = f.get("groups")
	if groups == null: groups = []
	var g = J.g(groups.filter(func(G): return J.indexOf(G, me) >= 0), 0)
	if g == null: return
	var all := true   # JS g.every(...)
	for i in g:
		var c = f.cells[int(i)]
		if not (J.t(c.get("removed")) and not J.t(c.get("melted"))):
			all = false; break
	if all:
		ev.base += ctx.tool.bonus; ctx.proc("무리 셋째 +" + J.str_(ctx.tool.bonus))

# 띠 부적
func _h_bandcharm_on_treasure(ctx, ev):
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.tool) or J.t(ev.scorch) or f == null or not J.eq(f.rule, "band"): return
	ev.streakStep += 2; ctx.proc("금 띠 콤보 +2")

# 외톨이 보물함
func _h_lonechest_on_treasure(ctx, ev):
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.tool) or f == null or not J.eq(f.rule, "lonely"): return
	ev.mul = J.or2(ev.get("mul"), 1) * 2; ctx.proc("외톨이 ×2")

# 세로줄 장부
func _h_colsledger_on_treasure(ctx, ev):
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.tool) or f == null or not J.eq(f.rule, "cols") or f.get("treasureCols") == null or J.indexOf(f.treasureCols, ev.x) < 0: return
	for y in range(CONFIG.H):   # 그 줄에 남은 보물이 없을 때
		var q = ctx.cell(ev.x, y)
		if q != null and J.eq(q.haz, "treasure") and not J.t(q.get("removed")) and not (J.eq(q.x, ev.x) and J.eq(q.y, ev.y)): return
	ev.mul = J.or2(ev.get("mul"), 1) * 3; ctx.proc("세로줄 완성 ×3")

# ==== 깊이·하루·금고·칸 (reviews/23 3.7~3.8) ====

# 계단 표
func _b_stairchart(ctx):   # 세 번째까지 남은 셈(0이면 안 붙음)
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("stairchart") if TR != null else null
	if s == null: return ""
	var n = s.get("n")
	if n == null: return ""   # JS: undefined % 3 은 NaN(거짓)
	return J.mod(n, 3) if J.t(J.mod(n, 3)) else ""

func _h_stairchart_on_descend_cost(ctx, ev):
	if J.mod(J.or2(ctx.keep.get("n"), 0) + 1, 3) == 0:
		ev.cost = 0
		if not J.t(ev.get("preview")): ctx.proc("세 번째 계단")

func _h_stairchart_on_descend(ctx, _ev):
	ctx.keep.n = J.or2(ctx.keep.get("n"), 0) + 1

# 깊은 주머니
func _b_deeppocket(ctx):
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("deeppocket") if TR != null else null
	return s.sum if (s != null and J.t(s.get("sum"))) else ""

func _h_deeppocket_on_descend(ctx, _ev):
	var n = CONFIG.deepPocket
	ctx.addVault(n, "깊은 주머니"); ctx.keep.sum = J.or2(ctx.keep.get("sum"), 0) + n; ctx.proc("금고 +" + J.str_(n))

# 심층 곡괭이
func _h_deeppick_on_treasure(ctx, ev):
	var f = ctx.floor()
	if J.t(ev.chunk) or J.t(ev.tool) or f == null or f.depth < 4: return
	ev.bonus += 0.25; ctx.proc("깊은 층 +25%")

# 광차
func _h_minecart_on_treasure(ctx, ev):
	var f = ctx.floor()
	if f == null or f.depth > 2 or J.t(ev.get("vault")): return
	ev.vault = CONFIG.cartRate; ctx.proc("바로 금고")

# 곽 씨 표식
func _b_kwakmark(ctx):
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("kwakmark") if TR != null else null
	if s != null and s.get("drop") != null and s.drop.day >= run.day: return "B" + J.str_(s.drop.depth)
	return ""

func _h_kwakmark_on_night(ctx, ev):
	if J.eq(ev.get("reason"), "collapse") and ev.lost > 0: ctx.keep.drop = {"day": ctx.run.day + 1, "depth": ev.depth, "n": ev.lost}

func _h_kwakmark_on_floor_enter(ctx, ev):
	var p = ctx.keep.get("drop")
	if p == null: return
	if p.day < ctx.run.day:
		ctx.keep.drop = null; return
	if not J.eq(p.day, ctx.run.day) or not J.eq(ev.depth, p.depth): return
	var n: int = floori(p.n * CONFIG.kwakMarkBack); ctx.keep.drop = null
	if n > 0:
		ctx.addPocket(n, "kwak"); ctx.proc("되찾은 돈 +" + J.str_(n)); ctx.log(J.replace1(TEXT.vaultTools.kwakBack, "{n}", fmt(n)), "good")

# 금 이빨
func _h_goldtooth_on_treasure(ctx, ev):
	if J.t(ev.chunk) or J.t(ev.tool) or not J.t(ev.tier): return
	ev.flat += CONFIG.goldTooth.add

func _h_goldtooth_on_hurt(ctx, _ev):
	var d = ctx.run.d
	var n: int = floori(d.pocket * CONFIG.goldTooth.loss + 1e-6)
	if n <= 0: return
	ctx.addPocket(-n, "tooth"); ctx.proc("주머니 -" + J.str_(n)); ctx.log(J.replace1(TEXT.vaultTools.toothLoss, "{n}", fmt(n)), "bad")

# 이자 장부
func _b_interest(ctx):
	var run = ctx.run
	return min(CONFIG.interest.max, floori(max(0, run.cash) / 100.0) * CONFIG.interest.per)

func _h_interest_on_night(ctx, _ev):
	var n = min(CONFIG.interest.max, floori(max(0, ctx.run.cash) / 100.0) * CONFIG.interest.per)
	if n > 0: ctx.addVault(n, "이자 장부")

# 저금 단지
func _b_piggy(ctx):
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("piggy") if TR != null else null
	return "+" + J.str_(s.grow) if (s != null and J.t(s.get("grow"))) else ""

func _h_piggy_on_night(ctx, _ev):   # 본뜬 연장이 베껴도 단지 하나의 값이 올라요
	var s = ctx.run.toolRun.get("piggy")
	if s == null:   # JS: ctx.run.toolRun.piggy || (ctx.run.toolRun.piggy = {}) — {}는 JS에서 참
		s = {}; ctx.run.toolRun["piggy"] = s
	s.grow = J.or2(s.get("grow"), 0) + CONFIG.piggyGrow

# 빈 칸 부적
func _b_emptycharm(ctx):
	var run = ctx.run
	return J.str_(emptySlots(run) * 15) + "%"

func _h_emptycharm_on_treasure(ctx, ev):
	if J.t(ev.chunk) or J.t(ev.tool): return
	var n = emptySlots(ctx.run)
	if n > 0:
		ev.bonus += n * CONFIG.emptyCharm; ctx.proc("빈 칸 " + J.str_(n) + " · +" + J.str_(J.round_(n * CONFIG.emptyCharm * 100)) + "%")

# 한 벌 연장
func _b_fullset(ctx):
	var run = ctx.run
	return J.str_(run.owned.size() * 4) + "%"

func _h_fullset_on_treasure(ctx, ev):
	if J.t(ev.chunk) or J.t(ev.tool): return
	var n: int = ctx.run.owned.size()
	ev.bonus += n * CONFIG.fullSet; ctx.proc("도구 " + J.str_(n) + " · +" + J.str_(J.round_(n * CONFIG.fullSet * 100)) + "%")

# ==== 소모품 도구 (reviews/23 3.10) ====

# 약초 주머니
func _h_herbbag_on_day_end(ctx, _ev):
	var d = ctx.run.get("d")
	if d != null and not J.t(d.stats.mines): ctx.addConsumable("bandage", 1, "지뢰 없는 하루")

# 심지 가위
func _h_wickshears_on_day_end(ctx, ev):
	var d = ctx.run.get("d")
	var n: int = floori(d.candle / 5.0) if d != null else 0
	if J.eq(ev.get("reason"), "return") and n > 0: ctx.addConsumable("stub", n, "남은 촛불 " + J.str_(d.candle))

# 옛 갱도 지도첩
func _h_atlas_on_floor_enter(ctx, ev):
	var d = ctx.run.get("d")
	if J.t(ev.get("newDeep")) and ev.depth >= 5 and d != null and not J.t(d.stats.mines): ctx.addConsumable("mapscrap", 1, "지하 " + J.str_(ev.depth) + "층 처음")

# 성냥 다발
func _h_matchbundle_on_consumable_use(ctx, ev):
	if not J.eq(ev.id, "matchstick") or ctx.consumableCount("matchstick") < 3: return
	var cid = J.or2(ctx.run.get("char"), "miner")
	var ch = J.g(CHARACTERS.filter(func(c): return J.eq(c.id, cid)), 0)
	if ch != null and J.t(ch.get("xSkill")): return   # 지뢰를 터뜨리지 않는 X 칸 동작(목수, 화약 장수)에는 넓힐 주변이 없어요
	ev.n = 3; ev.radius = 2; ctx.proc("성냥 셋 · 주변 5×5")

# 보따리
func _h_bundle_on_treasure(ctx, ev):
	var L = ctx.run.get("consumables")
	if L == null: L = []
	var n = 0
	for e in L: n = n + e.n
	if n > 0: ev.bonus += 0.02 * n

# 부지런한 손
func _h_busyhand_on_consumable_used(ctx, _ev):
	ctx.streakUpBy(1, "소모품 · 콤보 +1")

# 응급 매듭
func _h_firstknot_on_consumable_check(ctx, ev):   # 체력이 가득해도 붕대를 쓸 수 있어요
	var d = ctx.run.get("d")
	if J.eq(ev.id, "bandage") and d != null and d.hp >= d.hpMax: ev.refuse = ""

func _h_firstknot_on_consumable_used(ctx, ev):
	var res = ev.get("result")
	if J.eq(ev.id, "bandage") and res != null and J.eq(res.get("hp"), 0): ctx.streakUpBy(2, "체력 가득 · 콤보 +2")

# 찢은 소매
func _h_tornsleeve_on_mine(ctx, _ev):   # 피해 전 체력. 피해 뒤(on_break)에 1이 됐는지 봐요
	var d = ctx.run.get("d")
	ctx.state.hp0 = d.hp if d != null else null

func _h_tornsleeve_on_break(ctx, ev):
	if not J.eq(ev.get("content"), "mine") or ctx.state.get("hp0") == null: return
	var h0 = ctx.state.hp0; ctx.state.hp0 = null
	if not J.t(ctx.state.get("done")) and h0 > 1 and J.eq(ctx.run.d.hp, 1):
		ctx.state.done = true; ctx.addConsumable("bandage", 1, "체력 1")

# 초 동강 통
func _h_stubjar_on_floor_leave(ctx, _ev):   # 녹거나 묻힌 보물이 있으면 '모두 캔' 것이 아니에요. 옛 연장함·큰 덩이도 보물로 쳐요
	var d = ctx.run.get("d")
	var f = d.get("floor") if d != null else null
	if f == null: return
	var T: Array = f.cells.filter(func(c): return J.eq(c.haz, "treasure") or J.eq(c.haz, "chunk"))
	if T.size() > 0 and T.all(func(c): return J.t(c.get("removed")) and not J.t(c.get("melted"))): ctx.addConsumable("stub", 1, "보물 다 캔 층")

# 알뜰 주머니
func _h_goblinbag_on_shop_open(ctx, _ev):   # 수가 같으면 칸에서 앞에 있는 것
	var C = ctx.run.get("consumables")
	if C == null: C = []
	var L: Array = C.filter(func(e): return not J.eq(e.id, "mapscrap") and e.n > 0)
	if L.size() == 0: return
	var best = L[0]
	for e in L:
		if e.n > best.n: best = e
	ctx.addConsumable(best.id, 1, "밤")

# 잡동사니 상자
func _h_junkbox_on_treasure(ctx, ev):
	var C = ctx.run.get("consumables")
	if C == null: C = []
	if C.filter(func(e): return e.n > 0).size() >= 3: ev.bonus += 0.2

# 바람막이
func _h_windguard_on_consumable_use(ctx, ev):
	var d = ctx.run.get("d")
	if J.eq(ev.id, "stub") and d != null and d.candle <= 5:
		ev.candle = J.or2(ev.get("candle"), 0) * 2; ctx.proc("몽당초 촛불 두 배")

# 곽 씨 성냥갑
func _h_kwakbox_on_consumable_used(ctx, ev):
	var d = ctx.run.get("d")
	var res = ev.get("result")
	if not J.eq(ev.id, "matchstick") or d == null or res == null: return
	var mines = res.get("mines")
	if not (mines != null and mines >= 2) or J.eq(ctx.state.get("floor"), d.floorIdx): return   # JS: !(undefined >= 2) 는 참
	ctx.state.floor = d.floorIdx   # 이 층에서는 한 번 돌려받았어요
	ctx.addConsumable("matchstick", 1, "지뢰 둘 이상")

# 바랜 도화선
func _h_fadedfuse_on_ignite_cost(ctx, ev):
	if J.t(ev.faded) and ev.cost > 0:
		ev.cost = 0; ctx.proc("바랜 X · 촛불 0")

# ==== 합친 도구 ====

# 막장 왕관
func _h_deadcrown_on_treasure(ctx, ev):
	var d = ctx.run.get("d")
	if d != null and J.eq(d.hp, 1) and not J.t(ev.scorch): ctx.addCandle(1, "체력 1")

# ==== v2.1에서 되살린 도구 ====

# 연쇄 장부
func _h_ledger_on_chain_open(ctx, ev):
	if not J.t(ev.floorStart) and ev.count >= 15: ctx.addCandle(3, "한 번에 " + J.str_(ev.count) + "칸")

# 선광 체
func _b_moonsieve(ctx):
	var ch = ctx.state.get("charge")
	return ch * 10 if J.t(ch) else ""

func _h_moonsieve_on_day_start(ctx, _ev):
	ctx.state.charge = 0; ctx.state.acc = 0

func _h_moonsieve_on_chain_open(ctx, ev):
	if J.t(ev.floorStart): return
	var before: int = floori(J.or2(ctx.state.get("acc"), 0) / 10.0)
	ctx.state.acc = J.or2(ctx.state.get("acc"), 0) + ev.count
	var add: int = floori(ctx.state.acc / 10.0) - before
	if add > 0:
		ctx.state.charge = min(10, J.or2(ctx.state.get("charge"), 0) + add); ctx.proc("다음 보물 +" + J.str_(ctx.state.charge * 10) + "%")

func _h_moonsieve_on_treasure(ctx, ev):
	var ch = ctx.state.get("charge")
	if ch != null and ch > 0:   # JS: undefined > 0 은 거짓
		ev.bonus += ch * 0.1; ctx.state.charge = 0; ctx.proc("보물 값 +" + J.str_(J.round_(ev.bonus * 100)) + "%")

# 현장 검수표
func _h_sheet_on_floor_leave(ctx, ev):
	if J.eq(CONFIG.preset, "v22"):   # v2.2: 계단이나 올라가기로 떠날 때. 손으로 그은 X만(바랜 X, 도구가 그은 X는 빼요). 채점한 X(f.xjOk) + 아직 덮인 X
		if not J.eq(ev.get("reason"), "descend") and not J.eq(ev.get("reason"), "return"): return
		var g = ctx.floor()
		var gok = J.or2(g.get("xjOk"), 0)
		var gbad = J.or2(g.get("xjBad"), 0)
		for c in g.cells:
			if c.cover != "open" and J.eq(c.get("mark"), 1) and not J.t(c.get("givenX")):
				if J.eq(c.haz, "mine"): gok += 1
				else: gbad += 1
		if J.t(gok) and not J.t(gbad): ctx.addCandle(min(CONFIG.sheetCap, gok), "X " + J.str_(gok) + "개 모두 적중")
		elif J.t(gbad): ctx.proc("틀린 X " + J.str_(gbad) + "개")
		return
	if not J.eq(ev.get("reason"), "descend"): return
	var f = ctx.floor()
	var ok = J.or2(f.get("xOk"), 0)
	var bad = J.or2(f.get("xBad"), 0)
	for c in f.cells:
		if c.cover != "open" and J.eq(c.get("mark"), 1):
			if J.eq(c.haz, "mine"): ok += 1
			else: bad += 1
	if J.t(ok) and not J.t(bad): ctx.addCandle(min(CONFIG.sheetCap, ok), "X " + J.str_(ok) + "개 모두 적중")
	elif J.t(bad): ctx.proc("틀린 X " + J.str_(bad) + "개")
