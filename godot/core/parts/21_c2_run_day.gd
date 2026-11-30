# ---------- 판 / 하루 ---------- (core.js 1975~2596: newRun ~ endAct)

# 첫 판 Day 2·3의 정해진 층 시험(JS var TUT_TEST). _initC2 에서 채워요
var TUT_TEST := {}
# 보물 획득 기록(JS var lastGain)
var lastGain = null

func _initC2() -> void:
	# JS와 달리: 객체 안의 함수 셋을 멤버 함수로 빼고 Callable 로 담아요
	TUT_TEST = {"2-1": _tutTest_2_1, "2-2": _tutTest_2_2, "3-3": _tutTest_3_3}

func newRun(seed = null, opts = null):
	if not J.t(opts): opts = {}
	seed = J.u32(Time.get_ticks_msec() & 0x7fffffff) if seed == null else J.u32(seed)
	var run := {
		"seed": seed, "day": 1, "cash": 0, "paid": 0, "stamps": 0, "tutorial": J.t(opts.get("tutorial")), "record": J.t(opts.get("record")),
		"char": "miner" if J.t(opts.get("tutorial")) else J.or2(CHAR_IDS_OK(opts.get("char")), "miner"),
		"grade": J.num(max(1, min(CONFIG.gradeNames.size(), J.or2(opts.get("grade"), 1)))), "daily": J.or2(opts.get("daily"), null), "preset": CONFIG.preset,
		"poolStage": opts.poolStage if opts.get("poolStage") != null else null,   # 도구 풀 단계(R157). 없으면 모두
		"owned": [], "paidFor": {}, "cons": [], "consumables": [], "toolState": {}, "toolRun": {}, "phase": "deed" if J.t(opts.get("tutorial")) else "deed", "d": null, "room": null,
		"shop": null, "settle": null, "payment": null, "final": null, "gang": null, "orders": [], "order": null,
		"log": [], "logSeq": 0, "fx": [], "history": [], "eventCounts": {},
		"stats": {"deepest": 0, "treasures": 0, "collapses": 0, "mines": 0, "chainMax": 0, "earned": 0, "blasts": 0, "chords": 0, "boxes": 0, "sold": 0, "fused": 0},
		"boxOffer": null, "boxed": {}, "keeps": [], "loanUsed": false, "loan": null,
		"mutationPlan": {},
	}
	# 등급이 오르면 납부액에 배수(01 14.2). 판마다 납부 표를 따로 들고 있어요
	var gm = gradeMulOf(run) * (J.or2(CONFIG.firstRunDiscount, 1) if run.tutorial else 1)
	var pays_ := []
	for p in CONFIG.payments:
		pays_.append({"day": p.day, "name": p.name, "amount": p.amount if J.eq(gm, 1) else J.round_(p.amount * gm / 10.0) * 10})
	run.payments = pays_
	# 변덕은 판 시작에 정하고 앞 납부 때 알린다
	var pool = shuffle(MUTATION_IDS.filter(func(m): return not (J.t(CONFIG.stairShown) and m == "sleepy")), J.rngFrom(J.hashSeed([seed, 0x4d555441])))
	if run.tutorial: pool = J.concat([TUTORIAL_MUT8], [pool.filter(func(m): return m != TUTORIAL_MUT8)])
	if J.t(feat("mutations")):
		run.mutationPlan[J.k(8)] = [J.g(pool, 0)]
		run.mutationPlan[J.k(15)] = [J.g(pool, 1), J.g(pool, 2)]
	planRun(run)
	# 중개소 선물(R43): 일반 도구 셋. 첫 판은 고정
	var kit = J.rngFrom(J.hashSeed([seed, 0x4b4954]))
	if not J.t(feat("startGift")): run.giftOpts = []
	elif run.tutorial: run.giftOpts = CONFIG.gift.tutorial.duplicate()
	else:
		run.giftOpts = shuffle(toolPool(run).filter(func(t): return t.kind == "passive" and t.rarity == CONFIG.gift.rarity).map(func(t): return t.id), kit).slice(0, CONFIG.gift.n)
	run.giftDone = false; run.taught = {}
	prepareDay(run)
	return run

func paymentFor(day, run = null):
	var P = pays(run)
	for i in P.size():
		if J.eq(P[i].day, day): return P[i]
	return null

func nextPayment(run):
	var P = pays(run)
	for i in P.size():
		if P[i].day >= run.day and i >= run.stamps: return P[i]
	return null

func paymentIndex(p, run = null):
	return J.indexOf(pays(run), p) + 1

# 게시판 시세 한 줄(02 6.1). 도장마다 값이 오르거나 층이 깊어져요
func rateText(run):
	var S = CONFIG.stages
	var st = mini(run.stamps, S.size() - 1)
	var cur = S[st]
	var last = st >= pays(run).size() - 1
	var nx = S[st + 1] if (not last and st + 1 < S.size()) else null
	var vm = cur.valueMul
	var base = "도장 " + J.str_(st) + "개: 캔 값 ×" + J.str_(vm) + " · 금 알갱이 " + J.str_(floori(CONFIG.treasureValue["1"] * vm)) + " · 청록 보석 " + J.str_(floori(CONFIG.treasureValue["2"] * vm)) + " · 금잔 " + J.str_(floori(CONFIG.treasureValue["3"] * vm))
	if nx == null: return base + ". 장마까지 이 값입니다"
	if not J.eq(nx.valueMul, vm): return base + ". 도장 " + J.str_(st + 1) + "개면 ×" + J.str_(nx.valueMul) + "입니다"
	if nx.rowShift > cur.rowShift: return base + ". 도장 " + J.str_(st + 1) + "개면 갱이 한 층 깊어집니다"
	return base

func stageChangeText(run):   # 도장이 막 찍힌 뒤 무엇이 바뀌는지
	var S = CONFIG.stages
	var a = S[mini(run.stamps - 1, S.size() - 1)]
	var b = S[mini(run.stamps, S.size() - 1)]
	var out := []
	if not J.eq(b.valueMul, a.valueMul): out.append(J.replace1(TEXT.stageChange.mul, "{mul}", b.valueMul))
	if b.rowShift > a.rowShift: out.append(TEXT.stageChange.deep)
	return J.join(out, " · ") if out.size() else TEXT.stageChange.same

# 목표 표시(R16)
func goalInfo(run):
	var p = nextPayment(run)
	if p == null: return null
	var have = run.cash + (run.d.pocket if (run.d != null and (run.phase == "mine" or run.phase == "room")) else 0)
	return {"name": p.name, "amount": p.amount, "day": p.day, "left": max(0, p.amount - have), "have": have, "daysLeft": p.day - run.day}

# 광맥 하나 뽑기: 맨땅은 다른 규칙의 절반 확률(01 8.2)
func drawRules(pool, rng, n):
	var left: Array = pool.duplicate()
	var out := []
	while out.size() < n and left.size():
		var k = weightedIdx(rng, left.map(func(r): return 0.5 if r == "plain" else 1))
		out.append(left[k]); left.remove_at(k)
	return out

func rulePoolFor(run, depth, twin):
	var pool = ["plain", "pair", "lonely", "border", "tally", "cols", "diag", "trio", "band"] if depth <= 2 else RULE_IDS.duplicate()
	var PL = poolList(run)
	if PL != null:   # 등급별 광맥 풀(01 14.2)
		var inPool = pool.filter(func(r): return J.has(PL, r))
		pool = inPool if inPool.size() else PL.duplicate()
	if J.t(twin):   # 쌍둥이 지뢰 날
		var nt = pool.filter(func(r): return r != "minepair" and not (J.t(CONFIG.twinBoth) and r == "lonely"))
		pool = nt if nt.size() else ["plain"]
	return pool

