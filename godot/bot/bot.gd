# 2차 프로토타입 봇(prototype/bot/bot.js)을 한 줄씩 옮긴 것. 같은 시드·정책이면 JS 봇과 똑같이 둬야 해요(tests/trace_test.gd).
# 쓰는 법: var r := Bot.playRun(CoreRules.new(), seed, {"policy": "normal"})
# 규칙 모듈(CoreRules)은 JS의 env 하나로 봐요: env.Core 와 env.CONFIG 가 모두 그 인스턴스에서 나와요.
# 봇이 보는 정보는 화면에 보이는 것뿐이에요. 덮인 칸의 정체(c.haz)는 읽지 않고, 추리는 Core.deduce 를 써요.
# 예외: 층을 떠날 때 '남긴 보물' 기록(측정용)은 정답을 읽어요. 행동 결정에는 쓰지 않아요.
# 옮기는 규칙은 godot/PORTING.md.
class_name Bot
extends RefCounted

# 정책. thr: 걸기 문턱(보물일 확률). s0 콤보 0단계, s 콤보 1단계 이상, hp2 체력 2, hp1 체력 1(9면 안 건다)
# ruleUse: 층마다 표지판 규칙을 추리에 쓰는 확률. safeBudget: 계단을 찾은 뒤 한 층에서 정보용 안전 칸을 더 깨는 상한
# reserveK: 다음 납부까지 벌 돈을 몇 할 믿고 사는가. lastCardThr: 마지막 패를 가졌을 때 체력 1의 문턱. forkSkill: 갈림길에서 좋은 광맥을 고르는 확률
const POLICY := {
	"cautious": {"ruleUse": 0.4, "thr": {"s0": 0.5, "s": 0.6, "hp2": 0.75, "hp1": 9}, "blastMinOpen": 4, "safeBudget": 14, "reserveK": 0.3,
		"forkSkill": 0.4, "buy": "naive", "tutorial": true, "useCons": false, "slip": 0.012, "opener": 0, "endThr": 0.55, "fireThr": 0,
		"learn": {"ruleUse": [0.5, 1.0], "s0": [0.5, 0.42], "fireThr": [0.25, 0.35], "fireFrom": 3}},
	"normal": {"ruleUse": 1.0, "thr": {"s0": 0.4, "s": 0.5, "hp2": 0.6, "hp1": 0.85}, "blastMinOpen": 3, "safeBudget": 24, "reserveK": 0.3,
		"forkSkill": 1.0, "buy": "synergy", "useCons": true, "slip": 0, "opener": 0.3, "endThr": 0.45, "fireThr": 0.35, "fireUp": 0.1, "prudent": true},
	"greedy": {"ruleUse": 1.0, "thr": {"s0": 0.33, "s": 0.5, "hp2": 0.5, "hp1": 0.7}, "blastMinOpen": 3, "safeBudget": 30, "reserveK": 0.35, "prudent": true,
		"forkSkill": 1.0, "buy": "synergy", "useCons": true, "slip": 0, "lastCardThr": 0.6, "betO": 0.65, "openerHp": 2, "opener": 0.25, "endThr": 0.38, "fireThr": 0.3, "fireUp": 0.1},
}

const RULE_PREF := {"border": 6, "lonely": 5, "minepair": 5, "rows": 4, "tally": 4, "pair": 4, "cols": 4, "diag": 4, "trio": 4, "band": 4, "plain": 1}
# 구매 선호(보통·욕심). 측정으로 정한 순서(05 문서 8.3)
const TOOL_PREF := ["bigblast", "toughcharm", "deadcrown", "emptycharm", "refiner", "gravelbox", "sieve", "borderline", "wedge", "ledger", "sheet", "sparkbook", "counterfire", "veincollector", "firstdig", "fusebundle", "moonsieve", "stairchart", "bigtumble", "jewelglass", "fullset", "horseshoe", "pick7", "tireless", "fadebrush", "quickhand", "charmthread", "gobletstand", "chunkchisel", "fadedfuse", "nuggetbag", "deeppick", "amulet", "goldtooth", "apron", "mimic", "gloves", "deeppocket", "bandcharm", "interest", "lonechest", "fanshovel", "crosspick", "lonelamp", "triosack", "bignum", "busyhand", "kwakbox", "junkbox", "waistpouch", "wickshears", "bundle", "crown", "minepairbook", "tallyrule", "whetstone"]   # 도구 하나를 Day 1부터 들고 15일로 잰 순서. 합친 도구는 내려놓지 않아요
const ORDER_PREF := ["reach5", "deepStreak", "gems2", "bigNum", "chain20", "streak3", "floor5", "noProbe", "blast4", "chalkO", "chain3", "clean3", "emberT", "keep20", "noMine", "xRight"]
const FORK_OPENER_RULES := ["lonely", "pair", "rows", "minepair", "cols", "diag", "trio", "band"]

var env
var Core
var CONFIG: Dictionary
var o: Dictionary
var rng: Callable
var m: Dictionary
var buys: Array = []
# JS와 달리: new Set()(칸 객체를 같은 것으로 찾음) → 배열 + is_same. 사전 키로 쓰면 Godot은 내용으로 찾아서 칸이 바뀌면 못 찾아요
var tried: Array = []
var floorRef = null
var safeOnFloor = 0
var floorCandle0 = 0
var useRule := false
var left := false
var W := 0   # 빠르게: 판 너비(칸 번호 = y * W + x)

# ---------- 빠르게(godot/PORTING.md '속도') ----------
# JS의 neighbors(...).some/filter(...) 를 람다 없이 칸 번호 표(Core.NB8)로 풀어 쓴 도우미. 이웃 차례는 Core.neighbors 와 같아요
func _nb(c) -> PackedInt32Array:   # 칸 c 둘레 8칸 번호
	return Core.NB8[c.y * W + c.x]

func _anyOpenNb(f, c) -> bool:   # neighbors(c).some(n => n.cover === 'open')
	var cells: Array = f.cells
	for j in _nb(c):
		if cells[j].cover == "open": return true
	return false

func _anyCovNb(f, c) -> bool:   # neighbors(c).some(n => n.cover !== 'open')
	var cells: Array = f.cells
	for j in _nb(c):
		if cells[j].cover != "open": return true
	return false

func _covNbStNot(f, c, st: Array, v: int) -> int:   # neighbors(c).filter(n => n.cover !== 'open' && D.st[idx(n)] !== v).length
	var cells: Array = f.cells
	var k := 0
	for j in _nb(c):
		if cells[j].cover != "open" and st[j] != v: k += 1
	return k

