# prototype/tests/consumables.test.ts 를 옮긴 것: 소모품(성냥, 붕대, 몽당초, 지도 조각)
# 빠진 것: '옛 연장함' 사례 끝의 v2.1 프리셋 검사(Godot은 v2.2 데이터만 있어요)
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["표와 id가 도구·유물과 겹치지 않아요", t_table],
		["쌓이고, 칸을 함께 쓰고, 칸이 가득이면 새것은 생기지 않아요", t_stack],
		["붕대·몽당초·지도 조각", t_bandageStubMap],
		["성냥: 다음 X 칸 동작이 촛불 없이", t_match],
		["도구 신호: 얻을 때, 쓸 때 고치기", t_hooks],
		["저장하고 불러와도 그대로", t_save],
		["옛 연장함에서 소모품 묶음이 나와요", t_box, true],
		["모아 두는 도구는 가진 수만큼 세지고, 도장 선물 때는 도구를 팔아 칸을 비울 수 있어요", t_hoard],
	]

# ---------- 장면 도우미 ----------
func mineRun(seed: int, opts = null) -> Dictionary:   # 판 위에 선 채로 쓸 수 있게: 첫날 광산 안
	var r: Dictionary = Core.newRun(seed, opts); Core.startDay(r); return r

func standByMine(r: Dictionary) -> Dictionary:   # 지뢰 칸 하나 옆에 서고 X를 그어요
	var f: Dictionary = r.d.floor
	var m = T.first(f.cells, func(c): return c.haz == "mine" and c.cover != "open" and not T.kt(c, "faded"))
	var nb = T.first(Core.neighbors(f, m.x, m.y), func(c): return not J.t(c.haz))
	if nb == null: nb = Core.neighbors(f, m.x, m.y)[0]
	nb.cover = "open"; nb.haz = null; r.d.px = nb.x; r.d.py = nb.y
	Core.mark(r, m.x, m.y, 1)
	return m

func digBox(seed: int):   # 옛 연장함 하나를 캐기까지(지하 2층부터, 2일째부터 나와요)
	var q: Dictionary = Core.newRun(seed); Core.debugSkipDay(q); Core.startDay(q)
	for k in 6:
		var f: Dictionary = q.d.floor
		if f.get("box") != null and f.box.get("state") == "buried":
			var bc: Dictionary = Core.cellAt(f, f.box.x, f.box.y)
			var nb: Dictionary = Core.neighbors(f, bc.x, bc.y)[0]
			nb.cover = "open"; nb.haz = null; q.d.px = nb.x; q.d.py = nb.y; q.d.candle = 80
			Core.hit(q, bc.x, bc.y)
			return q if q.get("boxOffer") != null else null
		f.stair.found = true; f.forkOptions = Core.forkOptions(q, f.depth + 1); q.d.px = f.stair.x; q.d.py = f.stair.y; q.d.candle = 80
		if not T.kt(Core.descend(q, 0), "ok"): return null
	return null

func cc(r, id: String):
	return Core.consumableCount(r, id)

func ok(res) -> bool:
	return T.kt(res, "ok")

# ---------- 사례 ----------
func t_table():
	T.check(Core.CONSUMABLES.size() == 4 and ["matchstick", "bandage", "stub", "mapscrap"].all(func(id): return Core.CONS_BY_ID.get(id) != null), "four consumables")
	T.check(Core.CONSUMABLES.all(func(k): return Core.TOOL_BY_ID.get(k.id) == null and Core.KEEP_BY_ID.get(k.id) == null and J.t(k.get("name")) and J.t(k.get("desc")) and J.t(k.get("icon"))), "ids distinct from tools and keepsakes")
	T.check(CONFIG.features.consumables == true, "v22 turns consumables on")
	T.check(Core.TOOLS.all(func(t): return t.kind != "consumable" or not t.sets.has("22")), "no consumable is sold in the v22 shop")
	return true