# 판 계획(01 10.6 PLAN, 11.2·11.3): 15일 치 갱 상태, 주문 두 장, 첫 층 광맥을 판을 시작할 때 정한다
func planRun(run):
	var rng = J.rngFrom(J.hashSeed([run.seed, 0x504c414e]))
	var days = CONFIG.days
	var normal = GANG.filter(func(g): return not J.t(g.get("good")))
	var gangs := []
	var count := {}
	for day in range(1, days + 1):
		var gid = null
		if not J.t(feat("gang")): gid = null                                               # v22: 갱 상태 없음
		elif run.tutorial and day == 1: gid = null                                         # 첫 판 Day 1은 게시판이 없다
		elif run.tutorial and J.t(TUTORIAL.gang.get(J.k(day))): gid = TUTORIAL.gang[J.k(day)]
		else:
			var prev = J.g(gangs, gangs.size() - 1)
			var pool = normal.filter(func(g): return not J.eq(g.id, prev) and J.or2(count.get(g.id), 0) < 2 and not (run.tutorial and day <= 3 and g.id == "toss"))   # 이틀 연속 없음, 한 판 두 번까지
			gid = pick(pool, rng).id
		if J.t(gid): count[gid] = J.or2(count.get(gid), 0) + 1
		gangs.append(gid)
	# 쌍둥이 지뢰: 한 계약에 한 번, 납부일이 아닌 날(첫 판은 Day 4 이후)
	var cand := []
	for day in range(1, days + 1):
		if J.t(feat("gang")) and paymentFor(day, run) == null and not (run.tutorial and day < 4) and J.t(gangs[day - 1]): cand.append(day)
	if cand.size(): gangs[pick(cand, rng) - 1] = "twin"
	var orders := []
	var first := []
	for day in range(1, days + 1):
		if run.tutorial and day == 1:
			orders.append([]); first.append("plain"); continue
		var a = pick(ORDERS, rng)
		var b = pick(ORDERS.filter(func(o): return not J.eq(o.group, a.group)), rng)   # 서로 다른 묶음
		orders.append([a.id, b.id] if J.t(feat("orders")) else [])
		var twinD = gangs[day - 1] == "twin"
		var fr = null
		if run.tutorial and J.t(TUTORIAL.firstRule.get(J.k(day))): fr = TUTORIAL.firstRule[J.k(day)]
		else:
			fr = drawRules(rulePoolFor(run, 2 if gangs[day - 1] == "toss" else 1, twinD), rng, 1)[0]
		var tutFr = run.tutorial and J.t(TUTORIAL.firstRule.get(J.k(day)))
		first.append("plain" if ((day == 1 and not run.tutorial) or (not J.t(CONFIG.firstFloorRule) and not tutFr)) else fr)   # Day 1의 지하 1층은 맨땅(01 8.2)
	run.plan = {"gang": gangs, "orders": orders, "firstRule": first}

# 아침 게시판 준비(첫 판 Day 1은 권리증만)
func prepareDay(run):
	if not J.t(run.get("plan")): planRun(run)
	var P = run.plan
	var i = run.day - 1
	run.gang = GANG_BY_ID.get(J.g(P.gang, i)) if J.t(J.g(P.gang, i)) else null
	run.orders = J.or2(J.g(P.orders, i), []).map(func(id): return ORDER_BY_ID.get(id))
	run.firstRule = J.or2(J.g(P.firstRule, i), "plain")
	run.order = null
	run.phase = "deed" if run.day == 1 else "board"

func toGift(run):
	if run.phase == "deed" and not J.t(run.get("giftDone")) and run.get("giftOpts") != null and run.giftOpts.size():
		run.phase = "gift"; return true
	return false

# 선물 고르기: 판 시작 중개소 선물(v2.1) 또는 도장 선물(v22, i = -1이면 도구 대신 금고 돈)
func chooseGift(run, i):
	if (run.phase != "gift" and run.phase != "deed") or J.t(run.get("giftDone")): return {"ok": false}
	var cashTaken = 0
	var id = null
	if J.eq(i, -1) and J.t(run.get("giftCash")):
		cashTaken = run.giftCash; run.cash += cashTaken
	else:
		id = J.g(run.giftOpts, i)
		if not J.t(id): return {"ok": false}
		if slotsUsed(run) >= slotsOf(run): return {"ok": false, "full": true}
		addTool(run, id, 0)
	run.giftDone = true
	if run.get("giftNext") == "shop":
		run.giftNext = null; run.giftCash = 0; openShop(run)
	else: run.phase = "board" if run.orders.size() else "ready"
	return {"ok": true, "id": id, "cash": cashTaken}

# 도장 선물 후보 셋: 도장 수가 늘수록 고급·희귀가 잘 나와요. 첫 판 첫 도장은 고정
func rewardOpts(run):
	var R = CONFIG.stampReward
	var k = maxi(0, mini(R.rarity.size() - 1, run.stamps - 1))
	var rng = J.rngFrom(J.hashSeed([run.seed, run.day, 0x5245]))
	if run.tutorial and run.stamps == 1: return CONFIG.gift.tutorial.filter(func(id): return not owns(run, id))
	var avail = toolPool(run).filter(func(t): return t.kind == "passive" and not owns(run, t.id))
	var out := []
	var W_ := {"일반": R.rarity[k][0], "고급": R.rarity[k][1], "희귀": R.rarity[k][2]}   # JS 이름 W(멤버 W와 겹쳐 W_)
	while out.size() < R.n + keepSum(run, "giftPlus") and avail.size():
		var j = weightedIdx(rng, avail.map(func(t): return J.or2(W_.get(t.rarity), 1)))
		out.append(avail[j].id); avail.remove_at(j)
	return out

func chooseOrder(run, i):
	if run.phase != "board" and run.phase != "deed" and run.phase != "ready": return {"ok": false}
	var o = J.g(run.orders, i)
	run.order = {"id": o.id, "prog": 0, "done": false, "failed": false} if J.t(o) else null
	return {"ok": true}