func _covNbStIs(f, c, st: Array, v: int) -> int:   # neighbors(c).filter(n => n.cover !== 'open' && D.st[idx(n)] === v).length
	var cells: Array = f.cells
	var k := 0
	for j in _nb(c):
		if cells[j].cover != "open" and st[j] == v: k += 1
	return k

func _init(env_, opts = null) -> void:
	env = env_; Core = env_; CONFIG = env_.CONFIG
	W = int(CONFIG.W)
	var pol: Dictionary = POLICY[J.or2(opts.get("policy") if opts != null else null, "normal")]
	o = J.assign({"spend": true, "lazy": false, "fizzleProbe": false, "buyList": null}, [pol, opts if opts != null else {}])
	o.thr = J.assign({}, [pol.thr, J.or2(opts.get("thr") if opts != null else null, {})])
	if opts != null and J.eq(opts.get("char"), "powderman"): o.fireThr = 0; o.fizzleProbe = false   # 화약 장수는 확실한 지뢰에만 X 동작을 써요
	rng = J.rngFrom(J.or2(opts.get("botSeed") if opts != null else null, 1) * 7919 + 13)
	m = {"gambles": 0, "gambleWins": 0, "ruleDigs": 0, "safeDigs": 0, "stairDigs": 0, "guessDigs": 0, "blasts": 0, "fizzleProbes": 0, "fizzleProbeT": 0, "slips": 0, "fireBets": 0, "fireMiss": 0,
		"floorsLeft": 0, "tLeft": 0, "tTotal": 0}
	buys = []

# ---------- 작은 도우미(JS 동작 맞추기) ----------
func _r() -> float:   # this.rng()
	return rng.call()

static func _okr(r) -> bool:   # r.ok
	return r != null and J.t(r.get("ok"))

func _triedHas(c) -> bool:
	for x in tried:
		if is_same(x, c): return true
	return false

func _triedAdd(c) -> void:
	if not _triedHas(c): tried.append(c)

func _ok(c) -> bool:   # c => c.cover !== 'open' && !this.tried.has(c)
	return c.cover != "open" and not _triedHas(c)

static func _gt0(v) -> bool:   # v > 0 (v 가 undefined 일 수 있을 때)
	return v != null and v > 0

static func _notFalse(v) -> bool:   # v !== false
	return not (typeof(v) == TYPE_BOOL and v == false)

static func _numKeyGet(dict, n):   # JS obj[n]: 숫자 키는 글자로. 옮긴 규칙이 int 키를 쓸 수도 있어 둘 다 봐요
	if dict == null: return null
	var v = dict.get(J.k(n))
	if v == null: v = dict.get(n)
	return v

func _cells(f, list: Array) -> Array:   # list.map(cell)
	var out := []
	for i in list: out.append(f.cells[i])
	return out

# JS Array.prototype.sort(cmp) 를 V8(TimSort)과 똑같은 비교 순서로. 비교 함수가 난수를 쓰는 곳(신중 봇의 상점 순서)에만 써요.
# 64개 미만이면 V8은 런 하나를 만들고 이진 삽입 정렬만 해요. 64개 이상은 병합이 끼어 여기서는 J.sort로(같은 결과가 아닐 수 있어요)
static func _v8Sort(arr: Array, cmp: Callable) -> Array:
	var n := arr.size()
	if n < 2: return arr
	if n >= 64: return J.sort(arr, cmp)
	# CountAndMakeRun(0, n)
	var runLen := 2
	var order = cmp.call(arr[1], arr[0])
	var desc: bool = float(order) < 0.0
	var prev = arr[1]
	for i in range(2, n):
		var cur = arr[i]
		order = cmp.call(cur, prev)
		if desc:
			if float(order) >= 0.0: break
		else:
			if float(order) < 0.0: break
		prev = cur
		runLen += 1
	if desc:
		var lo := 0
		var hi := runLen - 1
		while lo < hi:
			var tmp = arr[lo]; arr[lo] = arr[hi]; arr[hi] = tmp
			lo += 1; hi -= 1
	# BinaryInsertionSort(0, runLen, n)
	var start := runLen
	while start < n:
		var lft := 0
		var rgt := start
		var pivot = arr[start]
		while lft < rgt:
			var mid := lft + ((rgt - lft) >> 1)
			var ord = cmp.call(pivot, arr[mid])
			if float(ord) < 0.0: rgt = mid
			else: lft = mid + 1
		var p := start
		while p > lft:
			arr[p] = arr[p - 1]; p -= 1
		arr[lft] = pivot
		start += 1
	return arr

# ---------- 하루 ----------
# 처음 하는 사람은 판 안에서 배운다: learn = { ruleUse: [Day1 값, Day15 값], s0: [...], fireThr: [...], fireFrom: n }
func _lerp(a: Array, k: float) -> float:
	return a[0] + (a[1] - a[0]) * k

func learnDay(run) -> void:
	var L = o.get("learn")
	if not J.t(L): return
	var k := J.div(run.day - 1, 14)
	if L.get("ruleUse") != null: o.ruleUse = _lerp(L.ruleUse, k)
	if L.get("s0") != null: o.thr.s0 = _lerp(L.s0, k)
	if L.get("fireThr") != null: o.fireThr = _lerp(L.fireThr, k) if run.day >= J.or2(L.get("fireFrom"), 1) else 0

func playDay(run) -> void:
	learnDay(run)
	var guard := 0
	tried = []
	floorRef = null
	while run.phase == "mine" or run.phase == "room":
		var g0 := guard
		guard += 1
		if not (g0 < 3000): break
		run.fx.clear()
		if run.get("boxOffer") != null: takeBox(run); continue
		if run.phase == "room": room(run); continue
		trackFloor(run)
		if not step(run): leaveFloor(run.d.floor); Core.returnUp(run); break
	if run.phase == "mine" or run.phase == "room": leaveFloor(run.d.floor); Core.returnUp(run)
	elif run.get("d") != null and run.d.get("floor") != null and is_same(floorRef, run.d.floor): leaveFloor(run.d.floor)

func trackFloor(run) -> void:
	var f = run.d.floor
	if not is_same(floorRef, f):
		if floorRef != null: leaveFloor(floorRef)
		floorRef = f; safeOnFloor = 0; floorCandle0 = run.d.candle
		useRule = _r() < o.ruleUse
		left = false

# 측정: 층을 떠날 때 남긴 보물(정답을 읽는다. 행동에는 쓰지 않음)
func leaveFloor(f) -> void:
	if f == null or J.t(f.get("__counted")): return
	f["__counted"] = true
	var T: Array = f.cells.filter(func(c): return J.eq(c.haz, "treasure"))
	var lft: int = T.filter(func(c): return not J.t(c.removed)).size()
	m.floorsLeft += 1; m.tLeft += lft; m.tTotal += T.size()

