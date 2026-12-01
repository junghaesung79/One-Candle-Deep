# prototype/tests/tools_cons.test.ts 를 옮긴 것: 소모품 도구(reviews/23 3.10) 열다섯 가지
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

const IDS := ["herbbag", "wickshears", "atlas", "matchbundle", "bundle", "busyhand", "firstknot", "tornsleeve", "stubjar", "goblinbag", "junkbox", "windguard", "kwakbox", "fadedfuse", "waistpouch"]

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["열다섯 가지가 v2.2 진열에 나와요", t_pool],
		["약초 주머니: 지뢰를 치지 않은 날 붕대", t_herbbag],
		["심지 가위: 올라가면 남은 촛불 5마다 몽당초", t_wickshears],
		["옛 갱도 지도첩: 지뢰 없이 지하 5층부터 새 깊이", t_atlas],
		["성냥 다발: 성냥 셋이면 셋을 써서 5×5", t_matchbundle],
		["보따리: 소모품 하나마다 보물 값 +2%", t_bundle],
		["부지런한 손: 소모품을 쓰면 콤보 한 단계", t_busyhand],
		["응급 매듭: 체력이 가득할 때 붕대로 콤보 두 단계", t_firstknot],
		["찢은 소매: 지뢰를 쳐서 체력 1이면 붕대(하루 한 번)", t_tornsleeve],
		["초 동강 통: 층의 보물을 모두 캐고 떠나면 몽당초", t_stubjar],
		["알뜰 주머니: 밤마다 가장 많은 소모품 하나(지도 조각은 빼고)", t_goblinbag],
		["잡동사니 상자: 세 가지 이상이면 보물 값 +20%", t_junkbox],
		["바람막이: 촛불 5 이하면 몽당초가 6", t_windguard],
		["곽 씨 성냥갑: 성냥으로 지뢰 2개 이상이면 성냥이 돌아와요(층마다 한 번)", t_kwakbox],
		["바랜 도화선: 바랜 X 칸 발파는 촛불이 들지 않아요", t_fadedfuse],
		["허리 주머니: 소모품 한 가지는 칸을 차지하지 않아요", t_waistpouch],
	]

# ---------- 장면 도우미 ----------
func mineRun(seed: int, tools: Array = [], opts = null) -> Dictionary:   # 첫날 광산 안. 도구를 칸에 넣고 시작해요
	var r: Dictionary = Core.newRun(seed, opts)
	r.owned.append_array(tools)
	Core.startDay(r); r.d.candle = 60
	return r

func standBy(r: Dictionary, c: Dictionary, avoid = null) -> Dictionary:   # 칸 c 옆에 설 자리를 열고 서요(지뢰·보물이 아닌 옆 칸)
	var f: Dictionary = r.d.floor
	var nbs: Array = Core.neighbors(f, c.x, c.y).filter(func(n): return not is_same(n, avoid))
	var nb = T.first(nbs, func(n): return not J.t(n.haz))
	if nb == null: nb = nbs[0]
	nb.cover = "open"; nb.haz = null; nb.mark = 0; r.d.px = nb.x; r.d.py = nb.y
	return nb

func coveredMine(f: Dictionary, pred = null):
	return T.first(f.cells, func(c): return c.haz == "mine" and not J.t(c.removed) and c.cover != "open" and not T.kt(c, "faded") and (pred == null or pred.call(c)))

func coveredTreasure(f: Dictionary):
	return T.first(f.cells, func(c): return c.haz == "treasure" and not T.kt(c, "box") and not J.t(c.removed) and c.cover != "open" and c.mark != 1)

func digBonus(r: Dictionary):   # 보물 하나를 곡괭이로 캐고 그때 붙은 보너스(ev.bonus)를 돌려줘요
	var t = coveredTreasure(r.d.floor)
	standBy(r, t); t.mark = 0
	var n0: int = r.fx.size()
	Core.hit(r, t.x, t.y)
	var g = T.first(r.fx.slice(n0), func(e): return J.eq(e.get("t"), "gain"))
	return g.bonus if g != null else NAN