func t_stack():
	var r := mineRun(9101)
	T.check(J.eq(Core.slotsUsed(r), 0) and J.eq(Core.consumableTotal(r), 0), "empty at start")
	T.check(J.eq(Core.addConsumable(r, "bandage", 2), 2) and J.eq(Core.addConsumable(r, "bandage", 3), 2 + 1) and J.eq(cc(r, "bandage"), 5), "same kind stacks without limit")
	T.check(r.consumables.size() == 1 and J.eq(Core.slotsUsed(r), 1), "one kind takes one slot")
	Core.addConsumable(r, "stub", 1)
	T.check(J.eq(Core.slotsUsed(r), 2) and J.eq(Core.consumableTotal(r), 6), "second kind takes a second slot")
	T.check(J.eq(Core.addConsumable(r, "nope", 1), 0) and J.eq(Core.addConsumable(r, "stub", 0), 0), "unknown id or zero adds nothing")
	# 칸 가득: 도구 6 + 소모품 2 = 8
	r.owned = ["gloves", "lastcard", "crown", "amulet", "betchalk", "fuse"]
	T.eq(Core.slotsUsed(r), Core.slotsOf(r), "tools and consumables fill the slots together")
	T.check(J.eq(Core.addConsumable(r, "mapscrap", 1), 0) and J.eq(cc(r, "mapscrap"), 0), "full: a new kind is not created")
	T.check(J.eq(Core.addConsumable(r, "stub", 4), 4) and J.eq(cc(r, "stub"), 5), "full: an existing kind still stacks")
	# 상점에서도 소모품이 칸을 차지해요
	Core.debugEndDay(r); Core.afterSettle(r)
	if r.phase == "payment": Core.afterPayment(r)
	if r.phase == "gift": Core.chooseGift(r, -1)
	T.eq(r.phase, "shop", "reached the shop")
	var si: int = T.findIndex(r.shop.stock, func(id): return J.t(id) and not J.t(Core.owns(r, id)))
	r.cash = 1000000
	T.check(si < 0 or T.kt(Core.buy(r, si), "full"), "full slots block buying a tool")
	# 버리기: 돈 없이 칸이 비어요. 팔 수는 없어요
	var cash0 = r.cash
	var d1 = Core.discardConsumable(r, "bandage")
	T.check(ok(d1) and J.eq(d1.n, 5) and J.eq(cc(r, "bandage"), 0) and J.eq(r.cash, cash0) and J.eq(Core.slotsUsed(r), 7), "discard frees the slot for 0")
	T.check(not ok(Core.sellBack(r, "stub")) and J.eq(cc(r, "stub"), 5), "consumables cannot be sold")
	T.check(not ok(Core.discardConsumable(r, "bandage")), "nothing to discard")
	# 칸을 덜 쓰는 도구용 손잡이: consSlotFree
	var r2 := mineRun(9102); Core.addConsumable(r2, "stub", 1); Core.addConsumable(r2, "bandage", 1)
	Core.TOOL_BY_ID["zz_pouch"] = {"id": "zz_pouch", "kind": "passive", "consSlotFree": 1}
	r2.owned.append("zz_pouch")
	T.eq(Core.slotsUsed(r2), 2, "a consSlotFree tool lets one consumable kind skip its slot")
	Core.TOOL_BY_ID.erase("zz_pouch")
	return true

