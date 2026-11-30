# ---- core.js 1222~1974: 모듈 변수, 기본 도우미, 캐릭터, 이벤트·도구, 콤보, 판 생성, 추리. JS를 한 줄씩 옮겼어요(godot/PORTING.md) ----
# 주의: 멤버 log 는 GDScript 내장 log()와 이름이 겹쳐요. 이 클래스 안에서는 꼭 self.log(run, ...)로 불러요.

const ToolCtxScript = preload("res://core/tool_ctx.gd")   # JS와 달리: class_name 캐시 없이도 되게 preload

var W: int = 0
var H: int = 0
var N: int = 0
var DIRS := [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
var ORTH := [[0, -1], [-1, 0], [1, 0], [0, 1]]
var DIAG := [[-1, -1], [1, -1], [-1, 1], [1, 1]]
var TROMINO := [[[0, 0], [1, 0], [2, 0]], [[0, 0], [0, 1], [0, 2]], [[0, 0], [1, 0], [0, 1]], [[0, 0], [1, 0], [1, 1]], [[0, 0], [0, 1], [1, 1]], [[1, 0], [0, 1], [1, 1]]]   # 무리 광맥의 셋 묶음: 일자 둘, ㄱ자 넷
var TOOL_BY_ID := {}
var KEEP_BY_ID := {}
var CHAR_BY_ID := {}
var ORDER_BY_ID := {}
var GANG_BY_ID := {}
# 시드 코드: 헷갈리는 글자(0 O 1 I L U)를 뺀 30글자 6자리(30^6 = 7억 2,900만 가지)
var SEED_ABC := "23456789ABCDEFGHJKMNPQRSTVWXYZ"
var SEED_MAX := 729000000
var V21_ORDER := ["gloves", "lens", "lastcard", "fuse", "refiner", "sieve", "ledger", "moonsieve", "wedge", "betchalk", "sheet", "tongs", "powder", "match"]   # v2.1 목록 순서(상점 뽑기가 v2.1과 같게)
var _c1_fmtRe: RegEx
var _c1_seedCodeRe: RegEx
var _c1_seedDigitRe: RegEx
var _c1_seedStripRe: RegEx

func _initC1() -> void:
	W = CONFIG.W
	H = CONFIG.H
	N = W * H
	TOOL_BY_ID = {}
	for t in TOOLS: TOOL_BY_ID[t.id] = t
	KEEP_BY_ID = {}
	for k in KEEPSAKES: KEEP_BY_ID[k.id] = k
	CHAR_BY_ID = {}
	for c in CHARACTERS: CHAR_BY_ID[c.id] = c
	ORDER_BY_ID = {}
	for o in ORDERS: ORDER_BY_ID[o.id] = o
	GANG_BY_ID = {}
	for g in GANG: GANG_BY_ID[g.id] = g
	_c1_fmtRe = RegEx.create_from_string("\\B(?=(\\d{3})+(?!\\d))")
	_c1_seedCodeRe = RegEx.create_from_string("^[23456789ABCDEFGHJKMNPQRSTVWXYZ]{6,7}$")
	_c1_seedDigitRe = RegEx.create_from_string("^\\d{1,10}$")
	_c1_seedStripRe = RegEx.create_from_string("[-\\s]")

# 유물 + 능력치를 바꾸는 도구(R129). 본뜬 연장은 오른쪽 도구의 수치를 한 번 더(칸 수는 자리 순서에 따라 바뀌지 않게 빼요)
func keepSum(run, key):
	var mt = mimicTarget(run) if key != "consSlotFree" else null
	var a = 0
	for id in J.or2(run.get("keeps"), []): a = a + J.or2(KEEP_BY_ID[id].get(key), 0)
	var b = 0
	for id in J.or2(run.get("owned"), []):
		var t = TOOL_BY_ID.get(id)
		b = b + J.or2(t.get(key) if t != null else null, 0)
	return a + b + (J.or2(TOOL_BY_ID[mt].get(key), 0) if mt != null else 0)

# 본뜬 연장: run.owned에서 바로 오른쪽 도구. 소모품 칸이나 빈 칸이면 없음
func mimicTarget(run):
	var o = J.or2(run.get("owned"), [])
	var k = o.find("mimic")
	var t = J.g(o, k + 1) if k >= 0 else null
	return t if J.t(t) and TOOL_BY_ID.has(t) else null

func mimicHas(run, id) -> bool:
	var mt = mimicTarget(run)
	if mt == null: return false
	return mt == id or J.indexOf(J.or2(TOOL_BY_ID[mt].get("fusion"), []), id) >= 0

func consHoard(run, stat):   # 모아 두는 도구: 가진 소모품 수를 능력치로 바꿔요
	var a = 0
	for id in J.or2(run.get("owned"), []):
		var tt = TOOL_BY_ID.get(id)
		var h = tt.get("hoard") if tt != null else null
		if J.t(h) and h.stat == stat: a = a + floori(consumableCount(run, h.cons) / float(h.per))
	return a

func keepWith(run, key):
	var id = null
	for k in J.or2(run.get("keeps"), []):
		if KEEP_BY_ID[k].get(key) != null:
			id = k
			break
	return KEEP_BY_ID[id] if J.t(id) else null

# ---------- 캐릭터와 스킬 ----------
func CHAR_IDS_OK(id):
	return id if J.t(id) and J.t(CHAR_BY_ID.get(id)) else null

func charOf(run):
	return J.or2(CHAR_BY_ID.get(J.or2(run.get("char") if J.t(run) else null, "miner")), CHAR_BY_ID.miner)

func innate(run):
	return J.or2(charOf(run).get("innate"), [])

func rngFrom(seed) -> Callable:
	return J.rngFrom(seed)

func hashSeed(args) -> int:   # JS와 달리: 가변 인자 대신 배열 하나(J.hashSeed와 같게)
	return J.hashSeed(args if typeof(args) == TYPE_ARRAY else [args])

func seedCode(n) -> String:
	var v := J.u32(n)
	var len_ := 6 if v < SEED_MAX else 7
	var s := ""
	for i in len_:
		s = SEED_ABC[v % 30] + s
		v = floori(v / 30.0)
	return s.substr(0, 3) + "-" + s.substr(3)

func parseSeed(text):   # 코드 꼴이면 풀고, 숫자면 그대로, 아니면 글을 해시해요. 비우면 null
	var t := J.str_("" if text == null else text).strip_edges()
	if t == "": return null
	var u := _c1_seedStripRe.sub(t.to_upper(), "", true)
	if _c1_seedCodeRe.search(u) != null:
		var v := 0
		for i in u.length(): v = v * 30 + SEED_ABC.find(u[i])
		if v <= 0xffffffff: return J.u32(v)
	if _c1_seedDigitRe.search(t) != null and t.to_int() <= 0xffffffff: return J.u32(t.to_int())
	var h := J.u32(2166136261)
	var buf := t.to_utf16_buffer()   # JS charCodeAt 은 UTF-16 단위
	var k := 0
	while k + 1 < buf.size():
		var code := buf[k] | (buf[k + 1] << 8)
		h = J.bxor(h, code)
		h = J.u32(J.imul(h, 16777619))
		k += 2
	return h % SEED_MAX

func randomSeed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) % SEED_MAX

func shuffle(a, rng: Callable):
	var i: int = a.size() - 1
	while i > 0:
		var j := floori(rng.call() * (i + 1))
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
		i -= 1
	return a

func pick(a, rng: Callable):
	return J.g(a, floori(rng.call() * a.size()))

func weightedIdx(rng: Callable, arr) -> int:
	var tot = 0
	for i in arr.size(): tot += arr[i]
	var r = rng.call() * tot
	for i in arr.size():
		r -= arr[i]
		if r < 0: return i
	return 0

func inB(x, y) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H

func cheb(ax, ay, bx, by):
	return max(abs(ax - bx), abs(ay - by))

func cellAt(f, x, y):
	return f.cells[y * W + x] if inB(x, y) else null

func idx(c) -> int:
	return c.y * W + c.x

