# prototype/tests/rules.test.ts 를 옮긴 것: 규칙 단위 검사
# 빠진 것(Godot은 v2.2 데이터만 있어요):
#  - 첫 사례 앞부분(1타, 콤보, 발파, 불씨, 갱 상태, 주문, 변덕, 중개소 선물, 갈림길 덤, 두드려 보기, 빛 번짐 등): JS가 v21 프리셋으로 바꿔 검사해요
#  - 둘째 사례 끝의 'v21 preset restores'
# JS의 두 사례(it)는 주석 묶음마다 사례 하나로 나눴어요. 시드와 검사는 같아요.
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		# 첫 사례 '2차 규칙이 결정 기록대로 동작해요'의 v22 부분
		["계단은 처음부터 보이고 추리에서 빈 칸으로 쳐요", t_stairShown],
		["갈림길: 광맥 풀이 작아도 카드가 만들어져요", t_forkSmallPool],
		["지뢰 판정 한 줄과 기록 장치", t_mineJudge],
		["첫 판 Day 2 정해진 층이 가르칠 요소를 갖는다", t_tutorialDay2],
		# 둘째 사례 '재미 보고서 2~4주차 규칙(v22)이 동작해요'
		["2주차: 빼기 묶음은 스위치로 꺼져 있어요", t_week2Off],
		["캐릭터는 X·O 칸 행동 하나만 바꿔요(R135)", t_charsNoStats],
		["해체공·폭파공·광부의 틀린 X(R139)", t_wrongX],
		["질긴 부적: 배짱 장갑과 곽 씨 부적이 하루 두 번", t_toughcharm],
		["촛불이 다 타면 그 자리에서 하루 끝(불씨 없음)", t_candleOut],
		["자갈은 큰 와르르에서만", t_gravel],
		["3주차: 도장 다섯 번, 도장 선물", t_week3Stamps],
		["도구 경험: 도구 칸 8, 옛 연장함, 합친 도구, 심 씨 급전", t_toolExperience],
		["첫 판: 첫 도장이 모자라면 한 번 기다려 줘요. 합치기는 없어요", t_tutorialGrace],
		["유품: 챙기거나 두고 가요. 도구 칸을 쓰지 않고 판 끝까지", t_keepsakes],
		["바랜 분필 자국: 층마다 O 0~1개, X 0~2개, 늘 맞고 안 바뀌어요", t_fadedMarks],
		["주변 한꺼번에 열기", t_chord],
		["큰 덩이 자리 공개: 추리에서 덩이 칸은 따로", t_chunkShown],
		["콤보 도구: 모자 ×4, 부적", t_crownAmulet],
		["다른 물건(다시 보기) 값: 40, 80, 120(R123, R129)", t_reroll],
		["처음 풀 새 도구 넷: 첫 삽, 외톨이 등, 금 알갱이 주머니, 촛농 받이", t_newTools],
		["콤보 상한: 도구는 'n개 단계 더 높이까지'를 더한다", t_capSteps],
		["4주차: 등급과 오늘의 광산", t_grades],
	]

# ---------- 도우미 ----------
func ok(res) -> bool:
	return T.kt(res, "ok")

func covered(c) -> bool:
	return c.cover != "open"

func openNbOf(f: Dictionary, c: Dictionary):   # 열린 이웃 칸
	return T.first(Core.neighbors(f, c.x, c.y), func(n): return n.cover == "open")

func joinIds(a: Array) -> String:
	return J.join(a, ",")

# ---------- 첫 사례(v22 부분) ----------
func t_stairShown():
	T.skip("2차 규칙이 결정 기록대로 동작해요 (앞부분)", "JS가 v21 프리셋으로 바꿔 검사하는 부분(1타, 콤보, 발파, 불씨, 갱 상태, 주문, 변덕, 중개소 선물, 갈림길 덤, 두드려 보기, 빛 번짐): Godot은 v2.2 데이터만 있어요")
	T.check(CONFIG.stairShown == true, "stairs shown by default")
	var n := 0
	for s in range(1, 31):
		var r: Dictionary = Core.newRun(7100 + s); Core.startDay(r)
		var ff: Dictionary = r.d.floor
		T.check(not J.t(ff.get("light")), "no light bleed when stairs shown")
		T.check(r.mutationPlan.values().all(func(m): return not m.has("sleepy")), "no sleepy stair mutation")
		if ff.get("stair") == null or T.kt(ff.stair, "blocked") or T.kt(ff.stair, "found"): continue
		n += 1
		var si = Core.shownStair(ff)
		var D = Core.deduce(ff)
		T.check(J.eq(si, ff.stair.y * Core.W + ff.stair.x) and J.eq(D.st[si], 1) and not J.t(D.canT[si]) and not J.t(D.canM[si]), "shown stair is known empty")
		var reach: bool = Core.neighbors(ff, ff.stair.x, ff.stair.y).any(func(c): return c.cover == "open")
		T.check((J.indexOf(D.safe, si) >= 0) == reach and (D.stairCand.size() == 1) == reach, "stair offered only when reachable")
	T.check(n >= 20, "shown stair tested on floors " + str(n))
	var rt: Dictionary = Core.newRun(Core.TUTORIAL.seed, {"tutorial": true}); Core.toGift(rt); Core.chooseGift(rt, 0); Core.startDay(rt)
	T.check(rt.d.floor.graffiti.all(func(g): return not T.kt(g, "stairHint")), "tutorial stair-hint graffiti removed")
	return true

