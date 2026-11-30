# ---- core.js 3231~3776: 미리 다 갚기, 끝없는 갱, 상점, 도구 넣고 빼기, 판 위 옛 연장함, 소모품, 누르는 도구,
# 합친 도구, 도 씨 평상, 디버그. JS를 한 줄씩 옮겼어요(godot/PORTING.md) ----

# 모듈 수준 변수(JS 3472, 3557, 3642)
var CONS_BY_ID := {}
var sureCache := {"f": null, "key": "", "list": []}
const BACK := 0x4241434b

func _initC4() -> void:
	CONS_BY_ID = {}
	for k in CONSUMABLES: CONS_BY_ID[k.id] = k
	sureCache = {"f": null, "key": "", "list": []}

# ---------- 미리 다 갚기(R154) ----------
# 밤 상점에서, 금고가 남은 도장 값을 모두 덮을 때만. 남은 도장을 오늘 날짜로 한꺼번에 찍고 판을 끝내요(끝없는 갱으로 이어 갈 수 있음)
func payOffInfo(run):
	if run.phase != "shop" or J.t(run.get("endless")) or J.t(run.get("tutorial")): return null
	var rest: Array = pays(run).slice(run.stamps)
	if rest.size() == 0: return null
	var total = 0
	for p in rest: total += p.amount
	return {"total": total, "count": rest.size(), "ok": run.cash >= total, "daysLeft": max(0, CONFIG.days - run.day)}

func payOff(run):
	var I = payOffInfo(run)
	if I == null or not I.ok: return {"ok": false}
	var P: Array = pays(run)
	run.cash -= I.total
	for i in range(run.stamps, P.size()): P[i].day = run.day   # 오늘 찍은 것으로. 끝없는 도장은 오늘부터 3일마다
	run.stamps = P.size(); run.loan = null
	run.payment = {"ok": true, "pending": false, "idx": P.size(), "amount": I.total, "short": 0, "early": true}
	run.paidOff = {"day": run.day, "daysLeft": I.daysLeft, "total": I.total, "count": I.count}
	finish(run, true)
	run.final.early = run.paidOff
	return {"ok": true, "final": true, "total": I.total}

# ---------- 끝없는 갱 ----------
func addEndlessPay(run) -> void:   # 다음 끝없는 도장: 3일 뒤, 직전 도장의 1.5배
	var P: Array = pays(run)
	var last = P[P.size() - 1]
	var E = CONFIG.endless
	if last.day > run.day: return
	P.append({"day": last.day + E.every, "name": TEXT.endless.name, "amount": J.round_(last.amount * E.mul / float(E.round)) * E.round, "endless": true})

func continueEndless(run):   # 마지막 도장을 찍은 판만. 판 끝 화면에서 고르면 날이 이어져요
	if run.phase != "final" or run.get("final") == null or not J.t(run.final.success) or J.t(run.get("endless")) or J.t(run.get("tutorial")): return {"ok": false}
	run.endless = {"from": run.day}
	run.final = null; run.phase = "payment"
	addEndlessPay(run)
	self.log(run, TEXT.endless.begin, "good")
	return afterPayment(run)

func endlessMines(run):
	var E = CONFIG.endless
	return min(E.minesMax, max(0, run.stamps - 5) * E.minesPerStamp) if J.t(run.get("endless")) else 0

# 계약 해지 화면 비교 한 줄(02 6.2): 해지된 납부 구간의 수입과 그 납부를 낸 판의 평균
func voidCompare(run, P) -> String:
	var PP: Array = pays(run)
	var i = P.idx if (P != null and J.t(P.get("idx"))) else mini(PP.size(), run.stamps + 1)
	var from = 1 if J.eq(i, 1) else PP[i - 2].day + 1
	var to = PP[i - 1].day
	var inc = 0
	for h in run.history:
		if h.day >= from and h.day <= to: inc += h.income
	var name = stampNames(run)[i - 1]
	var avg = J.or2(CONFIG.voidCompare.get(J.k(i)), 0)
	var line: String = J.str_(from) + "~" + J.str_(to) + "일째 수입 " + fmt(inc) + " · " + J.str_(name) + "을 찍은 계약의 평균 " + fmt(avg)
	if i >= 2 and i < PP.size():
		var nPaid := 0
		for k in run.paidFor.keys():
			if run.paidFor[k] > 0: nPaid += 1
		line += " · 산 도구 " + J.str_(nPaid) + "개"
	if J.eq(i, PP.size()): line += " · 큰 덩이 " + J.str_(J.or2(run.stats.get("chunks"), 0)) + "개"
	return line

func finish(run, success):
	var rng = J.rngFrom(J.hashSeed([run.seed, 99]))   # JS에서도 쓰지 않아요(그대로 둠)
	var P = run.get("payment")
	var body = null
	if not success:
		var src := [TEXT.voidBody[0], TEXT.voidBody[1] if run.stamps > 0 else null, TEXT.voidBody[2]]
		body = []
		for s in src:
			if not J.t(s): continue
			body.append(J.replace1(J.replace1(J.replace1(J.replace1(s, "{day}", run.day), "{short}", fmt(P.short if P != null else 0)), "{n}", run.stamps), "{total}", pays(run).size()))
	run.final = {"success": success, "score": run.cash if success else 0, "cash": run.cash, "stamps": run.stamps, "day": run.day,
		"endless": {"day": run.day, "stamps": max(0, run.stamps - 5)} if J.t(run.get("endless")) else null,
		"short": P.short if P != null else 0,
		"compare": null if success else voidCompare(run, P),
		"body": body}
	run.phase = "final"
	return {"ok": true, "final": true}

# ---------- 상점 ----------
func pickStock(run, nTools, nCons, merchant, rng) -> Array:   # 상점 진열: (시드, 날, 다시 보기 횟수)로 따로 뽑아 내 플레이에 흔들리지 않아요
	var avail: Array = toolPool(run).filter(func(t): return t.kind == "passive" and not J.t(owns(run, t.id)))
	var tools := []   # 희귀도 가중치로 겹치지 않게 뽑는다(05 5.1)
	while tools.size() < nTools and avail.size() > 0:
		var k = weightedIdx(rng, avail.map(func(t): return J.or2(CONFIG.shop.rarityWeight.get(t.rarity), 1)))
		tools.append(avail[k].id); avail.remove_at(k)
	var cons: Array = shuffle(toolPool(run).filter(func(t): return t.kind == "consumable").map(func(t): return t.id), rng).slice(0, nCons)
	return J.concat(tools, [cons])

