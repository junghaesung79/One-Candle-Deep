# prototype/tests/veins.test.ts 를 옮긴 것: 새 광맥 넷(세로줄, 대각선, 무리, 금 띠)
# 줄인 것(Godot 생성기·봇이 JS보다 훨씬 느려서, FULL=1 이면 JS 수):
#  - 생성기 사례: JS는 광맥마다 1,000층, 평소엔 40층(시드 s = 0 … 39). 비율 기준(99%, 95%, 90%)은 같은 비율로 내림 셈
#    '최악 한 층 1,000ms 미만'은 JS 속도 기준이라 검사하지 않고 값만 찍어요
#  - 추리 사례: JS는 광맥마다 80층, 평소엔 15층
#  - 봇 사례(광맥마다 한 판, 넷)는 무거운 사례(QUICK=1 이면 빼요)
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

const NEW := ["cols", "diag", "trio", "band"]

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["규칙 모듈에 이름·표지판·광맥 풀이 있어요", t_table],
		["광맥마다 여러 층을 만들어 제약·개수·쓸모 검사를 지켜요", t_gen],
		["규칙 풀이가 정답과 어긋나지 않아요(보물 확실·지뢰 확실이 늘 맞음)", t_deduce],
		["갈림길 카드 어림의 보물 수가 층 생성과 같아요", t_estimate],
		["새 광맥만 나오는 판을 봇이 끝까지 돌아요", t_bot, true],
	]

static func isT(c) -> bool:
	return c != null and c.haz == "treasure"

static func isM(c) -> bool:
	return c != null and c.haz == "mine"

static func man(a, b) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

static func pct(a, b) -> String:
	return (J.toFixed(100.0 * a / b, 1) + "%") if b else "-"

# 01 9.2 배치 제약을 규칙 모듈과 따로 다시 세어 봐요(규칙 모듈의 검사와 같은 버그를 나눠 갖지 않게)
func constraintHolds(f: Dictionary):
	var TT: Array = f.cells.filter(func(c): return isT(c))
	if f.rule == "cols":
		var cs := {}
		for c in TT: cs[c.x] = cs.get(c.x, 0) + 1
		var ks: Array = cs.keys()
		ks.sort()
		if TT.size() >= 6 and ks.size() != 3: return "three columns"
		if ks.size() > 3: return "more than three columns"
		if ks.any(func(x): return cs.has(x + 1)): return "adjacent columns"
		if ks.any(func(x): return cs[x] < 2): return "column with fewer than 2"
		if f.get("treasureCols") == null or J.join(f.treasureCols, ",") != J.join(ks, ","): return "treasureCols data"
	if f.rule == "diag":
		for c in TT:
			if Core.orthN(f, c.x, c.y).any(func(n): return isT(n)): return "orthogonal treasure"
			if Core.diagN(f, c.x, c.y).filter(func(n): return isT(n)).size() != 1: return "diagonal mate count"
		if TT.size() % 2: return "odd count"
		if f.get("diagPairs") == null or f.diagPairs.size() * 2 != TT.size(): return "diagPairs data"
		for p in f.diagPairs:
			var A = f.cells[p[0]]
			var B = f.cells[p[1]]
			if not isT(A) or not isT(B) or Core.cheb(A.x, A.y, B.x, B.y) != 1 or man(A, B) != 2: return "diagPairs not diagonal"
	if f.rule == "trio":
		if TT.size() % 3: return "count not multiple of 3"
		if f.get("groups") == null or f.groups.size() * 3 != TT.size(): return "groups data"
		var owner := {}
		for gi in f.groups.size():
			for i in f.groups[gi]: owner[int(i)] = gi
		for g in f.groups:
			var cs: Array = g.map(func(i): return f.cells[i])
			if not cs.all(func(c): return isT(c)): return "group cell not treasure"
			var deg: Array = cs.map(func(a): return cs.filter(func(b): return man(a, b) == 1).size())
			if deg.filter(func(d): return d == 2).size() != 1 or deg.any(func(d): return d == 0): return "group not connected in a line or L"
		for c in TT:
			var gi = owner.get(Core.idx(c))
			if gi == null: return "treasure outside groups"
			if Core.neighbors(f, c.x, c.y).any(func(n): return isT(n) and owner.get(Core.idx(n)) != gi): return "groups touch"
	if f.rule == "band":
		for c in TT:
			if Core.neighbors(f, c.x, c.y).any(func(n): return isM(n)): return "mine next to treasure"
		var halo := {}
		for c in TT:
			for n in Core.neighbors(f, c.x, c.y):
				if not isT(n): halo[Core.idx(n)] = true
		if f.get("band") == null or f.band.size() != halo.size() or f.band.any(func(i): return not halo.has(int(i))): return "band data"
	return null

