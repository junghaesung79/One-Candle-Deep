# prototype/tests/tools_info.test.ts 를 옮긴 것: 분필·정보·보물·광맥 도구(reviews/23 3.4~3.6)
# 판 하나를 만들고 도구를 쥐여 그 장면을 직접 꾸며요
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

const DESC := {
	"sheet": "층을 떠날 때 그은 X가 모두 지뢰였으면 X 하나마다 촛불 1을 얻습니다. 한 층에 6까지입니다",
	"fadebrush": "바랜 O 칸을 캐면 콤보가 2개 단계 오릅니다",
	"sootmap": "층마다 한 번, 발파로 지뢰가 터진 자리에서 두 걸음 떨어진 보물 한 칸에 O가 그어집니다",
	"nervemark": "숫자로 확실히 알 수 있는 칸이 하나도 없을 때 캔 칸이 보물이면 콤보가 2개 단계 오릅니다",
	"countlamp": "숫자로 확실히 알 수 있는 칸이 없으면 등불이 꺼져 알려 줍니다",
	"scale": "층마다 한 번, 촛불 3을 써서 숫자 하나를 지뢰 몇 개와 보물 몇 개로 나눠 보여 줍니다",
	"dowse": "하루 한 번, 고른 칸 주변 5×5 안에 보물이 몇 개인지 알려 줍니다",
	"paireye": "짝 광맥 층에서 보물을 캐면 그 보물의 짝이 묻힌 칸이 반짝입니다",
	"borderline": "테두리 광맥 층의 보물은 값이 60 높습니다",
	"tallyrule": "눈금 광맥 층에서 한 줄의 보물을 다 캐면 촛불 3을 얻습니다",
	"minepairbook": "지뢰 짝 광맥 층에서 짝을 이룬 지뢰 둘이 한 번의 발파로 함께 터지면 그 자리에 금 알갱이가 남습니다",
	"veincollector": "오늘 아직 들어가지 않은 광맥의 층에 들어갈 때마다 그날 보물 값이 10%씩 오릅니다",
	"jewelglass": "청록 보석을 캐면 콤보가 1개 단계 더 오릅니다",
	"gobletstand": "금잔을 캐면 콤보가 끝까지 오릅니다",
	"chunkchisel": "큰 덩이 값이 50% 높습니다",
	"plumbline": "세로줄 광맥 층에서 보물을 캐면 그 세로줄 바로 양옆 줄에 묻힌 지뢰에 X가 그어집니다",
	"crosspick": "대각선 광맥 층에서 대각선으로 붙은 두 보물을 잇달아 캐면 콤보가 1개 단계 더 오릅니다",
	"triosack": "무리 광맥 층에서 한 무리의 셋째 보물을 캐면 그 보물 값이 40 높습니다",
	"bandcharm": "금 띠 광맥 층에서 보물을 캐면 콤보가 2개 단계 더 오릅니다",
	"lonechest": "외톨이 광맥 층에서 캔 보물은 값이 두 배입니다",
	"colsledger": "세로줄 광맥 층에서 한 세로줄의 마지막 보물을 캐면 그 보물 값이 세 배입니다",
}

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["v2.2 진열에 모두 나오고 문장은 목록 그대로예요", t_pool],
		["현장 검수표: 손으로 그은 X가 모두 맞으면 X마다 촛불 1, 틀린 X가 있으면 없음, 바랜 X는 안 셈", t_sheet],
		["바랜 자국 솔: 바랜 O 칸을 캐면 콤보 2개 단계", t_fadebrush],
		["검댕 지도: 발파하면 두 걸음 떨어진 보물 칸에 O, 층마다 한 번", t_sootmap],
		["안전등과 배짱 표: 숫자로 확실한 칸이 없을 때를 알아요", t_lamp],
		["보물 저울(누름): 숫자 하나를 지뢰와 보물로 나눠요, 층마다 한 번, 촛불 3", t_scale],
		["수맥 추(누름): 5×5 안의 보물 수, 하루 한 번", t_dowse],
		["짝 눈: 짝 층에서 캐면 짝이 반짝여요", t_paireye],
		["테두리 금줄: 테두리 층 보물 값 +60", t_borderline],
		["눈금 자: 한 줄을 다 캐면 촛불 3", t_tallyrule],
		["지뢰 짝 장부: 짝 지뢰 둘을 한 번에 터뜨리면 금 알갱이", t_minepairbook],
		["광맥 수집가: 오늘 들어간 광맥 가짓수마다 보물 값 +10%", t_veincollector],
		["보석상 돋보기와 금잔 받침: 등급에 따라 콤보", t_gems],
		["큰 덩이 정: 큰 덩이 값 +50%", t_chunkchisel],
		["다림줄: 세로줄 층에서 캐면 양옆 줄의 지뢰에 X", t_plumbline],
		["엇갈린 곡괭이: 대각선 짝을 잇달아 캐면 콤보 1개 단계 더", t_crosspick],
		["무리 자루: 한 무리의 셋째 보물 값 +40", t_triosack],
		["띠 부적: 금 띠 층에서 보물을 캐면 콤보 2개 단계 더(R141)", t_bandcharm],
		["외톨이 보물함: 외톨이 층 보물 값 두 배(R141)", t_lonechest],
	]