func room(run) -> void:
	var d = run.d
	if J.eq(run.room.kind, "spring"): Core.springChoose(run, "hp" if d.hp < d.hpMax else "candle"); return
	var st = run.room.stock
	if J.t(o.spend):
		for i in st.size():
			var t = Core.TOOL_BY_ID[st[i]]
			if J.eq(t.kind, "passive") and wants(run, st[i]) and canSpend(run, Core.priceOf(run, st[i], true)):
				var r = Core.buy(run, i)
				if _okr(r): buys.append({"day": run.day, "id": st[i], "where": "room"})
				break
	Core.leaveRoom(run)

func dist(run, c):
	return maxi(absi(run.d.px - c.x), absi(run.d.py - c.y))

func nearest(run, list: Array):
	var b = null
	var bd = 1e9
	for c in list:
		var dd = dist(run, c)
		if dd < bd: bd = dd; b = c
	return b

func dig(run, c, kind: String) -> bool:
	if not _okr(Core.approach(run, c.x, c.y)): _triedAdd(c); return false
	if J.eq(c.mark, 1) and not J.t(Core.owns(run, "tongs")): Core.mark(run, c.x, c.y, 0)
	var r = Core.hit(run, c.x, c.y)
	if not _okr(r): _triedAdd(c); return false
	m[kind] = J.or2(m.get(kind), 0) + 1
	if kind == "gambles" and J.eq(r.get("content"), "treasure"): m.gambleWins += 1
	if J.eq(r.get("content"), "mine"):
		var k: String = "mine_" + kind + ("_ember" if (run.get("d") != null and J.t(run.d.embersOn)) else "")
		m[k] = J.or2(m.get(k), 0) + 1
	return true

func deduce(run):
	var f = run.d.floor
	var view = f
	if not useRule:
		view = f.duplicate()   # Object.assign({}, f, { rule: 'plain', twin: false })
		view.rule = "plain"; view.twin = false
	return Core.deduce(view, {"sleepy": Core.mut(run, "sleepy"), "blur": Core.mut(run, "blur")})

func thr(run):
	var d = run.d
	var T: Dictionary = o.thr
	if d.hp <= 1: return J.or2(o.get("lastCardThr"), T.hp1 - 0.15) if J.t(Core.owns(run, "lastcard")) else T.hp1
	var base = T.s0 if Core.streakMult(run) <= 1 else T.s
	# 배짱 장갑이 남아 있으면 콤보를 잃을 걱정이 줄어 문턱을 낮춘다
	if Core.streakMult(run) >= 2 and J.t(Core.owns(run, "gloves")) and J.t(run.toolState.get("gloves")) and _notFalse(run.toolState.gloves.get("ready")): base -= 0.05
	return max(base, T.hp2) if J.eq(d.hp, 2) else base

# JS step 안의 bestUnk 람다
func _bestUnk(run, D, unk: Array) -> Dictionary:
	var best = null
	var bp = 0
	for c in unk:
		var p = pTreasure(run, D, c)
		if p > bp: bp = p; best = c
	return {"c": best, "p": bp}

# JS step 안의 gamble 람다(바깥 값 unk, cost, reserve, osk 는 인자로)
func _gamble(run, D, unk: Array, cost, reserve, osk, thrV):
	var d = run.d
	if J.t(o.lazy) or not unk.size() or d.candle < cost + reserve: return null
	var b := _bestUnk(run, D, unk)
	if b.c == null or b.p < thrV: return null
	if J.t(Core.owns(run, "betchalk")) and b.p >= J.or2(o.get("betO"), 0.8) and not J.eq(b.c.mark, 2): Core.mark(run, b.c.x, b.c.y, 2)
	elif (_gt0(d.get("survey")) or J.eq(osk, "crew")) and not J.t(b.c.mark): Core.mark(run, b.c.x, b.c.y, 2)   # 측량사: 거는 칸에 O를 그어 청진으로 캔다. 갱 반장: 일꾼에게 맡긴다
	return b.c