func openShop(run) -> void:
	var stock
	emit(run, "on_shop_open", {"day": run.day})   # 밤(상점이 열릴 때) 한 번. 하루 끝의 on_night와 다름
	if J.t(run.get("tutorial")) and run.day == 1: stock = CONFIG.tutorialShopDay1.duplicate()   # R50
	else: stock = pickStock(run, shopToolCount(run), CONFIG.shop.cons, false, J.rngFrom(J.hashSeed([run.seed, run.day, 0x53484f50, 0])))
	run.shop = {"stock": stock, "sold": {}, "rerolls": 0, "fuse": fusionsReady(run), "nTools": stock.size() if (J.t(run.get("tutorial")) and run.day == 1) else shopToolCount(run)}
	run.phase = "shop"

func priceOf(run, id, merchant = null) -> int:   # 도구 값은 판 내내 같다(시세가 붙지 않는다). 05 5.1
	var t = TOOL_BY_ID[id]
	return J.round_(t.price * ((1 - CONFIG.shop.merchantDiscount) if J.t(merchant) else 1) / 10.0) * 10

# 다른 물건(다시 보기): 밤마다 40에서 시작해 한 번 할 때마다 40씩 올라요(40, 80, 120 …). 다음 밤에 처음 값으로(R123, R129)
func rerollPrice(run):
	var S = CONFIG.shop
	var n = J.or2(run.shop.get("rerolls"), 0) if run.get("shop") != null else 0
	if J.t(owns(run, "haggle")): return CONFIG.haggle.start + CONFIG.haggle.up * n   # 흥정 수첩: 20, 40, 60 …
	return S.reroll + J.or2(S.get("rerollUp"), 0) * n

func shopToolCount(run):   # 진열대: 한 자리 더
	return max(1, CONFIG.shop.tools + (CONFIG.shelfPlus if J.t(owns(run, "shelf")) else 0) - J.or2(J.g(gradePen(run), "shopMinus"), 0))

func servicePrice(run):
	return CONFIG.shop.merchantService.price

func buy(run, slot):
	var merchant: bool = run.phase == "room" and run.get("room") != null and run.room.get("kind") == "merchant"
	if run.phase != "shop" and not merchant: return {"ok": false}
	var S = run.room if merchant else run.shop
	var id = J.g(S.stock, slot)
	if not J.t(id) or J.t(S.sold.get(J.k(slot))): return {"ok": false}
	var t = TOOL_BY_ID[id]
	var price = priceOf(run, id, merchant)
	if run.cash < price: return {"ok": false, "poor": true}
	if t.kind == "passive":
		if J.t(owns(run, id)): return {"ok": false}
		if slotsUsed(run) >= slotsOf(run):
			self.log(run, "도구 칸이 가득 찼습니다. 하나를 팔아 칸을 비우십시오." if (J.t(feat("sellBack")) or J.t(feat("toolSell"))) else "도구 칸이 가득 찼습니다.")
			return {"ok": false, "full": true}
	elif consSlotFor(run, id) < 0:
		self.log(run, "한 번 쓰는 물건을 더 넣을 칸이 없습니다.")
		return {"ok": false, "full": true}
	run.cash -= price
	S.sold[J.k(slot)] = true   # JS와 달리: 자리 번호 키를 글자로(JS 객체 키와 같게)
	if t.kind == "passive": addTool(run, id, price)
	else: giveCons(run, id, 1)
	return {"ok": true, "price": price}

# 팔 값: v2.1은 산 값의 절반(선물은 0). v22는 상점 값의 50%(곽 씨에게 판 위에서 넘기면 25%), 심 씨 단골 장부가 있으면 +25%
func toolValue(run, id, where):
	var R = CONFIG.relic
	var rate = (R.sellSite if where == "site" else R.sellShop) + (R.sellBonus if J.t(owns(run, "regular")) else 0)
	var grow = 0   # 저금 단지: 밤마다 오른 값은 그대로 얹어요
	if id == "piggy" and run.owned.has(id) and run.get("toolRun") != null and J.t(run.toolRun.get("piggy")):
		grow = J.or2(run.toolRun.piggy.get("grow"), 0)
	return floori(TOOL_BY_ID[id].price * rate / 10.0) * 10 + grow

func sellPrice(run, id):
	if J.t(feat("toolSell")): return toolValue(run, id, "shop")
	return floori((run.paidFor[id] if run.paidFor.get(id) != null else TOOL_BY_ID[id].price) * CONFIG.shop.sellBack / 10.0) * 10   # 선물로 받은 도구는 0

func sellBack(run, id):
	var payPending: bool = run.phase == "payment" and run.get("payment") != null and J.t(run.payment.get("pending"))
	var giftFull: bool = run.phase == "gift" and run.get("giftKind") == "stamp"   # 도장 선물 때도 칸을 비우려고 팔 수 있어요(R152)
	if (run.phase != "shop" and not payPending and not giftFull) or not run.owned.has(id) or not (J.t(feat("sellBack")) or J.t(feat("toolSell"))): return {"ok": false}
	if not canRemove(run, id, false): return {"ok": false, "belt": true}
	var v = sellPrice(run, id)
	run.cash += v; removeTool(run, id); run.stats.sold += 1
	if run.get("shop") != null: run.shop.fuse = fusionsReady(run)
	return {"ok": true, "cash": v}

# ---------- 도구 넣고 빼기 ----------
func addTool(run, id, paid) -> void:
	var t = TOOL_BY_ID[id]
	run.owned.append(id); run.paidFor[id] = J.or2(paid, 0)
	if run.get("d") != null:   # 오늘 하루 한 번짜리도 바로 준비
		var ks: Array = J.concat(J.or2(t.get("fusion"), []), [[id]])
		for k in ks:
			var q = TOOL_BY_ID[k]
			if q.get("hooks") != null and q.hooks.get("on_day_start") != null: callHook(q, "on_day_start", toolCtx(run, q), {})
	primeMimic(run)

func removeTool(run, id) -> void:   # 판 내내 남는 셈(저금 단지 값 등)은 손을 떠나면 사라져요
	var k: int = run.owned.find(id)
	if k >= 0: run.owned.remove_at(k)
	run.paidFor.erase(id)
	if run.get("boxed") != null: run.boxed.erase(id)
	if run.get("toolRun") != null:
		run.toolRun.erase(id); run.toolRun.erase("mimic:" + id)
	primeMimic(run)

func canRemove(run, id, adding) -> bool:   # 넓은 연장 띠를 빼면 칸이 줄어요. 남은 도구가 칸에 들어가야 해요
	if not run.owned.has(id): return false
	if id != "belt": return true
	return slotsUsed(run) - 1 + (1 if J.t(adding) else 0) <= CONFIG.shop.passiveSlots   # 소모품 칸도 함께 세요