# ---------- 장면 도우미 ----------
func fresh(owned: Array, seed: int = 4242) -> Dictionary:   # 첫날 광산 안. 도구는 하루를 열기 전에 쥐여요
	var r: Dictionary = Core.newRun(seed); r.owned = owned.duplicate(); Core.startDay(r); r.d.candle = 80; return r

func useFloor(r: Dictionary, rule: String, seed: int = 1234, depth: int = 2, chunk = null) -> Dictionary:   # 지금 층을 그 광맥의 새 층으로
	var f: Dictionary = Core.genFloor({"depth": depth, "rule": rule, "sx": 7, "sy": 5, "seed": seed, "chunk": chunk})
	r.d.floor = f
	return f

func freeNb(f: Dictionary, c: Dictionary):
	return T.first(Core.neighbors(f, c.x, c.y), func(n): return not J.t(n.haz) and not J.t(n.stair))

func standBy(r: Dictionary, c: Dictionary):
	var n = freeNb(r.d.floor, c)
	n.cover = "open"; r.d.px = n.x; r.d.py = n.y; r.d.candle = max(r.d.candle, 40)
	return n

func dig(r: Dictionary, c: Dictionary):
	standBy(r, c)
	return Core.hit(r, c.x, c.y)

func treasures(f: Dictionary) -> Array:
	return f.cells.filter(func(c): return c.haz == "treasure" and not J.t(c.removed) and c.cover != "open" and not T.kt(c, "box") and freeNb(f, c) != null)

func lastGain(r: Dictionary):
	var g: Array = r.fx.filter(func(e): return J.eq(e.get("t"), "gain"))
	return g[g.size() - 1] if g.size() else null

func guessFloor(r: Dictionary) -> Dictionary:   # 숫자 하나만 열린 맨땅 층: 그 숫자로는 아무 칸도 확실하지 않아요
	var f := useFloor(r, "plain", 777, 2)
	var c = T.first(f.cells, func(q): return not J.t(q.haz) and not J.t(q.stair) and Core.numAt(f, q) >= 1 and Core.numAt(f, q) <= 3 and Core.neighbors(f, q.x, q.y).any(func(n): return n.haz == "treasure" and not T.kt(n, "box")) and Core.neighbors(f, q.x, q.y).all(func(n): return not J.t(n.stair)))
	c.cover = "open"; r.d.px = c.x; r.d.py = c.y
	return {"f": f, "c": c, "t": T.first(Core.neighbors(f, c.x, c.y), func(n): return n.haz == "treasure" and not T.kt(n, "box"))}

# ---------- 사례 ----------
func t_pool():
	var pool: Array = Core.toolPool().map(func(t): return t.id)
	for id in DESC.keys():
		var t = Core.TOOL_BY_ID.get(id)
		T.check(t != null and pool.has(id), id + " in the v22 pool")
		T.check(t != null and t.desc == DESC[id], id + " desc matches reviews/23")
		T.check(t != null and t.kind == "passive" and ["일반", "고급", "희귀"].has(t.rarity), id + " rarity")
	T.check(Core.TOOL_BY_ID.sheet.sets.has("21"), "sheet still in v2.1")
	return true