func startDay(run):
	if run.phase != "board" and run.phase != "deed" and run.phase != "ready" and run.phase != "gift": return {"ok": false}
	if run.orders.size() and not J.t(run.order): chooseOrder(run, 0)
	var cm = CONFIG.candleMax + J.or2(gradePen(run).get("candle"), 0) + (10 if J.t(gang(run, "shallow")) else 0) - (10 if J.t(gang(run, "rough")) else 0) + J.or2(charOf(run).get("candleDelta"), 0) + keepSum(run, "candle") + consHoard(run, "candle") + (2 * J.or2(J.g(J.or2(J.g(J.or2(run.get("toolRun"), {}), "deepmap"), {}), "n"), 0) if J.t(owns(run, "deepmap")) else 0)
	var hm = max(1, CONFIG.hpMax + keepSum(run, "hp") + J.or2(gradePen(run).get("hp"), 0) + consHoard(run, "hp"))
	var pay = paymentFor(run.day, run)
	var chunkSrc = null
	if J.t(pay):
		chunkSrc = CONFIG.chunks.get(J.k(run.day))
		if not J.t(chunkSrc): chunkSrc = CONFIG.chunks.get(J.k(CONFIG.days)) if J.t(run.get("endless")) else null   # 끝없는 도장 날은 마지막 도장 날 덩이
	var chunkSpec = chunkSrc.duplicate() if J.t(chunkSrc) else null
	if chunkSpec != null: chunkSpec.value = J.round_(chunkSpec.value * gradeMulOf(run))   # 등급 배수는 큰 덩이 값에도(01 14.2)
	run.d = {
		"candle": cm, "candleMax": cm, "hp": hm, "hpMax": hm,
		"probes": 4 if J.t(gang(run, "thin")) else CONFIG.probesPerDay, "probesMax": 0,
		"floor": null, "floorIdx": 0, "px": CONFIG.START.x, "py": CONFIG.START.y, "face": {"dx": 0, "dy": 1},
		"pocket": 0, "pocketLines": {"treasure": 0, "treasureN": 0, "gravel": 0, "chunk": 0, "order": 0, "refine": 0, "sold": 0, "drip": 0},
		"streak": (1 if J.t(gang(run, "moon")) else 0) + keepSum(run, "streakStart"), "embersOn": false, "embers": 0, "endReason": null, "lowWarned": false,
		"forkCount": 0, "roomForks": {}, "mutations": J.or2(run.mutationPlan.get(J.k(run.day)), []).duplicate(),
		"chunkSpec": chunkSpec, "chunkDone": false, "chunkSeen": false,
		"embersGiven": false, "xOk": 0, "xBad": 0,
		"stats": {"dugT": 0, "breaks": 0, "hazDigs": 0, "safeDigs": 0, "treasures": 0, "mines": 0, "firstTreasureHit": 0, "hits": 0, "blasts": 0, "probes": 0,
			"maxStreak": 0, "blastMines": 0, "chainMax": 0, "depth": 0, "emberT": 0, "oT": 0, "gems": 0, "bigNumT": 0, "floorT": 0, "noProbeT": 0},
		"floorsVisited": [], "lastLeftChunk": false,
		# 기록 장치(run.record일 때만 센다)
		"rec": {"safe": 0, "knownT": 0, "knownM": 0, "bet": 0, "unknown": 0, "blastSure": 0, "blastBet": 0, "marks": 0, "probes": 0, "chords": 0},
	}
	if not J.t(feat("probeBase")): run.d.probes = 0   # v22: 두드려 보기는 청진 망치를 가졌을 때만
	if J.t(owns(run, "tapper")): run.d.probes += 2
	if J.t(mut(run, "noprobe")): run.d.probes = 0   # 마른 손
	run.d.probesMax = run.d.probes
	run.d.surveyMax = J.or2(charOf(run).get("surveyPerDay"), 0)   # 측량사: O 칸 청진 횟수
	run.d.survey = run.d.surveyMax
	# 갈림길 방: 하루 1~2번
	var rng = J.rngFrom(J.hashSeed([run.seed, run.day, 77]))
	if not (run.tutorial and run.day == 1) and J.t(feat("rooms")):
		var nRooms = 1 if rng.call() < CONFIG.roomsPerDay.one else 2
		var slots = shuffle([3, 4] if (run.tutorial and run.day <= 3) else [1, 2, 3, 4], rng).slice(0, nRooms)   # 첫 판 Day 2·3의 정해진 층 갈림길에는 방을 붙이지 않는다
		var kinds = shuffle(["spring", "merchant"], rng)
		for k in slots.size(): run.d.roomForks[J.k(slots[k])] = kinds[k % 2]
	run.toolState = {}
	emit(run, "on_day_start", {"day": run.day})
	run.phase = "mine"
	var startDepth = stage(run).startDepth + (1 if J.t(gang(run, "toss")) else 0)
	enterFloor(run, startDepth, J.or2(run.get("firstRule"), "plain"), CONFIG.START.x, CONFIG.START.y)   # 오늘 첫 층 광맥
	return {"ok": true}

func floorSpec(run, depth, rule, sx, sy):
	var d = run.d
	var chunk = d.chunkSpec if (J.t(d.chunkSpec) and J.eq(d.chunkSpec.depth, depth) and not J.t(d.chunkDone)) else null
	return {"depth": depth, "rule": rule, "sx": sx, "sy": sy, "seed": J.hashSeed([run.seed, run.day, depth, J.indexOf(RULE_IDS, rule) + 1]),   # 시드 열쇠: 날, 깊이, 광맥
		"chunk": chunk, "twin": twinDay(run), "gangId": (run.gang.id if run.gang != null else run.gang), "rowShift": stage(run).rowShift,
		"extraM": (CONFIG.forkBonus.moreMines if d.get("pendingBonus") == "more" else 0) + endlessMines(run) + J.or2(gradePen(run).get("mines"), 0),
		"extraT": CONFIG.forkBonus.moreTreasures if d.get("pendingBonus") == "more" else 0}

# 갈림길 카드의 "보물 n개쯤 · 지뢰 n개쯤"(층 생성 값)
func floorEstimate(run, depth, rule, bonus = null):
	var row = densityRow(depth, stage(run).rowShift)
	var m = row.m
	var t = row.t
	if J.t(gang(run, "smell")): m += 2; t += 2
	if J.t(gang(run, "quiet")): m -= 2; t -= 1
	if bonus == "more": m += CONFIG.forkBonus.moreMines; t += CONFIG.forkBonus.moreTreasures
	m += endlessMines(run)
	var tune = CONFIG.ruleTune.get(rule) if J.t(CONFIG.get("ruleTune")) else null
	if J.t(tune):
		t += J.or2(tune.get("t"), 0); m += J.or2(tune.get("m"), 0)
	if rule == "pair" and J.t(J.mod(t, 2)): t += 1
	if (rule == "minepair" or J.t(twinDay(run))) and J.t(J.mod(m, 2)): m += 1
	if rule == "rows": t = max(6, t)
	t = veinCount(rule, t)
	var tw: Array = row.tiers.duplicate()
	var tot = 0
	for w in tw: tot += w
	tot = J.or2(tot, 1)
	# 다 캐면 어림 값: 보물 수 × 등급 평균 값 × 시세 × 캐릭터 · 갈림길 덤. 콤보, 큰 덩이, 유물은 빼요
	var up = minepairUp() if rule == "minepair" else 0
	var avg = 0
	for i in tw.size(): avg += J.div(tw[i], tot) * CONFIG.treasureValue[J.k(mini(3, i + 1 + up))]
	var vm = stage(run).valueMul * J.or2(charOf(run).get("valueMul"), 1) * (CONFIG.forkBonus.valueMul if bonus == "value" else 1)
	return {"t": t, "m": m, "tiers": tw.map(func(x): return J.round_(J.div(100 * x, tot))), "tierUp": rule == "minepair",   # 보물 등급 확률
		"v": J.round_(t * avg * vm / 10.0) * 10}