# ---------- 판 위 옛 연장함 ----------
func placeBox(run, f, depth) -> void:
	var d = run.d
	var R = CONFIG.relic
	if not J.t(feat("relicBox")) or J.t(f.get("tutorial")) or (J.t(run.get("tutorial")) and run.stamps < 1) or J.or2(d.stats.get("boxes"), 0) > 0 or J.t(d.get("chunkSpec")) or depth < R.minDepth or run.day < R.minDay: return   # 하루에 하나 캘 때까지 층마다 확률로 묻혀요
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, depth, 0x424f58]))
	var pity: bool = run.day >= R.pityDay and not J.t(run.stats.get("boxes"))   # 둘째 도장 날까지 하나도 못 주웠으면 다음 층에 꼭
	if not pity and rng.call() >= R.chance: return
	var T: Array = f.cells.filter(func(c): return c.haz == "treasure" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("chunk")) and not J.t(c.get("mark")))
	if T.size() == 0: return
	var c = T[floori(rng.call() * T.size())]
	c.box = true; f.box = {"x": c.x, "y": c.y, "state": "buried"}
	self.log(run, TEXT.box.arrive, "good"); fx(run, {"t": "boxHere"})

# 바랜 분필 자국: 앞서 다녀간 광부가 남긴 X(지뢰)와 O(보물). 늘 맞고, 지우거나 바꿀 수 없어요
func placeFaded(run, f) -> void:
	if not J.t(feat("fadedChalk")) or J.t(f.get("tutorial")): return
	var d = run.d
	var P = keepWith(run, "faded").faded if keepWith(run, "faded") != null else CONFIG.fadedChalk
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, f.depth, 0x46414445]))
	var nO = P.o[floori(rng.call() * P.o.size())]
	var nX = P.x[floori(rng.call() * P.x.size())]
	var n := 0
	# JS와 달리: 안쪽 함수 pick(list, k, m)은 멤버 함수 _c4_fadedPick으로(고른 수를 돌려줘요)
	n += _c4_fadedPick(f.cells.filter(func(c): return c.haz == "treasure" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("chunk")) and not J.t(c.get("box")) and not J.t(c.get("mark"))), nO, 2, rng)
	n += _c4_fadedPick(f.cells.filter(func(c): return c.haz == "mine" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("mark"))), nX, 1, rng)
	if n and not J.t(run.get("fadedSeen")): run.fadedSeen = true   # 처음 본 자국은 '처음' 안내가 가르쳐요. 기록 줄에 판마다 되풀이하지 않아요

func _c4_fadedPick(list: Array, k, m, rng: Callable) -> int:
	var n := 0
	var i := 0
	while i < k and list.size() > 0:
		var j := floori(rng.call() * list.size())
		var c = list[j]; list.remove_at(j)
		c.mark = m; c.faded = m
		if m == 1: c.givenX = true
		n += 1
		i += 1
	return n

func boxOpts(run, n, rng) -> Array:
	var avail: Array = toolPool(run).filter(func(t): return t.kind == "passive" and not J.t(owns(run, t.id)))
	var out := []
	var W_ = CONFIG.relic.rarity
	while out.size() < n and avail.size() > 0:
		var j = weightedIdx(rng, avail.map(func(t): return J.or2(W_.get(t.rarity), 1)))
		out.append(avail[j].id); avail.remove_at(j)
	return out

func gainBox(run, c, o) -> void:
	var d = run.d
	var f = d.floor
	if f.get("box") != null: f.box.state = "dug"
	run.stats.boxes += 1; d.stats.boxes = J.or2(d.stats.get("boxes"), 0) + 1
	curFloorRec(run).box = true
	if not J.t(o.get("scorch")) and not J.t(o.get("noStreak")): streakUp(run, 1 + J.or2(o.get("extraStep"), 0))   # 보물처럼 콤보가 올라요(그을리면 안 올라요). 돈은 없어요
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, f.depth, 0x4f505453]))
	var keeps: Array = J.or2(run.get("keeps"), [])
	var kAvail: Array = KEEPSAKES.filter(func(k): return not keeps.has(k.id))
	if J.t(feat("keepsake")) and not J.t(o.get("scorch")) and kAvail.size() > 0 and rng.call() < CONFIG.keepsake.share:   # 가끔은 도구 대신 유물 하나
		run.boxOffer = {"keep": kAvail[floori(rng.call() * kAvail.size())].id, "opts": [], "scorch": false, "quote": TEXT.keep.kwak}
		fx(run, {"t": "box", "x": c.x, "y": c.y, "scorch": false, "keep": true})
		self.log(run, TEXT.keep.dug, "good")
		if run.get("act") != null: run.act.stop = max(run.act.stop, CONFIG.fx.boxStop)
		return
	var nOpt = 1 if J.t(o.get("scorch")) else CONFIG.relic.n + keepSum(run, "boxPlus")
	var bc = boxCons(run, f, nOpt)   # 소모품 묶음이 나오면 도구 하나 자리를 차지해요
	# JS 객체 글자 순서대로: opts(난수) 다음 quote(난수)
	var opts: Array = boxOpts(run, nOpt - (1 if bc != null else 0), rng)
	var scorch: bool = J.t(o.get("scorch"))
	var quote = TEXT.box.kwakScorch if J.t(o.get("scorch")) else pick(TEXT.box.kwak, rng)
	run.boxOffer = {"opts": opts, "scorch": scorch, "quote": quote}
	if bc != null: run.boxOffer.cons = bc
	fx(run, {"t": "box", "x": c.x, "y": c.y, "scorch": J.t(o.get("scorch"))})
	self.log(run, TEXT.box.scorched if J.t(o.get("scorch")) else TEXT.box.dug, "good")
	if run.get("act") != null: run.act.stop = max(run.act.stop, CONFIG.fx.boxStop)

func addMoney(run, v) -> void:   # 판 위에서 받은 돈은 오늘 주머니로(쓰러지면 절반을 잃어요). 하루가 끝난 뒤면 금고로
	if run.get("d") != null and (run.phase == "mine" or run.phase == "room"):
		run.d.pocket += v; run.d.pocketLines.sold += v; curFloorRec(run).value += v
	else: run.cash += v

func boxPassValue(run):
	var B = run.get("boxOffer")
	if B == null: return 0
	if B.opts.size() == 0: return CONFIG.relic.junk
	return J.maxOf(B.opts.map(func(id): return toolValue(run, id, "site")))