func step(run) -> bool:
	var d = run.d
	var f = d.floor
	var D = deduce(run)
	var tre := []   # D.tre.map(cell).filter(c => ok(c) && reach(c)). 바랜 O는 아직 닿을 수 없는 곳에 있을 수 있어요
	for c in _cells(f, D.tre):
		if _ok(c) and _anyOpenNb(f, c): tre.append(c)
	var mines := _cells(f, D.mine).filter(func(c): return _ok(c))
	var chunkHere: bool = f.get("chunk") != null and not J.t(f.chunk.done)
	var chunkFloor: bool = chunkHere and not J.t(CONFIG.features.get("chunkShown"))   # 덩이 자리를 모르면 X·발파를 쓰지 않는다
	# 불씨: 아는 보물과 O 칸만 캔다. 성냥이 있으면 캘 것이 남았을 때 켠다
	if J.t(d.embersOn):
		var ts := tre.duplicate()
		for c in f.cells:
			var ci = Core.idx(c)
			if _ok(c) and J.eq(c.mark, 2) and D.st[ci] != 1 and D.canT[ci]: ts.append(c)
		if J.t(o.useCons) and ts.size() >= 2:
			var mi := -1
			for k in run.cons.size():
				if J.eq(run.cons[k].id, "match"): mi = k; break
			if mi >= 0 and _okr(Core.useCons(run, mi)): return true
		var t = nearest(run, ts)
		if t != null: return dig(run, t, "ruleDigs")
		return false
	# 아는 지뢰에 X(공짜)
	if not chunkFloor:
		for c in mines:
			if not J.eq(c.mark, 1): Core.mark(run, c.x, c.y, 1)
	var cost = Core.hitCost(run)
	var nextCost = Core.travelCost(run, f.depth + 1)
	# 1) 아는 보물. 광맥꾼은 아는 보물에 O를 다 그어 이어 캐고, 세공사는 촛불이 넉넉하면 O를 그어 살살 캐요
	var osk = Core.charOf(run).get("oSkill")
	if tre.size() and J.eq(osk, "vein"):
		for c in tre:
			if not J.t(c.mark): Core.mark(run, c.x, c.y, 2)
	if tre.size() and d.candle >= cost:
		var t = nearest(run, tre)
		if J.eq(osk, "gentle") and not J.t(t.mark) and d.candle >= Core.oCost(run) + nextCost: Core.mark(run, t.x, t.y, 2)
		return dig(run, t, "ruleDigs")
	# 덩이
	if chunkHere and d.candle > 4:
		var t = chunkTarget(run, D)
		if t != null and dig(run, t, "ruleDigs"): return true
	var unk := []
	for c in _cells(f, D.haz):
		var ci = Core.idx(c)
		if _ok(c) and D.canT[ci] and D.canM[ci]: unk.append(c)
	var stairKnown: bool = f.get("stair") != null and J.t(f.stair.get("found")) and not J.t(f.stair.get("blocked"))   # 첫 판 Day 1 지하 3층은 막힌 계단
	var reserve = nextCost if stairKnown else 0
	# 실수(처음 하는 사람): 가끔 확인 안 한 위험 칸을 친다
	if J.t(o.slip) and unk.size() and _r() < o.slip and d.candle >= cost + reserve:
		var c = unk[floori(_r() * unk.size())]
		m.slips += 1
		if dig(run, c, "gambles"): return true
	# 납부일: 큰 덩이 층까지는 서둘러 내려간다
	var rush: bool = d.get("chunkSpec") != null and not J.t(d.chunkDone) and f.depth < d.chunkSpec.depth and _notFalse(o.get("rush"))
	var overBudget: bool = stairKnown and (safeOnFloor >= (2 if rush else o.safeBudget))
	# 2) 걸기(정책 문턱). 첫 보물이 규칙 추리를 여는 층에서는 체력이 넉넉하면 문턱을 낮춘다
	var opener: bool = useRule and J.t(o.opener) and FORK_OPENER_RULES.find(f.rule) >= 0 and J.eq(f.treasuresDug, 0) and d.hp >= J.or2(o.get("openerHp"), 3)
	var g = null
	if not rush: g = _gamble(run, D, unk, cost, reserve, osk, min(thr(run), o.opener) if opener else thr(run))
	if g != null: return dig(run, g, "gambles")
	# 2-1) 불발 확인(측정용 악용 봇): 걸지 않을 칸에 X를 긋고 불을 붙여 정체를 본다
	if J.t(o.fizzleProbe) and unk.size() and not chunkFloor and d.candle >= Core.igniteCost(run) + cost + reserve:
		var b := _bestUnk(run, D, unk)
		if b.c != null and b.p >= o.fizzleProbe:
			if _okr(Core.approach(run, b.c.x, b.c.y)):
				Core.mark(run, b.c.x, b.c.y, 1)
				var r = Core.ignite(run, b.c.x, b.c.y)
				if _okr(r):
					m.fizzleProbes += 1
					if not J.t(r.get("mines")): m.fizzleProbeT += 1
					return true
			_triedAdd(b.c)
	# 2-2) 불로 걸기: 지뢰일 가능성이 높은 위험 칸에 X를 긋고 불을 붙인다
	if J.t(o.fireThr) and not rush and unk.size() and not chunkFloor and not J.t(o.lazy) and d.candle >= Core.igniteCost(run) + cost + reserve:
		var ft = o.fireThr + (J.or2(o.get("fireUp"), 0) if (Core.streakMult(run) >= 2 or d.hp <= 2) else 0)
		var best = null
		var bp = 1
		var bv = 0
		for c in unk:
			var p = pTreasure(run, D, c)
			if p > ft: continue
			var v: int = _covNbStNot(f, c, D.st, 2)
			if v < J.or2(o.get("fireMinOpen"), 1): continue
			if p < bp or (p == bp and v > bv): bp = p; bv = v; best = c
		if best != null and _okr(Core.approach(run, best.x, best.y)):
			Core.mark(run, best.x, best.y, 1)
			var pw := _consIndex(run, "powder") if J.t(o.useCons) else -1
			var r = Core.useCons(run, pw) if pw >= 0 else Core.ignite(run, best.x, best.y)
			if _okr(r):
				m.fireBets += 1
				if not J.t(r.get("mines")): m.fireMiss += 1
				return true
			_triedAdd(best)
	# 3) 발파: 아는 지뢰 중 주변에 덮인 칸이 많은 것
	if not chunkFloor and d.candle >= Core.igniteCost(run) + nextCost and not J.t(o.lazy) and not (rush and stairKnown):
		var best = null
		var bv = 0
		var cellsF: Array = f.cells
		var Dst: Array = D.st
		var Dtre: Array = D.tre
		var Dmine: Array = D.mine
		for mc in mines:
			var openable := 0
			var hurtT := 0
			var mineN := 0
			for j in _nb(mc):
				if cellsF[j].cover == "open": continue
				if Dst[j] != 2: openable += 1
				if Dtre.has(j): hurtT += 1
				if Dmine.has(j): mineN += 1
			var v: int = openable - hurtT * 3 + mineN
			if v > bv: bv = v; best = mc
		if best != null and bv >= o.blastMinOpen:
			if _okr(Core.approach(run, best.x, best.y)):
				var pw := _consIndex(run, "powder") if J.t(o.useCons) else -1
				if not J.eq(best.mark, 1): Core.mark(run, best.x, best.y, 1)
				var r = Core.useCons(run, pw) if pw >= 0 else Core.ignite(run, best.x, best.y)
				if _okr(r): m.blasts += 1; return true
			_triedAdd(best)
	# 3-1) 계단 후보(밑줄 숫자, 0 옆에 남은 바위)가 있으면 먼저 친다
	if not stairKnown:
		var cands0 := _cells(f, D.stairCand).filter(func(c): return _ok(c))
		if cands0.size() and d.candle >= cost: return dig(run, nearest(run, cands0), "stairDigs")
	# 3-2) 주변 한꺼번에 열기
	if J.t(CONFIG.features.get("chord")) and not J.t(o.get("noChord")) and not overBudget and d.candle >= cost + reserve:
		var ch = chordTarget(run, D)
		if ch != null:
			for q in ch.haz:
				if not J.t(q.mark): Core.mark(run, q.x, q.y, 2 if D.canT[Core.idx(q)] else 1)
			if _okr(Core.travelTo(run, ch.c.x, ch.c.y)):
				var r = Core.chord(run, ch.c.x, ch.c.y)
				if _okr(r):
					m.chords = J.or2(m.get("chords"), 0) + 1
					if stairKnown: safeOnFloor += 1
					return true
			_triedAdd(ch.c)
	# 4) 정보가 되는 안전 칸(계단을 찾은 뒤에는 층마다 상한)
	var safe := _cells(f, D.safe).filter(func(c): return _ok(c))
	var informative := safe.filter(func(c): return _covNbStNot(f, c, D.st, 1) > 0)
	var sc := informative.filter(func(c): return J.indexOf(D.stairCand, Core.idx(c)) >= 0)
	if not overBudget and (sc.size() or informative.size()) and d.candle >= cost + reserve:
		if stairKnown: safeOnFloor += 1
		if sc.size(): return dig(run, nearest(run, sc), "safeDigs")
		if not stairKnown:   # 계단을 아직 모르면 넓게 여는 칸부터(덮인 칸에 많이 닿은 칸)
			var best = null
			var bv = -1e9
			var sw := 1 if (J.t(CONFIG.stairShown) and f.get("stair") != null and not J.t(f.stair.get("blocked"))) else 0   # 계단이 보이면 계단 쪽으로 여는 칸을 고른다
			for c in informative:
				var v = _covNbStIs(f, c, D.st, 0) * 2 - dist(run, c) * 0.25 - (Core.cheb(c.x, c.y, f.stair.x, f.stair.y) * sw if sw else 0)
				if v > bv: bv = v; best = c
			return dig(run, best, "safeDigs")
		return dig(run, nearest(run, informative), "safeDigs")
	# 5) 계단. 내려가기 전에 남은 위험 칸 중 가장 나은 칸에 건다(체력이 넉넉할 때)
	if stairKnown and J.t(o.endThr) and d.hp >= 2 and not rush:
		g = _gamble(run, D, unk, cost, reserve, osk, o.endThr if d.hp >= 3 else max(o.endThr, o.thr.hp2))
		if g != null: return dig(run, g, "gambles")
	# 옛 연장함이 묻힌 층: 내려가기 전에 조금 더 건다
	if stairKnown and f.get("box") != null and J.eq(f.box.get("state"), "buried") and _notFalse(o.get("boxHunt")) and d.hp >= 2 and not rush:
		var et = o.endThr if J.t(o.get("endThr")) else thr(run)
		g = _gamble(run, D, unk, cost, reserve, osk, max(0.3, et - 0.15))
		if g != null: m.boxHunt = J.or2(m.get("boxHunt"), 0) + 1; return dig(run, g, "gambles")
	if stairKnown:
		if d.candle >= nextCost:
			var fopts = f.forkOptions
			var i = pickFork(run, fopts)
			if _okr(Core.travelTo(run, f.stair.x, f.stair.y)):
				leaveFloor(f)
				var r = Core.descend(run, i)
				if _okr(r): return true
		# 내려갈 촛불이 없으면 남은 촛불로 이 층에서 건다
		g = _gamble(run, D, unk, cost, reserve, osk, thr(run))
		if g != null: return dig(run, g, "gambles")
		var rest := safe.filter(func(c): return _anyCovNb(f, c))
		if rest.size() and d.candle >= cost: return dig(run, nearest(run, rest), "safeDigs")
	else:
		var cands := _cells(f, D.stairCand).filter(func(c): return _ok(c))
		if cands.size() and d.candle >= cost: return dig(run, nearest(run, cands), "stairDigs")
		var front := frontier(run, D).filter(func(c): return _ok(c))
		if front.size() and d.candle >= cost:
			var sdOn: bool = J.t(CONFIG.stairShown) and f.get("stair") != null and not J.t(f.stair.get("blocked"))
			var sd := func(c): return Core.cheb(c.x, c.y, f.stair.x, f.stair.y) * 0.01 if sdOn else 0   # 같은 위험이면 계단에 가까운 칸
			# JS와 달리(빠르게): 비교마다 pHaz를 다시 세지 않고 칸마다 한 번 센 값(같은 값)으로 정렬해요
			var key := {}
			for c in front: key[c.y * W + c.x] = pHaz(run, D, c) + sd.call(c)
			J.sort(front, func(a, b): return key[a.y * W + a.x] - key[b.y * W + b.x])
			var c = front[0]
			var ph = pHaz(run, D, c)
			if d.probes > 0 and d.candle >= 3 and ph > 0.15 and c.probe == null:
				if _okr(Core.approach(run, c.x, c.y)):
					var r = Core.probe(run, c.x, c.y)
					if _okr(r): return true
			if J.eq(c.probe, "mine"): _triedAdd(c); return true
			if _gt0(d.get("survey")) and not J.t(c.mark) and ph > 0.15: Core.mark(run, c.x, c.y, 2)   # 측량사: 위험한 칸은 청진으로
			if (d.hp >= 3 and ph <= 0.5) or (J.eq(d.hp, 2) and ph <= 0.34) or ph <= 0.2 or J.eq(c.probe, "safe") or (J.eq(c.mark, 2) and _gt0(d.get("survey"))): return dig(run, c, "guessDigs")
	return false