func enterFloor(run, depth, rule, sx, sy, bonus = null):
	var d = run.d
	var f
	d.pendingBonus = J.or2(bonus, null)
	var later = TUTORIAL.later.get(J.str_(run.day) + "-" + J.str_(depth)) if run.tutorial else null
	if run.tutorial and run.day == 1 and depth <= 3: f = tutorialFloor(run, depth, rule, sx, sy)
	elif J.t(later): f = tutorialLaterFloor(run, depth, rule, sx, sy, later)
	else: f = genFloor(floorSpec(run, depth, rule, sx, sy))
	d.pendingBonus = null
	f.bonus = J.or2(bonus, null)
	if bonus == "value": f.valueMul = CONFIG.forkBonus.valueMul
	if J.t(twinDay(run)): f.twin = true
	if J.t(f.get("chunk")) and J.t(mut(run, "nap")):   # 들뜬 지반: 덩이 층은 도착하자마자 흔들린다
		f.awake = true; self.log(run, TEXT.chunk.napArrive, "bad")
	d.floorIdx += 1
	d.floor = f; d.px = sx; d.py = sy
	d.floorsVisited.append({"depth": depth, "rule": rule, "value": 0})
	d.stats.floorT = 0
	placeBox(run, f, depth)
	placeFaded(run, f)
	var newDeep = depth > run.stats.deepest   # 그 판에서 가장 깊은 층에 처음 왔어요(옛 갱도 지도첩)
	if depth > run.stats.deepest: run.stats.deepest = depth
	if depth > d.stats.depth: d.stats.depth = depth
	emit(run, "on_floor_enter", {"depth": depth, "rule": rule, "newDeep": newDeep})
	orderEvent(run, "depth", {"depth": depth})
	# 시작 칸은 열린 채 시작하고 와르르(R17)
	beginAct(run, sx, sy)
	var c = cellAt(f, sx, sy)
	openRaw(run, c, 0)
	run.act.gravel += cellRes(c)
	if numAt(f, c) == 0: chainFrom(run, c)
	var lampR = keepSum(run, "lamp")   # 큰 등잔: 도착 자리 주변 안전한 칸까지 열려요
	if J.t(lampR):
		for ly in range(sy - lampR, sy + lampR + 1):
			for lx in range(sx - lampR, sx + lampR + 1):
				var lc = cellAt(f, lx, ly)
				if lc == null or not covered(lc) or liveHaz(lc) or J.t(lc.stair): continue
				openRaw(run, lc, cheb(lx, ly, sx, sy)); run.act.chainCount += 1; run.act.gravel += cellRes(lc)
				if numAt(f, lc) == 0: chainFrom(run, lc)
	endAct(run, {"floorStart": true})
	if J.t(f.get("chunk")): self.log(run, TEXT.chunkShownFloor if J.t(feat("chunkShown")) else TEXT.chunk.floor)
	# 갈림길 덤(R42)
	if bonus == "candle":
		addCandle(run, CONFIG.forkBonus.candle); self.log(run, "덤: 촛불 +" + J.str_(CONFIG.forkBonus.candle) + ".", "good")
	if bonus == "streak":
		streakUp(run, CONFIG.forkBonus.streak); self.log(run, "덤: 콤보가 " + J.str_(CONFIG.forkBonus.streak) + "개 단계 오른 채로 시작합니다.", "good")
	if bonus == "value": self.log(run, "덤: 이 층 보물 값 ×" + J.str_(CONFIG.forkBonus.valueMul) + ".", "good")
	# R56·R60 계단 빛 번짐
	if J.t(f.stair) and not J.t(f.stair.get("blocked")) and not J.t(CONFIG.stairShown):
		var lr = J.rngFrom(J.hashSeed([run.seed, run.day, depth, 0x4c4954]))
		var lx_ = max(0, min(W - 1, f.stair.x + floori(lr.call() * 3) - 1))
		var ly_ = max(0, min(CONFIG.H - 1, f.stair.y + floori(lr.call() * 3) - 1))
		f.light = {"x": lx_, "y": ly_}
	if J.t(CONFIG.stairShown):   # 한 계약에 한 번
		if J.t(f.stair) and not J.t(f.stair.get("blocked")) and run.get("taught") != null and not J.t(run.taught.get("stairShown")):
			run.taught.stairShown = true; self.log(run, TEXT.stairShown)
	elif run.tutorial and depth == 1 and run.day == 1: self.log(run, TEXT.light.first)
	if not J.t(CONFIG.stairShown) and J.t(mut(run, "sleepy")) and depth == (2 if J.t(gang(run, "toss")) else 1): self.log(run, TEXT.light.none)

# 벽 낙서 자리: 시작 와르르로 열리는 0칸이 가로로 3칸 이상 이어진 곳 중 시작에 가까운 곳(이미 쓴 줄은 피함)
func graffitiSpot(f, near, minW, g = null):
	if g == null:
		g = cloneFloor(f); simOpen(g, cellAt(g, f.sx, f.sy))
	var best = null
	var bd = 1e9
	for y in CONFIG.H:   # JS H(= CONFIG.H)
		var used := false
		for q in f.graffiti:
			if abs(q.y - y) <= 1: used = true; break
		if used: continue
		var x = 0
		while x < W:
			var run0 = x
			while x < W:
				var c = cellAt(g, x, y)
				if c.cover == "open" and not J.t(c.haz) and not J.t(c.stair) and numAt(g, c) == 0 and not (x == f.sx and y == f.sy): x += 1
				else: break
			var w = x - run0
			if w >= J.or2(minW, 4):
				var dd = cheb(run0 + 1, y, near.x, near.y) - min(w, 7) * 0.5
				if dd < bd:
					bd = dd; best = {"x": run0, "y": y, "w": mini(w, 7)}
			x += 1
	return best

func placeGraffiti(f, text, near = null, extra = null, g = null):
	if not J.t(text): return   # 다른 곳에서 이미 가르치는 낙서는 비워 뒀어요
	var sp = graffitiSpot(f, near if J.t(near) else {"x": f.sx, "y": f.sy}, 3, g)
	if J.t(sp): f.graffiti.append(J.assign({"x": sp.x, "y": sp.y, "w": sp.w, "text": text}, [extra if J.t(extra) else {}]))

func tutorialFloor(run, depth, rule, sx, sy):
	var T = TUTORIAL.floors[J.k(depth)]
	var map_ = (J.or2(T.maps.get(rule), T.maps.get(T.rule)) if J.t(T.get("maps")) else T.get("map"))
	var f
	if J.t(map_) and (not J.t(T.get("start")) or (J.eq(T.start[0], sx) and J.eq(T.start[1], sy))): f = floorFromMap(map_, depth, rule, sx, sy, J.hashSeed([TUTORIAL.seed, depth]))
	else: f = genFloor({"depth": depth, "rule": rule, "sx": sx, "sy": sy, "seed": J.hashSeed([TUTORIAL.seed, depth, 5])})   # 정해진 자리에서 시작하지 않았을 때만
	f.rule = rule
	f.tutorial = true
	if J.t(T.get("graffiti")): f.graffiti = T.graffiti.filter(func(g): return not (J.t(g.get("stairHint")) and J.t(CONFIG.stairShown))).map(func(g): return g.duplicate())
	if J.t(T.get("glow")): f.glow = (T.glow if typeof(T.glow) == TYPE_ARRAY else J.or2(T.glow.get(rule), [])).duplicate()
	if J.t(T.get("coach")): f.coach = J.clone(T.coach)
	if depth == 2:   # 낙서 5(짝 광맥 판, 입구), 6(두 판 모두, 계단 가는 길, 첫 보물을 캐면 보인다)
		if J.t(T.graffitiRule.get(rule)): placeGraffiti(f, T.graffitiRule[rule])
		placeGraffiti(f, T.graffiti2, {"x": f.stair.x, "y": f.stair.y}, {"after": "treasure"}, propagated(f))
	if depth == 3: tutorialB3Setup(run, f)
	return f