func toShop(r: Dictionary) -> void:
	Core.debugEndDay(r); Core.afterSettle(r)
	if r.phase == "payment": Core.afterPayment(r)
	if r.phase == "gift": Core.chooseGift(r, -1)

func cc(r, id: String):
	return Core.consumableCount(r, id)

# ---------- 사례 ----------
func t_pool():
	var pool: Array = Core.toolPool().map(func(t): return t.id)
	T.check(IDS.all(func(id): return pool.has(id) and Core.TOOL_BY_ID[id].get("axis") == "소모품" and J.t(Core.TOOL_BY_ID[id].get("desc")) and Core.TOOL_BY_ID[id].kind == "passive"), "all fifteen in the v22 pool")
	T.check(not ["flint", "restinghand", "matchcase"].any(func(id): return IDS.has(id)), "match-making tools are another group")
	return true

func t_herbbag():
	var r := mineRun(7101, ["herbbag"]); Core.returnUp(r)
	T.eq(cc(r, "bandage"), 1, "clean day gives a bandage")
	var r2 := mineRun(7102, ["herbbag"]); r2.d.stats.mines = 1; Core.returnUp(r2)
	T.eq(cc(r2, "bandage"), 0, "a mine hit: no bandage")
	return true

func t_wickshears():
	var r := mineRun(7201, ["wickshears"]); r.d.candle = 23; Core.returnUp(r)
	T.eq(cc(r, "stub"), 4, "23 candles left: 4 stubs")
	var r2 := mineRun(7202, ["wickshears"]); r2.d.candle = 4; Core.returnUp(r2)
	T.eq(cc(r2, "stub"), 0, "4 candles left: none")
	return true

func _go(r: Dictionary, depth: int) -> bool:
	var f: Dictionary = r.d.floor
	f.stair.found = true; f.forkOptions = Core.forkOptions(r, depth); r.d.px = f.stair.x; r.d.py = f.stair.y; r.d.candle = 60
	return T.kt(Core.descend(r, 0), "ok")

func t_atlas():
	var r := mineRun(7301, ["atlas"]); r.stats.deepest = 4
	T.check(_go(r, 5) and J.eq(cc(r, "mapscrap"), 1), "new deepest at 5: one map piece")
	T.check(_go(r, 5) and J.eq(cc(r, "mapscrap"), 1), "same depth again: none")
	var r2 := mineRun(7302, ["atlas"]); r2.stats.deepest = 3
	T.check(_go(r2, 4) and J.eq(cc(r2, "mapscrap"), 0), "depth 4 is too shallow")
	var r3 := mineRun(7303, ["atlas"]); r3.stats.deepest = 5; r3.d.stats.mines = 1
	T.check(_go(r3, 6) and J.eq(cc(r3, "mapscrap"), 0), "hit a mine today: none")
	return true

# 지뢰 m에서 두 칸 떨어진, 다른 지뢰와 붙지 않은 칸에 보물을 묻어요. 3×3이면 남고 5×5면 휩쓸려요
func _mbSetup(seed: int, tools: Array) -> Dictionary:
	var r := mineRun(seed, tools)
	var f: Dictionary = r.d.floor
	var isMine := func(c): return c != null and c.haz == "mine" and not J.t(c.removed)
	var far2 := func(m): return T.first(f.cells, func(c): return Core.cheb(c.x, c.y, m.x, m.y) == 2 and not J.t(c.haz) and c.cover != "open")   # 홀로 있는 지뢰라 이 지뢰 하나만 터져요
	var m = coveredMine(f, func(c): return not Core.neighbors(f, c.x, c.y).any(isMine) and far2.call(c) != null)
	var t = far2.call(m)
	t.haz = "treasure"; t.tier = 1; t.mark = 0
	standBy(r, m); Core.mark(r, m.x, m.y, 1)
	return {"r": r, "m": m, "t": t}