func t_bandageStubMap():
	# 붕대: 체력 +1, 가득이면 쓰지 않고 그대로
	var r := mineRun(9201); Core.addConsumable(r, "bandage", 2)
	var u0 = Core.useConsumable(r, "bandage")
	T.check(not ok(u0) and T.kt(u0, "refused") and J.eq(cc(r, "bandage"), 2), "full hp: bandage refused and kept")
	r.d.hp = r.d.hpMax - 1
	var u1 = Core.useConsumable(r, "bandage")
	T.check(ok(u1) and J.eq(u1.hp, 1) and r.d.hp == r.d.hpMax and J.eq(cc(r, "bandage"), 1), "bandage heals 1")
	r.d.hp = 1; Core.useConsumable(r, "bandage")
	T.check(r.d.hp == 2 and J.eq(cc(r, "bandage"), 0) and r.consumables.size() == 0, "used up: slot frees")
	T.check(not ok(Core.useConsumable(r, "bandage")), "cannot use what you do not have")
	# 몽당초: 촛불 +3
	Core.addConsumable(r, "stub", 1)
	var c0 = r.d.candle
	var u2 = Core.useConsumable(r, "stub")
	T.check(ok(u2) and J.eq(r.d.candle, c0 + CONFIG.consumables.stub) and J.eq(CONFIG.consumables.stub, 3), "stub candle +3")
	# 지도 조각: 숫자로 모르는 지뢰 하나에 바랜 X
	var rm := mineRun(9202)
	var f: Dictionary = rm.d.floor
	Core.addConsumable(rm, "mapscrap", 2)
	var before: int = Core.mapTargets(rm).size()
	var u3 = Core.useConsumable(rm, "mapscrap")
	var mcell: Dictionary = Core.cellAt(f, u3.x, u3.y)
	T.check(before > 0 and ok(u3) and mcell.haz == "mine" and mcell.mark == 1 and J.eq(mcell.get("faded"), 1) and T.kt(mcell, "givenX"), "map piece puts a faded X on a mine")
	var after: Array = Core.mapTargets(rm)
	T.check(after.size() < before and not after.any(func(c): return is_same(c, mcell)), "that mine is no longer a target")
	T.check(not ok(Core.mark(rm, mcell.x, mcell.y)) and mcell.mark == 1, "faded X cannot be changed")
	# 모르는 지뢰가 없으면 쓰지 않고 그대로
	for c in f.cells:
		if c.haz == "mine" and c.cover != "open": c.faded = 1; c.mark = 1; c.givenX = true
	var u4 = Core.useConsumable(rm, "mapscrap")
	T.check(not ok(u4) and T.kt(u4, "refused") and J.eq(cc(rm, "mapscrap"), 1), "no unknown mine: map piece refused and kept")
	# 광산 밖(상점)에서는 쓰지 않아요
	Core.debugEndDay(rm); Core.afterSettle(rm)
	T.check(not ok(Core.useConsumable(rm, "mapscrap")) and J.eq(cc(rm, "mapscrap"), 1), "not usable outside the mine")
	return true

func t_match():
	var r := mineRun(9301)
	var m := standByMine(r)
	Core.addConsumable(r, "matchstick", 2)
	var c0 = r.d.candle
	var hp0 = r.d.hp
	var u = Core.useConsumable(r, "matchstick", {"x": m.x, "y": m.y})
	T.check(ok(u) and u.mines >= 1 and J.t(m.removed) and J.eq(r.d.candle, c0) and J.eq(r.d.hp, hp0), "match blasts the X for free")
	T.check(J.eq(cc(r, "matchstick"), 1) and not T.kt(r.d, "freeX"), "one match used, flag cleared")
	T.check(not ok(Core.useConsumable(r, "matchstick")) and T.kt(Core.useConsumable(r, "matchstick"), "needTarget"), "match needs a target")
	var plain = T.first(r.d.floor.cells, func(c): return c.cover != "open" and c.mark != 1)
	T.check(not ok(Core.useConsumable(r, "matchstick", {"x": plain.x, "y": plain.y})) and J.eq(cc(r, "matchstick"), 1), "non-X cell: refused and kept")
	# 다음 발파는 다시 촛불이 들어요
	var m2 := standByMine(r)
	var c1 = r.d.candle
	Core.ignite(r, m2.x, m2.y)
	T.eq(r.d.candle, c1 - Core.igniteCost(r), "next plain blast costs candle again")
	# 그냥 ignite도 d.freeX를 지켜요(캐릭터 X 동작이 같은 신호를 봐요)
	var m3 := standByMine(r)
	var c2 = r.d.candle
	r.d.freeX = {"id": "matchstick"}
	var rb = Core.ignite(r, m3.x, m3.y)
	T.check(ok(rb) and J.eq(r.d.candle, c2) and not T.kt(r.d, "freeX"), "plain ignite honors the free flag and clears it")
	# 멀리 있는 X 칸이면 옆까지 걸어가요
	var r3 := mineRun(9302)
	var m4 := standByMine(r3)
	Core.addConsumable(r3, "matchstick", 1)
	var f3: Dictionary = r3.d.floor
	var open: Array = f3.cells.filter(func(c): return c.cover == "open" and J.t(Core.walkable(f3, c)) and Core.cheb(c.x, c.y, m4.x, m4.y) > 1)
	if open.size():
		r3.d.px = open[0].x; r3.d.py = open[0].y
	var c3 = r3.d.candle
	var u5 = Core.useConsumable(r3, "matchstick", {"x": m4.x, "y": m4.y})
	T.check(ok(u5) and J.eq(r3.d.candle, c3) and Core.cheb(r3.d.px, r3.d.py, m4.x, m4.y) == 1, "match walks next to a far X")
	# 다른 캐릭터의 X 동작도(해체공은 촛불 5)
	var rd := mineRun(9303, {"char": "defuser"})
	var md := standByMine(rd)
	Core.addConsumable(rd, "matchstick", 1)
	var cd = rd.d.candle
	T.check(ok(Core.useConsumable(rd, "matchstick", {"x": md.x, "y": md.y})) and J.eq(rd.d.candle, cd), "defuser X action is free with a match")
	return true