# 숫자·규칙 풀이로 갈 수 있는 데까지 연 상태(발파·찍기 없이). 첫 판 층 고르기와 낙서 자리 찾기에 쓴다
func propagated(f0, opt = null):
	var g = cloneFloor(f0); simOpen(g, cellAt(g, g.sx, g.sy))
	for it in 200:
		var D = deduce(g)
		var prog := false
		for i in D.safe:
			var c = g.cells[i]
			if c.cover != "open":
				simOpen(g, c); prog = true
		if not prog and not (opt != null and J.t(opt.get("noDig"))):
			for i in D.tre:
				var c = g.cells[i]
				if c.cover != "open" and c.haz == "treasure":
					c.cover = "open"; c.removed = true; simChainAround(g, c); prog = true
		if not prog and D.stairCand.size() == 1:
			simOpen(g, g.cells[D.stairCand[0]]); prog = true
		if not prog: break
	return g

# 첫 판 Day 2·3의 정해진 층(01 16.2). 고정 시드를 차례로 훑어 가르칠 요소가 나오는 첫 배치를 쓴다
# Day 2 지하 1층(테두리): 숫자로 확실해지는 안쪽 위험 칸 셋 이상(전부 지뢰), 그중 둘 이상이 붙어 있어 X를 긋고 터뜨릴 자리
func _tutTest_2_1(f):
	# 안쪽의 확실한 지뢰 하나에 지뢰 둘을 덧붙여 '지뢰가 몰린 구역'을 만든다
	var g0 = propagated(f)
	var D0 = deduce(g0)
	var seeds = D0.mine.map(func(i): return f.cells[i]).filter(func(c): return not isBorder(c.x, c.y) and cheb(c.x, c.y, f.sx, f.sy) >= 3 and cheb(c.x, c.y, f.sx, f.sy) <= 5)
	for a in seeds.size():
		var m = seeds[a]
		var add = orthN(f, m.x, m.y).filter(func(n): return not J.t(n.haz) and not J.t(n.stair) and not isBorder(n.x, n.y) and cheb(n.x, n.y, f.sx, f.sy) >= 2)
		if add.size() < 2: continue
		var h = cloneFloor(f)
		for n in add.slice(0, 2):
			var hc = cellAt(h, n.x, n.y); hc.haz = "mine"; hc.res = 0
		if not J.t(checkFloor(h)) or not J.t(isSolvable(h)): continue
		var g = propagated(h)
		var D = deduce(g)
		var cl = J.concat([m], [add.slice(0, 2)]).map(func(c): return cellAt(g, c.x, c.y))
		if not cl.all(func(c): return J.indexOf(D.mine, idx(c)) >= 0): continue
		var blastOpens := {}
		for c in cl:
			for n in neighbors(g, c.x, c.y):
				if n.cover != "open" and not J.t(n.haz): blastOpens[J.k(idx(n))] = 1
		if blastOpens.keys().size() < 2: continue
		h.ok = true; h.solvable = true; h.cluster = cl.map(func(c): return [c.x, c.y])
		return {"floor": h, "near": m, "g": propagated(h)}
	return null

# Day 2 지하 2층(짝 / 외톨이): 숫자와 표지판으로는 못 가르는 위험 칸 둘이 붙어 있는 자리가 계단 가는 길에
func _tutTest_2_2(f):
	var g = propagated(f)
	var D = deduce(g)
	var s = f.stair
	var unk = D.haz.filter(func(i): return J.indexOf(D.tre, i) < 0 and J.indexOf(D.mine, i) < 0).map(func(i): return g.cells[i]) \
		.filter(func(c): return neighbors(g, c.x, c.y).any(func(n): return n.cover == "open"))
	var pair = null
	for a in unk:
		for b in unk:
			if pair == null and not is_same(a, b) and cheb(a.x, a.y, b.x, b.y) == 1 and max(cheb(a.x, a.y, s.x, s.y), cheb(b.x, b.y, s.x, s.y)) <= 5: pair = [a, b]
	if pair == null: return null
	return {"near": pair[0], "g": g, "watch": pair.map(func(c): return [c.x, c.y])}

# Day 3 지하 3층(큰 덩이): 시작 와르르 가장자리에서 두 칸 안, 덩이를 둘러싼 칸에 지뢰 1개
func _tutTest_3_3(f):
	if not J.t(f.get("chunk")) or not J.t(f.get("solvable")): return null
	var g = cloneFloor(f); simOpen(g, cellAt(g, g.sx, g.sy))
	var C = f.chunk
	var near = 9
	var ring = 0
	for y in range(C.y - 1, C.y + C.h + 1):
		for x in range(C.x - 1, C.x + C.w + 1):
			var c = cellAt(g, x, y)
			if c == null: continue
			var inC = x >= C.x and x < C.x + C.w and y >= C.y and y < C.y + C.h
			if not inC and c.haz == "mine": ring += 1
	for c in g.cells:
		if c.cover == "open":
			for yy in range(C.y, C.y + C.h):
				for xx in range(C.x, C.x + C.w): near = min(near, cheb(c.x, c.y, xx, yy))
	if near > 2 or ring != 1: return null
	return {"near": {"x": f.sx, "y": f.sy}}

func tutorialLaterFloor(run, depth, rule, sx, sy, L):
	var key = J.str_(run.day) + "-" + J.str_(depth)
	var test = TUT_TEST.get(key)
	var spec = floorSpec(run, depth, rule, sx, sy)
	var f = null
	var info = null
	var k0 = L.k.get(rule) if (L.get("k") != null and typeof(L.k) == TYPE_DICTIONARY) else L.get("k")
	var order := []
	if k0 != null: order.append(k0)
	for k in 160:
		if not J.eq(k, k0): order.append(k)
	var j = 0
	while j < order.size() and info == null:   # JS: !info ({}도 참이라 null 만 거짓)
		spec.seed = J.hashSeed([TUTORIAL.seed, run.day, depth, J.indexOf(RULE_IDS, rule) + 1, sx * 16 + sy, order[j]])
		f = genFloor(spec)
		info = test.call(f) if test != null else {}
		if info != null and info.get("floor") != null: f = info.floor
		if info != null: f.tutorialK = order[j]
		j += 1
	f.tutorial = true
	var lt = L.get("text") if J.t(feat("embers")) else ""   # R150: v2.2에서는 첫 판 뒤쪽 낙서를 쓰지 않아요
	if J.t(lt) and info != null: placeGraffiti(f, lt, info.get("near"), {"watch": info.watch} if J.t(info.get("watch")) else null, info.get("g"))
	if J.t(lt) and not f.graffiti.size(): placeGraffiti(f, lt)
	return f

func floorFromMap(map_, depth, rule, sx, sy, seed):
	var f = blankFloor(depth, rule, sx, sy)
	var rng = J.rngFrom(seed)
	var row = densityRow(depth)
	for y in CONFIG.H:   # JS H(= CONFIG.H)
		for x in W:
			var ch = map_[y][x]
			var c = cellAt(f, x, y)
			if ch == "m" or ch == "X":
				c.haz = "mine"
				if ch == "X": c.mark = 1
			elif ch == "g" or ch == "O":
				c.haz = "treasure"; c.tier = 1
				if ch == "O": c.mark = 2
			elif ch == "G":
				c.haz = "treasure"; c.tier = 2
			elif ch == "s":
				c.stair = true; f.stair = {"x": x, "y": y, "found": false}
	for c in f.cells:
		if not J.t(c.haz) and not J.t(c.stair):
			if rng.call() < row.res: c.res = row.rv
	f.ok = true; f.solvable = isSolvable(f)
	return f