func t_matchbundle():
	var A := _mbSetup(7401, ["matchbundle"]); Core.addConsumable(A.r, "matchstick", 4)
	var u = Core.useConsumable(A.r, "matchstick", {"x": A.m.x, "y": A.m.y})
	T.check(T.kt(u, "ok") and J.eq(u.get("n"), 3) and J.eq(cc(A.r, "matchstick"), 1), "three matches used at once")
	T.check(J.t(A.t.removed) and A.t.cover == "open", "a treasure two cells away is swept by the 5×5")
	var B := _mbSetup(7401, ["matchbundle"]); Core.addConsumable(B.r, "matchstick", 2)
	var u2 = Core.useConsumable(B.r, "matchstick", {"x": B.m.x, "y": B.m.y})
	T.check(T.kt(u2, "ok") and J.eq(u2.get("n"), 1) and not J.t(B.t.removed) and B.t.cover != "open", "with two matches: one used, plain 3×3")
	return true

func t_bundle():
	var r0 := mineRun(7501)
	var b0 = digBonus(r0)
	var r := mineRun(7501, ["bundle"]); Core.addConsumable(r, "stub", 3); Core.addConsumable(r, "bandage", 2)
	var b = digBonus(r)
	T.check(absf((b - b0) - 0.1) < 1e-9, "five consumables: +10% (" + J.str_(b0) + " -> " + J.str_(b) + ")")
	return true

func t_busyhand():
	var r := mineRun(7601, ["busyhand"]); Core.addConsumable(r, "stub", 1)
	var s0 = r.d.streak
	T.check(T.kt(Core.useConsumable(r, "stub"), "ok") and J.eq(r.d.streak, s0 + 1), "stub use: combo +1")
	return true

func t_firstknot():
	var r := mineRun(7701, ["firstknot"]); Core.addConsumable(r, "bandage", 2)
	T.check(r.d.hp == r.d.hpMax, "starts at full hp")
	var u = Core.useConsumable(r, "bandage")
	T.check(T.kt(u, "ok") and r.d.streak == 2 and J.eq(cc(r, "bandage"), 1) and r.d.hp == r.d.hpMax, "full hp: bandage used, combo +2")
	r.d.hp = r.d.hpMax - 1
	var s1 = r.d.streak
	T.check(T.kt(Core.useConsumable(r, "bandage"), "ok") and J.eq(r.d.streak, s1) and r.d.hp == r.d.hpMax, "not full: heals, no combo")
	return true

func t_tornsleeve():
	var r := mineRun(7801, ["tornsleeve"])
	var hitMine := func():
		var m = coveredMine(r.d.floor, func(c): return c.mark != 1)
		standBy(r, m); m.mark = 0; Core.hit(r, m.x, m.y)
	r.d.hp = 2; hitMine.call()
	T.check(r.d.hp == 1 and J.eq(cc(r, "bandage"), 1), "hp 2 -> 1: a bandage")
	r.d.hp = 2; hitMine.call()
	T.check(r.d.hp == 1 and J.eq(cc(r, "bandage"), 1), "second time the same day: none")
	return true

func t_stubjar():
	var TR := func(f): return f.cells.filter(func(c): return c.haz == "treasure" or c.haz == "chunk")
	var r := mineRun(7901, ["stubjar"])
	for c in TR.call(r.d.floor): c.removed = true; c.cover = "open"
	Core.returnUp(r)
	T.eq(cc(r, "stub"), 1, "all treasures dug: a stub")
	var r2 := mineRun(7902, ["stubjar"])
	var L: Array = TR.call(r2.d.floor)
	for c in L.slice(1): c.removed = true
	Core.returnUp(r2)
	T.check(L.size() > 1 and J.eq(cc(r2, "stub"), 0), "one left: none")
	var r3 := mineRun(7903, ["stubjar"])
	var L3: Array = TR.call(r3.d.floor)
	for c in L3: c.removed = true
	L3[0].melted = true; Core.returnUp(r3)
	T.eq(cc(r3, "stub"), 0, "a melted treasure: none")
	return true