func neighbors(f, x, y) -> Array:
	var out := []
	for i in 8:
		var c = cellAt(f, x + DIRS[i][0], y + DIRS[i][1])
		if c != null: out.append(c)
	return out

func orthN(f, x, y) -> Array:
	var out := []
	for i in 4:
		var c = cellAt(f, x + ORTH[i][0], y + ORTH[i][1])
		if c != null: out.append(c)
	return out

func diagN(f, x, y) -> Array:
	var out := []
	for i in 4:
		var c = cellAt(f, x + DIAG[i][0], y + DIAG[i][1])
		if c != null: out.append(c)
	return out

# 새 광맥의 보물 수 맞춤(01 9.4): 세로줄은 6개 이상, 대각선은 짝수, 무리는 3의 배수로 올림
func veinCount(rule, t):
	if rule == "cols": return max(6, t)
	if rule == "diag": return t + 1 if J.mod(t, 2) != 0 else t
	if rule == "trio": return max(3, ceili(t / 3.0) * 3)
	return t

func liveHaz(c) -> bool:
	return J.t(c.haz) and not J.t(c.removed)

func numAt(f, c) -> int:
	var n := 0
	var nb := neighbors(f, c.x, c.y)
	for i in nb.size():
		if liveHaz(nb[i]): n += 1
	return n

func covered(c) -> bool:
	return c.cover != "open"

func treasureNear(f, c) -> bool:
	for n in neighbors(f, c.x, c.y):
		if liveHaz(n) and n.haz == "treasure": return true
	return false

func josa(w, withB, noB):   # 받침에 맞는 조사(을/를, 과/와)
	var s := J.str_(w)
	var c := s.unicode_at(s.length() - 1) if s.length() > 0 else -1
	return s + (withB if (c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0) else noB)

func fmt(n) -> String:
	return _c1_fmtRe.sub(J.str_(J.round_(n)), ",", true)

func isBorder(x, y) -> bool:
	return x < 2 or y < 2 or x >= W - 2 or y >= H - 2

func gang(run, id) -> bool:
	return J.t(run.get("gang")) and J.eq(run.gang.get("id"), id)

func mut(run, id) -> bool:
	var d = run.get("d")
	return J.t(d) and J.t(d.get("mutations")) and J.indexOf(d.mutations, id) >= 0

func twinDay(run) -> bool:
	return mut(run, "twin") or gang(run, "twin")

func owns(run, id) -> bool:   # 캐릭터가 몸에 지닌 도구, 합친 도구의 재료도 가진 것으로 쳐요
	if J.indexOf(run.owned, id) >= 0 or J.indexOf(innate(run), id) >= 0: return true
	for i in run.owned.size():
		var t = TOOL_BY_ID.get(run.owned[i])
		if t != null and J.t(t.get("fusion")) and J.indexOf(t.fusion, id) >= 0: return true
	return false

func slotsOf(run):   # 넓은 연장 띠: +2칸
	return CONFIG.shop.passiveSlots + (CONFIG.relic.beltSlots if owns(run, "belt") else 0)

func stage(run):
	var S = CONFIG.stages
	return S[mini(int(J.or2(run.get("stamps"), 0)), S.size() - 1)]

func feat(k):
	return CONFIG.features.get(k)

func pays(run):
	return J.or2(run.get("payments") if J.t(run) else null, CONFIG.payments)

func is5(run) -> bool:
	return pays(run).size() >= 5

func stampNames(run):
	if not is5(run): return TEXT.stampName
	var out = TEXT.stampName5.duplicate()
	for i in range(5, pays(run).size()): out.append(J.str_(TEXT.endless.name) + " " + J.str_(i - 4))
	return out

func payText(run, i):   # 끝없는 도장(6번째부터)은 따로
	if i > 5: return TEXT.endless
	return (TEXT.pay5 if is5(run) else TEXT.pay)[J.k(i)]   # JS와 달리: 숫자 키는 글자로

func cellRes(c):   # 자갈: 'cell' 칸마다 / 'chain' 큰 와르르만(endAct)
	return c.res if feat("gravel") == "cell" else 0

func toolPool(run = null):
	if CONFIG.toolSet == "21": return V21_ORDER.map(func(id): return TOOL_BY_ID.get(id))
	var lim = null   # 단계가 없거나 다 열린 판은 모두
	if J.t(run) and J.t(feat("toolStages")) and run.get("poolStage") != null and run.poolStage < CONFIG.toolStages.size() - 1: lim = run.poolStage
	# 합친 도구는 진열·선물·연장함에 안 나와요
	return TOOLS.filter(func(t): return (not J.t(t.get("sets")) or J.indexOf(t.sets, CONFIG.toolSet) >= 0) and not J.t(t.get("fusion")) and (lim == null or toolStageOf(t.id) <= lim))

func toolStageOf(id) -> int:   # 표에 없는 도구는 마지막 단계
	var S = J.or2(CONFIG.get("toolStages"), [])
	for i in S.size():
		if J.indexOf(S[i], id) >= 0: return i
	return maxi(0, S.size() - 1)

func poolStageFor(maxStamps):   # 찍어 본 가장 많은 도장 수 → 단계
	return J.num(max(0, min(J.or2(CONFIG.get("toolStages"), []).size() - 1, J.or2(maxStamps, 0))))

func stageCount(k) -> int:
	return toolPool().filter(func(t): return J.eq(toolStageOf(t.id), k)).size()

func gradeMulOf(run):
	return J.or2(J.g(CONFIG.gradeMul, max(0, J.or2(run.get("grade"), 1) - 1)), 1)

func minepairUp():   # 지뢰 짝 광맥이 보물 등급을 올리는 칸 수
	var t = CONFIG.ruleTune.get("minepair") if J.t(CONFIG.get("ruleTune")) else null
	return t.up if J.t(t) and t.get("up") != null else 1

func gradePen(run):
	var r = null
	if CONFIG.preset == "v22" and J.t(CONFIG.get("gradePenalty")): r = CONFIG.gradePenalty.get(J.k(J.or2(run.get("grade"), 1)))
	return J.or2(r, {})

func poolList(run):   # 이 판에 나오는 광맥(등급별로 늘어요)
	if not J.t(CONFIG.get("rulePool")): return null
	var extra = J.or2(CONFIG.gradeRules.get(J.k(J.or2(run.get("grade"), 1))) if CONFIG.preset == "v22" else null, [])
	return J.concat(CONFIG.rulePool, [extra.filter(func(r): return J.indexOf(CONFIG.rulePool, r) < 0)])

# ---------- 이벤트 / 도구 ----------
func log(run, text, kind = null) -> void:
	run.logSeq += 1
	run.log.append({"text": text, "id": run.logSeq, "kind": J.or2(kind, "")})
	if run.log.size() > 60: run.log.pop_front()

func fx(run, e) -> void:
	run.fx.append(e)
	if run.fx.size() > 400: run.fx.pop_front()

func toolCtx(run, tool, key = null):   # key: 본뜬 연장이 베낀 효과는 따로 센다('mimic:' + id)
	key = J.or2(key, tool.id)
	if not J.t(run.toolState.get(key)): run.toolState[key] = {}
	var TR = run.get("toolRun")
	if not J.t(TR):
		TR = {}
		run["toolRun"] = TR
	if not J.t(TR.get(key)): TR[key] = {}
	return ToolCtxScript.new(self, run, tool, key)

func toolBadge(run, id) -> String:   # 도구 그림에 붙는 숫자(쌓기 도구). 없으면 ''
	var t = TOOL_BY_ID.get(id)
	if t == null or t.get("badge") == null: return ""
	var v = t.badge.call(toolCtx(run, t))
	return J.str_(v) if J.t(v) else ""

