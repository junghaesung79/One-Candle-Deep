# prototype/tests/tools_vault.test.ts 를 옮긴 것: 깊이·하루·금고·칸 도구(reviews/23 3.7~3.8)
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["열넷 모두 v2.2 상점 풀에 있어요", t_pool],
		["계단 표: 세 번째 계단은 촛불이 들지 않고, 미리 보기는 셈을 바꾸지 않아요", t_stairchart],
		["깊은 주머니: 내려갈 때마다 금고 +10, 하루 끝 줄에 남아요", t_deeppocket],
		["심층 곡괭이: 지하 4층부터 25% 높아요", t_deeppick],
		["광차: 지하 1~2층 보물은 85%로 금고에 바로, 쓰러져도 남아요", t_minecart],
		["곽 씨 표식: 쓰러져 잃은 돈의 절반을 다음 날 그 깊이에서 되찾아요", t_kwakmark],
		["금 이빨: 보물마다 +10, 다치면 오늘 주머니 10%를 잃어요", t_goldtooth],
		["이자 장부: 밤마다 금고 100마다 10(최대 100)", t_interest],
		["저금 단지: 밤마다 파는 값 +40, 팔면 처음부터", t_piggy],
		["흥정 수첩: 다른 물건 값이 20부터 20씩", t_haggle],
		["진열대: 상점 진열이 한 자리 늘어요(다른 물건을 봐도)", t_shelf],
		["선물 보자기: 도장 선물 금고 돈이 두 배", t_giftwrap],
		["빈 칸 부적: 빈 칸(제 자리 포함)마다 15%, 소모품은 칸을 차지해요", t_emptycharm],
		["한 벌 연장: 가진 도구 하나마다 4%", t_fullset],
		["본뜬 연장: 바로 오른쪽 도구를 한 번 더, 자리를 바꾸면 따라가요", t_mimic],
	]

# ---------- 장면 도우미 ----------
func mineRun(seed: int, owned: Array = []) -> Dictionary:
	var r: Dictionary = Core.newRun(seed); r.owned = owned.duplicate(); Core.startDay(r); return r

func _standNb(r: Dictionary, f: Dictionary, c: Dictionary) -> void:   # 옆 칸(지뢰·보물·계단 아닌 칸 먼저)을 열고 서요
	var nbs: Array = Core.neighbors(f, c.x, c.y)
	var nb = T.first(nbs, func(q): return not J.t(q.haz) and not J.t(q.stair))
	if nb == null: nb = nbs[0]
	nb.cover = "open"; nb.haz = null; r.d.px = nb.x; r.d.py = nb.y; r.d.candle = max(r.d.candle, 20)

# 덮인 보물 칸(연장함·덩이 아님) 하나를 캐요
func digTreasure(r: Dictionary) -> Dictionary:
	var f: Dictionary = r.d.floor
	var t = T.first(f.cells, func(c): return c.haz == "treasure" and not J.t(c.removed) and c.cover != "open" and not T.kt(c, "box") and not J.t(c.chunk) and not J.t(c.mark))
	_standNb(r, f, t)
	Core.hit(r, t.x, t.y)
	return t

func hitMine(r: Dictionary) -> void:
	var f: Dictionary = r.d.floor
	var m = T.first(f.cells, func(c): return c.haz == "mine" and not J.t(c.removed) and c.cover != "open" and not T.kt(c, "faded"))
	_standNb(r, f, m)
	Core.hit(r, m.x, m.y)

# 계단에 서서 내려가요. 돌려주는 값: 든 촛불
func descendOnce(r: Dictionary) -> int:
	var f: Dictionary = r.d.floor
	f.stair.found = true; f.forkOptions = Core.forkOptions(r, f.depth + 1); r.d.px = f.stair.x; r.d.py = f.stair.y; r.d.candle = 60
	var before: int = r.d.candle
	var res = Core.descend(r, 0)
	return before - r.d.candle if T.kt(res, "ok") else -1

func toShop(r: Dictionary) -> void:   # 하루를 끝내고 밤 상점까지(도장 날이 아닐 때)
	Core.debugEndDay(r); Core.afterSettle(r)

# ---------- 사례 ----------
func t_pool():
	var ids := ["stairchart", "deeppocket", "deeppick", "minecart", "kwakmark", "goldtooth", "interest", "piggy", "haggle", "shelf", "giftwrap", "emptycharm", "fullset", "mimic"]
	var pool: Array = Core.toolPool().map(func(t): return t.id)
	for id in ids:
		T.check(pool.has(id) and J.t(Core.TOOL_BY_ID[id].get("desc")) and Core.TOOL_BY_ID[id].kind == "passive", id + " in v22 pool")
	return true