func _consIndex(run, id: String) -> int:   # run.cons.findIndex(a => a.id === id)
	for k in run.cons.size():
		if J.eq(run.cons[k].id, id): return k
	return -1

func chordTarget(run, D):
	var f = run.d.floor
	var best = null
	var bv = 0
	var cells: Array = f.cells
	var st: Array = D.st
	var isC = D.get("isC")
	for c in cells:
		if c.cover != "open" or (J.t(c.haz) and not J.t(c.removed)) or _triedHas(c): continue
		var n = Core.numAt(f, c)
		if not J.t(n): continue
		var haz := []   # 덮인 이웃 가운데 위험(JS cov.filter(...))
		var nSafe := 0
		var hazC := false   # 위험 가운데 덩이 칸이 있는가
		for j in _nb(c):
			var q = cells[j]
			if q.cover == "open": continue
			if st[j] == 2:
				haz.append(q)
				if isC != null and J.t(isC[j]): hazC = true
			elif st[j] == 1 and not J.t(q.mark) and not _triedHas(q): nSafe += 1
		if haz.size() != n or nSafe < 2 or hazC: continue
		var v = nSafe * 2 - dist(run, c) * 0.25
		if v > bv: bv = v; best = {"c": c, "haz": haz}
	return best

func frontier(run, D) -> Array:
	var f = run.d.floor
	var out := []
	var cells: Array = f.cells
	var st: Array = D.st
	for i in cells.size():
		var c = cells[i]
		if c.cover != "open" and st[i] == 0 and _anyOpenNb(f, c): out.append(c)
	return out

func pHaz(run, D, c):
	var f = run.d.floor
	if J.eq(c.probe, "safe"): return 0.5
	var p = 0.12
	var cells: Array = f.cells
	var st: Array = D.st
	for nj in _nb(c):
		var n = cells[nj]
		if n.cover != "open": continue
		var h := 0
		var u := 0
		for zj in _nb(n):
			if cells[zj].cover == "open": continue
			if st[zj] == 2: h += 1
			elif st[zj] == 0: u += 1
		if u: p = max(p, J.div(Core.numAt(f, n) - h, u))
	return p