func emit(run, name, ev):
	run.eventCounts[name] = J.or2(run.eventCounts.get(name), 0) + 1
	var ids := []   # 합친 도구는 재료의 효과도 함께 내요
	var add := func(id):
		if J.indexOf(ids, id) < 0: ids.append(id)
	for id in run.owned:
		var t = TOOL_BY_ID.get(id)
		if t != null and J.t(t.get("fusion")):
			for fid in t.fusion: add.call(fid)
		add.call(id)
	for id in innate(run): add.call(id)
	for i in ids.size():
		var t = TOOL_BY_ID[ids[i]]
		var hs = t.get("hooks")
		if hs != null and hs.get(name) != null: callHook(t, name, toolCtx(run, t), ev)
	var mt = mimicTarget(run)   # 본뜬 연장: 오른쪽 도구(합친 도구면 재료까지)의 훅을 한 번 더, 상태는 따로
	if mt != null:
		var list: Array = J.or2(TOOL_BY_ID[mt].get("fusion"), []).duplicate()
		list.append(mt)
		for cid in list:
			var ct = TOOL_BY_ID[cid]
			var chs = ct.get("hooks")
			if chs != null and chs.get(name) != null: callHook(ct, name, toolCtx(run, ct, "mimic:" + cid), ev)
	return ev

# 금고로 바로 들어가는 돈. 하루 끝 화면에 줄로 남겨요(d.vaultLines)
func vaultAdd(run, n, label) -> void:
	if not (n > 0): return
	run.cash += n
	run.stats.earned += n
	var d = run.get("d")
	if not J.t(d): return
	var L = d.get("vaultLines")
	if not J.t(L):
		L = []
		d["vaultLines"] = L
	var e = null
	for q in L:
		if J.eq(q.label, label):
			e = q
			break
	if e != null: e.n += n
	else: L.append({"label": label, "n": n})
	fx(run, {"t": "vault", "delta": n, "label": label})

# 빈 도구 칸 수(빈 칸 부적은 제 자리도 빈 칸으로 쳐요). 소모품은 칸을 차지해요
func emptySlots(run):
	return max(0, slotsOf(run) - slotsUsed(run)) + (1 if J.indexOf(run.owned, "emptycharm") >= 0 else 0)

# 도구 자리 바꾸기(본뜬 연장의 '오른쪽 칸'). to가 도구 수 이상이면 맨 뒤로
func moveTool(run, from_, to):
	var o = run.owned
	if from_ < 0 or from_ >= o.size() or to < 0 or from_ == to: return {"ok": false}
	if to >= o.size():
		o.append(J.splice(o, from_, 1)[0])
	else:
		var t = o[from_]
		o[from_] = o[to]
		o[to] = t
	primeMimic(run)
	return {"ok": true}

func primeMimic(run) -> void:   # 하루 도중 본뜬 연장이 새 도구를 베끼게 되면, 하루 한 번짜리도 바로 준비
	var mt = mimicTarget(run)
	if mt == null or not J.t(run.get("d")) or run.phase != "mine": return
	var list: Array = J.or2(TOOL_BY_ID[mt].get("fusion"), []).duplicate()
	list.append(mt)
	for cid in list:
		var ct = TOOL_BY_ID[cid]
		var key = "mimic:" + cid
		var hs = ct.get("hooks")
		if J.t(run.toolState.get(key)) or not (hs != null and hs.get("on_day_start") != null): continue
		callHook(ct, "on_day_start", toolCtx(run, ct, key), {})

func addCandle(run, n):
	var d = run.get("d")
	if not J.t(d) or n <= 0: return 0
	d.candle += n
	if J.t(d.get("embersOn")):   # 01 4.4: 남은 불씨는 그대로 보관
		d["embersOn"] = false
		self.log(run, J.replace1(TEXT.ember.relit, "{n}", d.embers))
		fx(run, {"t": "relit"})
	fx(run, {"t": "candle", "delta": n})
	return n

func emberTotal(run):
	return CONFIG.embers + (2 if gang(run, "ember") else 0)

func spendCandle(run, n):
	var d = run.d
	var s = min(d.candle, n)
	d.candle -= s
	if J.t(s): fx(run, {"t": "candle", "delta": -s})
	return s

# ---------- 콤보 ----------
func streakCapIdx(run):   # 상한 = 기본 상한 + 더하는 단계 수
	var d = run.get("d")
	var cap = CONFIG.streakCapIdx + (CONFIG.streakCapPlusHat if owns(run, "crown") else 0) + (CONFIG.streakCapPlusHat if mimicHas(run, "crown") else 0) + J.or2(charOf(run).get("capPlus"), 0) + keepSum(run, "capPlus") - J.or2(gradePen(run).get("capMinus"), 0) + consHoard(run, "cap")
	if J.t(d) and J.eq(d.get("hp"), 1) and owns(run, "lastcard"): cap += CONFIG.streakCapPlusLastCard * (2 if mimicHas(run, "lastcard") else 1)   # 본뜬 연장이 베끼면 한 번 더
	return J.num(min(cap, CONFIG.streakLadder.size() - 1))

func streakMult(run):
	var d = run.get("d")
	if not J.t(d): return 1
	return CONFIG.streakLadder[min(d.streak, streakCapIdx(run))]

func streakUp(run, steps) -> void:
	var d = run.d
	var cap = streakCapIdx(run)
	var before = d.streak
	d.streak = J.num(min(cap, d.streak + steps))
	if d.streak > d.stats.maxStreak: d.stats.maxStreak = d.streak
	if not J.eq(d.streak, before): fx(run, {"t": "streak", "from": before, "to": d.streak})
	orderEvent(run, "streak")

func streakBreak(run, x, y) -> void:
	var d = run.d
	if d.streak <= 0: return
	var ev = emit(run, "on_streak_break", {"from": d.streak, "to": 0})
	var from_ = d.streak
	d.streak = J.num(max(0, ev.to))
	fx(run, {"t": "streakBreak", "from": from_, "to": d.streak, "x": x, "y": y})
	self.log(run, ("콤보가 1개 단계만 내려갔습니다(" + J.str_(from_) + "단계 → " + J.str_(d.streak) + "단계)") if d.streak > 0 else ("콤보가 끊겼습니다(" + J.str_(from_) + "단계 → 0단계)"), "bad")

# ---------- 판 생성 ----------
func densityRow(depth, shift = null):
	var T = CONFIG.density
	var r = J.g(T, min(depth + J.or2(shift, 0), T.size()) - 1)
	return r.duplicate() if r != null else {}

func blankFloor(depth, rule, sx, sy):
	var cells := []
	for y in H:
		for x in W:
			cells.append({"x": x, "y": y, "haz": null, "removed": false, "tier": 0, "stair": false, "res": 0, "cover": "rock", "mark": 0, "probe": null, "scorch": false, "lens": false, "seen": false, "fizzle": false, "chunk": false})
	return {"cells": cells, "depth": depth, "rule": rule, "sx": sx, "sy": sy, "stair": null, "chunk": null, "awake": false, "graffiti": [],
			"forkOptions": null, "ok": false, "solvable": false, "attempts": 0, "treasuresDug": 0, "tutorial": false}

# spec: { depth, rule, sx, sy, seed, chunk, twin, gangId, tierUp }
func genFloor(spec):
	var rng := rngFrom(spec.seed)
	var best = null
	var bestSolv = null
	var mineRule: bool = J.indexOf(CONFIG.usefulMineRules, spec.rule) >= 0
	var needUse: bool = (J.indexOf(CONFIG.usefulRules, spec.rule) >= 0 or mineRule) and CONFIG.usefulMin > 0
	var useMin = CONFIG.usefulMineMin if mineRule else J.or2(CONFIG.usefulMinBy.get(spec.rule), CONFIG.usefulMin)
	for a in CONFIG.genRetries:
		var f = tryGen(rng, spec, a)
		f.attempts = a + 1
		if not f.ok: continue
		f.solvable = isSolvable(f)
		if f.solvable:
			# R30 쓸모 검사: 광맥 규칙으로 보물로 확정되는 칸이 2개 이상(맨땅 제외). 정해진 횟수 안에 안 되면 생략(01 10.4)
			if not needUse: return f
			f["usefulT"] = usefulCount(f)
			f["useful"] = f.usefulT >= useMin
			if f.useful: return f
			if bestSolv == null or f.usefulT > bestSolv.usefulT: bestSolv = f
			if a + 1 >= CONFIG.usefulTries: return bestSolv
			continue
		if best == null: best = f
	if bestSolv != null: return bestSolv
	if best != null: return best
	# 제약을 못 맞추면 지뢰를 줄여 반드시 끝나게 한다
	var f2 = null
	for k in range(1, 40):
		var s2 = spec.duplicate()
		s2["mineCut"] = k
		f2 = tryGen(rng, s2, 99)
		if f2.ok:
			f2.solvable = isSolvable(f2)
			f2.attempts = CONFIG.genRetries + k
			f2["relaxed"] = true
			return f2
	f2["relaxed"] = true
	return f2