func t_goblinbag():
	var r := mineRun(8001, ["goblinbag"])
	Core.addConsumable(r, "bandage", 2); Core.addConsumable(r, "stub", 3); Core.addConsumable(r, "mapscrap", 5)
	toShop(r)
	T.check(r.phase == "shop" and J.eq(cc(r, "stub"), 4) and J.eq(cc(r, "bandage"), 2) and J.eq(cc(r, "mapscrap"), 5), "night: stub 3 -> 4, map pieces untouched")
	return true

func t_junkbox():
	var r0 := mineRun(8101)
	var b0 = digBonus(r0)
	var r := mineRun(8101, ["junkbox"]); Core.addConsumable(r, "stub", 1); Core.addConsumable(r, "bandage", 1); Core.addConsumable(r, "matchstick", 1)
	T.check(absf(digBonus(r) - b0 - 0.2) < 1e-9, "three kinds: +20%")
	var r2 := mineRun(8101, ["junkbox"]); Core.addConsumable(r2, "stub", 1); Core.addConsumable(r2, "bandage", 5)
	T.check(absf(digBonus(r2) - b0) < 1e-9, "two kinds: nothing")
	return true

func t_windguard():
	var r := mineRun(8201, ["windguard"]); Core.addConsumable(r, "stub", 2)
	r.d.candle = 5; Core.useConsumable(r, "stub")
	T.eq(r.d.candle, 11, "candle 5: +6")
	r.d.candle = 6; Core.useConsumable(r, "stub")
	T.eq(r.d.candle, 9, "candle 6: +3")
	return true

func t_kwakbox():
	var r := mineRun(8301, ["kwakbox"])
	var f: Dictionary = r.d.floor
	var pairUp := func():   # 지뢰 둘이 붙은 자리를 만들어요
		var m = coveredMine(f, func(c): return c.mark != 1)
		var n = T.first(Core.neighbors(f, m.x, m.y), func(c): return c.cover != "open" and (not J.t(c.haz) or c.haz == "mine"))
		n.haz = "mine"; n.mark = 0
		standBy(r, m, n); Core.mark(r, m.x, m.y, 1)
		return m
	Core.addConsumable(r, "matchstick", 2)
	var m1 = pairUp.call()
	var u = Core.useConsumable(r, "matchstick", {"x": m1.x, "y": m1.y})
	T.check(T.kt(u, "ok") and u.mines >= 2 and J.eq(cc(r, "matchstick"), 2), "two mines: the match comes back")
	var m2 = pairUp.call()
	var u2 = Core.useConsumable(r, "matchstick", {"x": m2.x, "y": m2.y})
	T.check(T.kt(u2, "ok") and u2.mines >= 2 and J.eq(cc(r, "matchstick"), 1), "second time on the floor: not returned")
	return true

func t_fadedfuse():
	var r := mineRun(8401, ["fadedfuse"])
	var f: Dictionary = r.d.floor
	var m = coveredMine(f)
	standBy(r, m); m.mark = 1; m.faded = 1; m.givenX = true
	var c0 = r.d.candle
	T.check(T.kt(Core.ignite(r, m.x, m.y), "ok") and J.eq(r.d.candle, c0), "faded X: free blast")
	var m2 = coveredMine(f)
	standBy(r, m2); Core.mark(r, m2.x, m2.y, 1)
	var c1 = r.d.candle
	T.check(T.kt(Core.ignite(r, m2.x, m2.y), "ok") and J.eq(r.d.candle, c1 - Core.igniteCost(r)), "own X: costs candle")
	return true

func t_waistpouch():
	var r := mineRun(8501, ["waistpouch"]); Core.addConsumable(r, "stub", 3); Core.addConsumable(r, "bandage", 1)
	T.eq(Core.slotsUsed(r), 2, "tool 1 + two kinds - one free = 2")
	T.eq(CONFIG.shop.passiveSlots, Core.slotsOf(r), "slot count unchanged")
	return true