# 연장함 고르기: i = 고른 도구(-1이면 곽 씨에게 넘기기). 칸이 가득이면 dropId(내려놓을 도구)를 함께 줘요
func chooseBox(run, i, dropId = null):
	var B = run.get("boxOffer")
	if B == null: return {"ok": false}
	var money = 0
	var id = null
	if J.t(B.get("keep")):
		if J.eq(i, -1): self.log(run, TEXT.keep.left)
		else:
			id = B.keep; addKeep(run, id)
		run.boxOffer = null
		return {"ok": true, "id": id, "keep": true, "money": 0}
	if J.eq(i, -1):
		money = boxPassValue(run); addMoney(run, money); self.log(run, J.replace1(TEXT.box.passed, "{n}", fmt(money)), "good")
	elif B.get("cons") != null and J.eq(i, B.opts.size()):   # 소모품 묶음: 같은 것이 있으면 쌓이고, 없고 칸이 가득이면 하나를 내려놓아요
		if not consumableFits(run, B.cons.id):
			if not J.t(dropId): return {"ok": false, "full": true}
			if CONS_BY_ID.get(dropId) != null:
				if not J.t(discardConsumable(run, dropId).ok): return {"ok": false, "full": true}
			else:
				if not canRemove(run, dropId, true): return {"ok": false, "full": true}
				money = toolValue(run, dropId, "site"); removeTool(run, dropId); addMoney(run, money); run.stats.sold += 1
				self.log(run, J.replace1(J.replace1(TEXT.box.dropped, "{name}", josa(TOOL_BY_ID[dropId].name, "을", "를")), "{n}", fmt(money)))
			if not consumableFits(run, B.cons.id): return {"ok": false, "full": true}
		addConsumable(run, B.cons.id, B.cons.n, "box"); id = B.cons.id
		self.log(run, J.replace1(J.replace1(TEXT.cons.got, "{name}", CONS_BY_ID[id].name), "{n}", B.cons.n), "good")
	else:
		id = J.g(B.opts, i)
		if not J.t(id): return {"ok": false}
		if slotsUsed(run) >= slotsOf(run):
			if J.t(dropId) and CONS_BY_ID.get(dropId) != null:   # 소모품을 내려놓으면 돈은 없어요
				if not J.t(discardConsumable(run, dropId).ok): return {"ok": false, "full": true}
			elif not J.t(dropId) or not canRemove(run, dropId, true): return {"ok": false, "full": true}
			else:
				money = toolValue(run, dropId, "site"); removeTool(run, dropId); addMoney(run, money); run.stats.sold += 1
				self.log(run, J.replace1(J.replace1(TEXT.box.dropped, "{name}", josa(TOOL_BY_ID[dropId].name, "을", "를")), "{n}", fmt(money)))
		addTool(run, id, 0)
		if run.get("boxed") == null: run.boxed = {}
		run.boxed[id] = true   # 연장함에서 나온 옛 연장: 합치기 재료가 돼요
		self.log(run, J.replace1(TEXT.box.took, "{name}", josa(TOOL_BY_ID[id].name, "을", "를")), "good")
	run.boxOffer = null
	return {"ok": true, "id": id, "money": money, "drop": J.or2(dropId, null)}

# 유물 챙기기: 체력과 촛불은 바로 바뀌어요
func addKeep(run, id) -> void:
	var k = KEEP_BY_ID[id]
	if run.get("keeps") == null: run.keeps = []
	run.keeps.append(id); run.stats.keeps = J.or2(run.stats.get("keeps"), 0) + 1
	var d = run.get("d")
	if d != null and J.t(k.get("hp")):
		d.hpMax = max(1, d.hpMax + k.hp); d.hp = max(1, min(d.hpMax, d.hp + k.hp))
	if d != null and J.t(k.get("candle")):
		d.candleMax += k.candle; d.candle = max(1, d.candle + k.candle)
	self.log(run, J.replace1(TEXT.keep.took, "{name}", josa(k.name, "을", "를")), "good")

# ---------- 소모품(reviews/24, R128) ----------
# run.consumables = [{ id, n }]: 한 가지가 도구 칸 하나를 차지하고 개수 제한 없이 쌓여요. 다 쓰면 칸이 비어요.
# 칸 셈은 slotsUsed 한 곳에서 해요. 소모품 가지 수에서 consSlotFree(도구·유물에 적는 수, keepSum이 셈)만큼 빼요
# 도구 신호: on_consumable_gain {id, n, source}, on_consumable_check {id, refuse}, on_consumable_use {id, n, candle, hp, x, y},
#            on_consumable_used {id, n, result}. n은 한 번에 줄어드는 개수
func consList(run) -> Array:   # 옛 저장에는 칸이 없어요
	if run.get("consumables") == null: run.consumables = []
	return run.consumables

func consEntry(run, id):
	var L := consList(run)
	for i in L.size():
		if L[i].id == id: return L[i]
	return null

func consumableCount(run, id):
	var e = consEntry(run, id)
	return e.n if e != null else 0

func consumableTotal(run):
	var a = 0
	for e in consList(run): a += e.n
	return a

func consSlotsFor(run, kinds):
	return max(0, kinds - keepSum(run, "consSlotFree"))

func consSlotsUsed(run):
	return consSlotsFor(run, consList(run).size())

func slotsUsed(run):   # 도구 칸에 든 것: 도구 + 소모품
	return run.owned.size() + consSlotsUsed(run)

func consumableFits(run, id) -> bool:
	return consEntry(run, id) != null or run.owned.size() + consSlotsFor(run, consList(run).size() + 1) <= slotsOf(run)

# 넣기: 넣은 개수를 돌려줘요. 같은 것이 있으면 쌓이고, 없는데 칸이 가득이면 생기지 않아요(저절로 버리지 않아요)
func addConsumable(run, id, n, source = null):
	var k = CONS_BY_ID.get(id)
	n = floori(float(J.or2(n, 0)))
	if k == null or n <= 0: return 0
	if not consumableFits(run, id):
		self.log(run, J.replace1(TEXT.cons.noRoom, "{name}", josa(k.name, "을", "를")))
		return 0
	var e = consEntry(run, id)
	if e == null:
		e = {"id": id, "n": 0}; consList(run).append(e)
	e.n += n; run.stats.consGot = J.or2(run.stats.get("consGot"), 0) + n
	fx(run, {"t": "consGain", "id": id, "n": n})
	emit(run, "on_consumable_gain", {"id": id, "n": n, "source": J.or2(source, "")})
	return n