func t_forkSmallPool():
	var pool0 = CONFIG.rulePool
	for pool in [["rows"], ["minepair"], ["pair"]]:
		CONFIG.rulePool = pool
		var r: Dictionary = Core.newRun(8801); Core.startDay(r)
		r.d.roomForks = {"1": "spring", "2": "spring", "3": "spring"}
		var list: Array = Core.forkOptions(r, 2)
		T.check(list.size() >= 1 and list.all(func(o): return pool.has(o.rule)), "fork options from small pool " + J.join(pool, ","))
	CONFIG.rulePool = pool0
	return true

func t_mineJudge():
	var r: Dictionary = Core.newRun(9311, {"record": true}); Core.startDay(r)
	var ff: Dictionary = r.d.floor
	for c in ff.cells:
		if c.cover != "open": c.mark = 0; c.faded = 0
	# 숫자로 확실한 지뢰를 찾아 친다(없으면 확실하지 않은 지뢰)
	var D = Core.deduce(ff)
	var known = T.first(D.mine.map(func(i): return ff.cells[i]), func(c): return c.haz == "mine")
	var target = known
	if target == null: target = T.first(ff.cells, func(c): return c.cover != "open" and c.haz == "mine" and Core.neighbors(ff, c.x, c.y).any(func(n): return n.cover == "open"))
	var nb = openNbOf(ff, target)
	r.d.px = nb.x; r.d.py = nb.y
	var res = Core.hit(r, target.x, target.y)
	var want = Core.TEXT.mineJudge.known if known != null else null
	var judged: bool = r.log.any(func(l): return String(l.text).find(want) >= 0) if want != null else ["bet", "unknown"].has(res.get("judge"))
	T.check(ok(res) and res.get("content") == "mine" and judged, "mine judgment line (" + J.str_(res.get("judge")) + ")")
	T.check(J.eq(r.d.rec.get(res.judge), 1), "recorder counts the hit")
	var rem = Core.remaining(ff)
	T.check(J.eq(rem.m, ff.cells.filter(func(c): return c.haz == "mine" and not J.t(c.removed)).size()) and J.eq(rem.t, ff.cells.filter(func(c): return c.haz == "treasure" and not J.t(c.removed)).size()), "remaining counts")
	Core.returnUp(r)
	var h: Dictionary = r.history[r.history.size() - 1]
	T.check(h.get("rec") != null and J.eq(h.rec.get(res.judge), 1) and h.reason == "return", "day history keeps the record")
	var r0: Dictionary = Core.newRun(9311); Core.startDay(r0); Core.returnUp(r0)
	T.check(r0.history[0].get("rec") == null, "no record unless asked")
	return true

func t_tutorialDay2():
	var rt2: Dictionary = Core.newRun(Core.TUTORIAL.seed, {"tutorial": true}); Core.debugSkipDay(rt2); rt2.cash = 100000; Core.startDay(rt2)
	var f21: Dictionary = rt2.d.floor
	T.check(f21.rule == "border" and f21.get("cluster") != null and f21.cluster.size() == 3 and f21.graffiti.size() >= (1 if J.t(CONFIG.features.get("embers")) else 0) and f21.get("tutorialK") != null, "tutorial day2 B1: border + mine cluster")   # v2.2는 첫 판 뒤쪽 낙서를 쓰지 않아요(R150)
	T.check(f21.cluster.all(func(p): return Core.cellAt(f21, p[0], p[1]).haz == "mine" and not J.t(Core.isBorder(p[0], p[1]))), "cluster cells are inner mines")
	for rule in ["pair", "lonely"]:
		var g = Core.genFloor({"depth": 2, "rule": rule, "sx": f21.stair.x, "sy": f21.stair.y, "seed": 1})   # 생성기 연결 확인용
		T.check(Core.checkRule(g), "gen " + rule)
		T.check(typeof(Core.TUT_TEST.get("2-2")) == TYPE_CALLABLE, "tutorial test 2-2")
	return true

