# 봇 측정 보고서(prototype/bot/cli.ts를 옮긴 것). 같은 시드로 돌려 JS 보고서와 숫자를 맞춰 볼 수 있어요.
# 실행: cd godot && godot --headless --script res://bot/cli.gd -- [보통 정책 판 수=100]
# 보통 정책 N판, 신중·욕심 정책 각 max(20, N/2)판, 소극 봇 20판, 첫 판 경로 10판을 돌리고
# 납부 통과율, 하루 수입, 위험 칸 도전 비율 같은 경제 지표를 찍어요.
# JS와 달리: Godot 규칙은 v2.2 시험 프리셋뿐이라 두 번째 인자(프리셋)는 v22만 받아요.
# JS와 달리: GDScript에는 예외 잡기가 없어 '예외' 수는 늘 0이에요(규칙 오류는 Godot이 SCRIPT ERROR로 찍어요).
extends SceneTree

const U = preload("res://bot/measure_util.gd")

var fails := 0

func check(cond, msg: String) -> void:
	if not J.t(cond):
		fails += 1
		print("FAIL: ", msg)

func _init() -> void:
	var env := CoreRules.new()   # JS env: 규칙 모듈 하나를 모든 판이 같이 써요
	var CONFIG: Dictionary = env.CONFIG
	var RUNS := int(U.arg(0, "100"))
	var preset := U.arg(1)
	if preset != "" and preset != "v22":
		print("(Godot 규칙은 v2.2 시험 프리셋뿐이라 '", preset, "'는 무시하고 v22로 재요)")
	botRuns(env, CONFIG, RUNS)
	print("\n실패 " + str(fails) + "건" if fails else "\n전부 통과")
	quit(1 if fails else 0)

func botRuns(env, CONFIG: Dictionary, RUNS: int) -> void:
	print("== 봇 측정 (보통 정책 ", RUNS, "판) ==")
	var t0 := Time.get_ticks_msec()
	var res := []
	var errors := 0
	for s in range(1, RUNS + 1): res.append(Bot.playRun(env, 1000 + s, {"policy": "normal"}))
	# 신중(첫 판 고정 층)·욕심 정책도 예외 없이 끝까지
	var other := {}
	for pol in ["cautious", "greedy"]:
		other[pol] = []
		for s in range(1, maxi(20, RUNS >> 1) + 1): other[pol].append(Bot.playRun(env, 3000 + s, {"policy": pol}))
	# 계약 해지 경로 강제 확인: 걸기·발파를 안 하고 도구도 안 사는 소극 봇 20판
	var lazyVoid := 0
	for s in range(1, 21):
		var r: Dictionary = Bot.playRun(env, 5000 + s, {"lazy": true, "spend": false})
		if not J.t(r.final.success): lazyVoid += 1
	# 첫 판(고정 층) 경로
	for s in 10: Bot.playRun(env, 0, {"tutorial": true})
	check(errors == 0, "봇이 예외 없이 돌아요")
	var finished := res.filter(func(r): return J.t(r.final) and (J.t(r.final.success) or J.t(r.final.day))).size()
	check(finished == res.size(), "모든 판이 끝까지 가요")
	var NP: int = CONFIG.payments.size()
	var passN := J.fill(NP, 0)
	var reach := J.fill(NP, 0)
	for r in res:
		var st = r.final.stamps
		for i in NP:
			if r.final.day >= CONFIG.payments[i].day: reach[i] += 1
			if st > i: passN[i] += 1
	var days := []
	for r in res: days.append_array(r.days)
	var byDay := func(d): return days.filter(func(x): return J.eq(x.day, d))
	var breaks := U.avg(days.map(func(x): return x.stats.breaks))
	var fire = 0
	for x in days: fire += J.or2(x.bot.get("fireBets"), 0)
	var haz = fire
	var brk = fire
	var gam = 0
	var rule = 0
	for x in days:
		haz += x.stats.hazDigs
		brk += x.stats.breaks
		gam += J.or2(x.bot.get("gambles"), 0)
		rule += J.or2(x.bot.get("ruleDigs"), 0)
	var d1: Array = byDay.call(1)
	var firstT := d1.filter(func(x): return J.t(x.stats.firstTreasureHit)).map(func(x): return x.stats.firstTreasureHit)
	var incomeAt := func(d):
		var L: Array = byDay.call(d)
		return J.str_(J.round_(U.avg(L.map(func(x): return x.income)))) if L.size() else "-"
	var scores := res.filter(func(r): return J.t(r.final.success)).map(func(r): return r.final.score)
	print("  예외 ", errors, " · 끝까지 진행 ", finished, "/", res.size(), " · 소극 봇 20판 중 계약 해지 ", lazyVoid, " · ", J.toFixed((Time.get_ticks_msec() - t0) / 1000.0, 1), "초")
	print("  프리셋 ", CONFIG.preset, " · 도장 ", NP, "번 ", J.join(CONFIG.payments.map(func(p): return p.amount), " / "))
	print("  [보통] 도장 통과율 ", J.join(passN.map(func(p): return U.pct(p, res.size())), " · "), " (", res.size(), "판)")
	for pol in other.keys():
		var R: Array = other[pol]
		var P := []
		for i in NP: P.append(R.filter(func(r): return r.final.stamps > i).size())
		print("  [", "신중" if pol == "cautious" else "욕심", "] 도장 통과율 ", J.join(P.map(func(p): return U.pct(p, R.size())), " · "), " (", R.size(), "판)")
	print("  하루 깨는 칸 ", J.toFixed(breaks, 1), " · 위험 칸 도전 비율 ", U.pct(haz, brk), " (아는 보물 ", U.pct(rule, brk), ", 곡괭이로 걸기 ", U.pct(gam, brk), ", 불로 걸기 ", U.pct(fire, brk), ") · 하루 발파 ", J.toFixed(U.avg(days.map(func(x): return x.stats.blasts)), 2))
	U.sortNum(firstT)
	var firstMed = J.str_(firstT[firstT.size() >> 1]) if firstT.size() else "undefined"   # JS: 비면 undefined 가 찍혀요
	print("  첫 보물까지 치기(Day 1) 중앙값 ", firstMed, " · Day 1 보물 0개 ", U.pct(d1.size() - firstT.size(), d1.size()))
	print("  하루 수입 평균: Day 1 ", incomeAt.call(1), " · Day 3 ", incomeAt.call(3), " · Day 8 ", incomeAt.call(8), " · Day 15 ", incomeAt.call(15), " · 쓰러진 날 ", U.pct(days.filter(func(x): return J.t(x.collapsed)).size(), days.size()))
	print("  도달 깊이 평균 ", J.toFixed(U.avg(days.map(func(x): return x.depth)), 1), " · 최대 콤보 ×3 이상 찍은 날 ", U.pct(days.filter(func(x): return x.stats.maxStreak >= 4).size(), days.size()), " · 주문 완료 ", U.pct(days.filter(func(x): return J.t(x.order) and J.t(x.order.done)).size(), days.filter(func(x): return J.t(x.order)).size()))
	if scores.size():
		U.sortNum(scores)
		print("  잔금 뒤 남긴 돈(점수) 중앙값 ", J.str_(scores[scores.size() >> 1]))