func _sheetOne(wrong: bool, fadedOnly: bool):
	var r := fresh(["sheet"])
	var f: Dictionary = r.d.floor
	var ms: Array = f.cells.filter(func(c): return c.haz == "mine" and c.cover != "open" and not J.t(c.mark))
	if fadedOnly:
		ms[0].mark = 1; ms[0].faded = 1; ms[0].givenX = true
	else:
		Core.mark(r, ms[0].x, ms[0].y, 1); Core.mark(r, ms[1].x, ms[1].y, 1)
	if wrong:
		var e = T.first(f.cells, func(c): return not J.t(c.haz) and c.cover != "open" and not J.t(c.mark) and not J.t(c.stair))
		Core.mark(r, e.x, e.y, 1)
	var c0 = r.d.candle
	Core.returnUp(r)
	return r.d.candle - c0

func t_sheet():
	T.eq(_sheetOne(false, false), 2, "two right X give candle 2")
	T.eq(_sheetOne(true, false), 0, "a wrong X gives nothing")
	T.eq(_sheetOne(false, true), 0, "faded X does not count")
	return true

func _brush(owned: Array, faded: bool):
	var r := fresh(owned)
	var f := useFloor(r, "plain", 31)
	var t: Dictionary = treasures(f)[0]
	t.mark = 2
	if faded: t.faded = 2
	r.d.streak = 0
	dig(r, t)
	return r.d.streak

func t_fadebrush():
	T.eq(_brush(["fadebrush"], true), 2, "faded O: +2 steps")
	T.eq(_brush(["fadebrush"], false), 1, "plain O: +1 step")
	T.eq(_brush([], true), 1, "without the tool: +1 step")
	return true

func t_sootmap():
	var r := fresh(["sootmap"])
	var f := useFloor(r, "plain", 55)
	var setup := func(m):   # 지뢰 m에서 두 걸음 떨어진 빈 칸 하나를 보물로
		var ring: Array = f.cells.filter(func(c): return Core.cheb(c.x, c.y, m.x, m.y) == 2 and not J.t(c.haz) and not J.t(c.stair) and c.cover != "open")
		ring[0].haz = "treasure"; ring[0].tier = 1
		standBy(r, m); Core.mark(r, m.x, m.y, 1); r.d.candle = 80
		return Core.ignite(r, m.x, m.y)
	var os := func(): return f.cells.filter(func(c): return c.cover != "open" and c.mark == 2).size()
	var lone := func(c): return c.haz == "mine" and freeNb(f, c) != null and Core.neighbors(f, c.x, c.y).all(func(n): return n.haz != "mine")
	var mines: Array = f.cells.filter(lone)
	var res = setup.call(mines[0])
	T.check(T.kt(res, "ok") and res.mines >= 1, "blast went off")
	var marked: Array = f.cells.filter(func(c): return c.cover != "open" and c.mark == 2)
	T.check(marked.size() == 1 and marked[0].haz == "treasure" and Core.cheb(marked[0].x, marked[0].y, mines[0].x, mines[0].y) == 2, "one treasure two steps away got an O")
	var far = T.first(mines, func(m): return Core.cheb(m.x, m.y, mines[0].x, mines[0].y) > 4 and m.cover != "open")
	setup.call(far)
	T.eq(os.call(), 1, "only once per floor")
	return true

