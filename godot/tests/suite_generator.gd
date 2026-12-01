# prototype/tests/generator.test.ts 를 옮긴 것: 광맥 규칙 생성기. 규칙 준수, 기본 제약, '계단까지 풀림' 비율
# 줄인 것: JS는 광맥마다 1,000층, 쌍둥이 지뢰·덩이 층 300층이에요. Godot 생성기가 한 층에 수십~수백 ms라
#   평소엔 광맥마다 20층, 쌍둥이·덩이 20층만 만들어요(시드는 JS 앞쪽 그대로: s = 0, 1, 2 …). FULL=1 이면 JS 수.
#   검사는 모두 '전부 통과'라서 줄여도 기준은 같아요.
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [["규칙마다 여러 층을 만들어 규칙·제약을 지켜요", t_gen]]

static func pct(a, b) -> String:
	return (J.toFixed(100.0 * a / b, 1) + "%") if b else "-"

func t_gen():
	var N: int = T.n(1000, 20)
	var NT: int = T.n(300, 20)
	print("  == 광맥 규칙 생성기 (규칙마다 ", N, "층, 깊이 1~9 고르게) ==")
	var t0 := Time.get_ticks_msec()
	for rule in Core.RULE_IDS:
		var okN := 0
		var ruleOk := 0
		var solv := 0
		var relaxed := 0
		var att := 0
		var chainSum := 0
		var bad := 0
		for s in N:
			var depth: int = 1 + (s % 9)
			var f = Core.genFloor({"depth": depth, "rule": rule, "sx": CONFIG.START.x, "sy": CONFIG.START.y, "seed": Core.hashSeed([s, depth, rule.length() * 31]), "twin": false})
			att += f.attempts
			if J.t(f.get("relaxed")): relaxed += 1
			if Core.checkRule(f): ruleOk += 1
			else: bad += 1
			if J.t(f.get("ok")): okN += 1
			if J.t(f.get("solvable")): solv += 1
			chainSum += Core.startChainSize(f)
			# 시작 3×3 안전, 계단 1개, 숫자 상한
			for y in range(CONFIG.START.y - 1, CONFIG.START.y + 2):
				for x in range(CONFIG.START.x - 1, CONFIG.START.x + 2):
					var c = Core.cellAt(f, x, y)
					if J.t(c.haz) or J.t(c.stair): T.fail(rule + " start 3x3 not safe")
			T.eq(f.cells.filter(func(c): return J.t(c.stair)).size(), 1, rule + " exactly one stair")
			if J.t(f.get("ok")):
				for c in f.cells:
					if not J.t(c.haz) and Core.numAt(f, c) > CONFIG.numberCap: T.fail(rule + " number cap")
		T.check(bad == 0, rule + " rule violations " + str(bad))
		print("    ", String(Core.RULES[rule].name).rpad(7), " 규칙 준수 ", ruleOk, "/", N, " · 제약 통과 ", okN, " · 계단까지 풀림 ", pct(solv, N), " · 평균 시도 ", J.toFixed(att / float(N), 1), " · 완화 ", relaxed, " · 시작 와르르 평균 ", J.toFixed(chainSum / float(N), 0), "칸")
	# 쌍둥이 지뢰 변덕 + 덩이 층
	var tw := 0
	var ch := 0
	var chOk := 0
	for s in NT:
		var f = Core.genFloor({"depth": 5, "rule": Core.RULE_IDS[s % 7], "sx": 7, "sy": 5, "seed": Core.hashSeed([s, 88]), "twin": true})
		if Core.checkRule(f): tw += 1
		var g = Core.genFloor({"depth": 6, "rule": ["plain", "lonely", "border"][s % 3], "sx": 7, "sy": 5, "seed": Core.hashSeed([s, 89]), "chunk": {"w": 3, "h": 2, "value": 1200}})
		if J.t(g.get("chunk")):
			ch += 1
			if Core.checkRule(g) and g.cells.filter(func(c): return J.t(c.chunk)).size() == 6: chOk += 1
	T.check(tw == NT, "twin mines rule " + str(tw))
	T.check(chOk == NT, "chunk floors " + str(chOk) + "/" + str(ch))
	print("    쌍둥이 지뢰 변덕 규칙 준수 ", tw, "/", NT, " · 3×2 덩이 층 ", chOk, "/", NT, " · ", J.toFixed((Time.get_ticks_msec() - t0) / 1000.0, 1), "초")
	return true