# 지하 3층(첫 판): 미리 그어 둔 X 둘(지뢰)과 O 하나(금 알갱이). 낙서 7·8은 그 상황을 아직 못 겪었을 때만(R38). 계단 자리는 막힌 벽
func tutorialB3Setup(run, f):
	var xs = f.cells.filter(func(c): return J.eq(c.mark, 1))
	var o = J.g(f.cells.filter(func(c): return J.eq(c.mark, 2)), 0)
	for c in xs: c.givenX = true
	if xs.size() and not (run.get("taught") != null and J.t(run.taught.get("x"))): placeGraffiti(f, TUTORIAL.b3Graffiti.x, xs[0], {"icon": "ignite", "taught": "x"})
	if J.t(o) and J.t(feat("embers")) and not (run.get("taught") != null and J.t(run.taught.get("ember"))): placeGraffiti(f, TUTORIAL.b3Graffiti.o, o, {"taught": "ember"})
	if J.t(feat("embers")):   # 01 16.2: Day 1은 지하 3층이 끝. 불씨가 없는 v2.2는 막지 않아요(R150)
		f.stair.blocked = true
		f.graffiti.append({"x": f.stair.x, "y": f.stair.y, "w": 1, "text": TUTORIAL.b3Graffiti.stair, "stairWall": true})

func beginAct(run, x, y):
	run.act = {"ox": x, "oy": y, "opened": [], "chainCount": 0, "gravel": 0, "stop": 0, "chainEvents": []}

func openRaw(run, c, ring = null):
	if J.t(c.get("sealed")): return   # 목수의 기둥 칸은 열리지 않아요
	var was = c.cover
	if was != "open" and J.eq(c.mark, 1): judgeX(run, c)
	c.cover = "open"
	if not J.t(c.chunk): c.mark = 0
	run.act.opened.append({"x": c.x, "y": c.y, "ring": ring, "was": was})
	if J.t(c.stair) and J.t(run.d.floor.stair) and not J.t(run.d.floor.stair.found): foundStair(run, c)

func foundStair(run, c):
	var f = run.d.floor
	f.stair.found = true
	if J.t(f.stair.get("blocked")):
		self.log(run, "계단 자리가 막혀 있습니다. 벽에 \"" + TUTORIAL.b3Graffiti.stair + "\""); fx(run, {"t": "stair", "x": c.x, "y": c.y}); return
	f.forkOptions = forkOptions(run, f.depth + 1)
	self.log(run, "계단을 찾았습니다. 계단에 올라서서 한 번 더 누르면 내려갑니다.", "good")
	fx(run, {"t": "stair", "x": c.x, "y": c.y})

func chainFrom(run, src, radius2 = null):
	var f = run.d.floor
	var act = run.act
	var q := [src]
	var seen := {}
	seen[idx(src)] = 1
	while q.size():
		var c = q.pop_front()
		if numAt(f, c) != 0: continue
		var nb = neighbors(f, c.x, c.y)
		for i in nb.size():
			var n = nb[i]
			if not covered(n) or liveHaz(n) or J.t(n.stair): continue   # 와르르는 계단 칸을 열지 않는다
			openRaw(run, n, cheb(n.x, n.y, act.ox, act.oy))
			act.chainCount += 1
			act.gravel += cellRes(n)
			if not seen.has(idx(n)):
				seen[idx(n)] = 1; q.append(n)
	if J.t(radius2):   # 울림 쐐기: 주변 2칸 안전 칸
		for y in range(src.y - 2, src.y + 3):
			for x in range(src.x - 2, src.x + 3):
				var w = cellAt(f, x, y)
				if w == null or not covered(w) or liveHaz(w) or J.t(w.stair): continue
				openRaw(run, w, cheb(w.x, w.y, act.ox, act.oy)); act.chainCount += 1; act.gravel += cellRes(w)
				if numAt(f, w) == 0: chainFrom(run, w)

func hazardRemoved(run, c):
	var f = run.d.floor
	var wedge = owns(run, "wedge")
	var any_ := false
	for n in neighbors(f, c.x, c.y):
		if covered(n): continue
		fx(run, {"t": "numChange", "x": n.x, "y": n.y})
		if numAt(f, n) == 0:
			var before = run.act.chainCount
			chainFrom(run, n, wedge)
			if J.t(wedge) and run.act.chainCount > before: any_ = true
	if any_: fx(run, {"t": "proc", "id": "wedge", "icon": "wedge", "label": "주변 2칸"})

# 보물 획득(값 = 기본 × 콤보 배율 × (1 + 보너스)). 콤보는 캔 뒤에 오른다
func gainTreasure(run, x, y, base, o = null):
	if not J.t(o): o = {}
	var d = run.d
	var ev = emit(run, "on_treasure", {"x": x, "y": y, "chunk": J.t(o.get("chunk")), "tool": J.t(o.get("tool")), "dig": J.t(o.get("dig")), "mul": 1, "streakStep": 0, "base": base, "flat": 0, "vault": 0,
		"bonus": (0.2 if (J.t(gang(run, "rough")) and not J.t(o.get("chunk"))) else 0) + (keepSum(run, "treasureBonus") if (not J.t(o.get("chunk")) and not J.t(o.get("tool"))) else 0) + J.or2(o.get("bonus"), 0),
		"scorch": J.t(o.get("scorch")), "tier": 0 if J.t(o.get("powder")) else J.or2(o.get("tier"), 1)})   # 공기가 탁한 날: 큰 덩이는 빼고. 화약은 보물 등급이 없어요
	var mult = streakMult(run)
	var fv = 1   # 갈림길 덤 '이 층 보물 값'(큰 덩이는 빼고)
	if not J.t(o.get("chunk")) and run.d.floor != null and J.t(run.d.floor.get("valueMul")): fv = run.d.floor.valueMul
	var full = ev.base * stage(run).valueMul * fv * (1 if J.t(o.get("chunk")) else J.or2(charOf(run).get("valueMul"), 1))   # 측량사는 보물 값 ×0.9(큰 덩이는 빼고)
	var b = full * (CONFIG.scorchMul if J.t(o.get("scorch")) else 1)
	var total = J.num(floori(b * (1 + ev.bonus) * mult * J.or2(ev.get("mul"), 1) + 1e-6) + J.or2(ev.get("flat"), 0))   # 01 5.3: 기본값 → 시세 → 더하기 → 그을림 → 콤보 → 소수점 버림. ev.flat 은 끝에
	if ev.vault > 0:   # 광차: 주머니 대신 금고로 바로
		total = floori(total * ev.vault + 1e-6); vaultAdd(run, total, TEXT.vaultTools.cart)
	else:
		d.pocket += total
		if J.t(o.get("chunk")): d.pocketLines.chunk += total
		elif J.t(o.get("tool")): d.pocketLines.refine += total
		else:
			d.pocketLines.treasure += total; d.pocketLines.treasureN += 1
		curFloorRec(run).value += total
	lastGain = {"b": J.round_(b), "bonus": ev.bonus, "mul": J.or2(ev.get("mul"), 1), "flat": J.or2(ev.get("flat"), 0)}   # 기록 줄이 판 위 계산식과 같은 식을 쓰게
	fx(run, {"t": "gain", "x": x, "y": y, "base": J.round_(b), "full": J.round_(full), "mult": mult, "bonus": ev.bonus, "total": total, "vault": ev.vault > 0, "tier": J.or2(o.get("tier"), 1), "scorch": J.t(o.get("scorch")), "chunk": J.t(o.get("chunk")), "w": o.get("w"), "h": o.get("h"), "label": J.or2(o.get("label"), "")})
	d.stats.treasures += 1; run.stats.treasures += 1
	if J.eq(o.get("tier"), 3) and not J.t(o.get("chunk")) and not J.t(o.get("tool")): run.stats.goblets = J.or2(run.stats.get("goblets"), 0) + 1   # 금잔(세공사 열기)
	if not J.t(d.stats.firstTreasureHit): d.stats.firstTreasureHit = J.or2(d.stats.hits, 1)
	if not J.t(o.get("scorch")) and not J.t(o.get("noStreak")): streakUp(run, 1 + J.or2(o.get("extraStep"), 0) + ev.streakStep)   # 그을린 보물은 콤보를 올리지 않는다(01 6장)
	return total