func tryGen(rng: Callable, spec, attempt):
	var depth = spec.depth
	var rule = spec.rule
	var sx: int = int(spec.sx)
	var sy: int = int(spec.sy)
	var f = blankFloor(depth, rule, spec.sx, spec.sy)
	var cells: Array = f.cells
	var row = densityRow(depth, spec.get("rowShift"))
	var m = row.m
	var t = row.t
	if spec.get("gangId") == "smell":
		m += 2
		t += 2
	if spec.get("gangId") == "quiet":
		m -= 2
		t -= 1
	m += J.or2(spec.get("extraM"), 0)
	t += J.or2(spec.get("extraT"), 0)   # 갈림길 덤 '더 묻힌 층'
	var tune = CONFIG.ruleTune.get(rule) if J.t(CONFIG.get("ruleTune")) else null
	if J.t(tune):
		t += J.or2(tune.get("t"), 0)
		m += J.or2(tune.get("m"), 0)
	if J.t(spec.get("mineCut")): m = max(2, m - spec.mineCut)
	var pairT: bool = rule == "pair" or (J.t(spec.get("twin")) and J.t(CONFIG.twinBoth))
	var pairM: bool = rule == "minepair" or J.t(spec.get("twin"))
	if pairT and J.mod(t, 2) != 0: t += 1
	if pairM and J.mod(m, 2) != 0: m += 1
	t = veinCount(rule, t)
	var bandR: bool = rule == "band"   # 금 띠: 보물을 먼저 놓고 그 주변 8칸을 뺀 곳에 지뢰를 놓는다(01 9.4)
	var reserved := {}
	for y in range(sy - 1, sy + 2):
		for x in range(sx - 1, sx + 2):
			if inB(x, y): reserved[y * W + x] = 1
	# 계단 1개
	var dists := [5, 4, 3]
	var k := 0
	while k < dists.size() and f.stair == null:
		var dk = dists[k]
		var cand = cells.filter(func(c): return not reserved.has(idx(c)) and cheb(c.x, c.y, sx, sy) >= dk)
		if cand.size() > 0:
			var sc = pick(cand, rng)
			sc.stair = true
			f.stair = {"x": sc.x, "y": sc.y, "found": false}
		k += 1
	var stairC = cellAt(f, f.stair.x, f.stair.y)
	# JS와 달리: 안쪽 함수 free 는 Object.free 와 겹쳐서 freeC
	var freeC := func(c): return not reserved.has(idx(c)) and not J.t(c.stair) and not J.t(c.haz)
	# 큰 덩이
	if J.t(spec.get("chunk")):
		var cw = spec.chunk.w
		var ch = spec.chunk.h
		var opts := []
		var cy := 0
		while cy + ch <= H:
			var cx := 0
			while cx + cw <= W:
				var okc := true
				var yy = cy
				while yy < cy + ch and okc:
					var xx = cx
					while xx < cx + cw:
						var cc = cellAt(f, xx, yy)
						if not freeC.call(cc) or cheb(xx, yy, sx, sy) < 3 or cheb(xx, yy, stairC.x, stairC.y) < 2:
							okc = false
							break
						xx += 1
					yy += 1
				if okc: opts.append([cx, cy])
				cx += 1
			cy += 1
		if opts.is_empty(): return f
		var p = pick(opts, rng)
		f.chunk = {"x": p[0], "y": p[1], "w": cw, "h": ch, "value": spec.chunk.value, "total": cw * ch, "dug": 0, "done": false}
		for yy2 in range(p[1], p[1] + ch):
			for xx2 in range(p[0], p[0] + cw):
				var kc = cellAt(f, xx2, yy2)
				kc.haz = "chunk"
				kc.chunk = true
	var nearChunk := func(c):
		if f.chunk == null: return false
		var C = f.chunk
		return c.x >= C.x - 1 and c.x <= C.x + C.w and c.y >= C.y - 1 and c.y <= C.y + C.h
	# 지뢰
	var freeM := func(c): return freeC.call(c) and not (bandR and neighbors(f, c.x, c.y).any(func(n): return n.haz == "treasure"))
	var placeMines := func() -> bool:
		if pairM:
			var placed := 0
			var guard := 0
			while placed < m:
				var g0 := guard
				guard += 1
				if not (g0 < 400): break
				var a = pick(cells, rng)
				var dir = pick(ORTH, rng)
				var b = cellAt(f, a.x + dir[0], a.y + dir[1])
				if b == null or not freeM.call(a) or not freeM.call(b): continue
				# 둘 다 다른 지뢰와 상하좌우로 닿지 않아야 정확히 '둘씩'
				var touch: bool = (orthN(f, a.x, a.y) + orthN(f, b.x, b.y)).any(func(n): return n.haz == "mine")
				if touch: continue
				a.haz = "mine"
				b.haz = "mine"
				placed += 2
			if placed < m: return false
		else:
			var fr = shuffle(cells.filter(freeM), rng)
			if bandR and fr.size() < m: return false
			var q := 0
			while q < m and q < fr.size():
				fr[q].haz = "mine"
				q += 1
		return true
	if not bandR and not placeMines.call(): return f
	# 보물
	var rowsSel = null
	if rule == "rows":   # 01 9.2: 세 줄은 위아래로 이웃하지 않는다
		var order = shuffle([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], rng)
		rowsSel = []
		for r in order:
			if rowsSel.size() < 3 and rowsSel.all(func(q): return abs(q - r) > 1): rowsSel.append(r)
		f["treasureRows"] = J.sort(rowsSel.duplicate(), func(p, q): return p - q)
	var colsSel = null
	var colCnt := {}
	var diagPairs := []
	var groups := []
	if rule == "cols":   # 01 9.2: 세로줄 15개 중 셋, 좌우로 이웃하지 않는다. 줄마다 보물 2개 이상
		var corder := []
		for cq in W: corder.append(cq)
		shuffle(corder, rng)
		colsSel = []
		for r in corder:
			if colsSel.size() < 3 and colsSel.all(func(q): return abs(q - r) > 1): colsSel.append(r)
		J.sort(colsSel, func(p, q): return p - q)
		for x in colsSel: colCnt[x] = 0
	var allowT := func(c) -> bool:
		if not freeC.call(c) or nearChunk.call(c): return false
		if rule == "border" and not isBorder(c.x, c.y): return false
		if rule == "rows" and J.indexOf(rowsSel, c.y) < 0: return false
		if rule == "cols" and J.indexOf(colsSel, c.x) < 0: return false
		if (rule == "diag" or rule == "trio") and neighbors(f, c.x, c.y).any(func(n): return n.haz == "treasure"): return false   # 묶음 주변 8칸에는 다른 묶음을 놓지 않는다
		if rule == "lonely" and neighbors(f, c.x, c.y).any(func(n): return n.haz == "treasure"): return false
		if pairT and orthN(f, c.x, c.y).any(func(n): return n.haz == "treasure"): return false
		return true
	var nearMine := func(c): return neighbors(f, c.x, c.y).any(func(n): return n.haz == "mine")
	var tPlaced := 0
	for i in 400:
		if not (tPlaced < t): break
		var pool = cells.filter(allowT)
		if colsSel != null:   # 세 줄에 2개씩 먼저
			var need = colsSel.filter(func(x): return colCnt[x] < 2)
			if need.size() > 0: pool = pool.filter(func(c): return J.indexOf(need, c.x) >= 0)
		if pool.is_empty(): break
		if rng.call() < CONFIG.treasureNearMine:
			var near = pool.filter(nearMine)
			if near.size() > 0: pool = near
		var tc = pick(pool, rng)
		if pairT:
			var mates = orthN(f, tc.x, tc.y).filter(allowT)
			if mates.is_empty(): continue
			var mt = pick(mates, rng)
			tc.haz = "treasure"
			mt.haz = "treasure"
			tPlaced += 2
		elif rule == "diag":   # 대각선 2칸 묶음
			var dms = diagN(f, tc.x, tc.y).filter(allowT)
			if dms.is_empty(): continue
			var dm = pick(dms, rng)
			tc.haz = "treasure"
			dm.haz = "treasure"
			tPlaced += 2
			diagPairs.append([idx(tc), idx(dm)])
		elif rule == "trio":   # 일자나 ㄱ자 3칸 묶음: 둘째는 첫 칸 옆, 셋째는 둘 중 하나의 옆
			var b1 = orthN(f, tc.x, tc.y).filter(allowT)
			if b1.is_empty(): continue
			var tb = pick(b1, rng)
			var b2 = (orthN(f, tc.x, tc.y) + orthN(f, tb.x, tb.y)).filter(func(n): return not is_same(n, tc) and not is_same(n, tb) and allowT.call(n))
			if b2.is_empty(): continue
			var t3 = pick(b2, rng)
			tc.haz = "treasure"
			tb.haz = "treasure"
			t3.haz = "treasure"
			tPlaced += 3
			groups.append([idx(tc), idx(tb), idx(t3)])
		else:
			tc.haz = "treasure"
			tPlaced += 1
			if colsSel != null: colCnt[tc.x] += 1
	if tPlaced < t: return f
	if bandR and not placeMines.call(): return f
	# 도구가 쓸 광맥 자료(reviews/23 3.6): 세로줄의 세 줄, 대각선 짝, 무리 묶음, 금 띠(보물 주변의 지뢰 없는 칸)
	if colsSel != null: f["treasureCols"] = colsSel
	if rule == "diag": f["diagPairs"] = diagPairs
	if rule == "trio": f["groups"] = groups
	if bandR:
		var bandSet := {}
		for c in cells:
			if c.haz == "treasure":
				for n in neighbors(f, c.x, c.y):
					if n.haz != "treasure": bandSet[idx(n)] = 1
		f["band"] = J.sort(bandSet.keys(), func(p, q): return p - q)
	f["twin"] = J.t(spec.get("twin"))
	var tierUp = minepairUp() if rule == "minepair" else 0
	var tiers = row.tiers.duplicate()
	for c in cells:
		if c.haz == "treasure": c.tier = min(3, 1 + weightedIdx(rng, tiers) + tierUp)
	for c in cells:
		if not J.t(c.haz) and not J.t(c.stair) and rng.call() < row.res: c.res = row.rv
	f.ok = checkFloor(f)
	return f