func takeConsumable(run, id, n):
	var e = consEntry(run, id)
	if e == null: return 0
	var k = min(e.n, max(0, n))
	e.n -= k
	if e.n <= 0:
		var L := consList(run)
		for j in L.size():   # JS indexOf(e): 같은 객체
			if is_same(L[j], e):
				L.remove_at(j)
				break
	return k

func discardConsumable(run, id):   # 버리기: 그 칸을 통째로 비워요. 돈은 없어요
	var e = consEntry(run, id)
	if e == null: return {"ok": false}
	var n = takeConsumable(run, id, e.n)
	self.log(run, J.replace1(TEXT.cons.dropped, "{name}", josa(CONS_BY_ID[id].name, "을", "를")))
	return {"ok": true, "n": n}

# 지도 조각이 그을 자리: 이 층의 지뢰 가운데 지금 보이는 정보로 지뢰라고 알 수 없는 것. 내가 X를 그어 둔 칸은 뒤로 미뤄요
func mapTargets(run) -> Array:
	var f = run.d.get("floor") if run.get("d") != null else null
	if f == null: return []
	var D = deduce(f, {"blur": mut(run, "blur")})
	var T: Array = f.cells.filter(func(c):
		var i = idx(c)
		return c.haz == "mine" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("faded")) and not (J.eq(D.st[i], 2) and not J.t(D.canT[i])))
	var fresh: Array = T.filter(func(c): return not J.eq(c.get("mark"), 1))
	return fresh if fresh.size() > 0 else T

# 쓰기: 성냥은 target {x, y}(X 칸)가 있어야 해요. 멀면 옆까지 걸어가요. { ok, refused?, ... }
func useConsumable(run, id, target = null):
	var d = run.get("d")
	var k = CONS_BY_ID.get(id)
	if k == null or consEntry(run, id) == null or d == null or not J.t(canAct(run)) or J.t(d.get("embersOn")): return {"ok": false}
	var ev := {"id": id, "n": 1, "refuse": ""}
	var spots = null
	var c = null
	if k.get("target") == "x":
		if target == null: return {"ok": false, "needTarget": true}
		c = cellAt(d.floor, target.x, target.y)
		if c == null or not covered(c) or not J.eq(c.get("mark"), 1):
			self.log(run, TEXT.ops.needX)
			return {"ok": false, "noX": true}
		ev.x = c.x; ev.y = c.y
	elif id == "bandage":
		ev.hp = CONFIG.consumables.bandage
		if d.hp >= d.hpMax: ev.refuse = TEXT.cons.hpFull
	elif id == "stub": ev.candle = CONFIG.consumables.stub
	elif id == "mapscrap":
		spots = mapTargets(run)
		if spots.size() == 0: ev.refuse = TEXT.cons.mapNone
	emit(run, "on_consumable_check", ev)
	if J.t(ev.get("refuse")):
		self.log(run, ev.refuse)
		return {"ok": false, "refused": true}
	if c != null and not J.t(approach(run, c.x, c.y).ok):
		self.log(run, TEXT.ops.noPath)
		return {"ok": false}
	emit(run, "on_consumable_use", ev)
	var res := {"ok": true, "id": id}
	if id == "matchstick":   # X 칸 동작(캐릭터 스킬)을 촛불 없이: d.freeX를 켜 두면 X 동작이 촛불 0으로 하고 끄고 가요
		d.freeX = {"id": id, "radius": J.or2(ev.get("radius"), 1)}   # ev.radius: 도구가 넓힌 주변(성냥 다발)
		var r = ignite(run, c.x, c.y)
		var lit: bool = not J.t(d.get("freeX"))
		d.freeX = null
		if not J.t(r.ok) or not lit: return {"ok": false}
		res.mines = J.or2(r.get("mines"), 0)
	elif id == "bandage":
		var h0 = d.hp
		d.hp = min(d.hpMax, d.hp + max(0, J.or2(ev.get("hp"), 0))); res.hp = d.hp - h0
		if J.t(res.hp): self.log(run, J.replace1(TEXT.cons.bandage, "{n}", res.hp), "good")   # 체력이 가득할 때 쓴 붕대(응급 매듭)는 도구가 알려요
	elif id == "stub":
		res.candle = addCandle(run, max(0, J.or2(ev.get("candle"), 0)))
		self.log(run, J.replace1(TEXT.cons.stub, "{n}", res.candle), "good")
	elif id == "mapscrap":
		var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, d.floor.depth, 0x4d415053, J.or2(run.stats.get("consUsed"), 0)]))
		c = spots[floori(rng.call() * spots.size())]
		c.mark = 1; c.faded = 1; c.givenX = true; res.x = c.x; res.y = c.y
		fx(run, {"t": "mapX", "x": c.x, "y": c.y})
		self.log(run, TEXT.cons.mapscrap, "good")
	res.n = takeConsumable(run, id, max(1, J.or2(ev.get("n"), 1)))
	run.stats.consUsed = J.or2(run.stats.get("consUsed"), 0) + 1
	fx(run, {"t": "consUse", "id": id})
	emit(run, "on_consumable_used", {"id": id, "n": res.n, "result": res})
	return res

# ---------- 누르는 도구와 정보 도구(reviews/23 3.5) ----------
# 숫자로 확실한 칸: 안전한 칸, 보물이 확실한 칸, X를 아직 안 그은 지뢰가 확실한 칸(덩이 칸과 보이는 계단은 빼요). 안전등과 배짱 표가 써요
func sureCells(run) -> Array:
	var d = run.get("d")
	var f = d.get("floor") if d != null else null
	if f == null: return []
	var parts := PackedStringArray()
	for c in f.cells:
		parts.append("o" if c.cover == "open" else J.str_(c.get("mark")) + ("p" if J.t(c.get("probe")) else "") + ("z" if J.t(c.get("fizzle")) else "") + ("f" if J.t(c.get("faded")) else ""))
	var key: String = J.join(J.or2(run.d.get("mutations"), []), ",") + "|" + "".join(parts)
	if is_same(sureCache.f, f) and sureCache.key == key: return sureCache.list
	var D = deduce(f, {"blur": mut(run, "blur")})
	var si = shownStair(f)
	var out := []
	for i in CONFIG.W * CONFIG.H:   # JS: N (= W * H)
		var c = f.cells[i]
		if c.cover == "open" or J.eq(i, si) or J.t(D.isC[i]): continue
		if J.eq(D.st[i], 1) or (J.eq(D.st[i], 2) and (not J.t(D.canM[i]) or (not J.t(D.canT[i]) and not J.eq(c.get("mark"), 1)))): out.append(i)
	sureCache = {"f": f, "key": key, "list": out}
	return out

