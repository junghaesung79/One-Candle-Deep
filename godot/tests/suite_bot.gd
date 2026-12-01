# prototype/tests/bot.test.ts 를 옮긴 것: 봇 연기 검사. 세 정책과 첫 판 경로가 예외 없이 끝까지 가는지만 봐요
# 줄인 것: Godot 봇은 한 판에 20초 안팎이라(JS의 100배쯤) 평소엔 사례마다 판 수를 줄여요(FULL=1 이면 JS 수)
#   보통 20판 → 1판, 신중·욕심 각 10판 → 1판, 소극 10판 → 3판, 첫 판 3번 → 1번, 저장 되살리기 6쌍 → 1쌍, 등급 2·3 각 3판 → 1판
#   세 정책을 여러 판 JS와 한 단계씩 맞춰 보는 일은 trace_test.gd 가 해요
# 빠진 것: 'v2.1 프리셋도 끝까지 가요'(Godot은 v2.2 데이터만 있어요)
# 저장 되살리기: Godot 봇의 roundTrip 은 JSON 대신 깊은 복사(J.clone)로 저장을 흉내 내요(bot.gd playRun)
# 모든 사례가 무거운 사례예요(QUICK=1 이면 빼요)
extends RefCounted

var T

func cases() -> Array:
	return [
		["보통 정책 여러 판이 끝까지 가요", t_normal, true],
		["신중·욕심 정책이 끝까지 가요", t_cautiousGreedy, true],
		["소극 봇은 납부를 못 해서 계약이 해지돼요", t_lazy, true],
		["첫 판(고정 층) 경로가 끝까지 가요", t_tutorial, true],
		["판 저장: 단계마다 저장했다 되살려도 같은 판이에요", t_roundTrip, true],
		["등급 2·3 광산도 끝까지 가요", t_grades, true],
	]

func finishes(seed: int, opts: Dictionary) -> Dictionary:
	var r: Dictionary = Bot.playRun(CoreRules.new(), seed, opts)
	var fin = r.get("final")
	T.check(J.t(fin), "seed " + str(seed) + " " + JSON.stringify(opts) + " finished")
	T.check(fin != null and (J.t(fin.get("success")) or J.t(fin.get("day"))), "seed " + str(seed) + " final has success or day")
	return r

func t_normal():
	for s in range(1, T.n(20, 1) + 1): finishes(1000 + s, {"policy": "normal"})
	return true

func t_cautiousGreedy():
	for policy in ["cautious", "greedy"]:
		for s in range(1, T.n(10, 1) + 1): finishes(3000 + s, {"policy": policy})
	T.skip("v2.1 프리셋도 끝까지 가요", "v2.1 프리셋: Godot은 v2.2 데이터만 있어요")
	return true

func t_lazy():
	var voided := 0
	for s in range(1, T.n(10, 3) + 1):
		var r := finishes(5000 + s, {"lazy": true, "spend": false})
		if r.get("final") != null and not J.t(r.final.get("success")): voided += 1
	T.check(voided > 0, "lazy bot voids some contracts (" + str(voided) + ")")
	return true

func t_tutorial():
	for s in T.n(3, 1): finishes(0, {"tutorial": true})
	return true

func t_roundTrip():
	for s in range(1, T.n(6, 1) + 1):
		var opts := {"policy": "normal", "endless": s % 2 == 0, "char": ["miner", "defuser", "gambler", "surveyor", "blaster"][s % 5]}
		var a: Dictionary = Bot.playRun(CoreRules.new(), 7000 + s, opts)
		var ob := opts.duplicate()
		ob.roundTrip = true
		var b: Dictionary = Bot.playRun(CoreRules.new(), 7000 + s, ob)
		T.eq(JSON.stringify(b.get("final")), JSON.stringify(a.get("final")), "seed " + str(7000 + s) + " same final")
		T.eq(b.days.map(func(d): return d.income), a.days.map(func(d): return d.income), "seed " + str(7000 + s) + " same incomes")
	return true

func t_grades():
	for s in range(1, T.n(3, 1) + 1):
		finishes(1100 + s, {"policy": "normal", "grade": 2})
		finishes(1200 + s, {"policy": "normal", "grade": 3})
	return true