# ---------- 둘째 사례 ----------
func t_week2Off():
	var r: Dictionary = Core.newRun(6101)
	T.check(r.plan.gang.all(func(g): return g == null) and r.plan.orders.all(func(o): return o.size() == 0), "no gang states, no orders")
	T.check(r.mutationPlan.size() == 0 and r.giftOpts.size() == 0, "no mutations, no start gift")
	Core.startDay(r)
	T.check(J.eq(r.d.probes, 0) and r.d.roomForks.size() == 0, "no base probes, no rooms")
	T.check(J.join(CONFIG.rulePool, ",") == "pair,border,lonely,tally,minepair,cols,diag,trio,band" and r.plan.firstRule.slice(1).all(func(x): return CONFIG.rulePool.has(x)), "every vein, any grade (plain only day 1)")
	var pool: Array = Core.toolPool()
	T.check(pool.filter(func(t): return t.kind == "passive").size() == 100 and not pool.any(func(t): return ["match", "bigblast", "moontongs", "deadcrown", "toughcharm", "betchalk", "fuse", "tongs"].has(t.id)), "100 tools in v22 set (R159, R161, R169), no fused or character-only tools in the pool")
	return true

func t_charsNoStats():
	var cs: Array = Core.CHAR_BY_ID.values()
	T.check(cs.all(func(c): return not T.kt(c, "candleDelta") and not T.kt(c, "capPlus") and not T.kt(c, "valueMul") and not T.kt(c, "digMineExtra") and not T.kt(c, "perk") and not T.kt(c, "weak")), "characters have no extra stats")
	T.check(cs.all(func(c): return c.x.name == "발파" or c.o.name == "캐기"), "each character changes at most one of X or O")
	return true

func t_wrongX():
	for ch in ["defuser", "blaster", "miner"]:
		var r: Dictionary = Core.newRun(6120, {"char": ch}); Core.startDay(r)
		var f: Dictionary = r.d.floor
		var c = T.first(f.cells, func(q): return q.cover != "open" and not J.t(q.haz) and not J.t(q.stair) and Core.neighbors(f, q.x, q.y).any(func(n): return n.cover == "open"))
		var nb = openNbOf(f, c)
		r.d.px = nb.x; r.d.py = nb.y; c.mark = 1
		var c0 = r.d.candle
		var h0 = r.d.hp
		Core.ignite(r, c.x, c.y)
		if ch == "defuser": T.check(J.eq(r.d.candle, c0 - 5) and J.eq(r.d.hp, h0), "defuser pays 5 on a wrong X, no refund")
		if ch == "blaster": T.check(J.eq(r.d.candle, c0 - 8) and J.eq(r.d.hp, h0), "blaster pays 4 more candles per wrong X (R141)")
		if ch == "miner": T.check(J.eq(r.d.candle, c0 - 4) and J.eq(r.d.hp, h0), "miner: wrong X costs candles only")
	return true

func t_toughcharm():
	var r: Dictionary = Core.newRun(6111); r.owned.append("toughcharm"); Core.startDay(r)
	T.check(J.t(Core.owns(r, "gloves")) and J.t(Core.owns(r, "amulet")) and J.eq(r.toolState.gloves.left, 2) and J.eq(r.toolState.amulet.left, 2), "tough charm doubles gloves and amulet")
	return true

func t_candleOut():
	var r: Dictionary = Core.newRun(6102); Core.startDay(r)
	var f: Dictionary = r.d.floor
	var c = T.first(f.cells, func(q): return q.cover != "open" and not J.t(q.haz) and not J.t(q.stair) and Core.neighbors(f, q.x, q.y).any(func(n): return n.cover == "open"))
	var nb = openNbOf(f, c)
	r.d.px = nb.x; r.d.py = nb.y; r.d.candle = 1
	Core.hit(r, c.x, c.y)
	T.check(r.phase == "settle" and r.settle.reason == "candle" and not T.kt(r.d, "embersOn"), "candle out ends the day")
	return true

func t_gravel():
	var r: Dictionary = Core.newRun(6103); Core.startDay(r)
	T.check(CONFIG.features.gravel == "chain" and J.eq(r.d.pocketLines.gravel, 0), "no gravel from floor-start chain")
	return true