func checkFloor(f) -> bool:
	var cap = CONFIG.numberCap + (1 if J.t(f.get("chunk")) else 0)
	for i in N:
		var c = f.cells[i]
		if not J.t(c.haz) and numAt(f, c) > cap: return false
	var s = cellAt(f, f.stair.x, f.stair.y)
	if neighbors(f, s.x, s.y).filter(func(n): return not J.t(n.haz)).size() < 3: return false
	if startChainSize(f) < CONFIG.startChainMin: return false
	if not safePath(f, f.sx, f.sy, s.x, s.y): return false
	if not checkRule(f): return false
	return true

# 광맥 규칙 준수 검사(큰 덩이 칸은 규칙에서 뺀다). 쌍둥이 지뢰 변덕(f.twin)도 함께 본다
func checkRule(f, ruleOverride = null) -> bool:
	var rule = J.or2(ruleOverride, f.rule)
	var T = f.cells.filter(func(c): return c.haz == "treasure")
	var M = f.cells.filter(func(c): return c.haz == "mine")
	var twinF: bool = J.t(f.get("twin"))
	if rule == "pair" or (twinF and J.t(CONFIG.twinBoth)):
		for i in T.size():
			if orthN(f, T[i].x, T[i].y).filter(func(n): return n.haz == "treasure").size() != 1: return false
	if rule == "lonely":
		for i in T.size():
			if neighbors(f, T[i].x, T[i].y).any(func(n): return n.haz == "treasure"): return false
	if rule == "border":
		for i in T.size():
			if not isBorder(T[i].x, T[i].y): return false
	if rule == "rows":
		var rs := {}
		for c in T: rs[c.y] = 1
		var ks = rs.keys()
		if ks.size() > 3: return false
		if ks.any(func(a): return rs.has(a + 1)): return false
	if rule == "minepair" or twinF:
		for i in M.size():
			if orthN(f, M[i].x, M[i].y).filter(func(n): return n.haz == "mine").size() != 1: return false
	if rule == "cols":   # 세 줄 이하, 좌우로 이웃하지 않음, 줄마다 2개 이상
		var cs := {}
		for c in T: cs[c.x] = J.or2(cs.get(c.x), 0) + 1
		var ck = cs.keys()
		if ck.size() > 3 or ck.any(func(a): return cs.has(a + 1) or cs[a] < 2): return false
	if rule == "diag":   # 대각선에 정확히 하나, 위·아래·왼쪽·오른쪽에는 없음
		for i in T.size():
			if orthN(f, T[i].x, T[i].y).any(func(n): return n.haz == "treasure"): return false
			if diagN(f, T[i].x, T[i].y).filter(func(n): return n.haz == "treasure").size() != 1: return false
	if rule == "trio":   # 위·아래·왼쪽·오른쪽으로 이어진 셋씩, 묶음끼리는 주변 8칸으로도 닿지 않음
		var gseen := {}
		for i in T.size():
			if gseen.has(idx(T[i])): continue
			var comp := [T[i]]
			var gq := [T[i]]
			gseen[idx(T[i])] = 1
			while not gq.is_empty():
				var gp = gq.pop_back()
				for n in neighbors(f, gp.x, gp.y):
					if n.haz == "treasure" and not gseen.has(idx(n)):
						gseen[idx(n)] = 1
						comp.append(n)
						gq.append(n)
			if comp.size() != 3: return false   # 8칸으로 이어진 덩어리가 곧 한 무리
			var oc = comp.filter(func(a): return comp.any(func(b): return abs(a.x - b.x) + abs(a.y - b.y) == 1))
			var mid = comp.filter(func(a): return comp.filter(func(b): return abs(a.x - b.x) + abs(a.y - b.y) == 1).size() == 2)
			if oc.size() != 3 or mid.size() != 1: return false   # 셋이 한 줄로 이어짐(가운데 칸 하나)
	if rule == "band":
		for i in T.size():
			if neighbors(f, T[i].x, T[i].y).any(func(n): return n.haz == "mine"): return false
	if J.t(f.get("chunk")):   # 덩이 주변에는 보통 보물이 없다
		for i in T.size():
			var c = T[i]
			var C = f.chunk
			if c.x >= C.x - 1 and c.x <= C.x + C.w and c.y >= C.y - 1 and c.y <= C.y + C.h: return false
	return true

func startChainSize(f) -> int:
	var start = cellAt(f, f.sx, f.sy)
	var seen := {}
	var q := [start]
	var n := 0
	seen[idx(start)] = 1
	while not q.is_empty():
		var c = q.pop_front()
		n += 1
		if numAt(f, c) != 0: continue
		for nb in neighbors(f, c.x, c.y):
			if not seen.has(idx(nb)) and not J.t(nb.haz) and not J.t(nb.stair):
				seen[idx(nb)] = 1
				q.append(nb)
	return n