# 숫자 하나를 나눠 보기(보물 저울): 주변 8칸의 남은 지뢰, 보물(옛 연장함 포함), 큰 덩이 칸
func scaleSplit(f, c) -> Dictionary:
	var S := {"m": 0, "t": 0, "k": 0}
	for n in neighbors(f, c.x, c.y):
		if not J.t(liveHaz(n)): continue
		if n.haz == "mine": S.m += 1
		elif n.haz == "treasure": S.t += 1
		elif n.haz == "chunk": S.k += 1
	return S

# 주변 5×5에 묻힌 보물 수(수맥 추). 큰 덩이는 빼요
func dowseCount(f, x, y) -> int:
	var n := 0
	for yy in range(y - 2, y + 3):
		for xx in range(x - 2, x + 3):
			var c = cellAt(f, xx, yy)
			if c != null and c.haz == "treasure" and not J.t(c.get("removed")): n += 1
	return n

# 누르는 도구 쓰기: 도구의 active(target 'number' 숫자 칸 / 'cell' 아무 칸, cost 촛불), left(남은 횟수), use(ctx, 칸) → { ok, msg, label }
func useTool(run, id, x, y):
	var t = TOOL_BY_ID.get(id)
	var d = run.get("d")
	if t == null or t.get("active") == null or t.get("use") == null or not J.t(owns(run, id)) or d == null or not J.t(canAct(run)) or J.t(d.get("embersOn")): return {"ok": false}
	var f = d.floor
	var c = cellAt(f, x, y)
	if c == null: return {"ok": false}
	if t.get("left") != null and t.left.call(run) <= 0:
		self.log(run, t.active.spent)
		return {"ok": false, "spent": true}
	if t.active.get("target") == "number" and not (c.cover == "open" and not J.t(liveHaz(c)) and not (J.t(c.get("chunk")) and f.get("chunk") != null and not J.t(f.chunk.get("done"))) and numAt(f, c) > 0):
		self.log(run, t.active.need)
		return {"ok": false, "bad": true}
	var cost = J.or2(t.active.get("cost"), 0)
	if d.candle < cost:
		self.log(run, "촛불이 모자랍니다. " + josa(t.name, "은", "는") + " 촛불 " + J.str_(cost))
		return {"ok": false, "short": true}
	if J.t(cost): spendCandle(run, cost)
	var r = J.or2(t.use.call(toolCtx(run, t), c), {"ok": true})
	if J.t(r.get("msg")): self.log(run, r.msg, "good")
	fx(run, {"t": "proc", "id": id, "icon": t.get("icon"), "label": J.or2(r.get("label"), t.get("short"))})
	fx(run, {"t": "probe", "x": x, "y": y})
	if d.candle <= 0 and run.phase == "mine":   # 촛불이 다 타면 하루 끝
		beginAct(run, d.px, d.py); endAct(run)
	return r

# 옛 연장함 소모품 묶음: 고를 거리가 둘 이상인 연장함에서 boxChance로 하나가 붕대 2·몽당초 2, 드물게 지도 조각 1로 바뀌어요
func boxCons(run, f, nOpt):
	var C = CONFIG.consumables
	if not J.t(feat("consumables")) or nOpt < 2: return null
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, f.depth, 0x434f4e53]))   # 도구 뽑기와 따로 굴려서 도구 후보는 그대로예요
	if rng.call() >= C.boxChance: return null
	var b = C.box[weightedIdx(rng, C.box.map(func(x): return x.w))]
	return {"id": b.id, "n": b.n}

# ---------- 합친 도구 ----------
func fusionsReady(run) -> Array:
	if not J.t(feat("fusion")) or J.t(run.get("tutorial")): return []   # 첫 판은 합치기 없음(reviews/16)
	if CONFIG.relic.fuseNight == "stamp":   # 곽 씨는 도장 찍은 밤에만 와요
		var P = run.get("payment")
		if not (P != null and J.t(P.get("ok")) and J.t(P.get("idx")) and J.eq(pays(run)[P.idx - 1].day, run.day)): return []
	if J.t(CONFIG.relic.get("fuseMax")) and run.stats.fused >= CONFIG.relic.fuseMax: return []
	return TOOLS.filter(func(t): return t.get("fusion") != null and (t.get("sets") == null or J.has(t.sets, CONFIG.toolSet)) and not run.owned.has(t.id) and t.fusion.all(func(p): return run.owned.has(p)) and fuseSourceOk(run, t)).map(func(t): return t.id)

# 재료 출처: 'box'면 재료 하나는 연장함에서 나온 옛 연장이어야 해요
func fuseSourceOk(run, t) -> bool:
	return CONFIG.relic.fuseFrom != "box" or t.fusion.any(func(p): return run.get("boxed") != null and J.t(run.boxed.get(p)))

func fuse(run, id):
	if run.phase != "shop" or run.get("shop") == null or J.indexOf(J.or2(run.shop.get("fuse"), []), id) < 0: return {"ok": false}
	var t = TOOL_BY_ID[id]
	var paid = 0
	for p in t.fusion: paid += J.or2(run.paidFor.get(p), 0)
	for p in t.fusion: removeTool(run, p)
	addTool(run, id, paid); run.stats.fused += 1
	self.log(run, J.replace1(J.replace1(J.replace1(TEXT.fuse.done, "{a}", josa(TOOL_BY_ID[t.fusion[0]].name, "과", "와")), "{b}", josa(TOOL_BY_ID[t.fusion[1]].name, "을", "를")), "{name}", josa(t.name, "을", "를")), "good")
	run.shop.fuse = fusionsReady(run)
	return {"ok": true}

func reroll(run):
	if run.phase != "shop" or run.cash < rerollPrice(run): return {"ok": false}
	run.cash -= rerollPrice(run); run.shop.rerolls += 1
	var oldN = J.or2(run.shop.get("nTools"), CONFIG.shop.tools)
	var n = shopToolCount(run)
	var S = run.shop
	var fresh: Array = pickStock(run, n, 0, false, J.rngFrom(J.hashSeed([run.seed, run.day, 0x53484f50, S.rerolls])))
	var rest: Array = S.stock.slice(oldN)   # 도구 자리 뒤의 물건(v2.1 소모품)은 그대로 두고 자리 번호만 옮겨요
	var sold := {}
	for k in rest.size():
		if J.t(S.sold.get(J.k(oldN + k))): sold[J.k(n + k)] = true
	S.stock = fresh.slice(0, n)
	while S.stock.size() < n: S.stock.append(null)
	S.stock = J.concat(S.stock, [rest]); S.sold = sold; S.nTools = n
	return {"ok": true}