func t_week3Stamps():
	T.check(CONFIG.payments.size() == 5 and J.join(CONFIG.payments.map(func(p): return p.day), ",") == "3,6,9,12,15", "five stamps every three days")
	var r: Dictionary = Core.newRun(Core.TUTORIAL.seed, {"tutorial": true})
	T.check(Core.stampNames(r).size() == 5 and Core.stampNames(r)[4] == "마지막 도장", "stamp names")
	Core.debugSkipDay(r); Core.debugSkipDay(r)
	Core.startDay(r); r.d.pocket = 1000; Core.returnUp(r); Core.afterSettle(r); Core.afterPayment(r)
	T.check(r.phase == "gift" and r.get("giftKind") == "stamp" and J.join(r.giftOpts, ",") == J.join(CONFIG.gift.tutorial, ","), "stamp reward offers fixed tools on first run (" + r.phase + ")")
	var c0 = r.cash
	var gc = r.giftCash
	var g = Core.chooseGift(r, -1)
	T.check(ok(g) and J.eq(r.cash, c0 + gc) and gc > 0 and r.phase == "shop", "take cash instead of a tool")
	var r2: Dictionary = Core.newRun(6104); Core.debugSkipDay(r2); Core.debugSkipDay(r2); Core.startDay(r2); r2.d.pocket = 1000; Core.returnUp(r2); Core.afterSettle(r2); Core.afterPayment(r2)
	var g2 = Core.chooseGift(r2, maxi(0, T.findIndex(r2.giftOpts, func(id): return id != "regular")))   # 단골 장부는 제값에 팔려서 빼요
	var sv = Core.sellPrice(r2, g2.get("id"))
	var cs = r2.cash
	T.check(ok(g2) and r2.owned.has(g2.id) and r2.phase == "shop" and J.eq(sv, floori(Core.TOOL_BY_ID[g2.id].price * 0.5 / 10) * 10) and ok(Core.sellBack(r2, g2.id)) and J.eq(r2.cash, cs + sv) and not r2.owned.has(g2.id), "take a tool; sell it for half the shop price")
	T.check(Core.rateText(r2).find("도장 1개") == 0, "rate text")
	return true