func t_stairchart():
	var r := mineRun(7101, ["stairchart"])
	var c1 := descendOnce(r)
	var c2 := descendOnce(r)
	var pre = Core.descendCost(r, r.d.floor.depth + 1)
	var pre2 = Core.descendCost(r, r.d.floor.depth + 1)
	var c3 := descendOnce(r)
	var c4 := descendOnce(r)
	T.check(c1 > 0 and c2 > 0 and c4 > 0, "first, second and fourth cost candle")
	T.check(J.eq(pre, 0) and J.eq(pre2, 0) and c3 == 0, "third is free and preview matches")
	return true

func t_deeppocket():
	var r := mineRun(7102, ["deeppocket"])
	var cash0: int = r.cash
	descendOnce(r); descendOnce(r)
	T.eq(r.cash, cash0 + 20, "vault +10 per descent")
	Core.debugEndDay(r)
	T.check(r.settle.vault.any(func(q): return J.eq(q.n, 20)) and J.eq(r.settle.after - r.settle.before, r.settle.net + 20), "settle shows the vault line")
	return true

func t_deeppick():
	var a := mineRun(7103, [])
	var b := mineRun(7103, ["deeppick"])
	var c := mineRun(7103, ["deeppick"])
	a.d.floor.depth = 4; b.d.floor.depth = 4
	digTreasure(a); digTreasure(b); digTreasure(c)
	T.check(a.d.pocket > 0 and J.eq(b.d.pocket, floori(a.d.pocket * 1.25)), "depth 4: +25%")
	T.eq(c.d.pocket, a.d.pocket, "depth 1: no bonus")
	return true

func t_minecart():
	var a := mineRun(7104, [])
	var b := mineRun(7104, ["minecart"])
	digTreasure(a); digTreasure(b)
	var full = a.d.pocket
	T.check(J.eq(b.d.pocket, 0) and J.eq(b.cash, floori(full * 0.85)), "goes to vault at 85%")
	b.d.hp = 1
	var cash1 = b.cash
	hitMine(b)
	T.check(b.phase == "settle" and b.cash >= cash1, "collapse keeps it")
	return true

func t_kwakmark():
	var r := mineRun(7105, ["kwakmark"])
	r.d.pocket = 200; r.d.hp = 1; hitMine(r)
	T.check(r.phase == "settle" and r.settle.lost > 0, "collapsed and lost")
	var lost = r.settle.lost
	Core.afterSettle(r); Core.nextDay(r); Core.startDay(r)   # 다음 날 지하 1층(쓰러진 깊이)에서 시작
	T.check(J.eq(T.num(r.d.pocketLines, "kwak"), floori(lost * 0.5)) and r.d.pocket >= floori(lost * 0.5), "half regained on arrival")
	T.check(not T.kt(r.toolRun.kwakmark, "drop"), "drop is used up")
	return true

func t_goldtooth():
	var a := mineRun(7106, [])
	var b := mineRun(7106, ["goldtooth"])
	digTreasure(a); digTreasure(b)
	T.eq(b.d.pocket, a.d.pocket + 10, "flat +10")
	var p := mineRun(7116, [])
	var q := mineRun(7116, ["goldtooth"])
	p.d.pocket = 300; q.d.pocket = 300; hitMine(p); hitMine(q)
	T.check(q.d.hp == 2 and J.eq(T.num(q.d.pocketLines, "tooth"), 30) and J.eq(q.d.pocket, p.d.pocket - 30), "lose 10% of pocket when hurt")
	return true

func t_interest():
	var r := mineRun(7107, ["interest"]); r.cash = 430; r.d.pocket = 0
	Core.debugEndDay(r)
	T.eq(r.cash, 470, "430 -> +40")
	var q := mineRun(7107, ["interest"]); q.cash = 2000; q.d.pocket = 0
	Core.debugEndDay(q)
	T.eq(q.cash, 2100, "cap 100")
	return true

func t_piggy():
	var r := mineRun(7108, ["piggy"])
	var v0 = Core.sellPrice(r, "piggy")
	toShop(r)
	T.eq(Core.sellPrice(r, "piggy"), v0 + 40, "one night +40")
	Core.nextDay(r); Core.startDay(r); toShop(r)
	T.eq(Core.sellPrice(r, "piggy"), v0 + 80, "two nights +80")
	T.eq(Core.sellBack(r, "piggy").get("cash"), v0 + 80, "sold at the grown value")
	r.owned.append("piggy")
	T.eq(Core.sellPrice(r, "piggy"), v0, "rebought one starts over")
	return true