func t_lamp():
	var r := fresh(["countlamp", "nervemark"])
	var G := guessFloor(r)
	T.eq(Core.sureCells(r).size(), 0, "one open number: nothing sure")
	T.eq(Core.TOOL_BY_ID.countlamp.iconNow.call(r), "lanternOff", "lamp is out")
	r.d.streak = 0; r.d.candle = 80; Core.hit(r, G.t.x, G.t.y)
	T.eq(r.d.streak, 2, "guess hit on treasure: +2 steps")
	# 확실한 칸이 있으면(바랜 O) 등불이 켜지고 배짱 표는 그대로
	var r2 := fresh(["countlamp", "nervemark"])
	var G2 := guessFloor(r2)
	var o = T.first(G2.f.cells, func(c): return c.haz == "treasure" and c.cover != "open" and not is_same(c, G2.t) and Core.cheb(c.x, c.y, G2.c.x, G2.c.y) > 2)
	o.mark = 2; o.faded = 2
	T.check(Core.sureCells(r2).size() >= 1 and Core.TOOL_BY_ID.countlamp.iconNow.call(r2) == "lantern", "a sure cell lights the lamp")
	r2.d.streak = 0; r2.d.candle = 80; Core.hit(r2, G2.t.x, G2.t.y)
	T.eq(r2.d.streak, 1, "not a guess: +1 step")
	var r3 := fresh([])
	var G3 := guessFloor(r3)
	r3.d.streak = 0; r3.d.candle = 80; Core.hit(r3, G3.t.x, G3.t.y)
	T.eq(r3.d.streak, 1, "without the tool: +1 step")
	return true

func t_scale():
	var r := fresh(["scale"])
	var f: Dictionary = r.d.floor
	var n = T.first(f.cells, func(c): return c.cover == "open" and not J.t(c.haz) and Core.numAt(f, c) > 0)
	var m: int = Core.neighbors(f, n.x, n.y).filter(func(q): return q.haz == "mine" and not J.t(q.removed)).size()
	var t: int = Core.neighbors(f, n.x, n.y).filter(func(q): return q.haz == "treasure" and not J.t(q.removed)).size()
	var TL: Dictionary = Core.TOOL_BY_ID.scale
	T.eq(Core.toolBadge(r, "scale"), "1", "one use left")
	var empty = T.first(f.cells, func(c): return c.cover == "open" and Core.numAt(f, c) == 0)
	if empty != null: T.check(T.kt(Core.useTool(r, "scale", empty.x, empty.y), "bad"), "a zero cell is refused")
	var c0 = r.d.candle
	var res = Core.useTool(r, "scale", n.x, n.y)
	T.check(T.kt(res, "ok") and J.eq(res.split.m, m) and J.eq(res.split.t, t) and T.kt(n, "scaled"), "split matches the cells")
	T.eq(r.d.candle, c0 - 3, "costs candle 3")
	T.check(Core.toolBadge(r, "scale") == "" and J.eq(TL.left.call(r), 0) and T.kt(Core.useTool(r, "scale", n.x, n.y), "spent"), "second use on the same floor refused")
	T.check(not T.kt(Core.useTool(fresh([]), "scale", n.x, n.y), "ok"), "needs the tool")
	return true

func t_dowse():
	var r := fresh(["dowse"])
	var f: Dictionary = r.d.floor
	var want := 0
	for y in range(3, 8):
		for x in range(5, 10):
			var c: Dictionary = Core.cellAt(f, x, y)
			if c.haz == "treasure" and not J.t(c.removed): want += 1
	var c0 = r.d.candle
	var res = Core.useTool(r, "dowse", 7, 5)
	T.check(T.kt(res, "ok") and J.eq(res.n, want) and f.get("dowse") != null and f.dowse.x == 7, "counts treasures in 5x5")
	T.eq(r.d.candle, c0, "no candle")
	T.check(T.kt(Core.useTool(r, "dowse", 3, 3), "spent"), "once a day")
	Core.debugSkipDay(r); Core.startDay(r)
	T.check(J.eq(Core.TOOL_BY_ID.dowse.left.call(r), 1) and T.kt(Core.useTool(r, "dowse", 7, 5), "ok"), "next day again")
	return true

func _pair(owned: Array) -> bool:
	var r := fresh(owned)
	var f := useFloor(r, "pair", 91)
	var t = T.first(treasures(f), func(c): return Core.orthN(f, c.x, c.y).any(func(n): return n.haz == "treasure" and n.cover != "open"))
	var mate = T.first(Core.orthN(f, t.x, t.y), func(n): return n.haz == "treasure")
	dig(r, t)
	return mate.get("glint") == true

func t_paireye():
	T.check(_pair(["paireye"]), "mate glints")
	T.check(not _pair([]), "no glint without the tool")
	return true