func t_toolExperience():
	var r: Dictionary = Core.newRun(6201)
	T.eq(Core.slotsOf(r), 8, "eight tool slots")
	r.owned.append("belt")
	T.eq(Core.slotsOf(r), 10, "belt adds two slots")
	r.owned.clear()
	# 연장함: 지하 2층 이상, 2일째부터. 묻힌 칸은 숫자에 보물로 세고, 캐면 둘 중 하나를 골라요
	var rb = null
	var fb = null
	var sd := 6300
	while sd < 6600 and fb == null:
		var q: Dictionary = Core.newRun(sd); Core.debugSkipDay(q); Core.startDay(q)
		var k := 0
		while k < 6 and fb == null:
			q.d.floor.stair.found = true; q.d.floor.forkOptions = Core.forkOptions(q, q.d.floor.depth + 1); q.d.px = q.d.floor.stair.x; q.d.py = q.d.floor.stair.y; q.d.candle = 80
			Core.descend(q, 0)
			if q.d.floor.get("box") != null: rb = q; fb = q.d.floor
			k += 1
		sd += 1
	T.check(fb != null and fb.depth >= 2, "a box shows up on some floor at depth 2+")
	if fb != null:
		var bc: Dictionary = Core.cellAt(fb, fb.box.x, fb.box.y)
		T.check(bc.haz == "treasure" and T.kt(bc, "box") and bc.cover != "open", "box sits in a covered treasure cell")
		var nb: Dictionary = Core.neighbors(fb, bc.x, bc.y)[0]
		nb.cover = "open"; nb.haz = null; rb.d.px = nb.x; rb.d.py = nb.y
		var t0 = rb.stats.treasures
		var s0 = rb.d.streak
		Core.hit(rb, bc.x, bc.y)
		var bo = rb.get("boxOffer")
		T.check(bo != null and bo.opts.size() + (1 if bo.get("cons") != null else 0) == 2 and J.eq(rb.stats.treasures, t0) and J.eq(rb.d.streak, s0 + 1) and not J.t(Core.canAct(rb)), "digging a box: two picks, no money, combo +1, board waits")   # 보물 값은 없어요(와르르 자갈은 들어올 수 있어요)
		if bo != null:
			rb.owned = ["gloves", "lens", "lastcard", "crown", "amulet", "betchalk", "fuse", "wedge"].filter(func(id): return not bo.opts.has(id)).slice(0, 8)
			while rb.owned.size() < 8:
				rb.owned.append(T.first(["tapper", "sieve", "tongs", "refiner"], func(id): return not rb.owned.has(id) and not bo.opts.has(id)))
			T.check(not ok(Core.chooseBox(rb, 0)), "full slots: must drop one")
			var drop = rb.owned[0]
			var dv = Core.toolValue(rb, drop, "site")
			var pk = rb.d.pocket
			var pick0 = bo.opts[0]
			var cb = Core.chooseBox(rb, 0, drop)
			T.check(ok(cb) and rb.owned.has(pick0) and not rb.owned.has(drop) and J.eq(rb.d.pocket, pk + dv) and J.eq(dv, floori(Core.TOOL_BY_ID[drop].price * 0.25 / 10) * 10) and rb.get("boxOffer") == null and T.kt(rb.boxed, pick0), "swap: dropped tool goes to Kwak at a quarter of the price, picked tool marked as from a toolbox")
	# 합친 도구: 재료 둘을 가진 밤 상점에서 합쳐요. 재료 효과도 그대로
	var rq: Dictionary = Core.newRun(6206); Core.debugSkipDay(rq); Core.startDay(rq); rq.owned = ["sieve", "refiner"]; rq.boxed = {"sieve": true}; Core.debugEndDay(rq); Core.afterSettle(rq)
	T.check(rq.phase == "shop" and rq.shop.fuse.size() == 0, "no fusion on a night without a stamp")
	var shopParts: Dictionary = Core.newRun(6202); Core.debugSkipDay(shopParts); Core.debugSkipDay(shopParts); Core.startDay(shopParts); shopParts.owned = ["sieve", "refiner"]; shopParts.d.pocket = 1000; Core.returnUp(shopParts); Core.afterSettle(shopParts); Core.afterPayment(shopParts); Core.chooseGift(shopParts, -1)
	T.check(shopParts.phase == "shop" and shopParts.shop.fuse.size() == 0, "no fusion when neither part came from a toolbox")
	var rf: Dictionary = Core.newRun(6202); Core.debugSkipDay(rf); Core.debugSkipDay(rf); Core.startDay(rf); rf.owned = ["sieve", "refiner"]; rf.boxed = {"refiner": true}; rf.d.pocket = 1000; Core.returnUp(rf); Core.afterSettle(rf); Core.afterPayment(rf); Core.chooseGift(rf, -1)
	T.check(rf.phase == "shop" and rf.shop.fuse.has("bigblast"), "fusion offered at the shop on a stamp night when one part came from a toolbox")
	T.check(ok(Core.fuse(rf, "bigblast")) and J.join(rf.owned, ",") == "bigblast" and J.t(Core.owns(rf, "sieve")) and J.t(Core.owns(rf, "refiner")), "fused tool replaces both and keeps their effects")
	var rc: Dictionary = Core.newRun(6203); Core.startDay(rc); rc.owned = ["deadcrown"]; rc.d.hp = 1
	T.eq(CONFIG.streakLadder[Core.streakCapIdx(rc)], 6, "dead crown: x6 at 1 HP")
	# 심 씨 급전: 모자라면 빌려서 도장을 찍고, 다음 도장에 1.5배가 붙어요. 한 판에 한 번
	var rl: Dictionary = Core.newRun(6204); Core.debugSkipDay(rl); Core.debugSkipDay(rl); Core.startDay(rl); rl.d.pocket = 200; Core.returnUp(rl); Core.afterSettle(rl)
	var L = Core.loanInfo(rl)
	var next0 = Core.pays(rl)[1].amount
	T.check(rl.phase == "payment" and T.kt(rl.payment, "pending") and ok(L) and J.eq(L.short, 100) and J.eq(L.repay, 150), "short on stamp day: pending with a loan offer")
	T.check(ok(Core.takeLoan(rl)) and T.kt(rl.payment, "ok") and rl.stamps == 1 and J.eq(Core.pays(rl)[1].amount, next0 + 150) and T.kt(rl, "loanUsed"), "loan stamps now and adds 1.5x to the next stamp")
	var rn: Dictionary = Core.newRun(6205); Core.debugSkipDay(rn); Core.debugSkipDay(rn); Core.startDay(rn); rn.d.pocket = 100; Core.returnUp(rn); Core.afterSettle(rn); Core.afterPayment(rn)
	T.check(rn.phase == "final" and not T.kt(rn.final, "success"), "refusing the loan ends the contract")
	return true

func t_tutorialGrace():
	var rt: Dictionary = Core.newRun(Core.TUTORIAL.seed, {"tutorial": true})
	Core.debugSkipDay(rt)
	if rt.phase == "shop": Core.nextDay(rt)
	Core.debugSkipDay(rt)
	if rt.phase == "shop": Core.nextDay(rt)
	Core.startDay(rt); rt.cash = 100; rt.d.pocket = 0
	var second0 = Core.pays(rt)[1].amount
	Core.returnUp(rt); Core.afterSettle(rt)
	T.check(rt.phase == "payment" and T.kt(rt.payment, "ok") and rt.stamps == 1 and J.eq(rt.cash, 0) and J.eq(Core.pays(rt)[1].amount, second0 + 200) and J.eq(rt.payment.get("grace"), 200), "first run: first stamp waits once, short moves to the second stamp")
	rt.owned = ["fuse", "refiner"]; rt.boxed = {"fuse": true}
	T.eq(Core.fusionsReady(rt).size(), 0, "first run: no fusion")
	return true