func nextDay(run):
	if run.phase != "shop" or backLive(run): return {"ok": false}   # 평상 판이 진행 중이면 끝내고 가요(돈이 걸린 채 남지 않게)
	run.day += 1
	run.shop = null; run.d = null
	prepareDay(run)
	return {"ok": true}

# ---------- 도 씨 평상의 노름판(R167~R171, reviews/29) ----------
# 밤 상점에서 하룻밤 한 판. 놀이·사발 자리·부러진 성냥·놋쇠 패는 모두 시드 + 날 + 용도로 정해져서, 같은 시드면 같은 밤에 같은 결과예요.
# 판 상태는 run.backRoom(JSON)에 두어 이어하기가 그대로 돼요. day가 오늘이 아니면 지난밤 것이라 새 판으로 봐요
func backRng(run, k, n = 0) -> Callable:
	return J.rngFrom(J.hashSeed([run.seed, run.day, BACK, k, J.or2(n, 0)]))

func backToday(run):
	var B = run.get("backRoom")
	return B if (B != null and J.eq(B.get("day"), run.day)) else null

func backLive(run) -> bool:
	var B = backToday(run)
	return B != null and J.t(B.get("stake")) and not J.t(B.get("done"))

func backGame(run):
	var B = backToday(run)
	if B != null and J.t(B.get("game")): return B.game
	var G = CONFIG.backRoom.games
	return G[floori(backRng(run, 0).call() * G.size())]

func backOpen(run) -> bool:   # 첫 계약 안내 판에서는 닫아요. 도장 찍은 밤도 열려요. practice: 타이틀 임시 단추의 연습 판(저장하지 않음)
	return (J.t(feat("backRoom")) or J.t(run.get("practice"))) and run.phase == "shop" and not J.t(run.get("tutorial"))

func backInfo(run) -> Dictionary:
	var B = backToday(run)
	return {"open": backOpen(run), "game": backGame(run), "state": B if (B != null and J.t(B.get("stake"))) else null, "live": backLive(run), "done": B != null and J.t(B.get("done")), "sign": owns(run, "dosign")}

# 판돈 단추: 보통은 100·200·400 가운데 하나(금고가 모자라면 못 누름). 도 씨 단골 패가 있으면 누를 때마다 더하고 금고에서 멈춰요
func backStakeAdd(run, cur, add):
	if J.indexOf(CONFIG.backRoom.stakes, add) < 0: return J.or2(cur, 0)
	if J.t(owns(run, "dosign")): return min(max(0, run.cash), J.or2(cur, 0) + add)
	return add if add <= run.cash else J.or2(cur, 0)

func backStakeOk(run, stake) -> bool:
	stake = floori(float(J.or2(stake, 0)))
	if stake <= 0 or stake > run.cash: return false
	return J.t(owns(run, "dosign")) or J.has(CONFIG.backRoom.stakes, stake)

func backCard(run, k) -> int:
	return 1 + floori(backRng(run, 3, k).call() * CONFIG.backRoom.bj.top)

func bjSum(B):
	var a = 0
	for c in B.cards: a += c
	return a

func bjMult(sum):
	var Jb = CONFIG.backRoom.bj   # JS 이름 J(클래스 J와 겹쳐서 Jb)
	if sum > Jb.bust: return 0
	if Jb.pay.get(J.k(sum)) != null: return Jb.pay[J.k(sum)]
	return Jb.low if sum < 17 else 0

func backStart(run, stake):
	if not backOpen(run) or backLive(run) or (backToday(run) != null and J.t(backToday(run).get("done"))) or not backStakeOk(run, stake): return {"ok": false}
	var game = backGame(run)
	var B := {"day": run.day, "game": game, "stake": floori(float(stake)), "done": false, "mult": null, "payout": null, "talk": game, "step": 0}
	if game == "env":
		B.layout = shuffle(CONFIG.backRoom.env.duplicate(), backRng(run, 1)); B.pick = null
	if game == "match":   # burnt: 주먹 안 부러진 성냥 자리(이름은 이어하기 때문에 그대로), brokeAt: 손바닥에서 부러뜨린 자리(연출만)
		B.burnt = floori(backRng(run, 2).call() * CONFIG.backRoom.match.n); B.brokeAt = floori(backRng(run, 4).call() * CONFIG.backRoom.match.n); B.drawn = []
	if game == "bj":
		B.cards = []
		for i in CONFIG.backRoom.bj.start: B.cards.append(backCard(run, i))
	run.cash -= B.stake; run.backRoom = B
	return {"ok": true, "state": B}

func backFinish(run, B, mult, talk = null):
	B.mult = mult; B.payout = floori(B.stake * mult + 1e-6); B.done = true; B.step += 1
	var auto = "lose" if mult == 0 else ("part" if mult < 1 else ("even" if mult == 1 else ("big" if mult >= 3 else "win")))
	B.talk = J.or2(talk, auto)
	run.cash += B.payout
	if run.get("stats") == null: run.stats = {}
	var st = run.stats
	st.backPlays = J.or2(st.get("backPlays"), 0) + 1; st.backNet = J.or2(st.get("backNet"), 0) + B.payout - B.stake
	var L = TEXT.backRoom.log
	self.log(run, J.replace1(J.replace1(J.replace1(L.win if J.t(B.payout) else L.lose, "{s을}", numJosa(B.stake, "을", "를")), "{s}", fmt(B.stake)), "{n}", fmt(B.payout)), "good" if B.payout > B.stake else ("bad" if B.payout < B.stake else ""))
	return {"ok": true, "done": true, "mult": mult, "payout": B.payout, "state": B}

func backEnvPick(run, i):
	var B = backToday(run)
	if B == null or B.game != "env" or J.t(B.get("done")) or not J.t(B.get("stake")) or i == null or not (i >= 0 and i < B.layout.size()): return {"ok": false}
	B.pick = i
	var m = B.layout[i]
	return backFinish(run, B, m, "loseEnv" if m == 0 else null)

func backMatchDraw(run, i):
	var B = backToday(run)
	var M = CONFIG.backRoom.match
	if B == null or B.game != "match" or J.t(B.get("done")) or not J.t(B.get("stake")) or i == null or not (i >= 0 and i < M.n) or J.has(B.drawn, i): return {"ok": false}
	B.drawn.append(i); B.step += 1
	if J.eq(i, B.burnt): return backFinish(run, B, 0, "loseMatch")
	if B.drawn.size() >= M.ladder.size(): return backFinish(run, B, M.ladder[M.ladder.size() - 1])   # 넷째까지 성하면 끝
	B.talk = "safe"
	return {"ok": true, "done": false, "safe": true, "state": B}