func _border(owned: Array):
	var r := fresh(owned)
	var f := useFloor(r, "border", 12)
	var t: Dictionary = treasures(f)[0]
	r.d.streak = 0
	var p0 = r.d.pocket
	dig(r, t)
	return r.d.pocket - p0

func t_borderline():
	T.eq(_border(["borderline"]) - _border([]), 60, "plus 60 at stage 1, combo x1")
	return true

func t_tallyrule():
	var r := fresh(["tallyrule"])
	var f := useFloor(r, "tally", 21)
	var t: Dictionary = treasures(f)[0]
	var row: Array = f.cells.filter(func(c): return c.y == t.y and c.haz == "treasure" and not is_same(c, t))
	for c in row: c.removed = true; c.cover = "open"
	standBy(r, t); r.d.candle = 50
	Core.hit(r, t.x, t.y)
	T.eq(r.d.candle, 50 - 1 + 3, "last treasure of the row: candle +3")
	var r2 := fresh(["tallyrule"])
	var f2 := useFloor(r2, "tally", 21)
	var t2: Dictionary = treasures(f2)[0]
	var other = T.first(f2.cells, func(c): return c.y == t2.y and Core.cheb(c.x, c.y, t2.x, t2.y) > 2 and not J.t(c.haz) and not J.t(c.stair))
	other.haz = "treasure"; other.tier = 1   # 같은 줄에 보물이 하나 더 남아요
	standBy(r2, t2); r2.d.candle = 50; Core.hit(r2, t2.x, t2.y)
	T.eq(r2.d.candle, 49, "row not done: nothing")
	return true

func _minepair(owned: Array) -> Dictionary:
	var r := fresh(owned)
	var f := useFloor(r, "minepair", 44)
	var a = T.first(f.cells, func(c): return c.haz == "mine" and freeNb(f, c) != null and Core.orthN(f, c.x, c.y).any(func(n): return n.haz == "mine"))
	standBy(r, a); Core.mark(r, a.x, a.y, 1); r.d.streak = 0; r.d.candle = 80
	var p0 = r.d.pocket
	var res = Core.ignite(r, a.x, a.y)
	return {"gain": r.d.pocket - p0, "mines": res.mines, "streak": r.d.streak}

func t_minepairbook():
	var w := _minepair(["minepairbook"])
	var wo := _minepair([])
	T.check(w.mines >= 2 and J.eq(w.gain - wo.gain, CONFIG.treasureValue["1"]), "one nugget per pair")
	T.eq(w.streak, wo.streak, "the nugget does not raise the combo")
	return true

func t_veincollector():
	var r := fresh(["veincollector"])
	T.eq(Core.toolBadge(r, "veincollector"), "1", "first floor counts one vein")
	var f: Dictionary = r.d.floor
	f.stair.found = true; f.forkOptions = Core.forkOptions(r, f.depth + 1)
	var k: int = T.findIndex(f.forkOptions, func(o): return J.eq(o.get("kind"), "floor") and o.get("rule") != f.rule)
	r.d.px = f.stair.x; r.d.py = f.stair.y; r.d.candle = 80
	T.check(k >= 0 and T.kt(Core.descend(r, k), "ok"), "went down to a different vein")
	T.eq(Core.toolBadge(r, "veincollector"), "2", "two veins today")
	var t: Dictionary = treasures(r.d.floor)[0]
	dig(r, t)
	T.check(absf(lastGain(r).bonus - 0.2) < 1e-9, "treasure +20%")
	return true

func _gem(owned: Array, tier: int) -> Dictionary:
	var r := fresh(owned)
	var f := useFloor(r, "plain", 61)
	var t: Dictionary = treasures(f)[0]
	t.tier = tier; r.d.streak = 0
	dig(r, t)
	return {"s": r.d.streak, "cap": Core.streakCapIdx(r)}

func t_gems():
	T.check(_gem(["jewelglass"], 2).s == 2 and _gem(["jewelglass"], 1).s == 1 and _gem([], 2).s == 1, "gem: one more step")
	var g := _gem(["gobletstand"], 3)
	T.check(J.eq(g.s, g.cap) and _gem(["gobletstand"], 2).s == 1, "goblet: up to the cap")
	return true