func safePath(f, ax, ay, bx, by) -> bool:
	var seen := {}
	var q := [cellAt(f, ax, ay)]
	seen[idx(q[0])] = 1
	while not q.is_empty():
		var c = q.pop_front()
		if c.x == bx and c.y == by: return true
		for nb in neighbors(f, c.x, c.y):
			if not seen.has(idx(nb)) and not J.t(nb.haz):
				seen[idx(nb)] = 1
				q.append(nb)
	return false

# 층에 남은 보물·지뢰 수(countsShown일 때 화면에 보이는 값). 큰 덩이는 따로 세요
func remaining(f):
	var t := 0
	var m := 0
	for c in f.cells:
		if J.t(c.removed): continue
		if c.haz == "treasure": t += 1
		elif c.haz == "mine": m += 1
	return {"t": t, "m": m}

# 남은 보물 수(눈금 광맥 표시용, 화면에 보이는 값)
func tallyRow(f, y) -> int:
	var n := 0
	for x in W:
		var c = f.cells[y * W + x]
		if c.haz == "treasure" and not J.t(c.removed): n += 1
	return n

# ---------- 추리(플레이어가 볼 수 있는 정보만 쓴다) ----------
# 반환: st[i] 0 모름 / 1 안전(위험 없음) / 2 위험(지뢰·보물·덩이), canT/canM: 보물·지뢰일 수 있는가
# tre = 위험이면서 지뢰일 수 없음, mine = 위험이면서 보물일 수 없음
# JS와 달리: Int8Array 대신 Array(람다가 같은 배열을 바꿔야 해서). changed 는 사전 L 에
func deduce(f, opt = null):
	if not J.t(opt): opt = {}
	var st := J.fill(N, 0)
	var canT := J.fill(N, 0)
	var canM := J.fill(N, 0)
	var hasChunk: bool = J.t(f.get("chunk"))
	var chunkShown: bool = hasChunk and not J.t(f.chunk.get("done")) and J.t(feat("chunkShown"))   # 덩이 자리가 보이면 덩이 칸은 '덩이'로 알고, 나머지는 보통 층처럼 푼다
	var chunkFloor: bool = hasChunk and not J.t(f.chunk.get("done")) and not chunkShown
	var isC := J.fill(N, 0)
	var twin: bool = f.rule == "minepair" or J.t(f.get("twin"))
	var cons := []
	for i in N:
		var c = f.cells[i]
		if c.cover == "open": continue
		canT[i] = 1
		canM[i] = 1
		if c.get("probe") == "mine" or J.eq(c.get("faded"), 1):
			st[i] = 2
			canT[i] = 0
		elif J.eq(c.get("faded"), 2):
			st[i] = 2
			canM[i] = 0
		elif c.get("probe") == "safe": canM[i] = 0
		if J.t(c.get("fizzle")): canM[i] = 0
	var si := shownStair(f)   # 보이는 계단 칸은 빈 칸이에요(지뢰도 보물도 아님)
	if si >= 0:
		canT[si] = 0
		canM[si] = 0
		st[si] = 1
	if chunkShown:
		for i in N:
			var c = f.cells[i]
			if J.t(c.get("chunk")) and c.cover != "open":
				isC[i] = 1
				st[i] = 2
				canT[i] = 0
				canM[i] = 0
	for i in N:
		var c = f.cells[i]
		if c.cover != "open": continue
		var U := []
		var nb := neighbors(f, c.x, c.y)
		for k in nb.size():
			if nb[k].cover != "open": U.append(idx(nb[k]))
		var nn := numAt(f, c)
		if U.size() > 0 and not (J.t(opt.get("blur")) and nn >= 4): cons.append({"n": nn, "U": U})   # 뭉개진 숫자: 4 이상은 정확한 값을 모른다(봇용 어림)
	var isDugT := func(z) -> bool: return z.cover == "open" and J.t(z.removed) and z.haz == "treasure"
	var isDugM := func(z) -> bool: return z.cover == "open" and J.t(z.removed) and z.haz == "mine"
	var defT := func(j) -> bool: return st[j] == 2 and canM[j] == 0 and isC[j] == 0
	var defM := func(j) -> bool: return st[j] == 2 and canT[j] == 0 and isC[j] == 0
	var L := {"changed": true}
	var setSt := func(j, v):
		if st[j] != v:
			if st[j] == 0:
				st[j] = v
				L.changed = true
	var noT := func(j):
		if canT[j] != 0:
			canT[j] = 0
			L.changed = true
	var noM := func(j):
		if canM[j] != 0:
			canM[j] = 0
			L.changed = true
	var X := {"st": st, "canT": canT, "chunkFloor": chunkFloor, "isDugT": isDugT, "defT": defT, "setSt": setSt, "noT": noT, "noM": noM}
	var guard := 0
	while L.changed:
		var g0 := guard
		guard += 1
		if not (g0 < 60): break
		L.changed = false
		# 숫자 기본 + 포함 관계
		var red := []
		for ci in cons.size():
			var K = cons[ci]
			var u := []
			var h := 0
			for j in K.U.size():
				var q = K.U[j]
				if st[q] == 2: h += 1
				elif st[q] == 0: u.append(q)
			if u.is_empty(): continue
			var r = K.n - h
			if r == u.size():
				for x in u: setSt.call(x, 2)
			elif r == 0:
				for x in u: setSt.call(x, 1)
			else: red.append({"r": r, "u": u})
		if not L.changed:
			var ri := 0
			while ri < red.size() and not L.changed:
				for rj in red.size():
					if ri == rj: continue
					var A = red[ri]
					var B = red[rj]
					if A.u.size() >= B.u.size(): continue
					var sub := true
					for k in A.u.size():
						if not B.u.has(A.u[k]):
							sub = false
							break
					if not sub: continue
					var diff = B.u.filter(func(x): return not A.u.has(x))
					var dr = B.r - A.r
					if dr == diff.size():
						for x in diff: setSt.call(x, 2)
					elif dr == 0:
						for x in diff: setSt.call(x, 1)
				ri += 1
		# 광맥 규칙
		var rule = f.rule
		var TP := []   # 보물로 확인된 자리(캔 것 + 확정)
		for i in N:
			var c = f.cells[i]
			if isDugT.call(c) or (c.cover != "open" and defT.call(i) and not chunkFloor): TP.append(c)
		if rule == "border":
			for i in N:
				var c = f.cells[i]
				if c.cover != "open" and not isBorder(c.x, c.y): noT.call(i)
		if rule == "lonely":
			for p in TP:
				for n in neighbors(f, p.x, p.y):
					if n.cover != "open": noT.call(idx(n))
		if rule == "rows":
			var rs := {}
			for p in TP: rs[p.y] = 1
			# 01 9.3 가로줄 (1): 보물이 나온 줄의 바로 위·아래 줄에는 보물이 없다
			for i in N:
				var c = f.cells[i]
				if c.cover != "open" and not rs.has(c.y) and (rs.has(c.y - 1) or rs.has(c.y + 1)): noT.call(i)
			if rs.size() >= 3:
				for i in N:
					var c = f.cells[i]
					if c.cover != "open" and not rs.has(c.y): noT.call(i)
		if rule == "cols":   # 01 9.3 세로줄: 가로줄을 돌린 꼴
			var cs := {}
			for p in TP: cs[p.x] = 1
			for i in N:
				var c = f.cells[i]
				if c.cover != "open" and not cs.has(c.x) and (cs.has(c.x - 1) or cs.has(c.x + 1)): noT.call(i)
			if cs.size() >= 3:
				for i in N:
					var c = f.cells[i]
					if c.cover != "open" and not cs.has(c.x): noT.call(i)
		if rule == "diag":   # 01 9.3 대각선: 짝은 대각선 네 칸 중 하나, 위·아래·왼쪽·오른쪽에는 보물이 없다
			for p in TP:
				for n in orthN(f, p.x, p.y):
					if n.cover != "open": noT.call(idx(n))
				var dn := diagN(f, p.x, p.y)
				var known = dn.filter(func(n): return isDugT.call(n) or (n.cover != "open" and defT.call(idx(n))))
				if known.size() > 0:
					for n in dn:
						if n.cover != "open" and not _c1_inSame(known, n): noT.call(idx(n))
				else:
					var cand = dn.filter(func(n): return n.cover != "open" and canT[idx(n)] != 0 and st[idx(n)] != 1)
					if cand.size() == 1:
						setSt.call(idx(cand[0]), 2)
						noM.call(idx(cand[0]))
			for i in N:   # 짝이 될 대각선 칸이 하나도 없으면 보물이 아니다
				var c = f.cells[i]
				if c.cover == "open" or canT[i] == 0: continue
				if not _c1_anyMate(f, c, true, isDugT, defT, canT, st): noT.call(i)
		if rule == "trio": _c1_trioDeduce(f, X)
		if rule == "band":   # 01 9.3 금 띠: 보물 주변에는 지뢰가 없고, 지뢰 주변에는 보물이 없다
			for p in TP:
				for n in neighbors(f, p.x, p.y):
					if n.cover != "open": noM.call(idx(n))
			for i in N:
				var c = f.cells[i]
				if isDugM.call(c) or (c.cover != "open" and defM.call(i) and not chunkFloor):
					for n in neighbors(f, c.x, c.y):
						if n.cover != "open": noT.call(idx(n))
		if rule == "tally":
			for y in H:
				var kk := tallyRow(f, y)
				var posT := []
				var defTn := 0
				for x in W:
					var ii = y * W + x
					if f.cells[ii].cover == "open": continue
					if canT[ii] != 0 and st[ii] != 1: posT.append(ii)
					if defT.call(ii): defTn += 1
				if kk == 0:
					for q in posT: noT.call(q)
				elif posT.size() == kk:
					for q in posT:
						setSt.call(q, 2)
						noM.call(q)
				elif defTn == kk:
					for q in posT:
						if not defT.call(q): noT.call(q)
		if rule == "pair" or (J.t(f.get("twin")) and J.t(CONFIG.twinBoth)):
			for p in TP:
				var on := orthN(f, p.x, p.y)
				var known = on.filter(func(n): return isDugT.call(n) or (n.cover != "open" and defT.call(idx(n))))
				if known.size() > 0:
					for n in on:
						if n.cover != "open" and not _c1_inSame(known, n): noT.call(idx(n))
				else:
					var cand = on.filter(func(n): return n.cover != "open" and canT[idx(n)] != 0 and st[idx(n)] != 1)
					if cand.size() == 1:
						setSt.call(idx(cand[0]), 2)
						noM.call(idx(cand[0]))
			for i in N:
				var c = f.cells[i]
				if c.cover == "open" or canT[i] == 0: continue
				if not _c1_anyMate(f, c, false, isDugT, defT, canT, st): noT.call(i)
		if twin:
			var MP := []
			for i in N:
				var c = f.cells[i]
				if isDugM.call(c) or (c.cover != "open" and defM.call(i) and not chunkFloor): MP.append(c)
			for p in MP:
				var on := orthN(f, p.x, p.y)
				var known = on.filter(func(n): return isDugM.call(n) or (n.cover != "open" and defM.call(idx(n)) and not chunkFloor))
				if known.size() > 0:
					for n in on:
						if n.cover != "open" and not _c1_inSame(known, n): noM.call(idx(n))
				else:
					var cand = on.filter(func(n): return n.cover != "open" and canM[idx(n)] != 0 and st[idx(n)] != 1)
					if cand.size() == 1:
						setSt.call(idx(cand[0]), 2)
						noT.call(idx(cand[0]))
			for i in N:
				var c = f.cells[i]
				if c.cover == "open" or canM[i] == 0: continue
				if not _c1_anyMate(f, c, false, isDugM, defM, canM, st): noM.call(i)
		# 보물도 지뢰도 될 수 없으면 빈 칸(덩이 층은 덩이일 수 있어 쓰지 않는다)
		if not chunkFloor:
			for i in N:
				if f.cells[i].cover != "open" and st[i] == 0 and canT[i] == 0 and canM[i] == 0: setSt.call(i, 1)
		for i in N:
			if st[i] == 1:
				canT[i] = 0
				canM[i] = 0
	var out := {"st": st, "canT": canT, "canM": canM, "safe": [], "haz": [], "tre": [], "mine": [], "stairCand": [], "chunk": [], "isC": isC}
	for i in N:
		var c = f.cells[i]
		if c.cover == "open": continue
		if isC[i] != 0:
			out.chunk.append(i)
			continue
		if st[i] == 1:
			if i != si or stairReach(f): out.safe.append(i)
		elif st[i] == 2:
			out.haz.append(i)
			if canM[i] == 0: out.tre.append(i)
			elif canT[i] == 0: out.mine.append(i)
	out.stairCand = stairCandidates(f, st, opt.get("sleepy"))
	return out