func curFloorRec(run):
	return J.g(run.d.floorsVisited, run.d.floorsVisited.size() - 1)

func resolveBreak(run, c, how):
	# how: { direct, mark, ember }
	var d = run.d
	var f = d.floor
	var content = c.haz if J.t(c.haz) else ("stair" if J.t(c.stair) else "empty")
	var mev = emit(run, "on_mark_hit", {"mark": how.get("mark"), "content": content, "streakStep": 0, "extraDamage": 0, "faded": J.or2(c.get("faded"), 0)})   # faded: 바랜 자국(1 X, 2 O)
	if J.t(how.get("direct")) and content == "mine": mev.extraDamage += J.or2(charOf(run).get("digMineExtra"), 0) + J.or2(how.get("extraDamage"), 0)   # 폭파공: 곡괭이로 지뢰를 치면 피해 +1. 광맥꾼 이어 캐기도 +1
	openRaw(run, c, J.or2(how.get("ring"), 0))
	if J.t(c.haz):
		c.removed = true
		if c.haz == "mine":
			c.scorch = true
			if J.eq(how.get("mark"), 2): orderFail(run, "chalkO")   # O 칸에서 지뢰가 나오면 실패
			explodeMine(run, c, mev.extraDamage, how.get("ember"), how.get("judge"))
		elif c.haz == "treasure":
			var bigN = neighbors(f, c.x, c.y).any(func(n): return n.cover == "open" and not J.t(n.removed) and not J.t(n.haz) and (numAt(f, n) + 1) >= 4)
			if bigN:
				d.stats.bigNumT += 1; orderEvent(run, "bigNum")
			if J.eq(how.get("mark"), 2):   # 한 층에서 맞힌 O(광맥꾼 열기)
				d.stats.oT += 1; orderEvent(run, "chalkO"); f.oHit = J.or2(f.get("oHit"), 0) + 1; run.stats.oFloorMax = max(J.or2(run.stats.get("oFloorMax"), 0), f.oHit)
			if J.t(how.get("ember")):
				d.stats.emberT += 1; orderEvent(run, "emberT")
			if J.eq(c.tier, 2) and not J.t(c.get("box")):
				d.stats.gems += 1; orderEvent(run, "gem")
			d.stats.floorT += 1; d.stats.dugT += 1; orderEvent(run, "floorT")
			if not J.t(d.stats.probes):
				d.stats.noProbeT += 1; orderEvent(run, "noProbeT")
			f.treasuresDug += 1
			var m0 = streakMult(run)
			var fz = J.t(c.fizzle) and CONFIG.fizzle != "keep"
			if J.t(c.get("box")):
				gainBox(run, c, {"extraStep": mev.streakStep, "scorch": fz, "noStreak": J.t(how.get("crew"))}); hazardRemoved(run, c)
				if numAt(f, c) == 0: chainFrom(run, c)
				emit(run, "on_break", {"x": c.x, "y": c.y, "content": content, "direct": J.t(how.get("direct"))}); return
			var got = gainTreasure(run, c.x, c.y, CONFIG.treasureValue[J.k(c.tier)], {"tier": c.tier, "extraStep": mev.streakStep, "scorch": fz, "noStreak": J.t(how.get("crew")), "bonus": J.or2(how.get("bonus"), 0), "dig": true})   # dig: 곡괭이로 캔 보물
			var tb = J.round_(CONFIG.treasureValue[J.k(c.tier)] * stage(run).valueMul * (CONFIG.scorchMul if fz else 1))
			var G = lastGain if J.t(lastGain) else {"b": tb, "bonus": 0, "mul": 1, "flat": 0}   # 판 위에 뜨는 식과 같게
			self.log(run, TREASURE_NAMES[J.k(c.tier)] + " " + fmt(G.b) + ("(그을림)" if fz else "") + ((" ×" + J.str_(m0)) if m0 > 1 else "") + ((" +" + J.str_(J.round_(G.bonus * 100)) + "%") if J.t(G.bonus) else "") + ((" ×" + J.str_(G.mul)) if G.mul > 1 else "") + ((" +" + fmt(G.flat)) if J.t(G.flat) else "") + ((" = " + fmt(got)) if not J.eq(got, G.b) else "") + ". 다음 보물 ×" + J.str_(streakMult(run)) + ".", "good")
			run.act.stop = max(run.act.stop, CONFIG.fx.treasureStop)
		elif c.haz == "chunk":
			digChunk(run, c)
		hazardRemoved(run, c)
	else:
		run.act.gravel += cellRes(c)
	if numAt(f, c) == 0 and not (J.t(how.get("crew")) and content == "mine"): chainFrom(run, c)   # 일꾼이 치운 지뢰 자리는 주변을 열지 않아요
	emit(run, "on_break", {"x": c.x, "y": c.y, "content": content, "direct": J.t(how.get("direct"))})

func explodeMine(run, c, extraDamage = null, ember = null, judge = null):
	var d = run.d
	var f = d.floor
	var ev = emit(run, "on_mine", {"x": c.x, "y": c.y, "damage": CONFIG.mineDmg + J.or2(extraDamage, 0)})
	d.stats.mines += 1; run.stats.mines += 1; f.mineHits = J.or2(f.get("mineHits"), 0) + 1
	if J.t(run.order) and run.order.id == "noMine": run.order.failed = true
	fx(run, {"t": "mine", "x": c.x, "y": c.y, "dmg": ev.damage})
	# 숫자 강조: 이 지뢰를 세던 숫자들
	fx(run, {"t": "blame", "cells": neighbors(f, c.x, c.y).filter(func(n): return n.cover == "open").map(func(n): return {"x": n.x, "y": n.y})})
	if J.t(ember):
		d.hp = 0; self.log(run, TEXT.ember.mine, "bad"); emit(run, "on_hurt", {"damage": 1, "x": c.x, "y": c.y})
	else:
		d.hp = max(0, d.hp - ev.damage)
		if ev.damage > 0: emit(run, "on_hurt", {"damage": ev.damage, "x": c.x, "y": c.y})   # 다친 때(금 이빨)
		# 지뢰 판정 한 줄: 덩이 층은 '지뢰 또는 덩이'라 가르지 않아요
		var jk = null
		if J.t(judge) and not (J.t(f.chunk) and not J.t(f.chunk.get("done")) and not J.t(feat("chunkShown"))):
			jk = "known" if judge == "knownM" else ("bet" if judge == "bet" else "unknown")
		self.log(run, "펑. 체력 -" + J.str_(ev.damage) + ". " + ((TEXT.mineJudge[jk] + ".") if J.t(jk) else "주변 숫자가 이 지뢰를 세고 있었습니다."), "bad")
		if J.t(jk): fx(run, {"t": "judge", "x": c.x, "y": c.y, "kind": jk, "text": TEXT.mineJudge[jk]})
	if J.t(ev.get("keepStreak")) and d.streak > 0: self.log(run, "콤보가 끊기지 않았습니다(" + J.str_(d.streak) + "단계)", "good")   # 장인 앞치마·부적 실
	else: streakBreak(run, c.x, c.y)
	run.act.stop = max(run.act.stop, CONFIG.fx.mineStop)
	if J.t(mut(run, "quake")):   # 여진: 붙어 있는 지뢰도 터진다. 피해는 한 번
		var q := [c]
		var seen := {}
		seen[idx(c)] = 1
		var extra := []
		while q.size():
			var m = q.pop_front()
			for n in neighbors(f, m.x, m.y):
				if not seen.has(idx(n)) and n.haz == "mine" and not J.t(n.removed):
					seen[idx(n)] = 1; extra.append(n); q.append(n)
		for k in extra.size():
			var n = extra[k]
			openRaw(run, n, k + 1); n.removed = true; n.scorch = true; fx(run, {"t": "boom", "x": n.x, "y": n.y, "delay": 120 * (k + 1)})
		for n in extra: hazardRemoved(run, n)
		if extra.size(): self.log(run, "여진. 붙어 있던 지뢰 " + J.str_(extra.size()) + "개도 터졌습니다.", "bad")