func t_hooks():
	var seen: Array = []
	var onGain := func(ctx, ev): seen.append("gain:" + J.str_(ev.id) + ":" + J.str_(ev.n) + ":" + J.str_(ev.source))
	var onCheck := func(ctx, ev):
		if ev.id == "bandage": ev.refuse = ""
	var onUse := func(ctx, ev):
		seen.append("use:" + J.str_(ev.id))
		if ev.id == "stub": ev.candle = 6
	var onUsed := func(ctx, ev): seen.append("used:" + J.str_(ev.id) + ":" + J.str_(ev.n))
	var fake := {"id": "zz_wind", "kind": "passive", "name": "test", "icon": "gloves", "hooks": {
		"on_consumable_gain": onGain, "on_consumable_check": onCheck, "on_consumable_use": onUse, "on_consumable_used": onUsed}}
	Core.TOOL_BY_ID["zz_wind"] = fake
	var r := mineRun(9401); r.owned.append("zz_wind")
	Core.addConsumable(r, "stub", 1, "test")
	var c0 = r.d.candle
	T.check(ok(Core.useConsumable(r, "stub")) and J.eq(r.d.candle, c0 + 6), "a tool can change the stub amount (ev.candle)")
	Core.addConsumable(r, "bandage", 1)
	T.check(r.d.hp == r.d.hpMax and ok(Core.useConsumable(r, "bandage")), "a tool can allow a bandage at full hp (clear ev.refuse)")
	T.eq(J.join(seen, ","), "gain:stub:1:test,use:stub,used:stub:1,gain:bandage:1:,use:bandage,used:bandage:1", "events in order")
	# ctx로 소모품 만들기
	fake.hooks.on_day_start = func(c, ev): c.addConsumable("matchstick", 2, "시험")
	Core.debugEndDay(r); Core.debugSkipDay(r); Core.startDay(r)
	T.check(cc(r, "matchstick") >= 2, "tools can make consumables through ctx.addConsumable")
	Core.TOOL_BY_ID.erase("zz_wind")
	return true

# JS는 JSON으로 저장했다 되살려요. Godot 화면은 var_to_str 로 저장하니(ui/main.gd) 같은 길로 해요
static func roundTrip(r: Dictionary) -> Dictionary:
	return str_to_var(var_to_str(r))

func t_save():
	var r := mineRun(9501); Core.addConsumable(r, "stub", 4); Core.addConsumable(r, "mapscrap", 1)
	var back := roundTrip(r)
	T.check(J.eq(cc(back, "stub"), 4) and J.eq(cc(back, "mapscrap"), 1) and J.eq(Core.slotsUsed(back), 2), "roundtrip keeps stacks")
	var c0 = back.d.candle
	T.check(ok(Core.useConsumable(back, "stub")) and J.eq(back.d.candle, c0 + 3) and J.eq(cc(back, "stub"), 3), "loaded run can use them")
	var old := roundTrip(r)
	old.erase("consumables")   # 소모품 전 저장
	T.check(J.eq(Core.consumableTotal(old), 0) and J.eq(Core.slotsUsed(old), 0) and J.eq(Core.addConsumable(old, "bandage", 1), 1), "old saves without the field still work")
	return true