func t_keepsakes():
	var rk: Dictionary = Core.newRun(7401); Core.startDay(rk)
	var hp0 = rk.d.hpMax
	var tc0 = Core.travelCost(rk, 3)
	var cap0 = Core.streakCapIdx(rk)
	var own0: int = rk.owned.size()
	rk.boxOffer = {"keep": "ironhelm", "opts": [], "scorch": false, "quote": ""}
	T.check(ok(Core.chooseBox(rk, 0)) and rk.keeps.has("ironhelm") and J.eq(rk.d.hpMax, hp0 + 1) and rk.owned.size() == own0 and rk.get("boxOffer") == null, "keepsake taken: hp +1 now, no tool slot used")
	rk.boxOffer = {"keep": "boots", "opts": [], "scorch": false, "quote": ""}
	T.check(ok(Core.chooseBox(rk, -1)) and not rk.keeps.has("boots"), "keepsake can be left behind")
	for id in ["boots", "thickcandle", "prayer"]:
		rk.boxOffer = {"keep": id, "opts": [], "scorch": false, "quote": ""}
		Core.chooseBox(rk, 0)
	rk.owned.append("crackedhelm")   # 맞바꿈은 도구로 옮겼어요(R129)
	T.check(J.eq(Core.travelCost(rk, 3), tc0 - 1) and J.eq(Core.streakCapIdx(rk), cap0 + 2), "boots and cracked helm apply")
	var rk3: Dictionary = Core.newRun(7403); rk3.owned = ["crackedhelm", "shortwick"]; Core.startDay(rk3)
	T.check(J.eq(rk3.d.hpMax, CONFIG.hpMax - 1) and J.eq(rk3.d.candleMax, CONFIG.candleMax - 15), "trade-off tools change hp and candle next day")
	var rk2: Dictionary = Core.newRun(7402); rk2.keeps = ["thickcandle", "prayer", "ironhelm"]; Core.startDay(rk2)
	T.check(J.eq(rk2.d.candleMax, CONFIG.candleMax + 10) and J.eq(Core.streakMult(rk2), 1.5) and J.eq(rk2.d.hpMax, CONFIG.hpMax + 1), "next day: candle +10, combo starts at x1.5, hp +1")
	return true

func t_fadedMarks():
	var cntO := [0, 0]
	var cntX := [0, 0, 0]
	var wrong := 0
	var extra := 0
	var locked := true
	for s in range(7000, 7300):
		var r: Dictionary = Core.newRun(s); Core.startDay(r)
		var f: Dictionary = r.d.floor
		var fo: Array = f.cells.filter(func(c): return J.eq(c.get("faded"), 2))
		var fx: Array = f.cells.filter(func(c): return J.eq(c.get("faded"), 1))
		if fo.size() > 1 or fx.size() > 2: extra += 1
		else:
			cntO[fo.size()] += 1; cntX[fx.size()] += 1
		wrong += fo.filter(func(c): return c.haz != "treasure" or c.mark != 2 or T.kt(c, "box") or J.t(c.chunk)).size() + fx.filter(func(c): return c.haz != "mine" or c.mark != 1).size()
		var any = fo[0] if fo.size() else (fx[0] if fx.size() else null)
		if any != null:
			var m0 = any.mark
			var res = Core.mark(r, any.x, any.y)
			if ok(res) or not T.kt(res, "faded") or not J.eq(any.mark, m0): locked = false
	T.check(extra == 0 and wrong == 0, "faded marks: at most one O and two X per floor, always right")
	T.check(cntO[1] > 60 and cntO[1] < 140 and cntX.all(func(n): return n > 60 and n < 140), "faded marks: O about 1 in 3 floors, X 0/1/2 about equally (O " + str(cntO) + ", X " + str(cntX) + ")")
	T.check(locked, "right-click does not change a faded mark")
	return true