func digChunk(run, c):
	var d = run.d
	var f = d.floor
	var C = f.chunk
	C.dug += 1
	if not J.t(f.awake) and J.t(feat("awake")):
		f.awake = true; self.log(run, TEXT.chunk.awake, "bad"); fx(run, {"t": "awake"})
	fx(run, {"t": "chunkPiece", "x": c.x, "y": c.y, "dug": C.dug, "total": C.total})
	if J.eq(C.dug, C.total - 1): self.log(run, TEXT.chunk.last)
	if C.dug >= C.total:
		C.done = true; d.chunkDone = true; run.stats.chunks = J.or2(run.stats.get("chunks"), 0) + 1
		gainTreasure(run, J.num(C.x + J.div(C.w - 1, 2)), J.num(C.y + J.div(C.h - 1, 2)), C.value, {"chunk": true, "tier": 3, "w": C.w, "h": C.h, "label": "큰 덩이"})
		self.log(run, TEXT.chunk.done, "good")

func endAct(run, opt = null):
	if not J.t(opt): opt = {}
	var act = run.act
	var d = run.d
	var gvLog = 0
	var floorStart = J.t(opt.get("floorStart"))
	if act.chainCount > 0:
		var ev = emit(run, "on_chain_open", {"count": act.chainCount, "floorStart": floorStart})
		if act.chainCount > run.stats.chainMax: run.stats.chainMax = act.chainCount
		if act.chainCount > d.stats.chainMax: d.stats.chainMax = act.chainCount
		if act.chainCount > 20 and not floorStart: orderEvent(run, "chain20")
		if not floorStart and act.chainCount >= 6: self.log(run, "와르르. " + J.str_(act.chainCount) + "칸이 열렸습니다.")
	if act.opened.size():   # 이번 행동으로 열린 칸에 보이는 숫자(큰 숫자 부적, 장인 앞치마)
		var nums := []
		for o in act.opened:
			var oc = cellAt(d.floor, o.x, o.y)
			if oc != null and oc.cover == "open" and not liveHaz(oc) and not J.t(oc.stair): nums.append(numAt(d.floor, oc))
		emit(run, "on_opened", {"nums": nums, "count": act.opened.size(), "floorStart": floorStart})
	if feat("gravel") == "chain" and not floorStart:   # 큰 와르르만 자갈
		var kw = keepWith(run, "gravelMin")
		if act.chainCount >= min(CONFIG.chainGravel.min, keepWith(run, "gravelMin").gravelMin if J.t(kw) else 99): act.gravel += act.chainCount * CONFIG.chainGravel.per
	if act.gravel > 0:
		var gv = J.round_(act.gravel * (2 if J.t(gang(run, "gravel")) else 1) * (2 if J.t(owns(run, "gravelbox")) else 1) * stage(run).valueMul)   # 자갈 상자: 자갈 값 두 배
		d.pocket += gv; d.pocketLines.gravel += gv; curFloorRec(run).value += gv; curFloorRec(run).gravel = J.or2(curFloorRec(run).get("gravel"), 0) + gv; gvLog = gv
		fx(run, {"t": "gravel", "x": act.ox, "y": act.oy, "total": gv, "floorStart": floorStart})
	if act.opened.size(): fx(run, {"t": "open", "ox": act.ox, "oy": act.oy, "cells": act.opened, "stop": act.stop, "floorStart": floorStart, "count": act.chainCount})
	if floorStart and act.opened.size(): self.log(run, "입구 주변이 무너져 " + J.str_(act.opened.size()) + "칸이 열렸습니다." + ((" 자갈 +" + J.str_(gvLog)) if J.t(gvLog) else ""))
	run.act = null
	if J.t(feat("lowLight")) and not J.t(d.lowWarned) and d.candle <= CONFIG.lowLight and d.candle > 0:
		d.lowWarned = true; self.log(run, TEXT.lowLight)
	if d.hp <= 0: return endDay(run, "collapse")
	if act.get("queued") != null and act.queued.size():   # 도구가 예약한 발파(화약 장갑): 이 행동이 끝난 뒤 촛불 없이 차례로 터뜨려요
		var Q: Array = act.queued
		var qn := Q.size()
		for qi in qn:
			var q = Q[qi]
			var qc = cellAt(d.floor, q.x, q.y) if (is_same(run.d, d) and run.phase == "mine") else null
			var evDmg = J.g(q.get("ev"), "damage")
			if qc != null and covered(qc) and J.eq(qc.mark, 1) and not (J.t(q.get("ev")) and evDmg != null and evDmg <= 0): ignite(run, q.x, q.y, true, true)
		if not is_same(run.d, d) or run.phase != "mine": return null
	if not J.t(feat("embers")) and d.candle <= 0 and run.phase == "mine":   # v22: 촛불이 다 타면 그 자리에서 하루 끝(불씨 없음)
		var co0 = emit(run, "on_candle_out", {"relight": 0})
		if co0.relight > 0:
			d.candle = co0.relight; return null
		self.log(run, TEXT.candleOut, "bad"); return endDay(run, "candle")
	if J.t(d.embersOn) and d.embers <= 0:
		self.log(run, TEXT.ember.out); return endDay(run, "candle")
	if d.candle <= 0 and not J.t(d.embersOn) and run.phase == "mine":
		var co = emit(run, "on_candle_out", {"relight": 0})
		if co.relight > 0:
			d.candle = co.relight; return null
		# 불씨는 하루에 다섯 개가 전부다(01 4.4)
		if not J.t(d.embersGiven):
			d.embersGiven = true; d.embers = emberTotal(run)
		elif d.embers <= 0:
			self.log(run, TEXT.ember.out); return endDay(run, "candle")
		d.embersOn = true
		self.log(run, J.replace1(TEXT.ember.start, "{n}", "다섯" if J.eq(d.embers, 5) else ("일곱" if J.eq(d.embers, 7) else d.embers)), "bad")
		fx(run, {"t": "embers", "resume": d.embers < emberTotal(run)})
	return null