# 위험 칸이 보물일 확률. JS와 달리: 지역 변수 m(지뢰 수)은 멤버 m과 겹쳐 mm으로. 남은 보물·지뢰 수 어림: 깊이별 개수 표(+ 갱 상태)에서 이미 없어진 것과 정체를 아는 것을 뺀다
func floorCounts(run, D) -> Dictionary:
	var f = run.d.floor
	var C = CONFIG
	if D.get("__fc") != null: return D.__fc
	var shift = 0
	if C.get("stages") != null: shift = J.or2(C.stages[int(min(run.stamps, C.stages.size() - 1))].get("rowShift"), 0)
	var row = C.density[int(min(f.depth + shift, C.density.size())) - 1]
	var t = row.t
	var mm = row.m
	if J.t(Core.gang(run, "smell")): t += 2; mm += 2
	if J.t(Core.gang(run, "quiet")): t -= 1; mm -= 2
	var tGone := 0
	var mGone := 0
	var U := 0
	var cvT := 0
	var cv := 0
	for c in f.cells:
		if c.cover == "open":
			if J.t(c.removed) and J.eq(c.haz, "treasure"): tGone += 1
			elif J.t(c.removed) and J.eq(c.haz, "mine"): mGone += 1
			continue
		var i = Core.idx(c)
		if D.st[i] == 2:
			if not D.canM[i]: tGone += 1
			elif not D.canT[i]: mGone += 1
			else: U += 1
		elif D.st[i] == 0:
			cv += 1
			if D.canT[i]: cvT += 1
	var tRem = max(0, t - tGone)
	var mRem = max(0, mm - mGone)
	var eCv = max(0, tRem + mRem - U)   # 아직 위험으로 안 보인 칸에 묻힌 수
	var h = min(1, J.div(eCv, cv)) if cv else 0   # 그런 칸 하나가 위험일 확률
	var base = max(0.05, min(0.85, J.div(tRem, U + cvT * h))) if U else 0
	D["__fc"] = {"base": base, "U": U, "tRem": tRem, "mRem": mRem}
	return D.__fc

func pTreasure(run, D, c):
	var f = run.d.floor
	var i = Core.idx(c)
	if not D.canM[i]: return 1
	if not D.canT[i]: return 0
	if J.eq(c.probe, "safe") or J.t(c.fizzle): return 1
	var p = floorCounts(run, D).base
	if not useRule and not _lensNear(f, c): return p   # 빠르게: 아래는 모두 광맥 규칙이나 감정 렌즈 점이 있을 때만 값을 바꿔요
	var cells: Array = f.cells
	var st: Array = D.st
	var canT: Array = D.canT
	var canM: Array = D.canM
	if useRule and J.eq(f.rule, "tally"):
		var k = Core.tallyRow(f, c.y)
		var n := 0
		for x in range(int(CONFIG.W)):
			var j: int = c.y * W + x
			if cells[j].cover != "open" and canT[j] and st[j] != 1: n += 1
		if n: p = min(0.95, J.div(k, n))
	# JS ...filter(z => z.cover !== 'open' && D.canT[idx(z)] && D.st[idx(z)] !== 1).length 들을 칸 번호로 셌어요
	if useRule and J.eq(f.rule, "pair"):
		for nj in Core.NB4O[i]:
			var n = cells[nj]
			if n.cover == "open" and J.t(n.removed) and J.eq(n.haz, "treasure"):
				var k := _cntCan(cells, Core.NB4O[nj], canT, st)
				if k: p = max(p, J.div(1, k))
	if useRule and J.eq(f.rule, "diag"):   # 대각선 광맥: 짝 광맥을 대각선으로 돌린 꼴
		for nj in Core.NB4D[i]:
			var n = cells[nj]
			if n.cover == "open" and J.t(n.removed) and J.eq(n.haz, "treasure"):
				var k := _cntCan(cells, Core.NB4D[nj], canT, st)
				if k: p = max(p, J.div(1, k))
	if useRule and J.eq(f.rule, "trio"):   # 무리 광맥: 캔 보물 옆에 같은 무리가 또 있다
		for nj in Core.NB4O[i]:
			var n = cells[nj]
			if n.cover == "open" and J.t(n.removed) and J.eq(n.haz, "treasure"):
				var k := _cntCan(cells, Core.NB4O[nj], canT, st)
				if k: p = max(p, min(0.9, J.div(1, k)))
	if useRule and (J.eq(f.rule, "minepair") or J.t(f.get("twin"))):
		for nj in Core.NB4O[i]:
			var n = cells[nj]
			if n.cover == "open" and J.t(n.removed) and J.eq(n.haz, "mine"):
				var k := _cntCan(cells, Core.NB4O[nj], canM, st)
				if k: p = min(p, 1 - J.div(1, k))
	# 감정 렌즈 점: 그 숫자의 위험 칸 중 하나 이상이 보물
	for nj in Core.NB8[i]:
		var n = cells[nj]
		if n.cover == "open" and J.t(n.lens):
			var k := 0
			for zj in Core.NB8[nj]:
				if cells[zj].cover != "open" and canT[zj] and st[zj] == 2: k += 1
			if k: p = max(p, min(0.9, J.div(1, k)))
	return p

func _cntCan(cells: Array, nb: PackedInt32Array, can: Array, st: Array) -> int:   # 덮였고 can 이고 안전이 아닌 칸 수
	var k := 0
	for zj in nb:
		if cells[zj].cover != "open" and can[zj] and st[zj] != 1: k += 1
	return k

func _lensNear(f, c) -> bool:   # 둘레에 감정 렌즈 점(열린 칸의 lens)이 있는가
	var cells: Array = f.cells
	for j in _nb(c):
		if cells[j].cover == "open" and J.t(cells[j].lens): return true
	return false

func chunkTarget(run, D):
	var f = run.d.floor
	var C = f.chunk
	var W := int(CONFIG.W)
	var H := int(CONFIG.H)
	var dug: Array = f.cells.filter(func(c): return J.t(c.chunk) and J.t(c.removed))
	var fits := []
	var y := 0
	while y + C.h <= H:
		var x := 0
		while x + C.w <= W:
			var okR := true
			var hz := 0
			var yy := y
			while yy < y + C.h and okR:
				for xx in range(x, x + C.w):
					var c = Core.cellAt(f, xx, yy)
					var i = Core.idx(c)
					if c.cover == "open":
						if not (J.t(c.chunk) and J.t(c.removed)): okR = false; break
					elif D.st[i] == 1 or J.eq(c.probe, "mine"): okR = false; break
					elif D.st[i] == 2: hz += 1
				yy += 1
			if okR:
				var inside := true
				if dug.size():
					for c in dug:
						if not (c.x >= x and c.x < x + C.w and c.y >= y and c.y < y + C.h): inside = false; break
				if not (dug.size() and not inside) and not (not dug.size() and hz < C.w * C.h - 1):
					fits.append({"x": x, "y": y, "hz": hz})
			x += 1
		y += 1
	if not fits.size(): return null
	if not dug.size() and run.d.hp < 2: return null
	J.sort(fits, func(a, b): return b.hz - a.hz)
	var R = fits[0]
	for yy in range(R.y, R.y + C.h):
		for xx in range(R.x, R.x + C.w):
			var c = Core.cellAt(f, xx, yy)
			if c.cover != "open" and not _triedHas(c) and Core.neighbors(f, c.x, c.y).any(func(n): return n.cover == "open"): return c   # 열린 칸과 닿은 덩이 칸만
	return null