# 층 표(10.1) + 광맥 보정 + 개수 맞춤(01 9.4)
func expectedT(rule: String, depth: int) -> int:
	var tune = CONFIG.ruleTune.get(rule)
	var t: int = CONFIG.density[mini(depth, CONFIG.density.size()) - 1].t + (J.or2(tune.get("t"), 0) if tune != null else 0)
	if rule == "cols": t = maxi(6, t)
	if rule == "diag" and t % 2: t += 1
	if rule == "trio": t = maxi(3, ceili(t / 3.0) * 3)
	return t

# ---------- 사례 ----------
func t_table():
	for r in NEW:
		T.check(Core.RULE_IDS.has(r), r + " in RULE_IDS")
		var R = Core.RULES.get(r)
		T.check(R != null and J.t(R.get("name")) and J.t(R.get("sign")) and J.t(R.get("help")), r + " sign text")
		T.check(CONFIG.rulePool.has(r), r + " in v22 pool")
		T.check(CONFIG.ruleTune.get(r) != null, r + " tune")
	# 옛 광맥의 광맥 번호(시드 열쇠)는 그대로
	T.eq(J.join(Core.RULE_IDS.slice(0, 7), ","), "plain,pair,lonely,rows,tally,minepair,border", "old vein numbers unchanged")
	return true

func t_gen():
	var N: int = T.n(1000, 40)
	print("  == 새 광맥 생성기 (광맥마다 ", N, "층, 깊이 1~9 고르게) ==")
	for rule in NEW:
		var t0 := Time.get_ticks_msec()
		var bad := 0
		var coreBad := 0
		var okN := 0
		var solv := 0
		var useful := 0
		var countOk := 0
		var att := 0
		var relaxed := 0
		var worst := 0
		var revealed := 0
		var firstBad := []
		for s in N:
			var depth: int = 1 + (s % 9)
			var t1 := Time.get_ticks_msec()
			var f = Core.genFloor({"depth": depth, "rule": rule, "sx": CONFIG.START.x, "sy": CONFIG.START.y, "seed": Core.hashSeed([s, depth, 0x7e1a + rule.length()]), "twin": false})
			worst = maxi(worst, Time.get_ticks_msec() - t1)
			att += f.attempts
			if J.t(f.get("relaxed")): relaxed += 1
			if J.t(f.get("ok")): okN += 1
			if J.t(f.get("solvable")): solv += 1
			if not Core.checkRule(f): coreBad += 1
			var why = constraintHolds(f)
			if why != null:
				bad += 1
				if firstBad.size() < 3: firstBad.append(str(s) + ":" + why)
			var nT: int = f.cells.filter(func(c): return isT(c)).size()
			if not J.t(f.get("relaxed")) and nT == expectedT(rule, depth): countOk += 1
			var u = f.usefulT if f.get("usefulT") != null else Core.usefulCount(f)   # 생성할 때 잰 값(쓸모 검사)
			revealed += u
			var need = CONFIG.usefulMineMin if CONFIG.usefulMineRules.has(rule) else J.or2(CONFIG.usefulMinBy.get(rule), CONFIG.usefulMin)
			if u >= need: useful += 1
			# 시작 3×3 안전, 계단 1개, 숫자 상한
			for y in range(CONFIG.START.y - 1, CONFIG.START.y + 2):
				for x in range(CONFIG.START.x - 1, CONFIG.START.x + 2):
					var c = Core.cellAt(f, x, y)
					if J.t(c.haz) or J.t(c.stair): T.fail(rule + " start 3x3 not safe")
			T.eq(f.cells.filter(func(c): return J.t(c.stair)).size(), 1, rule + " exactly one stair")
			if J.t(f.get("ok")):
				for c in f.cells:
					if not J.t(c.haz) and Core.numAt(f, c) > CONFIG.numberCap: T.fail(rule + " number cap")
		T.check(bad == 0, rule + " constraint violations " + str(bad) + " " + " ".join(firstBad))
		T.check(coreBad == 0, rule + " checkRule rejects " + str(coreBad))
		T.check(okN >= floori(N * 0.99), rule + " floors pass checks " + str(okN))
		T.check(countOk + relaxed >= floori(N * 0.99), rule + " treasure count " + str(countOk))
		T.check(solv >= floori(N * 0.95), rule + " solvable " + str(solv))
		# 쓸모 검사는 25번 안에 못 맞추면 가장 많이 가려 준 배치를 써요(01 10.4). 그래도 대부분은 통과해야 해요
		T.check(useful >= floori(N * 0.9), rule + " usefulness " + str(useful))
		print("    ", String(Core.RULES[rule].name).rpad(7), " 제약 ", N - bad, "/", N, " · 검사 통과 ", okN, " · 보물 수 맞음 ", countOk, " · 계단까지 풀림 ", pct(solv, N), " · 쓸모 ", pct(useful, N),
			" (규칙으로 가린 칸 평균 ", J.toFixed(revealed / float(N), 1), ") · 평균 시도 ", J.toFixed(att / float(N), 1), " · 완화 ", relaxed, " · 평균 ", J.toFixed((Time.get_ticks_msec() - t0) / float(N), 1), "ms · 최악 ", worst, "ms")
	return true