func t_chord():
	var r: Dictionary = Core.newRun(6105); Core.startDay(r)
	var f: Dictionary = r.d.floor
	var num = T.first(f.cells, func(c): return c.cover == "open" and Core.numAt(f, c) > 0 and Core.neighbors(f, c.x, c.y).any(func(q): return q.cover != "open" and not J.t(q.haz) and not J.t(q.stair)))
	var nbs: Array = Core.neighbors(f, num.x, num.y).filter(func(q): return q.cover != "open")
	for q in nbs: q.mark = 1 if J.t(q.haz) else 0
	r.d.px = num.x; r.d.py = num.y
	var c0 = r.d.candle
	var hp0 = r.d.hp
	var res = Core.chord(r, num.x, num.y)
	T.check(ok(res) and r.d.candle <= c0 - 1 and J.eq(r.d.hp, hp0) and nbs.filter(func(q): return not J.t(q.haz)).all(func(q): return q.cover == "open"), "chord opens the rest for one candle")
	# 표시가 틀리면 지뢰가 터져요
	var r2: Dictionary = Core.newRun(6106); Core.startDay(r2)
	var f2: Dictionary = r2.d.floor
	var num2 = T.first(f2.cells, func(c): return c.cover == "open" and Core.numAt(f2, c) > 0 and Core.neighbors(f2, c.x, c.y).any(func(q): return q.cover != "open" and q.haz == "mine") and Core.neighbors(f2, c.x, c.y).filter(func(q): return q.cover != "open" and not J.t(q.haz) and not J.t(q.stair)).size() >= Core.numAt(f2, c))
	if num2 != null:
		var cov2: Array = Core.neighbors(f2, num2.x, num2.y).filter(func(q): return q.cover != "open")
		for q in cov2: q.mark = 0
		for q in cov2.filter(func(q): return not J.t(q.haz) and not J.t(q.stair)).slice(0, Core.numAt(f2, num2)): q.mark = 2
		r2.d.px = num2.x; r2.d.py = num2.y
		var hp1 = r2.d.hp
		var res2 = Core.chord(r2, num2.x, num2.y)
		T.check(ok(res2) and T.kt(res2, "boom") and r2.d.hp < hp1, "wrong marks: chord hits a mine")
	var r3: Dictionary = Core.newRun(6107); Core.startDay(r3)
	var f3: Dictionary = r3.d.floor
	var num3 = T.first(f3.cells, func(c): return c.cover == "open" and Core.numAt(f3, c) > 0)
	r3.d.px = num3.x; r3.d.py = num3.y
	for q in Core.neighbors(f3, num3.x, num3.y): q.mark = 0
	T.check(not ok(Core.chord(r3, num3.x, num3.y)), "chord needs marks equal to the number")
	return true

func t_chunkShown():
	var g = Core.genFloor({"depth": 5, "rule": "border", "sx": 7, "sy": 5, "seed": 4401, "chunk": {"w": 2, "h": 2, "value": 100}})
	var D = Core.deduce(g)
	var ci: Array = g.cells.filter(func(c): return J.t(c.chunk)).map(func(c): return Core.idx(c))
	T.check(ci.size() == 4 and ci.all(func(i): return D.chunk.has(i) and not D.tre.has(i) and not D.mine.has(i)), "shown chunk cells are known chunk")
	return true

func t_crownAmulet():
	var r: Dictionary = Core.newRun(6108); Core.startDay(r)
	T.eq(Core.streakCapIdx(r), CONFIG.streakCapIdx, "base cap x3")
	r.owned.append("crown")
	T.eq(CONFIG.streakLadder[Core.streakCapIdx(r)], 4, "crown raises cap to x4")
	r.owned.append("amulet"); r.toolState = {}; r.d.streak = 6
	var f: Dictionary = r.d.floor
	var m = T.first(f.cells, func(c): return c.haz == "mine" and c.cover != "open")
	var nb: Dictionary = Core.neighbors(f, m.x, m.y)[0]
	nb.cover = "open"; r.d.px = nb.x; r.d.py = nb.y
	var hp0 = r.d.hp
	Core.hit(r, m.x, m.y)
	T.check(J.eq(r.d.hp, hp0) and r.d.streak == 0, "amulet keeps hp, streak breaks")
	return true

func t_reroll():
	var r: Dictionary = Core.newRun(6114); r.stamps = 2; r.cash = 10000; r.phase = "shop"; r.shop = {"stock": [], "sold": {}, "rerolls": 0, "fuse": []}
	var p0 = Core.rerollPrice(r)
	Core.reroll(r)
	var p1 = Core.rerollPrice(r)
	Core.reroll(r)
	T.check(J.eq(p0, 40) and J.eq(p1, 80) and J.eq(Core.rerollPrice(r), 120) and J.eq(r.cash, 10000 - 40 - 80), "reroll price 40, 80, 120 within a night")
	return true

func _digT(r: Dictionary) -> Dictionary:
	var f: Dictionary = r.d.floor
	var t = T.first(f.cells, func(c): return c.haz == "treasure" and c.cover != "open" and not J.t(c.chunk))
	var nb: Dictionary = Core.neighbors(f, t.x, t.y)[0]
	nb.cover = "open"; r.d.px = nb.x; r.d.py = nb.y
	var p0 = r.d.pocket
	Core.hit(r, t.x, t.y)
	return {"t": t, "got": r.d.pocket - p0}