func pickFork(run, opts) -> int:
	var d = run.d
	if _r() > o.forkSkill: return floori(_r() * opts.size())
	var best := 0
	var bv = -1
	for i in opts.size():
		var op = opts[i]
		var v
		if J.eq(op.kind, "floor"): v = RULE_PREF.get(op.rule, NAN)   # 없는 광맥이면 JS는 undefined → NaN(비교가 늘 거짓)
		elif J.eq(op.kind, "spring"): v = 7 if d.hp < d.hpMax else 2
		else: v = 3 if (J.t(o.spend) and canSpend(run, 200)) else 0
		if J.t(op.get("chunk")): v += 2
		# 갈림길 덤(R42): 값·촛불·콤보는 조금 더, 샘은 체력이 모자랄 때, 상인 방은 쓸 돈이 있을 때
		var b = op.get("bonus")
		if J.eq(b, "value"): v += 1.5
		elif J.eq(b, "candle"): v += 1.2
		elif J.eq(b, "streak"): v += 1
		elif J.eq(b, "more"): v += (0.8 if d.hp >= 2 else -1)
		elif J.eq(b, "spring"): v += (3 if d.hp < d.hpMax else 0.5)
		elif J.eq(b, "merchant"): v += (1 if (_notFalse(o.spend) and canSpend(run, 200)) else 0)
		if v > bv: bv = v; best = i
	return best

# ---------- 상점 ----------
func estIncome(run):
	var h: Array = run.history.slice(maxi(0, run.history.size() - 3))
	if not h.size(): return 200
	var sum = 0
	for x in h: sum += x.income
	return J.div(sum, h.size())

func canSpend(run, price) -> bool:
	var np = Core.nextPayment(run)
	if not J.t(np): return true
	var days = np.day - run.day   # 상점은 그날 밤: 남은 날 수만큼 더 번다
	var est = estIncome(run)
	if J.t(o.get("prudent")):
		var h: Array = run.history.slice(maxi(0, run.history.size() - 3)).map(func(x): return x.income)
		if h.size(): est = min(est, J.minOf(h) * 1.2)
	var need = np.amount - est * days * o.reserveK
	return run.cash - price >= need

func wants(run, id) -> bool:
	if J.eq(o.buy, "naive") and not J.t(o.buyList): return true   # 신중(처음 하는 사람)은 아무거나 사요
	var L: Array = o.buyList if J.t(o.buyList) else TOOL_PREF   # 잰 값이 없는(봇이 못 쓰는) 도구는 사지 않아요
	return J.indexOf(L, id) >= 0

# 옛 연장함: 가장 앞 순위를 고르고, 칸이 가득이면 가진 것 가운데 가장 뒤 순위와 바꿔요(새 것이 더 앞일 때만). 아니면 곽 씨에게 넘겨요
func takeBox(run) -> void:
	var B = run.boxOffer
	if J.t(B.get("keep")):   # 유품은 늘 챙겨요
		Core.chooseBox(run, -1 if J.t(o.get("noKeep")) else 0)
		m.keeps = J.or2(m.get("keeps"), 0) + (0 if J.t(o.get("noKeep")) else 1)
		return
	var bi := -1
	var br = 1e9
	for i in B.opts.size():
		var r = rank(B.opts[i])
		if r < br: br = r; bi = i
	if bi < 0: Core.chooseBox(run, -1); return
	if Core.slotsUsed(run) < Core.slotsOf(run) and _okr(Core.chooseBox(run, bi)): buys.append({"day": run.day, "id": B.opts[bi], "where": "box"}); return   # 소모품도 칸을 차지해요
	var worst = worstOwned(run, true)
	if J.t(worst) and rank(worst) > br and _okr(Core.chooseBox(run, bi, worst)): buys.append({"day": run.day, "id": B.opts[bi], "where": "box"})
	if run.get("boxOffer") != null: Core.chooseBox(run, -1)   # 못 챙겼으면 곽 씨에게 넘겨요

func worstOwned(run, adding):
	var w = null
	var wr = -1
	for id in run.owned:
		if not J.t(Core.canRemove(run, id, adding)): continue
		var r = rank(id)
		if r > wr: wr = r; w = id
	return w

# 도장 날 금고가 모자라면: 조금 모자라면 덜 아끼는 도구부터 팔고, 많이 모자라면 심 씨에게 빌려요
func rescue(run) -> void:
	var P = run.payment
	var L = Core.loanInfo(run)
	var short = P.amount - run.cash
	var sellSum = 0
	for id in run.owned.filter(func(x): return J.t(Core.canRemove(run, x, false))): sellSum += Core.sellPrice(run, id)
	if J.t(o.get("noLoan")) or not J.t(L) or not J.t(L.get("ok")) or (sellSum >= short and short <= P.amount * 0.25):
		while run.cash < P.amount:
			var w = worstOwned(run, false)
			if not J.t(w): break
			Core.sellBack(run, w)
			m.sold = J.or2(m.get("sold"), 0) + 1
		if run.cash >= P.amount: Core.payNow(run); return
	var L2 = Core.loanInfo(run)
	if J.t(L2) and J.t(L2.get("ok")) and not J.t(o.get("noLoan")):
		Core.takeLoan(run)
		m.loans = J.or2(m.get("loans"), 0) + 1

func rank(id) -> int:
	var L: Array = o.buyList if J.t(o.buyList) else TOOL_PREF
	var r := J.indexOf(L, id)
	return 99 if r < 0 else r

func shop(run) -> void:
	var fz = run.shop.get("fuse")
	for id in (fz.duplicate() if fz != null else []):   # 합칠 수 있으면 늘 합쳐요
		if _okr(Core.fuse(run, id)): m.fused = J.or2(m.get("fused"), 0) + 1
	if not J.t(o.spend): return
	var st: Array = run.shop.stock
	var order := []
	for i in st.size():
		if J.t(st[i]) and not J.t(_numKeyGet(run.shop.sold, i)): order.append({"id": st[i], "i": i})
	if J.eq(o.buy, "naive"): _v8Sort(order, func(_a, _b): return _r() - 0.5)   # JS: order.sort(() => this.rng() - 0.5) — 비교 순서까지 V8과 같게
	else: J.sort(order, func(a, b): return rank(a.id) - rank(b.id))
	for x in order:
		var t = Core.TOOL_BY_ID[x.id]
		if not J.eq(t.kind, "passive"):
			# 소모품: 화약은 발파를 쓰는 정책만, 칸이 비고 납부 여유가 있을 때 1개
			if J.t(o.useCons) and J.eq(x.id, "powder") and canSpend(run, Core.priceOf(run, x.id, false) + 100):
				var r = Core.buy(run, x.i)
				if _okr(r): buys.append({"day": run.day, "id": x.id})
			continue
		if not wants(run, x.id): continue
		if Core.slotsUsed(run) >= Core.slotsOf(run): break
		if canSpend(run, Core.priceOf(run, x.id, false)):
			var r = Core.buy(run, x.i)
			if _okr(r): buys.append({"day": run.day, "id": x.id})