func backMatchTake(run):
	var B = backToday(run)
	if B == null or B.game != "match" or J.t(B.get("done")) or not J.t(B.get("stake")) or B.drawn.size() == 0: return {"ok": false}
	var r = backFinish(run, B, CONFIG.backRoom.match.ladder[B.drawn.size() - 1])
	if B.mult < 3: B.talk = "take"
	return r

func backMatchMult(B):
	var L = CONFIG.backRoom.match.ladder
	return L[mini(L.size(), B.drawn.size()) - 1] if (B != null and B.get("drawn") != null and B.drawn.size() > 0) else 0

func backBjHit(run):
	var B = backToday(run)
	if B == null or B.game != "bj" or J.t(B.get("done")) or not J.t(B.get("stake")): return {"ok": false}
	B.cards.append(backCard(run, B.cards.size())); B.step += 1
	if bjSum(B) > CONFIG.backRoom.bj.bust: return backFinish(run, B, 0, "loseBj")
	if bjSum(B) == CONFIG.backRoom.bj.bust: return backFinish(run, B, bjMult(bjSum(B)))   # 21이면 더 받을 까닭이 없어 바로 멈춰요
	B.talk = "hit"
	return {"ok": true, "done": false, "state": B}

func backBjStand(run):
	var B = backToday(run)
	if B == null or B.game != "bj" or J.t(B.get("done")) or not J.t(B.get("stake")): return {"ok": false}
	return backFinish(run, B, bjMult(bjSum(B)))

# 도 씨 말 한 줄: 상황(talk) 가운데 하나를 시드·날·걸음으로 골라요. 노름꾼 계약이면 노름꾼 줄이 있는 상황은 그 줄로
func backLine(run, talk) -> String:
	var T = TEXT.backRoom
	var G = T.gambler if run.get("char") == "gambler" else null
	var lose: bool = String(talk).begins_with("lose")
	# JS: (G && (G[talk] || (lose && G.lose))) || T.talk[talk] || (lose && T.talk.lose)
	var pool = null
	if G != null:
		pool = G.get(talk)
		if not J.t(pool): pool = G.get("lose") if lose else false
	if not J.t(pool): pool = T.talk.get(talk)
	if not J.t(pool): pool = T.talk.get("lose") if lose else false
	if not J.t(pool) or pool.size() == 0: return ""
	var B = backToday(run)
	var k := 0
	for i in talk.length(): k = J.i32(k * 31 + talk.unicode_at(i))
	var step = J.or2(B.get("step") if B != null else null, 0)
	return pool[floori(backRng(run, 9, J.u32(J.bxor(k, step * 7919))).call() * pool.size())]

func numJosa(n, withB, noB) -> String:   # 숫자 끝소리에 맞는 조사(0은 십·백·천으로 읽어 받침)
	var d: int = absi(floori(n)) % 10
	return fmt(n) + (noB if [2, 4, 5, 9].has(d) else withB)

func backResultText(run) -> String:
	var B = backToday(run)
	if B == null or not J.t(B.get("done")): return ""
	var R = TEXT.backRoom.result
	var t
	if B.game == "env": t = R.envLose if B.mult == 0 else (R.envEven if B.mult == 1 else R.envWin)
	elif B.game == "match": t = R.matchLose if B.mult == 0 else (R.matchAll if B.drawn.size() >= CONFIG.backRoom.match.ladder.size() else R.matchTake)
	else: t = R.bjBust if B.mult == 0 else R.bjStand
	var face = J.g(TEXT.backRoom.games.env.faces, J.indexOf(CONFIG.backRoom.env, B.mult)) if B.game == "env" else ""
	t = J.replace1(t, "{face}", face)
	t = J.replace1(t, "{n이}", numJosa(B.payout, "이", "가"))
	t = J.replace1(t, "{s이}", numJosa(B.stake, "이", "가"))
	t = J.replace1(t, "{s을}", numJosa(B.stake, "을", "를"))
	t = J.replace1(t, "{k}", B.drawn.size() if B.get("drawn") != null else 0)
	t = J.replace1(t, "{sum}", bjSum(B) if B.get("cards") != null else 0)
	return t

# 디버그(개발 서버 화면 점검용): 오늘 놀이를 정해 새로 열어요
func debugBackGame(run, game) -> bool:
	if not CONFIG.backRoom.games.has(game): return false
	run.backRoom = {"day": run.day, "game": game}
	return true

# ---------- 디버그 ----------
func debugFillCandle(run) -> void:
	if run.get("d") != null:
		run.d.candle = run.d.candleMax; run.d.embersOn = false; run.d.embers = 0; run.d.embersGiven = false; run.d.lowWarned = false

func debugEndDay(run) -> void:
	if run.phase == "mine" or run.phase == "room":
		if run.phase == "room":
			run.room = null; run.phase = "mine"
		endDay(run, "return")

# 오늘을 바로 끝내고(주머니 그대로) 정산·납부까지 처리한 뒤 다음 날 게시판으로
func debugSkipDay(run):
	if (run.phase == "deed" or run.phase == "gift") and not J.t(run.get("giftDone")): chooseGift(run, 0)
	if run.phase == "deed" or run.phase == "board" or run.phase == "ready" or run.phase == "gift": startDay(run)
	if run.phase == "mine" or run.phase == "room": debugEndDay(run)
	if run.phase == "settle": afterSettle(run)
	if run.phase == "payment": afterPayment(run)
	if run.phase == "gift": chooseGift(run, -1)
	if run.phase == "shop": nextDay(run)
	return run.phase

# 공개 API의 이름 없는 함수(JS return 객체 안 dailySeed)
func dailySeed(dateStr) -> int:
	var p: Array = []
	for s in J.str_(dateStr).split("-"): p.append(_c4_jsNumber(s))
	return J.hashSeed([J.or2(J.g(p, 0), 0), J.or2(J.g(p, 1), 0), J.or2(J.g(p, 2), 0), 0xDA11]) % 729000000   # JS: SEED_MAX

func _c4_jsNumber(s: String):   # JS Number(글자). 숫자가 아니면 NaN 대신 0(dailySeed가 || 0 으로 받으니 같아요)
	var t := s.strip_edges()
	if t == "": return 0
	if t.is_valid_int(): return t.to_int()
	if t.is_valid_float(): return t.to_float()
	return 0
