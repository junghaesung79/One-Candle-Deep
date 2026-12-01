# prototype/tests/payoff.test.ts 를 옮긴 것: 미리 다 갚기와 잠긴 X
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["금고가 남은 도장 값을 모두 덮을 때만 밤에 한꺼번에 찍고 끝내요", t_payoff],
		["끝없는 갱, 낮, 첫 판에는 없어요", t_noPayoff],
		["도구·스킬이 그어 준 X는 오른쪽 클릭으로 바뀌지 않아요", t_givenX],
	]

func t_payoff():
	var r: Dictionary = Core.newRun(9201)
	Core.startDay(r)
	r.phase = "shop"; r.day = 9; r.stamps = 3
	var rest := 0
	for p in Core.pays(r).slice(3): rest += p.amount
	r.cash = rest - 1
	var I = Core.payOffInfo(r)
	T.check(I != null and not I.ok and J.eq(I.total, rest) and I.count == 2 and J.eq(I.daysLeft, CONFIG.days - 9), "short by one: shown as not ready")
	T.check(not J.t(Core.payOff(r).ok) and r.phase == "shop", "cannot pay off when short")
	r.cash = rest + 500
	T.check(Core.payOff(r).ok, "pay off")
	T.check(r.phase == "final" and J.t(r.final.success) and J.eq(r.final.score, 500) and J.eq(r.final.early.daysLeft, CONFIG.days - 9), "run ends as a win, leftover is the score")
	T.check(r.stamps == Core.pays(r).size() and Core.pays(r).all(func(p): return p.day <= 9), "every stamp counted as paid today")
	T.check(Core.continueEndless(r).ok, "can go on into the endless mine")
	var P: Array = Core.pays(r)
	T.check(T.kt(P[P.size() - 1], "endless") and J.eq(P[P.size() - 1].day, 9 + CONFIG.endless.every), "first endless stamp three days from today")
	return true

func t_noPayoff():
	var r: Dictionary = Core.newRun(9202)
	Core.startDay(r); r.cash = 1000000
	T.check(Core.payOffInfo(r) == null, "not during the day")
	r.phase = "shop"; r.endless = {"from": 15}
	T.check(Core.payOffInfo(r) == null, "not in the endless mine")
	return true

func t_givenX():
	var r: Dictionary = Core.newRun(9203)
	Core.startDay(r)
	var f: Dictionary = r.d.floor
	var cs: Array = f.cells.filter(func(c): return c.cover != "open" and not T.kt(c, "faded") and not J.t(c.mark))
	var a: Dictionary = cs[0]
	var b: Dictionary = cs[1]
	a.mark = 1; a.givenX = true
	var ra = Core.mark(r, a.x, a.y)
	T.check(not T.kt(ra, "ok") and T.kt(ra, "given") and a.mark == 1, "given X stays")
	var rb = Core.mark(r, b.x, b.y)
	T.check(T.kt(rb, "ok") and b.mark == 1, "own chalk marks")
	T.check(T.kt(Core.mark(r, b.x, b.y), "ok") and b.mark == 2, "own chalk still cycles")
	return true