# JS: known.indexOf(n) < 0 (같은 칸 객체인가)
func _c1_inSame(arr: Array, x) -> bool:
	for v in arr:
		if is_same(v, x): return true
	return false

# JS의 짝·대각선·지뢰 짝 'any' 검사(.some 콜백은 부작용이 없어 반복문으로 풀었어요)
# 이 칸의 짝이 될 이웃이 하나라도 있는가. useDiag: 대각선 이웃, 아니면 상하좌우
func _c1_anyMate(f, c, useDiag: bool, isDug: Callable, defX: Callable, can: Array, st: Array) -> bool:
	var nbs := diagN(f, c.x, c.y) if useDiag else orthN(f, c.x, c.y)
	for n in nbs:
		var hit: bool
		if isDug.call(n):
			hit = true
			var nn := diagN(f, n.x, n.y) if useDiag else orthN(f, n.x, n.y)
			for z in nn:
				if not is_same(z, c) and (isDug.call(z) or (z.cover != "open" and defX.call(idx(z)))):
					hit = false
					break
		else:
			hit = n.cover != "open" and can[idx(n)] != 0 and st[idx(n)] != 1
		if hit: return true
	return false

# 무리 광맥(01 9.3): 보물로 확인된 칸 주변에 놓일 수 있는 셋 묶음을 모두 세어 본다.
# JS와 달리: deduce 안의 trioDeduce 를 멤버 함수로(X: st, canT, chunkFloor, isDugT, defT, setSt, noT, noM)
func _c1_trioDeduce(f, X: Dictionary) -> void:
	var st: Array = X.st
	var canT: Array = X.canT
	var known := J.fill(N, 0)
	for q in N:
		var kc = f.cells[q]
		if X.isDugT.call(kc) or (kc.cover != "open" and X.defT.call(q) and not X.chunkFloor): known[q] = 1
	var done := J.fill(N, 0)
	for q in N:
		if known[q] == 0 or done[q] != 0: continue
		# 8칸으로 이어진 확인된 보물은 같은 무리
		var comp := [q]
		var stack := [q]
		done[q] = 1
		while not stack.is_empty():
			var p = f.cells[stack.pop_back()]
			for n in neighbors(f, p.x, p.y):
				var j := idx(n)
				if known[j] != 0 and done[j] == 0:
					done[j] = 1
					comp.append(j)
					stack.append(j)
		if comp.size() > 3: continue
		var c0 = f.cells[comp[0]]
		var Gs = _c1_trioShapes(f, known, st, canT, c0.x, c0.y, false).filter(func(G): return comp.all(func(j): return G.has(j)))
		if Gs.is_empty(): continue
		# 모든 묶음에 드는 칸은 보물, 어느 묶음에도 들지 않는 주변 칸은 보물이 아니다
		var cnt := {}
		var inAny := {}
		for G in Gs:
			for j in G:
				cnt[j] = J.or2(cnt.get(j), 0) + 1
				inAny[j] = 1
		var ckeys = cnt.keys()
		ckeys.sort()   # JS Object.keys: 정수 키는 오름차순
		for j in ckeys:
			if cnt[j] == Gs.size() and known[j] == 0:
				X.setSt.call(j, 2)
				X.noM.call(j)
		var halo := {}
		for G in Gs:
			for j in G:
				var gc = f.cells[j]
				for n in neighbors(f, gc.x, gc.y): halo[idx(n)] = 1
		var hkeys = halo.keys()
		hkeys.sort()
		for j in hkeys:
			if not inAny.has(j) and f.cells[j].cover != "open":
				# 이 무리가 어떤 묶음이 되든 닿는 칸이면 보물이 아니다
				var gx = f.cells[j].x
				var gy = f.cells[j].y
				if Gs.all(func(G): return G.any(func(g): return cheb(f.cells[g].x, f.cells[g].y, gx, gy) == 1)): X.noT.call(j)
	# 아직 모르는 칸: 그 칸을 품는 셋 묶음이 하나도 안 되면 보물이 아니다
	for q in N:
		var uc = f.cells[q]
		if uc.cover == "open" or canT[q] == 0 or known[q] != 0: continue
		if _c1_trioShapes(f, known, st, canT, uc.x, uc.y, true).is_empty(): X.noT.call(q)