func t_box():
	var boxes := 0
	var withCons := 0
	var sample = null
	var sd := 9600
	while sd < 9900 and boxes < 30:
		var q = digBox(sd)
		sd += 1
		if q == null or J.t(q.boxOffer.get("keep")) or J.t(q.boxOffer.get("scorch")): continue
		boxes += 1
		var B: Dictionary = q.boxOffer
		if B.get("cons") != null:
			withCons += 1
			var rule = T.first(CONFIG.consumables.box, func(b): return b.id == B.cons.id)
			T.check(rule != null and J.eq(rule.n, B.cons.n) and J.eq(B.opts.size(), CONFIG.relic.n - 1), "cons bundle replaces one tool pick")
			if sample == null: sample = q
		else: T.eq(B.opts.size(), CONFIG.relic.n, "plain box keeps two tool picks")
	T.check(boxes >= 10 and withCons > 0 and withCons < boxes, "some boxes carry a bundle: " + str(withCons) + "/" + str(boxes))
	if sample != null:
		var B: Dictionary = sample.boxOffer
		var id = B.cons.id
		var n = B.cons.n
		# 칸 가득: 같은 것이 없으면 하나를 내려놓아야 해요
		sample.owned = ["gloves", "lastcard", "crown", "amulet", "betchalk", "fuse", "wedge", "sieve"].filter(func(t): return not B.opts.has(t)).slice(0, 8)
		while sample.owned.size() < 8:
			sample.owned.append(T.first(["tongs", "refiner", "regular", "firstdig"], func(t): return not sample.owned.has(t) and not B.opts.has(t)))
		T.check(not ok(Core.chooseBox(sample, B.opts.size())) and sample.get("boxOffer") != null, "full slots: bundle needs a drop")
		var drop = sample.owned[0]
		var pk = sample.d.pocket
		var cb = Core.chooseBox(sample, B.opts.size(), drop)
		T.check(ok(cb) and J.eq(cc(sample, id), n) and not sample.owned.has(drop) and sample.d.pocket > pk and sample.get("boxOffer") == null, "swap a tool for the bundle")
	# 같은 것이 있으면 칸이 가득이어도 쌓여요
	var rs := mineRun(9901)
	rs.owned = ["gloves", "lastcard", "crown", "amulet", "betchalk", "fuse", "wedge"]
	Core.addConsumable(rs, "stub", 1)
	rs.boxOffer = {"opts": ["sieve"], "cons": {"id": "stub", "n": 2}, "scorch": false, "quote": ""}
	T.check(ok(Core.chooseBox(rs, 1)) and J.eq(cc(rs, "stub"), 3) and J.eq(Core.slotsUsed(rs), 8), "bundle stacks onto the same kind when full")
	# 소모품을 내려놓고 도구 받기
	rs.boxOffer = {"opts": ["sieve"], "scorch": false, "quote": ""}
	T.check(ok(Core.chooseBox(rs, 0, "stub")) and rs.owned.has("sieve") and J.eq(cc(rs, "stub"), 0), "drop a consumable stack to take a tool")
	T.skip("옛 연장함에서 소모품 묶음이 나와요 (v21 has no consumables)", "v2.1 프리셋 검사: Godot은 v2.2 데이터만 있어요")
	return true

func t_hoard():
	var r: Dictionary = Core.newRun(9131)
	Core.startDay(r)
	var c0 = r.d.candleMax
	var h0 = r.d.hpMax
	var cap0 = Core.streakCapIdx(r)
	r.owned = ["stubpack", "bandbox", "matchchest"]
	Core.addConsumable(r, "stub", 4); Core.addConsumable(r, "bandage", 7); Core.addConsumable(r, "matchstick", 8)
	T.check(J.eq(Core.consHoard(r, "candle"), 4) and J.eq(Core.consHoard(r, "hp"), 2) and J.eq(Core.consHoard(r, "cap"), 2), "stub 1 each, bandage per 3, match per 4")
	T.eq(Core.streakCapIdx(r), mini(cap0 + 2, CONFIG.streakLadder.size() - 1), "match chest raises the combo cap now")
	Core.debugSkipDay(r); Core.startDay(r)
	T.check(J.eq(r.d.candleMax, c0 + 4) and J.eq(r.d.hpMax, h0 + 2), "candle and hp counted at the start of the day")
	r.owned = []
	T.eq(Core.consHoard(r, "candle"), 0, "no tool, no bonus")
	# 도장 선물: 칸이 가득일 때 팔 수 있어요(선물 화면 밖에서는 상점과 도장 날만)
	r.owned = ["gloves"]; r.phase = "gift"; r.giftKind = "stamp"
	T.check(ok(Core.sellBack(r, "gloves")) and r.owned.size() == 0, "sell during the stamp gift")
	r.owned = ["gloves"]; r.giftKind = "start"
	T.check(not ok(Core.sellBack(r, "gloves")), "not during other gifts")
	return true