func t_haggle():
	var r := mineRun(7109, ["haggle"]); toShop(r); r.cash = 1000
	T.check(r.phase == "shop" and J.eq(Core.rerollPrice(r), 20), "starts at 20")
	Core.reroll(r)
	T.check(J.eq(Core.rerollPrice(r), 40) and J.eq(r.cash, 980), "then 40")
	var q := mineRun(7109, []); toShop(q)
	T.eq(Core.rerollPrice(q), CONFIG.shop.reroll, "without it: usual price")
	return true

func t_shelf():
	var r := mineRun(7110, ["shelf"]); toShop(r); r.cash = 1000
	var n: int = CONFIG.shop.tools + 1
	T.check(r.shop.stock.size() == n and r.shop.stock.all(func(id): return J.t(id)), "four tools on the shelf")
	Core.reroll(r)
	var uniq := {}
	for id in r.shop.stock: uniq[id] = true
	T.check(r.shop.stock.size() == n and uniq.size() == n, "reroll keeps four distinct tools")
	return true

func t_giftwrap():
	var r := mineRun(7111, ["giftwrap"]); r.day = 3; r.cash = 1000; r.d.pocket = 0
	Core.debugEndDay(r); Core.afterSettle(r)
	T.check(r.phase == "payment" and J.t(r.payment.ok), "paid first stamp")
	Core.afterPayment(r)
	T.check(r.phase == "gift" and J.eq(r.giftCash, CONFIG.stampReward.cash[0] * 2), "cash doubled")
	var cash = r.cash
	Core.chooseGift(r, -1)
	T.eq(r.cash, cash + CONFIG.stampReward.cash[0] * 2, "received doubled cash")
	return true

func t_emptycharm():
	var a := mineRun(7112, [])
	var b := mineRun(7112, ["emptycharm"])
	T.eq(Core.emptySlots(b), Core.slotsOf(b), "own slot counts as empty")
	Core.addConsumable(b, "stub", 1)
	var e = Core.emptySlots(b)
	T.eq(e, Core.slotsOf(b) - 1, "a consumable takes a slot")
	digTreasure(a); digTreasure(b)
	T.eq(b.d.pocket, floori(a.d.pocket * (1 + 0.15 * e) + 1e-6), "+15% per empty slot")
	return true

func t_fullset():
	var a := mineRun(7113, [])
	var b := mineRun(7113, ["fullset", "gloves", "amulet"])
	digTreasure(a); digTreasure(b)
	T.eq(b.d.pocket, floori(a.d.pocket * 1.12 + 1e-6), "3 tools: +12%")
	return true

func t_mimic():
	var a := mineRun(7114, ["mimic", "goldtooth"])
	var b := mineRun(7114, ["goldtooth", "mimic"])
	var c := mineRun(7114, [])
	T.check(Core.mimicTarget(a) == "goldtooth" and Core.mimicTarget(b) == null, "target is the right slot; consumable or empty is nothing")
	digTreasure(a); digTreasure(b); digTreasure(c)
	T.check(J.eq(a.d.pocket, c.d.pocket + 20) and J.eq(b.d.pocket, c.d.pocket + 10), "copied flat bonus applies twice")
	var r := mineRun(7115, ["mimic", "shortwick"])
	T.check(absf(Core.keepSum(r, "treasureBonus") - 0.5) < 1e-9 and J.eq(Core.keepSum(r, "candle"), -30), "stat fields counted again")
	var h := mineRun(7116, ["mimic", "crown"])
	T.eq(Core.streakCapIdx(h), CONFIG.streakCapIdx + 2 * CONFIG.streakCapPlusHat, "copied cap adds again")
	T.check(T.kt(Core.moveTool(h, 0, 1), "ok") and J.join(h.owned, ",") == "crown,mimic" and J.eq(Core.streakCapIdx(h), CONFIG.streakCapIdx + CONFIG.streakCapPlusHat), "swap moves the copy away")
	T.check(T.kt(Core.moveTool(h, 0, 5), "ok") and J.join(h.owned, ",") == "mimic,crown", "drop on an empty slot moves to the end")
	var g := mineRun(7117, ["mimic", "gloves"])   # 하루 한 번짜리도 따로 세서 하루 두 번
	g.d.streak = 4; hitMine(g)
	T.eq(g.d.streak, 3, "first break: one step down")
	g.d.streak = 4; hitMine(g)
	T.eq(g.d.streak, 3, "second break: the copy holds too")
	return true