func _c1_trioMaybe(f, st: Array, canT: Array, j) -> bool:
	var z = f.cells[j]
	return z.cover != "open" and canT[j] != 0 and st[j] != 1

# (cx, cy)를 품는 셋 묶음 가운데 지금 정보와 어긋나지 않는 것(one이면 하나만 찾고 멈춤)
func _c1_trioShapes(f, known: Array, st: Array, canT: Array, cx, cy, one) -> Array:
	var out := []
	for s in TROMINO.size():
		for k in 3:
			var ox = cx - TROMINO[s][k][0]
			var oy = cy - TROMINO[s][k][1]
			var G := []
			var ok := true
			var e := 0
			while e < 3 and ok:
				var gx = ox + TROMINO[s][e][0]
				var gy = oy + TROMINO[s][e][1]
				if not inB(gx, gy): ok = false
				else:
					var gj = gy * W + gx
					if known[gj] == 0 and not _c1_trioMaybe(f, st, canT, gj): ok = false
					else: G.append(gj)
				e += 1
			if not ok: continue
			e = 0
			while e < 3 and ok:
				var gc = f.cells[G[e]]
				var nb := neighbors(f, gc.x, gc.y)
				for h in nb.size():
					var hj := idx(nb[h])
					if known[hj] != 0 and not G.has(hj):
						ok = false
						break
				e += 1
			if ok:
				out.append(G)
				if J.t(one): return out
	return out

# 처음부터 보이는 계단(stairShown): 아직 안 연 계단 칸 번호, 없으면 -1. 첫 판 지하 3층의 막힌 계단은 보이지 않아요
func shownStair(f) -> int:
	if not J.t(CONFIG.get("stairShown")) or not J.t(f.get("stair")) or J.t(f.stair.get("blocked")): return -1
	var c = cellAt(f, f.stair.x, f.stair.y)
	return idx(c) if c != null and c.cover != "open" else -1

func stairReach(f) -> bool:
	return neighbors(f, f.stair.x, f.stair.y).any(func(n): return n.cover == "open")

# 밑줄 숫자로 계단 후보 좁히기(묻힌 계단이면 밑줄이 없다)
func stairCandidates(f, st, sleepy = null) -> Array:
	if not J.t(f.get("stair")) or J.t(f.stair.get("found")): return []
	if J.t(CONFIG.get("stairShown")):
		var si := shownStair(f)
		return [si] if si >= 0 and stairReach(f) else []
	var s = f.stair
	var hinted := []
	if not J.t(sleepy):
		for i in N:
			var c = f.cells[i]
			if c.cover == "open" and cheb(c.x, c.y, s.x, s.y) == 1: hinted.append(c)
	if hinted.is_empty(): return []
	var cands := []
	for q in neighbors(f, hinted[0].x, hinted[0].y):
		if q.cover == "open" or (st != null and st[idx(q)] == 2): continue
		if not hinted.all(func(h): return cheb(h.x, h.y, q.x, q.y) == 1): continue
		if neighbors(f, q.x, q.y).any(func(n): return n.cover == "open" and cheb(n.x, n.y, s.x, s.y) != 1): continue
		cands.append(idx(q))
	return cands

# 생성 직후 검사: 숫자·규칙·밑줄만으로(찍기, 발파, 두드려 보기 없이) 계단까지 갈 수 있는가
func isSolvable(f0) -> bool:
	var f = cloneFloor(f0)
	simOpen(f, cellAt(f, f.sx, f.sy))
	for it in 200:
		if cellAt(f, f.stair.x, f.stair.y).cover == "open": return true
		var D = deduce(f)
		var prog := false
		for i in D.safe:
			if f.cells[i].cover != "open":
				simOpen(f, f.cells[i])
				prog = true
		if not prog:
			for i in D.tre:
				var c = f.cells[i]
				if c.cover != "open":
					c.cover = "open"
					c.removed = true
					simChainAround(f, c)
					prog = true
		if not prog and D.stairCand.size() == 1:
			simOpen(f, f.cells[D.stairCand[0]])
			prog = true
		if not prog: return false
	return false

# 쓸모 검사용: 안전한 칸을 다 열고, 규칙으로 정체가 밝혀진 칸을 캐거나 없애기를 되풀이했을 때 '보물로 확정'된 칸 수.
# 규칙이 첫 보물을 캐야 열리는 층은 경계의 보물 하나를 먼저 캔 것으로 친다(그 칸은 세지 않는다)
func usefulCount(f0) -> int:
	var g = cloneFloor(f0)
	var n := 0
	var nm := 0
	var openers := 0
	var maxOpen := 3 if (g.rule == "pair" or g.rule == "diag" or g.rule == "trio") else (2 if g.rule == "lonely" else 1)
	simOpen(g, cellAt(g, g.sx, g.sy))
	for it in 200:
		var D = deduce(g)
		var prog := false
		for i in D.safe:
			var c = g.cells[i]
			if c.cover != "open":
				simOpen(g, c)
				prog = true
		if prog: continue
		for i in D.tre:
			var c = g.cells[i]
			if c.cover != "open" and c.haz == "treasure":
				n += 1
				c.cover = "open"
				c.removed = true
				simChainAround(g, c)
				prog = true
		for i in D.mine:
			var c = g.cells[i]
			if c.cover != "open" and c.haz == "mine":
				nm += 1
				c.cover = "open"
				c.removed = true
				simChainAround(g, c)
				prog = true
		if prog: continue
		if openers < maxOpen and ["pair", "lonely", "rows", "cols", "diag", "trio", "band"].has(g.rule):
			var t = null
			for c in g.cells:
				if c.cover != "open" and c.haz == "treasure" and neighbors(g, c.x, c.y).any(func(z): return z.cover == "open"):
					t = c
					break
			if t != null:
				openers += 1
				t.cover = "open"
				t.removed = true
				simChainAround(g, t)
				continue
		break
	return nm if J.indexOf(CONFIG.usefulMineRules, g.rule) >= 0 else n   # R35: 외톨이·가로줄·테두리는 지뢰로 확정되는 칸 수

func cloneFloor(f):
	var g = f.duplicate()
	g["cells"] = f.cells.map(func(c): return c.duplicate())
	g["stair"] = f.stair.duplicate() if J.t(f.get("stair")) else null
	g["chunk"] = f.chunk.duplicate() if J.t(f.get("chunk")) else null
	return g

func simOpen(f, c) -> void:
	c.cover = "open"
	if J.t(c.haz):
		c.removed = true
		simChainAround(f, c)
		return
	if numAt(f, c) == 0: simChain(f, c)

func simChainAround(f, c) -> void:
	for n in neighbors(f, c.x, c.y):
		if n.cover == "open" and numAt(f, n) == 0: simChain(f, n)

func simChain(f, src) -> void:
	var q := [src]
	while not q.is_empty():
		var c = q.pop_front()
		if numAt(f, c) != 0: continue
		for n in neighbors(f, c.x, c.y):
			if n.cover != "open" and not liveHaz(n) and not J.t(n.stair):
				n.cover = "open"
				q.append(n)