func _chunk(owned: Array):
	var r := fresh(owned)
	var f := useFloor(r, "plain", 71, 3, {"depth": 3, "w": 2, "h": 2, "value": 60})
	for c in f.cells.filter(func(q): return q.haz == "chunk"):
		if c.cover != "open": dig(r, c)
	var es: Array = r.fx.filter(func(q): return J.eq(q.get("t"), "gain") and J.t(q.get("chunk")))
	return es[es.size() - 1].bonus if es.size() else -1

func t_chunkchisel():
	T.check(absf(_chunk(["chunkchisel"]) - 0.5) < 1e-9 and J.eq(_chunk([]), 0), "chunk bonus 50%")
	return true

func _plumb(owned: Array) -> Dictionary:
	var r := fresh(owned)
	var f := useFloor(r, "cols", 17)
	var t: Dictionary = treasures(f)[0]
	dig(r, t)
	var side: Array = f.cells.filter(func(c): return (c.x == t.x - 1 or c.x == t.x + 1) and c.cover != "open")
	return {"mines": side.filter(func(c): return c.haz == "mine" and not J.t(c.removed)), "x": side.filter(func(c): return c.mark == 1), "side": side}

func t_plumbline():
	var w := _plumb(["plumbline"])
	T.check(w.mines.size() > 0 and w.mines.all(func(c): return c.mark == 1 and J.eq(c.get("faded"), 1)) and w.x.all(func(c): return c.haz == "mine"), "all side-column mines get a right X, nothing else")
	T.eq(_plumb([]).x.size(), 0, "no X without the tool")
	return true

func _cross(owned: Array):
	var r := fresh(owned)
	var f := useFloor(r, "diag", 23)
	var p = T.first(f.diagPairs, func(P): return P.all(func(i): return freeNb(f, f.cells[i]) != null))
	r.d.streak = 0; dig(r, f.cells[p[0]]); dig(r, f.cells[p[1]])
	return r.d.streak

func t_crosspick():
	T.check(J.eq(_cross(["crosspick"]), 3) and J.eq(_cross([]), 2), "second of the pair: +1 more")
	return true

func _trio(owned: Array) -> Array:
	var r := fresh(owned)
	var f := useFloor(r, "trio", 29)
	var g = T.first(f.groups, func(G): return G.all(func(i): return not T.kt(f.cells[i], "box") and freeNb(f, f.cells[i]) != null))
	var bases := []
	for i in g:
		if f.cells[i].cover != "open":
			dig(r, f.cells[i])
			bases.append(lastGain(r).base - CONFIG.treasureValue[J.k(f.cells[i].tier)])
	return bases

func t_triosack():
	var b := _trio(["triosack"])
	T.check(b.size() == 3 and J.eq(b[0], 0) and J.eq(b[1], 0) and J.eq(b[2], 40), "only the third gets +40")
	T.check(_trio([]).all(func(x): return J.eq(x, 0)), "nothing without the tool")
	return true

func _band(owned: Array):
	var r := fresh(owned)
	var f := useFloor(r, "band", 37)
	var t: Dictionary = treasures(f)[0]
	r.d.streak = 0; dig(r, t)
	return r.d.streak

func t_bandcharm():
	T.check(J.eq(_band(["bandcharm"]), 3) and J.eq(_band([]), 1), "band: +2 extra steps")
	return true

func _lone(owned: Array):   # 와르르 자갈은 빼고 보물 값만
	var r := fresh(owned)
	var f := useFloor(r, "lonely", 21)
	var t: Dictionary = treasures(f)[0]
	r.d.streak = 0
	var p0 = r.d.pocketLines.treasure
	dig(r, t)
	return r.d.pocketLines.treasure - p0

func t_lonechest():
	var a = _lone(["lonechest"])
	var b = _lone([])
	T.check(b > 0 and a >= b * 2 - 1 and a <= b * 2 + 1, "lonely: double value " + J.str_(a) + " " + J.str_(b))
	return true