func t_newTools():
	var r: Dictionary = Core.newRun(6110); r.owned.append_array(["firstdig", "nuggetbag"]); Core.startDay(r); r.d.floor.rule = "pair"; r.d.streak = 0
	var a1 := _digT(r)
	T.eq(r.d.streak, 2, "first dig: first treasure of the floor +2 steps")
	T.eq(a1.got, CONFIG.treasureValue[J.k(a1.t.tier)] + (CONFIG.nuggetBag if a1.t.tier == 1 else 0), "nugget bag: gold nugget +5")
	_digT(r)
	T.eq(r.d.streak, 3, "first dig: only the first one")
	var r2: Dictionary = Core.newRun(6111); r2.owned.append("lonelamp"); Core.startDay(r2); r2.d.streak = 0; r2.d.floor.rule = "lonely"
	_digT(r2)
	T.eq(r2.d.streak, 2, "lone lamp: +1 step on lonely floors")
	var r3: Dictionary = Core.newRun(6112); r3.owned.append("dripdish"); Core.startDay(r3); r3.d.candle = 10; Core.returnUp(r3)
	T.eq(r3.settle.lines.get("drip"), 10 * CONFIG.dripPer, "drip dish: 4 per candle left")
	var r4: Dictionary = Core.newRun(6113); r4.owned.append("dripdish"); Core.startDay(r4); r4.d.candle = 70; Core.returnUp(r4)
	T.eq(r4.settle.lines.get("drip"), CONFIG.dripMax, "drip dish: capped")
	return true

func t_capSteps():
	var r: Dictionary = Core.newRun(6120); Core.startDay(r)
	var base = CONFIG.streakCapIdx
	T.eq(Core.streakCapIdx(r), base, "base cap")
	r.owned.append("crown")
	var hat = CONFIG.streakCapPlusHat
	var lc = CONFIG.streakCapPlusLastCard
	T.eq(Core.streakCapIdx(r), base + hat, "hat adds steps")
	r.owned.append("lastcard"); r.d.hp = 1
	T.eq(Core.streakCapIdx(r), mini(base + hat + lc, CONFIG.streakLadder.size() - 1), "hat + last card at 1 hp stack")
	r.owned = ["deadcrown"]; r.d.hp = 2
	T.eq(Core.streakCapIdx(r), base + hat, "dead crown has the hat steps")
	r.d.hp = 1
	T.eq(Core.streakCapIdx(r), CONFIG.streakLadder.size() - 1, "dead crown at 1 hp reaches the top")
	return true

func t_grades():
	var r2: Dictionary = Core.newRun(6111, {"grade": 2})
	var r3: Dictionary = Core.newRun(6111, {"grade": 3})
	T.eq(r2.payments[4].amount, J.round_(CONFIG.payments[4].amount * CONFIG.gradeMul[1] / 10.0) * 10, "grade 2 payments scaled")
	var r1: Dictionary = Core.newRun(6111)
	T.check(Core.poolList(r1).has("tally") and Core.poolList(r1).has("minepair") and Core.poolList(r3).size() == Core.poolList(r1).size(), "every grade has every vein")
	Core.startDay(r1); Core.startDay(r2); Core.startDay(r3)
	T.check(J.eq(r2.d.candleMax, r1.d.candleMax - 10) and J.eq(Core.streakCapIdx(r3), Core.streakCapIdx(r1) - 4), "grade penalties")
	# R151: 아홉 등급, 등급마다 불리함이 하나씩 쌓여요
	T.check(CONFIG.gradeNames.size() == 9 and CONFIG.gradeNames[1] == "달못 2호 갱", "nine grades named 1..9")
	var r9: Dictionary = Core.newRun(6111, {"grade": 9}); Core.startDay(r9)
	T.check(J.eq(r9.d.hpMax, r1.d.hpMax - 1) and J.eq(Core.travelCost(r9, 2), Core.travelCost(r1, 2) + 2) and J.eq(Core.shopToolCount(r9), Core.shopToolCount(r1) - 1), "grade 9: hp -1, stair +2, shop -1")
	var GP: Dictionary = CONFIG.gradePenalty
	var order: Array = CONFIG.gradePenOrder
	var each := true
	for i in order.size():
		var k = order[i]
		if not (J.t(GP[J.k(i + 2)].get(k)) and (i == 0 or not J.t(GP[J.k(i + 1)].get(k)))): each = false
	T.check(each, "each grade adds exactly one penalty")
	T.check(Core.dailySeed("2026-11-23") == Core.dailySeed("2026-11-23") and Core.dailySeed("2026-11-23") != Core.dailySeed("2026-11-24"), "daily seed")
	T.skip("4주차: 등급과 오늘의 광산 (v21 preset restores)", "v2.1 프리셋 검사: Godot은 v2.2 데이터만 있어요")
	return true