func pickOrder(run) -> int:
	if J.eq(o.buy, "naive"): return floori(_r() * run.orders.size())
	var best := 0
	var bv = 1e9
	for i in run.orders.size():
		var r := ORDER_PREF.find(run.orders[i].id)
		if r < bv: bv = r; best = i
	return best

# 한 판을 끝까지(계약 해지 포함). 반환: { final, days: [...], run, bot, buys, pays }
# opts.policy: 'cautious' | 'normal' | 'greedy'. opts.tutorial을 주지 않으면 정책 기본값(신중 = 첫 판 고정 층)
# opts.mutations: { 8: ['twin'], ... } 변덕 배정을 덮어쓴다(측정용). opts.trace: Callable(run), 단계마다 불러요
static func playRun(Core, seed: int, opts: Dictionary = {}) -> Dictionary:
	var bot = new(Core, J.assign({"botSeed": seed}, [opts]))   # Bot.new(...). 클래스 이름 없이도 불리게(가져오기 전 문법 검사)
	var tut: bool = J.t(opts.tutorial) if opts.get("tutorial") != null else J.t(bot.o.get("tutorial"))
	var run = Core.newRun(seed, {"tutorial": tut, "grade": J.or2(opts.get("grade"), 1), "char": opts.get("char")})
	if J.t(opts.get("mutations")): run.mutationPlan = J.assign({}, [opts.mutations])
	if J.t(opts.get("startTools")):
		for id in opts.startTools:
			run.owned.append(id); run.paidFor[id] = Core.TOOL_BY_ID[id].price
	var days := []
	var pays := []
	var guard := 0
	var endless := J.t(opts.get("endless"))
	while true:
		# JS: (run.phase !== 'final' || (opts.endless && ... && Core.continueEndless(run).ok)) && guard++ < (opts.endless ? 600 : 200)
		var cont := false
		if run.phase != "final": cont = true
		elif endless and J.t(run.get("final")) and J.t(run.final.get("success")) and not J.t(run.get("endless")) and _okr(Core.continueEndless(run)): cont = true   # endless: 마지막 도장 뒤 끝없는 갱으로
		if not cont: break
		var g0 := guard
		guard += 1
		if not (g0 < (600 if endless else 200)): break
		var tr = opts.get("trace")
		if typeof(tr) == TYPE_CALLABLE: tr.call(run)   # Godot 이식 맞춰 보기: 단계마다 상태 한 줄
		# 판 저장 시험: JS는 JSON으로 저장했다 되살려요. 여기서는 깊은 복사로 대신해요(숫자 키가 글자가 되는 것 같은 JSON 차이는 흉내 내지 않아요)
		if J.t(opts.get("roundTrip")): run = J.clone(run)
		if run.get("boxOffer") != null: bot.takeBox(run); continue   # 옛 연장함 고르기가 먼저
		var giftOpts = run.get("giftOpts")
		if run.phase == "deed" and not J.t(run.get("giftDone")) and giftOpts != null and giftOpts.size() and not J.t(opts.get("noGift")):   # 중개소 선물(R43): 구매 선호 순서에서 가장 앞
			var gi := 0
			var gr = 1e9
			for i in giftOpts.size():
				var r := TOOL_PREF.find(giftOpts[i])
				if r >= 0 and r < gr: gr = r; gi = i
			Core.toGift(run); Core.chooseGift(run, gi); continue
		if run.phase == "gift":   # 도장 선물: 다음 도장까지 여유가 있으면 도구, 모자라면 금고 돈
			var gi := -1
			if Core.slotsUsed(run) < Core.slotsOf(run) and run.giftOpts.size() and (J.eq(bot.o.buy, "naive") or bot.canSpend(run, 0)):
				if J.eq(bot.o.buy, "naive"): gi = floori(bot._r() * run.giftOpts.size())
				else:
					var gr = 1e9
					for i in run.giftOpts.size():
						var r = bot.rank(run.giftOpts[i])
						if r < gr: gr = r; gi = i
			if J.t(opts.get("rewardCash")): gi = -1
			var r = Core.chooseGift(run, gi)
			if _okr(r) and J.t(r.get("id")): bot.buys.append({"day": run.day, "id": r.id, "where": "reward"})
			if not _okr(r): Core.chooseGift(run, -1)
			continue
		if run.phase == "deed" or run.phase == "board" or run.phase == "ready":
			if run.orders.size(): Core.chooseOrder(run, bot.pickOrder(run))
			Core.startDay(run)
			continue
		if run.phase == "mine" or run.phase == "room":
			var before: Dictionary = bot.m.duplicate()
			bot.playDay(run)
			var h = run.history[run.history.size() - 1]
			var dm := {}
			for k in bot.m.keys(): dm[k] = bot.m[k] - J.or2(before.get(k), 0)
			var muts = _numKeyGet(run.mutationPlan, h.day)
			days.append({"day": h.get("day"), "income": h.get("income"), "gross": h.get("gross"), "collapsed": h.get("collapsed"), "depth": h.get("depth"), "stats": h.get("stats"), "bot": dm,
				"lines": J.assign({}, [J.g(run.settle, "lines")]), "owned": run.owned.duplicate(), "mutations": (muts.duplicate() if J.t(muts) else []),
				"order": ({"id": run.order.id, "done": run.order.get("done")} if J.t(run.get("order")) else null)})
			continue
		if run.phase == "settle": Core.afterSettle(run); continue
		if run.phase == "payment" and J.t(run.payment.get("pending")): bot.rescue(run)
		if run.phase == "payment":
			pays.append({"day": run.day, "before": run.payment.get("before"), "amount": run.payment.amount, "ok": run.payment.get("ok")})
			Core.afterPayment(run)
			continue
		if run.phase == "shop": bot.shop(run); Core.nextDay(run); continue
		push_error("unknown phase " + J.str_(run.phase))   # JS: throw new Error
		break
	return {"final": run.get("final"), "days": days, "run": run, "bot": bot.m, "buys": bot.buys, "pays": pays}