func openFrom(g: Dictionary, c: Dictionary) -> void:   # 안전한 칸을 열고 0이면 와르르
	var q := [c]
	while q.size():
		var z: Dictionary = q.pop_back()
		if z.cover == "open": continue
		z.cover = "open"
		if J.t(z.haz):
			z.removed = true
			continue
		if Core.numAt(g, z) == 0:
			for n in Core.neighbors(g, z.x, z.y):
				if n.cover != "open" and not J.t(n.haz) and not J.t(n.stair): q.append(n)

func t_deduce():
	# 층을 조금씩 열어 가며 deduce가 '보물 확실' '지뢰 확실'이라고 한 칸이 실제와 같은지 봐요
	var NF: int = T.n(80, 15)
	for rule in NEW:
		var wrong := 0
		var claims := 0
		for s in NF:
			var f = Core.genFloor({"depth": 1 + (s % 9), "rule": rule, "sx": 7, "sy": 5, "seed": Core.hashSeed([s, 31337, rule.length()]), "twin": false})
			var g: Dictionary = J.clone(f)
			openFrom(g, Core.cellAt(g, 7, 5))
			for step in 40:
				var D = Core.deduce(g)
				for i in D.tre:
					claims += 1
					if g.cells[i].haz != "treasure": wrong += 1
				for i in D.mine:
					claims += 1
					if g.cells[i].haz != "mine": wrong += 1
				for i in D.safe:
					claims += 1
					if J.t(g.cells[i].haz) and not J.t(g.cells[i].stair): wrong += 1
				for i in g.cells.size():
					var c: Dictionary = g.cells[i]
					if c.cover == "open": continue
					if not J.t(D.canT[i]) and c.haz == "treasure": wrong += 1
					if not J.t(D.canM[i]) and c.haz == "mine": wrong += 1
				# 다음: 확실한 칸부터, 없으면 열린 땅에 닿은 칸 하나를 캐요(지뢰면 그 자리에서 터진 것으로)
				var next = T.first(J.concat(D.safe, [D.tre]).map(func(i): return g.cells[i]), func(c): return c.cover != "open")
				if next == null: next = T.first(g.cells, func(c): return c.cover != "open" and c.haz == "treasure" and Core.neighbors(g, c.x, c.y).any(func(n): return n.cover == "open"))
				if next == null: next = T.first(g.cells, func(c): return c.cover != "open" and Core.neighbors(g, c.x, c.y).any(func(n): return n.cover == "open"))
				if next == null: break
				if J.t(next.haz):
					next.cover = "open"; next.removed = true
					for n in Core.neighbors(g, next.x, next.y):
						if n.cover == "open" and Core.numAt(g, n) == 0:
							for m in Core.neighbors(g, n.x, n.y):
								if not J.t(m.haz) and not J.t(m.stair): openFrom(g, m)
				else: openFrom(g, next)
		T.check(wrong == 0, rule + " deduce wrong " + str(wrong) + "/" + str(claims))
	return true

func t_estimate():
	var run: Dictionary = Core.newRun(424242)
	Core.startDay(run)
	for rule in NEW:
		for depth in [1, 3, 5, 9]:
			var est = Core.floorEstimate(run, depth, rule, null)
			T.eq(est.t, expectedT(rule, depth), rule + " estimate " + str(depth))
	return true

func t_bot():
	var pool0 = CONFIG.rulePool
	for rule in NEW:
		CONFIG.rulePool = [rule]
		var r: Dictionary = Bot.playRun(Core, 900 + rule.length(), {"policy": "normal"})
		T.check(J.t(r.get("final")), rule + " run finished")
		T.check(r.days.any(func(d): return d.income > 0), rule + " some income")
	CONFIG.rulePool = pool0
	return true
